import 'package:appflowy_editor/appflowy_editor.dart';

import '../db/notes_repository.dart';
import 'block_codec.dart';

/// Tres notas de demostración. Solo se llama en debug y si el cuaderno está vacío.
Future<void> seedDemoNotesIfEmpty(NotesRepository repo) async {
  final existing = await repo.listNotes();
  if (existing.isNotEmpty) return;

  await repo.createNote(
    title: 'Lista del mercado',
    bodyJson: encodeNoteDocument(
      Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(text: 'Para el sábado.'),
            todoListNode(checked: true, text: 'Café'),
            todoListNode(checked: false, text: 'Pan'),
            todoListNode(checked: false, text: 'Leche'),
            paragraphNode(),
          ],
        ),
      ),
    ),
    paperColor: '#F4EBD8',
  );

  await repo.createNote(
    title: 'Reunión',
    bodyJson: encodeNoteDocument(
      Document(
        root: Node(
          type: 'page',
          children: [
            headingNode(level: 2, text: 'Temas'),
            paragraphNode(text: 'Revisar el acta y los pendientes.'),
            TableNode.fromList([
              ['Punto', 'Estado'],
              ['Acta', 'Lista'],
              ['Presupuesto', 'Pendiente'],
            ]).node,
            paragraphNode(text: 'Notas en https://example.com/acta'),
          ],
        ),
      ),
    ),
    paperColor: '#DCE6F0',
    fontFamily: 'serif',
  );

  await repo.createNote(
    title: 'Ideas',
    bodyJson: encodeNoteDocument(
      Document(
        root: Node(
          type: 'page',
          children: [
            paragraphNode(text: 'Anotar aquí lo que se ocurra en el día.'),
            toggleListNode(
              delta: Delta()..insert('Más tarde'),
              children: [
                paragraphNode(text: 'Revisar las notas de la semana.'),
                paragraphNode(),
              ],
            ),
            paragraphNode(),
          ],
        ),
      ),
    ),
    paperColor: '#DCEBDD',
  );
}
