import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/db/notes_providers.dart';
import '../../core/export/note_export_data.dart';
import '../../core/media/media_providers.dart';
import '../../core/notes/note_type.dart';
import '../../core/notes/plain_document.dart';
import '../../core/notes/relative_time.dart';
import '../../core/organize/note_list_query.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';
import '../export/export_entry.dart';
import '../organize/category_sheets.dart';
import 'delete_note.dart';

class NotesListPage extends ConsumerWidget {
  const NotesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesListProvider);
    final query = ref.watch(noteListQueryProvider);
    final categories =
        ref.watch(categoriesListProvider).asData?.value ?? const <Category>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.notesTitle),
        actions: [
          IconButton(
            tooltip: Es.search,
            onPressed: () => context.push('/buscar'),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: Es.settings,
            onPressed: () => context.push('/ajustes'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(query: query, categories: categories),
          if (query.hasActiveFilters)
            _ActiveFilters(query: query, categories: categories),
          Expanded(
            child: notesAsync.when(
              data: (notes) {
                if (notes.isEmpty) {
                  return query.hasActiveFilters
                      ? const _EmptyFilteredNotes()
                      : const _EmptyNotes();
                }
                if (query.groupByPaper) {
                  return _GroupedNotesList(notes: notes);
                }
                return _NotesList(notes: notes);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(Es.dbErrorTitle, textAlign: TextAlign.center),
                      SizedBox(height: 8),
                      Text(Es.dbErrorBody, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: Es.newNote,
        onPressed: () => context.push('/nota/nueva'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.query, required this.categories});

  final NoteListQuery query;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(noteListQueryProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          _FilterButton(
            key: const Key('filter-category'),
            label: query.categoryId == null
                ? Es.filterCategory
                : categoryNameOf(categories, query.categoryId),
            selected: query.categoryId != null,
            onPressed: () async {
              final selected = await showCategoryPickerSheet(
                context: context,
                currentId: query.categoryId,
                includeAll: true,
              );
              if (selected == null) return;
              notifier.setCategory(selected.isEmpty ? null : selected);
            },
          ),
          const SizedBox(width: 8),
          _FilterButton(
            key: const Key('filter-paper'),
            label: query.paperColor == null
                ? Es.filterPaper
                : PaperPalette.byHex(query.paperColor!).label,
            selected: query.paperColor != null,
            onPressed: () async {
              final selected = await showPaperFilterSheet(
                context: context,
                currentHex: query.paperColor,
              );
              if (selected == null) return;
              notifier.setPaperColor(selected.isEmpty ? null : selected);
            },
          ),
          const SizedBox(width: 8),
          _FilterButton(
            key: const Key('filter-type'),
            label: query.type == null
                ? Es.filterType
                : NoteTypeKeys.label(query.type!),
            selected: query.type != null,
            onPressed: () async {
              final selected = await showTypeFilterSheet(
                context: context,
                currentType: query.type,
              );
              if (selected == null) return;
              notifier.setType(selected.isEmpty ? null : selected);
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            key: const Key('group-by-paper'),
            label: const Text(Es.groupByPaper),
            selected: query.groupByPaper,
            onSelected: notifier.setGroupByPaper,
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onPressed(),
      showCheckmark: false,
    );
  }
}

class _ActiveFilters extends ConsumerWidget {
  const _ActiveFilters({required this.query, required this.categories});

  final NoteListQuery query;
  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(noteListQueryProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (query.categoryId != null)
            InputChip(
              key: const Key('chip-category'),
              label: Text(categoryNameOf(categories, query.categoryId)),
              onDeleted: () => notifier.setCategory(null),
            ),
          if (query.paperColor != null)
            InputChip(
              key: const Key('chip-paper'),
              label: Text(PaperPalette.byHex(query.paperColor!).label),
              onDeleted: () => notifier.setPaperColor(null),
            ),
          if (query.type != null)
            InputChip(
              key: const Key('chip-type'),
              label: Text(NoteTypeKeys.label(query.type!)),
              onDeleted: () => notifier.setType(null),
            ),
          TextButton(
            key: const Key('clear-filters'),
            onPressed: notifier.clearFilters,
            child: const Text(Es.clearFilters),
          ),
        ],
      ),
    );
  }
}

class _NotesList extends StatelessWidget {
  const _NotesList({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: notes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _NoteCard(note: notes[index]),
    );
  }
}

class _GroupedNotesList extends StatelessWidget {
  const _GroupedNotesList({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Note>>{};
    for (final note in notes) {
      final hex = normalizePaperHex(note.paperColor);
      groups.putIfAbsent(hex, () => []).add(note);
    }

    final orderedHexes = <String>[
      for (final swatch in PaperPalette.swatches)
        if (groups.containsKey(swatch.hex)) swatch.hex,
      for (final hex in groups.keys)
        if (PaperPalette.swatches.every((swatch) => swatch.hex != hex)) hex,
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: orderedHexes.length,
      itemBuilder: (context, index) {
        final hex = orderedHexes[index];
        final group = groups[hex]!;
        return Padding(
          padding: EdgeInsets.only(
            bottom: index == orderedHexes.length - 1 ? 0 : 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(
                  PaperPalette.byHex(hex).label,
                  key: Key('paper-group-${PaperPalette.byHex(hex).id}'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 16),
                ),
              ),
              for (var i = 0; i < group.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _NoteCard(note: group[i]),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.grid_on_outlined,
              size: 48,
              color: CuadernoColors.secondary,
            ),
            const SizedBox(height: 16),
            Text(
              Es.notesEmptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              Es.notesEmptyBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFilteredNotes extends StatelessWidget {
  const _EmptyFilteredNotes();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Es.notesFilteredEmptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              Es.notesFilteredEmptyBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends ConsumerWidget {
  const _NoteCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = noteListTitle(title: note.title, plainText: note.plainText);
    final preview = previewText(note.plainText);
    final paper = parsePaperColor(note.paperColor);
    final titleStyle = NoteFonts.apply(
      Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18) ??
          const TextStyle(fontSize: 18, color: CuadernoColors.title),
      note.fontFamily,
    );
    final previewStyle = NoteFonts.apply(
      Theme.of(context).textTheme.bodyMedium ??
          const TextStyle(color: CuadernoColors.secondary),
      note.fontFamily,
    );

    return Material(
      color: paper,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/nota/${note.id}'),
        onLongPress: () => _confirmDelete(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title.isEmpty ? Es.untitledNote : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: previewStyle,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      formatRelativeTime(note.updatedAt),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                key: Key('note-menu-${note.id}'),
                tooltip: Es.moreActions,
                onSelected: (value) async {
                  if (value == 'export') {
                    await _export(context, ref);
                  } else if (value == 'category') {
                    await _assignCategory(context, ref);
                  } else if (value == 'delete') {
                    await _confirmDelete(context, ref);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'export', child: Text(Es.exportNote)),
                  PopupMenuItem(
                    value: 'category',
                    child: Text(Es.assignCategory),
                  ),
                  PopupMenuItem(value: 'delete', child: Text(Es.delete)),
                ],
              ),
              IconButton(
                tooltip: Es.delete,
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    await exportNote(
      context: context,
      fileStore: ref.read(fileStoreProvider),
      data: NoteExportData.fromNote(note),
    );
  }

  Future<void> _assignCategory(BuildContext context, WidgetRef ref) async {
    final selected = await showCategoryPickerSheet(
      context: context,
      currentId: note.categoryId,
    );
    if (selected == null || selected == note.categoryId) return;
    await ref.read(notesRepositoryProvider).setNoteCategory(note.id, selected);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmDeleteNote(context);
    if (!confirmed) return;
    await deleteNoteWithUndo(ref: ref, noteId: note.id);
  }
}
