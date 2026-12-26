import 'package:appflowy_editor/appflowy_editor.dart';

Future<void> insertMediaNode(EditorState editorState, Node media) async {
  if (editorState.selection == null) {
    final last = editorState.document.last;
    if (last != null) {
      editorState.selection = Selection.collapsed(
        Position(path: last.path, offset: last.delta?.length ?? 0),
      );
    }
  }
  final selection = editorState.selection;
  if (selection == null) return;

  final selectedNode = editorState.getNodeAtPath(selection.end.path);
  if (selectedNode == null) return;
  final currentNode = _pageLevelNode(selectedNode);

  final transaction = editorState.transaction;
  final Path mediaPath;
  if (currentNode.type == ParagraphBlockKeys.type &&
      (currentNode.delta?.isEmpty ?? true) &&
      currentNode.parent?.type == 'page') {
    mediaPath = currentNode.path;
    transaction
      ..insertNode(mediaPath, media)
      ..deleteNode(currentNode);
  } else {
    mediaPath = currentNode.path.next;
    transaction.insertNode(mediaPath, media);
  }
  if (currentNode.next == null || mediaPath.last == currentNode.path.last) {
    transaction.insertNode(mediaPath.next, paragraphNode());
  }
  transaction.afterSelection = Selection.collapsed(
    Position(path: mediaPath.next, offset: 0),
  );
  await editorState.apply(transaction);
}

Node pageLevelNode(Node node) => _pageLevelNode(node);

Node _pageLevelNode(Node node) {
  var current = node;
  while (current.parent != null && current.parent!.type != 'page') {
    current = current.parent!;
  }
  return current;
}
