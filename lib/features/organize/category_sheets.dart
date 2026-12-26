import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/db/categories_repository.dart';
import '../../core/db/notes_providers.dart';
import '../../core/notes/note_type.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';

Future<String?> showCategoryPickerSheet({
  required BuildContext context,
  required String? currentId,
  bool includeAll = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CuadernoColors.background,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      return _CategoryPickerSheet(currentId: currentId, includeAll: includeAll);
    },
  );
}

class _CategoryPickerSheet extends ConsumerWidget {
  const _CategoryPickerSheet({
    required this.currentId,
    required this.includeAll,
  });

  final String? currentId;
  final bool includeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesListProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: categoriesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const Padding(
            padding: EdgeInsets.all(24),
            child: Text(Es.dbErrorBody),
          ),
          data: (categories) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      includeAll ? Es.filterCategory : Es.chooseCategory,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (includeAll)
                          ListTile(
                            key: const Key('filter-category-all'),
                            selected: currentId == null,
                            title: const Text(Es.filterAllCategories),
                            trailing: currentId == null
                                ? const Icon(
                                    Icons.check,
                                    color: CuadernoColors.emphasis,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(''),
                          ),
                        for (final category in categories)
                          ListTile(
                            key: Key('category-${category.id}'),
                            selected: category.id == currentId,
                            title: Text(category.name),
                            trailing: category.id == currentId
                                ? const Icon(
                                    Icons.check,
                                    color: CuadernoColors.emphasis,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(category.id),
                          ),
                        ListTile(
                          key: const Key('manage-categories'),
                          leading: const Icon(Icons.folder_outlined),
                          title: const Text(Es.manageCategories),
                          onTap: () {
                            Navigator.of(context).pop();
                            context.push('/categorias');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<String?> showPaperFilterSheet({
  required BuildContext context,
  required String? currentHex,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CuadernoColors.background,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                Es.filterPaper,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ListTile(
                key: const Key('filter-paper-all'),
                contentPadding: EdgeInsets.zero,
                selected: currentHex == null,
                title: const Text(Es.filterAllPapers),
                trailing: currentHex == null
                    ? const Icon(Icons.check, color: CuadernoColors.emphasis)
                    : null,
                onTap: () => Navigator.of(context).pop(''),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final swatch in PaperPalette.swatches)
                    _PaperFilterChoice(
                      swatch: swatch,
                      selected: currentHex == swatch.hex,
                      onTap: () => Navigator.of(context).pop(swatch.hex),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PaperFilterChoice extends StatelessWidget {
  const _PaperFilterChoice({
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final PaperSwatch swatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: swatch.label,
      child: InkWell(
        key: Key('filter-paper-${swatch.id}'),
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: swatch.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? CuadernoColors.emphasis
                  : CuadernoColors.divider,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, size: 20, color: CuadernoColors.title)
              : null,
        ),
      ),
    );
  }
}

Future<String?> showTypeFilterSheet({
  required BuildContext context,
  required String? currentType,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CuadernoColors.background,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final maxHeight = MediaQuery.sizeOf(context).height * 0.7;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    Es.filterType,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        key: const Key('filter-type-all'),
                        selected: currentType == null,
                        title: const Text(Es.filterAllTypes),
                        trailing: currentType == null
                            ? const Icon(
                                Icons.check,
                                color: CuadernoColors.emphasis,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(''),
                      ),
                      for (final type in NoteTypeKeys.all)
                        ListTile(
                          key: Key('filter-type-$type'),
                          selected: currentType == type,
                          title: Text(NoteTypeKeys.label(type)),
                          trailing: currentType == type
                              ? const Icon(
                                  Icons.check,
                                  color: CuadernoColors.emphasis,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(type),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<String?> promptCategoryName({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return _CategoryNameDialog(
        title: title,
        confirmLabel: confirmLabel,
        initial: initial,
      );
    },
  );
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initial,
  });

  final String title;
  final String confirmLabel;
  final String initial;

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('category-name-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration: const InputDecoration(hintText: Es.categoryNameHint),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Es.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

void showCategoryError(BuildContext context, Object error) {
  final message = error is CategoryNameException
      ? error.message
      : Es.dbErrorBody;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String categoryNameOf(List<Category> categories, String? id) {
  if (id == null) return Es.filterAllCategories;
  for (final category in categories) {
    if (category.id == id) return category.name;
  }
  return Es.filterCategory;
}
