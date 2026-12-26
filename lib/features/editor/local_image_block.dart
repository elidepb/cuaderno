import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/media/file_store.dart';
import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';

class LocalImageBlockComponentBuilder extends BlockComponentBuilder {
  LocalImageBlockComponentBuilder({
    required this.fileStore,
    super.configuration,
  });

  final FileStore fileStore;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return LocalImageBlockWidget(
      key: node.key,
      node: node,
      fileStore: fileStore,
      showActions: showActions(node),
      configuration: configuration,
      actionBuilder: (context, state) =>
          actionBuilder(blockComponentContext, state),
      actionTrailingBuilder: (context, state) =>
          actionTrailingBuilder(blockComponentContext, state),
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta == null && node.children.isEmpty;
}

class LocalImageBlockWidget extends BlockComponentStatefulWidget {
  const LocalImageBlockWidget({
    super.key,
    required super.node,
    required this.fileStore,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  final FileStore fileStore;

  @override
  State<LocalImageBlockWidget> createState() => _LocalImageBlockWidgetState();
}

class _LocalImageBlockWidgetState extends State<LocalImageBlockWidget>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final imageKey = GlobalKey();
  late Future<File?> _fileFuture;

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  EditorState get editorState =>
      Provider.of<EditorState>(context, listen: false);

  @override
  void initState() {
    super.initState();
    _fileFuture = _resolveFile();
  }

  @override
  void didUpdateWidget(covariant LocalImageBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node ||
        oldWidget.fileStore != widget.fileStore) {
      _fileFuture = _resolveFile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
    Widget child = FutureBuilder<File?>(
      future: _fileFuture,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (file == null) {
          return const _MissingImage();
        }
        return GestureDetector(
          onTap: () => _openViewer(context, file),
          child: Image.file(
            file,
            key: Key('note-image-$attachmentId'),
            width: double.infinity,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const _MissingImage(),
          ),
        );
      },
    );

    child = Padding(key: imageKey, padding: padding, child: child);

    child = BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: editorState.selectionNotifier,
      remoteSelection: editorState.remoteSelections,
      blockColor: editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: child,
    );

    if (widget.showActions && widget.actionBuilder != null) {
      child = BlockComponentActionWrapper(
        node: node,
        actionBuilder: widget.actionBuilder!,
        actionTrailingBuilder: widget.actionTrailingBuilder,
        child: child,
      );
    }

    return child;
  }

  Future<File?> _resolveFile() async {
    final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
    final relative = node.attributes['relativePath'] as String?;
    if (relative != null && relative.isNotEmpty) {
      final file = await widget.fileStore.resolve(relative);
      if (file.existsSync()) return file;
    }
    final noteId = node.attributes['noteId'] as String?;
    if (attachmentId != null &&
        attachmentId.isNotEmpty &&
        noteId != null &&
        noteId.isNotEmpty) {
      final file = await widget.fileStore.resolve(
        FileStore.imageRelativePath(noteId, attachmentId),
      );
      if (file.existsSync()) return file;
    }
    return null;
  }

  Future<void> _openViewer(BuildContext context, File file) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _ImageViewerPage(file: file),
      ),
    );
  }

  @override
  Position start() => Position(path: widget.node.path, offset: 0);

  @override
  Position end() => Position(path: widget.node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final imageBox = imageKey.currentContext?.findRenderObject();
    if (imageBox is RenderBox) {
      return Offset.zero & imageBox.size;
    }
    return Rect.zero;
  }

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) {
    final box = _renderBox;
    if (box == null) return null;
    return Rect.fromLTWH(0, 0, box.size.width, box.size.height);
  }

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    return [getBlockRect()];
  }

  @override
  Selection getSelectionInRange(Offset start, Offset end) {
    return Selection.single(
      path: widget.node.path,
      startOffset: 0,
      endOffset: 1,
    );
  }

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) {
    return _renderBox?.localToGlobal(offset) ?? Offset.zero;
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('missing-image'),
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CuadernoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CuadernoColors.divider),
      ),
      child: const Text(
        Es.imageMissing,
        style: TextStyle(color: CuadernoColors.secondary),
      ),
    );
  }
}

class _ImageViewerPage extends StatelessWidget {
  const _ImageViewerPage({required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(Es.imageViewerTitle),
      ),
      body: Center(
        child: InteractiveViewer(child: Image.file(file, fit: BoxFit.contain)),
      ),
    );
  }
}

Node localImageNodeForNote({
  required String noteId,
  required String attachmentId,
}) {
  return Node(
    type: ImageBlockKeys.type,
    attributes: {
      imageAttachmentIdKey: attachmentId,
      'noteId': noteId,
      'relativePath': FileStore.imageRelativePath(noteId, attachmentId),
      ImageBlockKeys.align: 'center',
    },
  );
}
