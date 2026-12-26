import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/db/notes_providers.dart';
import '../../l10n/es.dart';
import 'category_sheets.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.categoriesTitle),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: Es.newCategory,
        onPressed: () => _create(context, ref),
        child: const Icon(Icons.add),
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(Es.dbErrorBody)),
        data: (categories) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final category = categories[index];
              final locked = category.id == generalCategoryId;
              return ListTile(
                key: Key('manage-category-${category.id}'),
                title: Text(category.name),
                subtitle: locked ? const Text(Es.generalCategoryLocked) : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: Es.renameCategory,
                      onPressed: () => _rename(context, ref, category),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: Es.delete,
                      onPressed: locked
                          ? null
                          : () => _delete(context, ref, category),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await promptCategoryName(
      context: context,
      title: Es.newCategory,
      confirmLabel: Es.createCategory,
    );
    if (name == null || !context.mounted) return;
    try {
      await ref.read(categoriesRepositoryProvider).createCategory(name);
    } catch (error) {
      if (context.mounted) showCategoryError(context, error);
    }
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final name = await promptCategoryName(
      context: context,
      title: Es.renameCategory,
      confirmLabel: Es.saveCategory,
      initial: category.name,
    );
    if (name == null || !context.mounted) return;
    try {
      await ref
          .read(categoriesRepositoryProvider)
          .renameCategory(category.id, name);
    } catch (error) {
      if (context.mounted) showCategoryError(context, error);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Es.deleteCategoryTitle),
        content: const Text(Es.deleteCategoryBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Es.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Es.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(categoriesRepositoryProvider).deleteCategory(category.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(Es.categoryDeleted)));
      }
    } catch (error) {
      if (context.mounted) showCategoryError(context, error);
    }
  }
}
