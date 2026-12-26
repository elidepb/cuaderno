import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';

class ToggleListBlockComponentBuilder extends BlockComponentBuilder {
  ToggleListBlockComponentBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return ToggleListBlockComponentWidget(
      key: node.key,
      node: node,
      configuration: configuration,
      showActions: showActions(node),
      actionBuilder: (context, state) =>
          actionBuilder(blockComponentContext, state),
      actionTrailingBuilder: (context, state) =>
          actionTrailingBuilder(blockComponentContext, state),
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta != null;
}

class ToggleListBlockComponentWidget extends BlockComponentStatefulWidget {
  const ToggleListBlockComponentWidget({
    super.key,
    required super.node,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<ToggleListBlockComponentWidget> createState() =>
      _ToggleListBlockComponentWidgetState();
}

class _ToggleListBlockComponentWidgetState
    extends State<ToggleListBlockComponentWidget>
    with
        SelectableMixin,
        DefaultSelectableMixin,
        BlockComponentConfigurable,
        BlockComponentBackgroundColorMixin,
        NestedBlockComponentStatefulWidgetMixin,
        BlockComponentTextDirectionMixin,
        BlockComponentAlignMixin {
  @override
  final forwardKey = GlobalKey(debugLabel: 'flowy_rich_text');

  @override
  GlobalKey<State<StatefulWidget>> get containerKey => widget.node.key;

  @override
  GlobalKey<State<StatefulWidget>> blockComponentKey = GlobalKey(
    debugLabel: toggleListType,
  );

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  bool get collapsed =>
      widget.node.attributes[toggleListCollapsed] as bool? ?? false;

  @override
  Widget build(BuildContext context) {
    if (collapsed || node.children.isEmpty) {
      return buildComponent(context, withBackgroundColor: true);
    }
    return buildComponentWithChildren(context);
  }

  @override
  Widget buildComponent(
    BuildContext context, {
    bool withBackgroundColor = true,
  }) {
    final textDirection = calculateTextDirection(
      layoutDirection: Directionality.maybeOf(context),
    );

    Widget child = Container(
      width: double.infinity,
      alignment: alignment,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ToggleArrow(collapsed: collapsed, onTap: _toggleCollapsed),
          Flexible(
            child: AppFlowyRichText(
              key: forwardKey,
              delegate: this,
              node: widget.node,
              editorState: editorState,
              textAlign: alignment?.toTextAlign ?? textAlign,
              placeholderText: placeholderText,
              textDirection: textDirection,
              textSpanDecorator: (textSpan) =>
                  textSpan.updateTextStyle(textStyleWithTextSpan()),
              placeholderTextSpanDecorator: (textSpan) =>
                  textSpan.updateTextStyle(
                    placeholderTextStyleWithTextSpan(textSpan: textSpan),
                  ),
              cursorColor: editorState.editorStyle.cursorColor,
              selectionColor: editorState.editorStyle.selectionColor,
              cursorWidth: editorState.editorStyle.cursorWidth,
            ),
          ),
        ],
      ),
    );

    child = Container(
      decoration: withBackgroundColor ? decoration : null,
      key: blockComponentKey,
      padding: padding,
      child: child,
    );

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

  void _toggleCollapsed() {
    final next = !collapsed;
    final transaction = editorState.transaction
      ..updateNode(widget.node, {toggleListCollapsed: next});
    if (next) {
      transaction.afterSelection = Selection.collapsed(
        Position(
          path: widget.node.path,
          offset: widget.node.delta?.length ?? 0,
        ),
      );
    }
    editorState.apply(transaction, withUpdateSelection: next);
  }
}

class _ToggleArrow extends StatelessWidget {
  const _ToggleArrow({required this.collapsed, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: collapsed ? Es.expandToggle : Es.collapseToggle,
        onPressed: onTap,
        icon: Icon(
          collapsed ? Icons.chevron_right : Icons.expand_more,
          size: 22,
          color: CuadernoColors.title,
        ),
      ),
    );
  }
}

final CharacterShortcutEvent insertNewLineAfterToggleList =
    CharacterShortcutEvent(
      key: 'insert new line after toggle list',
      character: '\n',
      handler: (editorState) async {
        final selection = editorState.selection;
        if (selection == null || !selection.isCollapsed) return false;

        final node = editorState.getNodeAtPath(selection.end.path);
        if (node == null || node.type != toggleListType) return false;

        final transaction = editorState.transaction;
        final isEmptyHeader = node.delta?.toPlainText().trim().isEmpty ?? true;
        if (isEmptyHeader && node.next == null && node.children.isEmpty) {
          final paragraph = paragraphNode();
          transaction
            ..insertNode(node.path, paragraph)
            ..deleteNode(node)
            ..afterSelection = Selection.collapsed(
              Position(path: node.path, offset: 0),
            );
        } else if (node.children.isEmpty) {
          final child = paragraphNode();
          transaction
            ..insertNode(node.path + [0], child)
            ..updateNode(node, {toggleListCollapsed: false})
            ..afterSelection = Selection.collapsed(
              Position(path: node.path + [0], offset: 0),
            );
        } else {
          transaction
            ..updateNode(node, {toggleListCollapsed: false})
            ..afterSelection = Selection.collapsed(
              Position(path: node.path + [0], offset: 0),
            );
        }

        await editorState.apply(transaction);
        return true;
      },
    );
