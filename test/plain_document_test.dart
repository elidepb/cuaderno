import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:cuaderno/core/notes/block_codec.dart';
import 'package:cuaderno/core/notes/plain_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el documento mínimo conserva el texto plano', () {
    const body = 'Hola\ncuaderno';
    final json = plainBodyToDocumentJson(body);
    expect(documentJsonToPlainText(json), body);
  });

  test('el título de lista usa la primera línea si no hay título', () {
    expect(
      noteListTitle(title: '', plainText: 'Primera línea\nsegunda'),
      'Primera línea',
    );
    expect(noteListTitle(title: 'Título', plainText: 'cuerpo'), 'Título');
  });

  test('el preview no muestra JSON ni marcas de formato', () {
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          headingNode(level: 1, text: 'Compras'),
          paragraphNode(
            delta: Delta()
              ..insert('Leche', attributes: {'bold': true})
              ..insert(' y pan'),
          ),
        ],
      ),
    );

    final plain = documentToPlainText(document);
    expect(plain, 'Compras\nLeche y pan');
    expect(previewText(plain), 'Compras Leche y pan');
    expect(previewText(plain), isNot(contains('{')));
    expect(previewText(plain), isNot(contains('bold')));
  });

  test('una nota de la fase 1 con salto de línea se hidrata en párrafos', () {
    const phase1Json = '''
{
  "document": {
    "type": "page",
    "children": [
      {
        "type": "paragraph",
        "data": {
          "delta": [
            {"insert": "Leche\\nPan"}
          ]
        }
      }
    ]
  }
}
''';
    final document = hydrateNoteDocument(
      bodyJson: phase1Json,
      plainText: 'Leche\nPan',
    );
    expect(document.root.children, hasLength(2));
    expect(documentToPlainText(document), 'Leche\nPan');
  });

  test('plainText recorre celdas y types marca checklist y tabla', () {
    final table = TableNode.fromList([
      ['A1', 'B1', 'C1'],
      ['A2', 'B2', 'C2'],
      ['A3', 'B3', 'C3'],
    ]);
    final document = Document(
      root: Node(
        type: 'page',
        children: [
          headingNode(level: 1, text: 'Acta'),
          headingNode(level: 2, text: 'Temas'),
          bulletedListNode(text: 'Uno'),
          todoListNode(checked: true, text: 'Hecho'),
          todoListNode(checked: false, text: 'Pendiente'),
          todoListNode(checked: false, text: 'Luego'),
          table.node,
          toggleListNode(
            text: 'Detalle',
            collapsed: true,
            children: [
              paragraphNode(text: 'Dentro 1'),
              paragraphNode(text: 'Dentro 2'),
            ],
          ),
        ],
      ),
    );

    final plain = documentToPlainText(document);
    expect(plain, contains('A1'));
    expect(plain, contains('C3'));
    expect(plain, contains('Dentro 1'));
    expect(
      deriveNoteTypes(document),
      containsAll(['text', 'checklist', 'table']),
    );

    final restored = hydrateNoteDocument(
      bodyJson: encodeNoteDocument(document),
      plainText: plain,
    );
    final todo = restored.root.children.firstWhere(
      (node) => node.type == TodoListBlockKeys.type,
    );
    expect(todo.attributes[TodoListBlockKeys.checked], isTrue);
    final toggle = restored.root.children.firstWhere(
      (node) => node.type == toggleListType,
    );
    expect(toggle.attributes[toggleListCollapsed], isTrue);
    expect(toggle.children, hasLength(2));
    final restoredTable = restored.root.children.firstWhere(
      (node) => node.type == TableBlockKeys.type,
    );
    expect(restoredTable.attributes[TableBlockKeys.rowsLen], 3);
    expect(restoredTable.attributes[TableBlockKeys.colsLen], 3);
  });

  test('una tabla al final pide un párrafo para seguir escribiendo', () {
    final table = TableNode.fromList([
      ['A1', 'B1'],
      ['A2', 'B2'],
    ]);
    final document = Document(
      root: Node(type: 'page', children: [table.node]),
    );
    expect(documentNeedsTrailingParagraph(document), isTrue);

    document.root.children.last.insertAfter(paragraphNode());
    expect(documentNeedsTrailingParagraph(document), isFalse);
  });

  test('una imagen al final pide un párrafo para seguir escribiendo', () {
    final document = Document(
      root: Node(
        type: 'page',
        children: [localImageNode(attachmentId: 'img-1')],
      ),
    );
    expect(documentNeedsTrailingParagraph(document), isTrue);
    expect(deriveNoteTypes(document), contains('image'));
  });
}
