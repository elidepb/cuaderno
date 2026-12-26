import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/notes/open_note_url.dart';
import '../../core/notes/url_detect.dart';
import '../../l10n/es.dart';

/// En móvil, un toque abre el enlace y una pulsación larga permite editarlo.
TextSpan cuadernoTextSpanDecoratorForAttribute(
  BuildContext context,
  Node node,
  int index,
  TextInsert text,
  TextSpan before,
  TextSpan after,
) {
  final attributes = text.attributes;
  if (attributes == null) return before;

  final hrefAddress = attributes[AppFlowyRichTextKeys.href] as String?;
  if (hrefAddress == null) return before;

  final editorState = context.read<EditorState>();
  final recognizer = LinkTapGestureRecognizer()
    ..onTap = () {
      unawaited(openNoteUrl(hrefAddress));
    }
    ..onLongPress = () {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return _NoteLinkEditDialog(
            node: node,
            index: index,
            hrefText: text.text,
            hrefAddress: hrefAddress,
            editorState: editorState,
          );
        },
      );
    };

  return TextSpan(style: before.style, text: text.text, recognizer: recognizer);
}

/// [TapGestureRecognizer] para que el párrafo acepte el span; gana la
/// pulsación larga un poco antes que el selector de texto del editor.
class LinkTapGestureRecognizer extends TapGestureRecognizer {
  LinkTapGestureRecognizer({super.debugOwner});

  static const _longPressTimeout = Duration(milliseconds: 450);

  VoidCallback? onLongPress;

  Timer? _longPressTimer;
  bool _longPressed = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _longPressed = false;
    _longPressTimer?.cancel();
    super.addAllowedPointer(event);
    _longPressTimer = Timer(_longPressTimeout, _handleLongPress);
  }

  void _handleLongPress() {
    _longPressTimer = null;
    _longPressed = true;
    resolve(GestureDisposition.accepted);
    final callback = onLongPress;
    if (callback != null) {
      invokeCallback<void>('onLongPress', callback);
    }
  }

  @override
  void handleTapUp({
    required PointerDownEvent down,
    required PointerUpEvent up,
  }) {
    _cancelLongPressTimer();
    if (_longPressed) return;
    super.handleTapUp(down: down, up: up);
  }

  @override
  void handleTapCancel({
    required PointerDownEvent down,
    PointerCancelEvent? cancel,
    required String reason,
  }) {
    _cancelLongPressTimer();
    super.handleTapCancel(down: down, cancel: cancel, reason: reason);
  }

  @override
  void rejectGesture(int pointer) {
    _cancelLongPressTimer();
    super.rejectGesture(pointer);
  }

  @override
  void dispose() {
    _cancelLongPressTimer();
    super.dispose();
  }

  void _cancelLongPressTimer() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
  }

  @override
  String get debugDescription => 'link tap';
}

class _NoteLinkEditDialog extends StatefulWidget {
  const _NoteLinkEditDialog({
    required this.node,
    required this.index,
    required this.hrefText,
    required this.hrefAddress,
    required this.editorState,
  });

  final Node node;
  final int index;
  final String hrefText;
  final String hrefAddress;
  final EditorState editorState;

  @override
  State<_NoteLinkEditDialog> createState() => _NoteLinkEditDialogState();
}

class _NoteLinkEditDialogState extends State<_NoteLinkEditDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.hrefText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final next = _controller.text.trim();
    if (next.isEmpty) return;
    final matches = findHttpUrls(next);
    final linked =
        matches.length == 1 &&
        matches.first.start == 0 &&
        matches.first.end == next.length;
    final transaction = widget.editorState.transaction
      ..replaceText(
        widget.node,
        widget.index,
        widget.hrefText.length,
        next,
        attributes: linked
            ? {AppFlowyRichTextKeys.href: matches.first.href}
            : null,
      );
    await widget.editorState.apply(transaction);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(Es.editLinkTitle),
      content: TextField(
        key: const Key('note-link-edit-field'),
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(hintText: Es.editLinkHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Es.cancel),
        ),
        TextButton(
          onPressed: () => unawaited(openNoteUrl(widget.hrefAddress)),
          child: const Text(Es.openLink),
        ),
        FilledButton(
          onPressed: () => unawaited(_save()),
          child: const Text(Es.saveLink),
        ),
      ],
    );
  }
}
