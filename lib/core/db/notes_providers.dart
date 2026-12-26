import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../media/media_providers.dart';
import '../organize/note_list_query.dart';
import 'app_database.dart';
import 'attachments_repository.dart';
import 'categories_repository.dart';
import 'database_provider.dart';
import 'notes_repository.dart';

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(
    ref.watch(databaseProvider),
    fileStore: ref.watch(fileStoreProvider),
  );
});

final attachmentsRepositoryProvider = Provider<AttachmentsRepository>((ref) {
  return AttachmentsRepository(ref.watch(databaseProvider));
});

final categoriesRepositoryProvider = Provider<CategoriesRepository>((ref) {
  return CategoriesRepository(ref.watch(databaseProvider));
});

final noteListQueryProvider =
    NotifierProvider<NoteListQueryNotifier, NoteListQuery>(
      NoteListQueryNotifier.new,
    );

class NoteListQueryNotifier extends Notifier<NoteListQuery> {
  @override
  NoteListQuery build() => const NoteListQuery();

  void setCategory(String? categoryId) {
    state = categoryId == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(categoryId: categoryId);
  }

  void setPaperColor(String? paperColor) {
    state = paperColor == null
        ? state.copyWith(clearPaper: true)
        : state.copyWith(paperColor: paperColor);
  }

  void setType(String? type) {
    state = type == null
        ? state.copyWith(clearType: true)
        : state.copyWith(type: type);
  }

  void setGroupByPaper(bool value) {
    state = state.copyWith(groupByPaper: value);
  }

  void clearFilters() {
    state = state.cleared();
  }
}

final notesListProvider = StreamProvider<List<Note>>((ref) {
  final query = ref.watch(noteListQueryProvider);
  return ref.watch(notesRepositoryProvider).watchNotes(query);
});

final categoriesListProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoriesRepositoryProvider).watchCategories();
});
