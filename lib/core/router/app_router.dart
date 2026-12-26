import 'package:go_router/go_router.dart';

import '../../features/editor/note_editor_page.dart';
import '../../features/notes/notes_list_page.dart';
import '../../features/organize/categories_page.dart';
import '../../features/search/search_page.dart';
import '../../features/settings/about_page.dart';
import '../../features/settings/settings_page.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const NotesListPage()),
      GoRoute(
        path: '/nota/nueva',
        builder: (context, state) => const NoteEditorPage(),
      ),
      GoRoute(
        path: '/nota/:id',
        builder: (context, state) =>
            NoteEditorPage(noteId: state.pathParameters['id']),
      ),
      GoRoute(path: '/buscar', builder: (context, state) => const SearchPage()),
      GoRoute(
        path: '/ajustes',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(path: '/acerca', builder: (context, state) => const AboutPage()),
      GoRoute(
        path: '/categorias',
        builder: (context, state) => const CategoriesPage(),
      ),
    ],
  );
}
