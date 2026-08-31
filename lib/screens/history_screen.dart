import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/empty_state.dart';
import '../widgets/task_card.dart';
import 'add_edit_task_screen.dart';

enum StatusFilter { all, completed, pending }
enum DateRangeFilter { all, today, past7Days, past30Days }

class HistoryScreen extends HookWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final allTasks = taskProvider.allTasks;
    final categories = categoryProvider.categoryMap;
    final isLoading = taskProvider.isLoading;

    // Search and debounce
    final searchController = useTextEditingController();
    final debouncedQuery = useState<String>('');

    useEffect(() {
      Timer? timer;
      void listener() {
        timer?.cancel();
        timer = Timer(const Duration(milliseconds: 250), () {
          debouncedQuery.value = searchController.text.trim();
        });
      }

      searchController.addListener(listener);
      return () {
        timer?.cancel();
        searchController.removeListener(listener);
      };
    }, [searchController]);

    // Filter states
    final selectedCategory = useState<String?>(null); // null = All
    final selectedPriority = useState<Priority?>(null); // null = All
    final selectedStatus = useState<StatusFilter>(StatusFilter.all);
    final selectedDateRange = useState<DateRangeFilter>(DateRangeFilter.all);

    // Filtered tasks computation
    final filteredTasks = useMemoized(() {
      final query = debouncedQuery.value.toLowerCase();
      final now = DateTime.now();
      final todayStr = AppDateUtils.toDbDate(now);

      return allTasks.where((task) {
        // Search filter (title or notes)
        if (query.isNotEmpty) {
          final matchesTitle = task.title.toLowerCase().contains(query);
          final matchesNotes = task.notes?.toLowerCase().contains(query) ?? false;
          if (!matchesTitle && !matchesNotes) return false;
        }

        // Category filter
        if (selectedCategory.value != null) {
          if (task.categoryId != selectedCategory.value) return false;
        }

        // Priority filter
        if (selectedPriority.value != null) {
          if (task.priority != selectedPriority.value) return false;
        }

        // Status filter
        if (selectedStatus.value == StatusFilter.completed && !task.isCompleted) {
          return false;
        }
        if (selectedStatus.value == StatusFilter.pending && task.isCompleted) {
          return false;
        }

        // Date Range filter
        if (selectedDateRange.value == DateRangeFilter.today) {
          if (task.date != todayStr) return false;
        } else if (selectedDateRange.value == DateRangeFilter.past7Days) {
          final start = AppDateUtils.toDbDate(now.subtract(const Duration(days: 7)));
          if (task.date.compareTo(start) < 0 || task.date.compareTo(todayStr) > 0) {
            return false;
          }
        } else if (selectedDateRange.value == DateRangeFilter.past30Days) {
          final start = AppDateUtils.toDbDate(now.subtract(const Duration(days: 30)));
          if (task.date.compareTo(start) < 0 || task.date.compareTo(todayStr) > 0) {
            return false;
          }
        }

        return true;
      }).toList();
    }, [
      allTasks,
      debouncedQuery.value,
      selectedCategory.value,
      selectedPriority.value,
      selectedStatus.value,
      selectedDateRange.value,
    ]);

    void resetFilters() {
      searchController.clear();
      debouncedQuery.value = '';
      selectedCategory.value = null;
      selectedPriority.value = null;
      selectedStatus.value = StatusFilter.all;
      selectedDateRange.value = DateRangeFilter.all;
    }

    final hasActiveFilters = debouncedQuery.value.isNotEmpty ||
        selectedCategory.value != null ||
        selectedPriority.value != null ||
        selectedStatus.value != StatusFilter.all ||
        selectedDateRange.value != DateRangeFilter.all;

    Future<void> openAddEdit(Task task) async {
      await Navigator.push(
        context,
        AppTheme.pageRoute(AddEditTaskScreen(initialTask: task)),
      );
    }

    Future<void> handleToggle(Task task, bool newCompleted) async {
      await taskProvider.toggleTaskCompletion(task.id, newCompleted);
    }

    Future<void> handleDelete(Task task) async {
      await taskProvider.deleteTask(task.id);
    }

    return AppScaffold(
      titleText: 'History & Search',
      actions: [
        if (hasActiveFilters)
          TextButton.icon(
            onPressed: resetFilters,
            icon: const Icon(Icons.clear_all_rounded, size: 18),
            label: const Text('Reset'),
          ),
      ],
      body: Column(
        children: [
          // Search Box
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.m,
              AppSpacing.s,
              AppSpacing.m,
              AppSpacing.xs,
            ),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search tasks by title or notes...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          searchController.clear();
                          debouncedQuery.value = '';
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Filter Chips Horizontal Scroll
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.m,
              vertical: AppSpacing.s,
            ),
            child: Row(
              children: [
                // Status Filter
                PopupMenuButton<StatusFilter>(
                  initialValue: selectedStatus.value,
                  onSelected: (val) => selectedStatus.value = val,
                  child: FilterChip(
                    selected: selectedStatus.value != StatusFilter.all,
                    label: Text(
                      selectedStatus.value == StatusFilter.all
                          ? 'Status: All'
                          : selectedStatus.value == StatusFilter.completed
                              ? 'Status: Done'
                              : 'Status: Pending',
                    ),
                    avatar: const Icon(Icons.check_circle_outline, size: 16),
                    onSelected: (_) {},
                  ),
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: StatusFilter.all,
                      child: Text('All Statuses'),
                    ),
                    const PopupMenuItem(
                      value: StatusFilter.completed,
                      child: Text('Completed Only'),
                    ),
                    const PopupMenuItem(
                      value: StatusFilter.pending,
                      child: Text('Pending Only'),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.s),

                // Category Filter
                PopupMenuButton<String?>(
                  initialValue: selectedCategory.value,
                  onSelected: (val) => selectedCategory.value = val,
                  child: FilterChip(
                    selected: selectedCategory.value != null,
                    label: Text(
                      selectedCategory.value != null
                          ? 'Category: ${categories[selectedCategory.value]?.name ?? ''}'
                          : 'Category: All',
                    ),
                    avatar: const Icon(Icons.folder_outlined, size: 16),
                    onSelected: (_) {},
                  ),
                  itemBuilder: (ctx) => [
                    const PopupMenuItem<String?>(
                      value: null,
                      child: Text('All Categories'),
                    ),
                    ...categories.values.map(
                      (cat) => PopupMenuItem<String?>(
                        value: cat.id,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: cat.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(cat.name),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.s),

                // Priority Filter
                PopupMenuButton<Priority?>(
                  initialValue: selectedPriority.value,
                  onSelected: (val) => selectedPriority.value = val,
                  child: FilterChip(
                    selected: selectedPriority.value != null,
                    label: Text(
                      selectedPriority.value != null
                          ? 'Priority: ${selectedPriority.value!.label}'
                          : 'Priority: All',
                    ),
                    avatar: const Icon(Icons.flag_outlined, size: 16),
                    onSelected: (_) {},
                  ),
                  itemBuilder: (ctx) => [
                    const PopupMenuItem<Priority?>(
                      value: null,
                      child: Text('All Priorities'),
                    ),
                    ...Priority.values.map(
                      (p) => PopupMenuItem<Priority?>(
                        value: p,
                        child: Text(p.label),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.s),

                // Date Range Filter
                PopupMenuButton<DateRangeFilter>(
                  initialValue: selectedDateRange.value,
                  onSelected: (val) => selectedDateRange.value = val,
                  child: FilterChip(
                    selected: selectedDateRange.value != DateRangeFilter.all,
                    label: Text(
                      selectedDateRange.value == DateRangeFilter.all
                          ? 'Date: All Time'
                          : selectedDateRange.value == DateRangeFilter.today
                              ? 'Date: Today'
                              : selectedDateRange.value == DateRangeFilter.past7Days
                                  ? 'Date: Past 7 Days'
                                  : 'Date: Past 30 Days',
                    ),
                    avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                    onSelected: (_) {},
                  ),
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(
                      value: DateRangeFilter.all,
                      child: Text('All Time'),
                    ),
                    PopupMenuItem(
                      value: DateRangeFilter.today,
                      child: Text('Today'),
                    ),
                    PopupMenuItem(
                      value: DateRangeFilter.past7Days,
                      child: Text('Past 7 Days'),
                    ),
                    PopupMenuItem(
                      value: DateRangeFilter.past30Days,
                      child: Text('Past 30 Days'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // List of Results
          Expanded(
            child: isLoading && allTasks.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filteredTasks.isEmpty
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching tasks found',
                        message: hasActiveFilters
                            ? 'Try loosening your search filters to find what you need.'
                            : 'Tasks will appear here once you create them.',
                        actionLabel: hasActiveFilters ? 'Clear Filters' : null,
                        onAction: hasActiveFilters ? resetFilters : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.m),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = filteredTasks[index];
                          final cat = task.categoryId != null
                              ? categories[task.categoryId]
                              : null;

                          return TaskCard(
                            key: ValueKey(task.id),
                            task: task,
                            category: cat,
                            showDate: true,
                            onToggle: (newVal) => handleToggle(task, newVal),
                            onTap: () => openAddEdit(task),
                            onDelete: () => handleDelete(task),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
