import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/category_bottom_sheet.dart';
import '../widgets/empty_state.dart';

class CategoriesScreen extends HookWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final categoryProvider = context.watch<CategoryProvider>();
    final categories = categoryProvider.categories;
    final taskCounts = categoryProvider.taskCounts;
    final isLoading = categoryProvider.isLoading;

    // Add or Edit Category Bottom Sheet
    void showCategorySheet([Category? category]) {
      CategoryBottomSheet.show(
        context,
        initialCategory: category,
        onSave: (savedCategory) async {
          if (category != null) {
            await categoryProvider.updateCategory(savedCategory);
          } else {
            await categoryProvider.addCategory(savedCategory);
          }
          if (context.mounted) {
            await context.read<TaskProvider>().loadTasksForSelectedDate();
            if (context.mounted) {
              await context.read<TaskProvider>().loadAllTasks();
            }
          }
        },
      );
    }

    // Delete category with reassign / unassign prompt
    Future<void> handleDeleteCategory(Category category) async {
      final count = taskCounts[category.id] ?? 0;
      final otherCategories = categories.where((c) => c.id != category.id).toList();

      if (count == 0) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Category'),
            content: Text('Are you sure you want to delete "${category.name}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirm == true) {
          await categoryProvider.deleteCategory(category.id);
          if (context.mounted) {
            await context.read<TaskProvider>().loadTasksForSelectedDate();
            if (context.mounted) {
              await context.read<TaskProvider>().loadAllTasks();
            }
          }
        }
        return;
      }

      // If tasks are assigned, prompt user to reassign or unassign
      await showDialog<void>(
        context: context,
        builder: (ctx) {
          String? selectedReassignId;
          return StatefulBuilder(
            builder: (ctx, setState) {
              return AlertDialog(
                title: const Text('Delete Category'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'There are $count tasks assigned to "${category.name}". How would you like to handle them?',
                    ),
                    const SizedBox(height: AppSpacing.m),
                    RadioGroup<String?>(
                      groupValue: selectedReassignId,
                      onChanged: (val) {
                        setState(() {
                          selectedReassignId = val;
                        });
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (otherCategories.isNotEmpty) ...[
                            RadioListTile<String?>(
                              title: const Text('Reassign tasks to another category:'),
                              value: selectedReassignId ?? otherCategories.first.id,
                              contentPadding: EdgeInsets.zero,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 32.0),
                              child: DropdownButton<String>(
                                value: selectedReassignId ?? otherCategories.first.id,
                                isExpanded: true,
                                items: otherCategories.map((c) {
                                  return DropdownMenuItem(
                                    value: c.id,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: c.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(c.name),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    selectedReassignId = val;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s),
                          ],
                          const RadioListTile<String?>(
                            title: Text('Remove category from tasks (Unassign)'),
                            value: null,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await categoryProvider.deleteCategory(
                        category.id,
                        reassignToCategoryId: selectedReassignId,
                      );
                      if (context.mounted) {
                        await context.read<TaskProvider>().loadTasksForSelectedDate();
                        if (context.mounted) {
                          await context.read<TaskProvider>().loadAllTasks();
                        }
                      }
                    },
                    child: const Text('Delete Category'),
                  ),
                ],
              );
            },
          );
        },
      );
    }

    return AppScaffold(
      titleText: 'Categories',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCategorySheet(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Category'),
      ),
      body: isLoading && categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : categories.isEmpty
              ? EmptyState(
                  icon: Icons.folder_open_rounded,
                  title: 'No categories yet',
                  message: 'Create categories to organize and color-code your tasks.',
                  actionLabel: 'Create Category',
                  onAction: () => showCategorySheet(),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.m),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final count = taskCounts[cat.id] ?? 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.s),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.m,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cat.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.folder_rounded,
                            size: 20,
                            color: cat.textColor,
                          ),
                        ),
                        title: Text(
                          cat.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '$count ${count == 1 ? 'task' : 'tasks'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              tooltip: 'Edit Category',
                              onPressed: () => showCategorySheet(cat),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: theme.colorScheme.error,
                              ),
                              tooltip: 'Delete Category',
                              onPressed: () => handleDeleteCategory(cat),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
