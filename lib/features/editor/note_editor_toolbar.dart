import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';

class NoteEditorToolbar extends StatelessWidget {
  const NoteEditorToolbar({
    super.key,
    required this.editorState,
    this.onInsertImage,
    this.onRecordAudio,
    this.onInsertVideo,
    this.captureEnabled = true,
  });

  final EditorState editorState;
  final VoidCallback? onInsertImage;
  final VoidCallback? onRecordAudio;
  final VoidCallback? onInsertVideo;
  final bool captureEnabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CuadernoColors.surface,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: ValueListenableBuilder<Selection?>(
            valueListenable: editorState.selectionNotifier,
            builder: (context, selection, _) {
              final table = _tableContext(editorState);
              return ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                children: [
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarParagraph,
                    icon: Icons.notes,
                    onPressed: () =>
                        _formatBlock(editorState, ParagraphBlockKeys.type),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarHeading1,
                    icon: Icons.title,
                    label: 'H1',
                    onPressed: () => _formatHeading(editorState, 1),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarHeading2,
                    label: 'H2',
                    onPressed: () => _formatHeading(editorState, 2),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarHeading3,
                    label: 'H3',
                    onPressed: () => _formatHeading(editorState, 3),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarBulleted,
                    icon: Icons.format_list_bulleted,
                    onPressed: () =>
                        _formatBlock(editorState, BulletedListBlockKeys.type),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarNumbered,
                    icon: Icons.format_list_numbered,
                    onPressed: () =>
                        _formatBlock(editorState, NumberedListBlockKeys.type),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarTodo,
                    icon: Icons.check_box_outlined,
                    onPressed: () => _formatTodo(editorState),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarTable,
                    icon: Icons.table_chart_outlined,
                    onPressed: () => _insertTable(editorState),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarToggle,
                    icon: Icons.unfold_more,
                    onPressed: () => _insertToggle(editorState),
                  ),
                  _ToolbarButton(
                    key: const Key('toolbar-image'),
                    editorState: editorState,
                    tooltip: Es.toolbarImage,
                    icon: Icons.image_outlined,
                    enabled: captureEnabled,
                    onPressed: () => onInsertImage?.call(),
                  ),
                  _ToolbarButton(
                    key: const Key('toolbar-audio'),
                    editorState: editorState,
                    tooltip: Es.toolbarAudio,
                    icon: Icons.mic_none,
                    enabled: captureEnabled,
                    onPressed: () => onRecordAudio?.call(),
                  ),
                  _ToolbarButton(
                    key: const Key('toolbar-video'),
                    editorState: editorState,
                    tooltip: Es.toolbarVideo,
                    icon: Icons.videocam_outlined,
                    enabled: captureEnabled,
                    onPressed: () => onInsertVideo?.call(),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarBold,
                    icon: Icons.format_bold,
                    onPressed: () =>
                        editorState.toggleAttribute(AppFlowyRichTextKeys.bold),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarItalic,
                    icon: Icons.format_italic,
                    onPressed: () => editorState.toggleAttribute(
                      AppFlowyRichTextKeys.italic,
                    ),
                  ),
                  _ToolbarButton(
                    editorState: editorState,
                    tooltip: Es.toolbarUnderline,
                    icon: Icons.format_underline,
                    onPressed: () => editorState.toggleAttribute(
                      AppFlowyRichTextKeys.underline,
                    ),
                  ),
                  if (table != null) ...[
                    const VerticalDivider(width: 12),
                    _ToolbarButton(
                      editorState: editorState,
                      tooltip: Es.toolbarAddRow,
                      icon: Icons.add,
                      label: Es.toolbarRowShort,
                      onPressed: () => TableActions.add(
                        table.node,
                        table.row + 1,
                        editorState,
                        TableDirection.row,
                      ),
                    ),
                    _ToolbarButton(
                      editorState: editorState,
                      tooltip: Es.toolbarRemoveRow,
                      icon: Icons.remove,
                      label: Es.toolbarRowShort,
                      onPressed: () => TableActions.delete(
                        table.node,
                        table.row,
                        editorState,
                        TableDirection.row,
                      ),
                    ),
                    _ToolbarButton(
                      editorState: editorState,
                      tooltip: Es.toolbarAddColumn,
                      icon: Icons.add,
                      label: Es.toolbarColumnShort,
                      onPressed: () => TableActions.add(
                        table.node,
                        table.col + 1,
                        editorState,
                        TableDirection.col,
                      ),
                    ),
                    _ToolbarButton(
                      editorState: editorState,
                      tooltip: Es.toolbarRemoveColumn,
                      icon: Icons.remove,
                      label: Es.toolbarColumnShort,
                      onPressed: () => TableActions.delete(
                        table.node,
                        table.col,
                        editorState,
                        TableDirection.col,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    super.key,
    required this.editorState,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.label,
    this.enabled = true,
  });

  final EditorState editorState;
  final String tooltip;
  final VoidCallback onPressed;
  final IconData? icon;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: !enabled
          ? null
          : () async {
              await _ensureSelection(editorState);
              onPressed();
            },
      icon: icon != null
          ? (label == null
                ? Icon(icon, color: CuadernoColors.title)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: CuadernoColors.title),
                      const SizedBox(width: 2),
                      Text(
                        label!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: CuadernoColors.title,
                        ),
                      ),
                    ],
                  ))
          : Text(
              label ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: CuadernoColors.title,
              ),
            ),
    );
  }
}

Future<void> _ensureSelection(EditorState editorState) async {
  if (editorState.selection != null) return;
  final last = editorState.document.last;
  if (last == null) return;
  editorState.selection = Selection.collapsed(
    Position(path: last.path, offset: last.delta?.length ?? 0),
  );
}

Future<void> _formatBlock(EditorState editorState, String type) async {
  await _ensureSelection(editorState);
  final selection = editorState.selection;
  if (selection == null) return;
  await editorState.formatNode(
    selection,
    (node) => node.copyWith(
      type: type,
      attributes: {
        blockComponentDelta: (node.delta ?? Delta()).toJson(),
        if (type == TodoListBlockKeys.type) TodoListBlockKeys.checked: false,
      },
    ),
  );
}

Future<void> _formatHeading(EditorState editorState, int level) async {
  await _ensureSelection(editorState);
  final selection = editorState.selection;
  if (selection == null) return;
  await editorState.formatNode(
    selection,
    (node) => node.copyWith(
      type: HeadingBlockKeys.type,
      attributes: {
        HeadingBlockKeys.level: level,
        blockComponentDelta: (node.delta ?? Delta()).toJson(),
      },
    ),
  );
}

Future<void> _formatTodo(EditorState editorState) async {
  await _formatBlock(editorState, TodoListBlockKeys.type);
}

Future<void> _insertTable(EditorState editorState) async {
  await _ensureSelection(editorState);
  final selection = editorState.selection;
  if (selection == null || !selection.isCollapsed) return;

  final selectedNode = editorState.getNodeAtPath(selection.end.path);
  if (selectedNode == null) return;
  final currentNode = _pageLevelNode(selectedNode);

  final tableNode = TableNode.fromList([
    ['', ''],
    ['', ''],
  ]);
  tableNode.node.attributes[TableBlockKeys.colDefaultWidth] = 140.0;
  final transaction = editorState.transaction;
  final delta = currentNode.delta;
  final Path tablePath;
  if (delta != null && delta.isEmpty && currentNode.parent?.type == 'page') {
    tablePath = currentNode.path;
    transaction
      ..insertNode(tablePath, tableNode.node)
      ..deleteNode(currentNode);
    transaction.afterSelection = Selection.collapsed(
      Position(path: tablePath + [0, 0], offset: 0),
    );
  } else {
    tablePath = currentNode.path.next;
    transaction.insertNode(tablePath, tableNode.node);
    transaction.afterSelection = Selection.collapsed(
      Position(path: tablePath + [0, 0], offset: 0),
    );
  }
  if (currentNode.next == null || tablePath.last == currentNode.path.last) {
    transaction.insertNode(tablePath.next, paragraphNode());
    transaction.afterSelection = Selection.collapsed(
      Position(path: tablePath + [0, 0], offset: 0),
    );
  }
  await editorState.apply(transaction);
}

Future<void> _insertToggle(EditorState editorState) async {
  await _ensureSelection(editorState);
  final selection = editorState.selection;
  if (selection == null || !selection.isCollapsed) return;

  final selectedNode = editorState.getNodeAtPath(selection.end.path);
  if (selectedNode == null) return;
  final currentNode = _pageLevelNode(selectedNode);

  final toggle = toggleListNode(
    delta: currentNode.type == ParagraphBlockKeys.type
        ? (currentNode.delta ?? Delta())
        : Delta(),
    children: [paragraphNode(), paragraphNode()],
  );

  final transaction = editorState.transaction;
  final Path togglePath;
  if (currentNode.type == ParagraphBlockKeys.type &&
      (currentNode.delta?.isEmpty ?? true) &&
      currentNode.parent?.type == 'page') {
    togglePath = currentNode.path;
    transaction
      ..insertNode(togglePath, toggle)
      ..deleteNode(currentNode);
    transaction.afterSelection = Selection.collapsed(
      Position(path: togglePath, offset: 0),
    );
  } else {
    togglePath = currentNode.path.next;
    transaction.insertNode(togglePath, toggle);
    transaction.afterSelection = Selection.collapsed(
      Position(path: togglePath, offset: 0),
    );
  }
  if (currentNode.next == null || togglePath.last == currentNode.path.last) {
    transaction.insertNode(togglePath.next, paragraphNode());
    transaction.afterSelection = Selection.collapsed(
      Position(path: togglePath, offset: 0),
    );
  }
  await editorState.apply(transaction);
}

Node _pageLevelNode(Node node) {
  var current = node;
  while (current.parent != null && current.parent!.type != 'page') {
    current = current.parent!;
  }
  return current;
}

class _TableContext {
  const _TableContext({
    required this.node,
    required this.row,
    required this.col,
  });

  final Node node;
  final int row;
  final int col;
}

_TableContext? _tableContext(EditorState editorState) {
  final selection = editorState.selection;
  if (selection == null) return null;

  Node? node = editorState.getNodeAtPath(selection.end.path);
  Node? cell;
  while (node != null) {
    if (node.type == TableCellBlockKeys.type) cell = node;
    if (node.type == TableBlockKeys.type) {
      return _TableContext(
        node: node,
        row: cell?.attributes[TableCellBlockKeys.rowPosition] as int? ?? 0,
        col: cell?.attributes[TableCellBlockKeys.colPosition] as int? ?? 0,
      );
    }
    node = node.parent;
  }
  return null;
}
