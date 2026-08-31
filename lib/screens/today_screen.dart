import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/completion_ring.dart';
import '../widgets/empty_state.dart';
import '../widgets/task_card.dart';
import 'add_edit_task_screen.dart';
import 'categories_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

class TodayScreen extends HookWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Reactive providers
    final taskProvider = context.watch<TaskProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final tasks = taskProvider.currentDateTasks;
    final timedTasks = taskProvider.timedTasks;
    final untimedTasks = taskProvider.untimedTasks;
    final categories = categoryProvider.categoryMap;
    final completedCount = taskProvider.completedCount;
    final totalCount = taskProvider.totalCount;
    final isLoading = taskProvider.isLoading;
    final selectedDate = taskProvider.selectedDate;

    final now = DateTime.now();
    final isViewingToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    // Date picker handler
    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2040),
      );
      if (picked != null) {
        taskProvider.setSelectedDate(picked);
      }
    }

    // Delete task handler with undo
    Future<void> handleDelete(Task task) async {
      await taskProvider.deleteTask(task.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${task.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () async {
                await taskProvider.addTask(task);
              },
            ),
          ),
        );
      }
    }

    // Open Add/Edit Screen
    Future<void> openAddEdit([Task? task]) async {
      await Navigator.push(
        context,
        AppTheme.pageRoute(
          AddEditTaskScreen(
            initialTask: task,
            initialDate: taskProvider.selectedDateStr,
          ),
        ),
      );
    }

    return AppScaffold(
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Text(
            'DayFlow',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.insights_rounded),
          tooltip: 'Statistics',
          onPressed: () => Navigator.push(
            context,
            AppTheme.pageRoute(const StatisticsScreen()),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.history_rounded),
          tooltip: 'History & Search',
          onPressed: () => Navigator.push(
            context,
            AppTheme.pageRoute(const HistoryScreen()),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.folder_outlined),
          tooltip: 'Categories',
          onPressed: () => Navigator.push(
            context,
            AppTheme.pageRoute(const CategoriesScreen()),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: () => Navigator.push(
            context,
            AppTheme.pageRoute(const SettingsScreen()),
          ),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openAddEdit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task'),
      ),
      body: RefreshIndicator(
        onRefresh: () => Future.wait([
          taskProvider.loadTasksForSelectedDate(),
          categoryProvider.loadCategories(),
        ]),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Top Date Selector & Quick Navigation Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.m,
                  AppSpacing.xs,
                  AppSpacing.m,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    // Previous day button
                    IconButton.filledTonal(
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Previous Day',
                      onPressed: () {
                        taskProvider.setSelectedDate(
                          selectedDate.subtract(const Duration(days: 1)),
                        );
                      },
                    ),
                    const SizedBox(width: AppSpacing.xs),

                    // Date picker clickable chip
                    Expanded(
                      child: InkWell(
                        onTap: pickDate,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.m,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant.withAlpha(150),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  AppDateUtils.formatHeaderDate(selectedDate),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_drop_down_rounded,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),

                    // Next day button
                    IconButton.filledTonal(
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Next Day',
                      onPressed: () {
                        taskProvider.setSelectedDate(
                          selectedDate.add(const Duration(days: 1)),
                        );
                      },
                    ),

                    // Jump to Today button if viewing past/future
                    if (!isViewingToday) ...[
                      const SizedBox(width: AppSpacing.xs),
                      ActionChip(
                        label: const Text('Today'),
                        avatar: const Icon(Icons.today_rounded, size: 14),
                        onPressed: () {
                          taskProvider.setSelectedDate(DateTime.now());
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Top Summary Card with Animated Circular Completion Ring
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.m,
                  AppSpacing.xs,
                  AppSpacing.m,
                  AppSpacing.s,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.m),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withAlpha(150),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Completion Ring
                      CompletionRing(
                        completed: completedCount,
                        total: totalCount,
                      ),
                      const SizedBox(width: AppSpacing.m),
                      // Date & Tagline info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isViewingToday ? "Today's Flow" : 'Daily Overview',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              totalCount == 0
                                  ? 'No tasks scheduled. Tap + to add one!'
                                  : completedCount == totalCount
                                      ? '🎉 All $totalCount tasks completed! Outstanding work.'
                                      : '${totalCount - completedCount} of $totalCount tasks remaining',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: completedCount == totalCount && totalCount > 0
                                    ? const Color(0xFF10B981)
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: completedCount == totalCount && totalCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Main task content / empty state
            if (isLoading && tasks.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (tasks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.checklist_rounded,
                  title: isViewingToday
                      ? 'No tasks scheduled for today'
                      : 'No tasks scheduled for this day',
                  message: 'Tap the button below to add a task and keep your day flowing.',
                  actionLabel: 'Add Task',
                  onAction: () => openAddEdit(),
                ),
              )
            else ...[
              // Section 1: Timed Tasks
              if (timedTasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.m,
                      AppSpacing.m,
                      AppSpacing.m,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Scheduled Tasks (${timedTasks.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final task = timedTasks[index];
                        final cat = task.categoryId != null
                            ? categories[task.categoryId]
                            : null;

                        return TaskCard(
                          key: ValueKey(task.id),
                          task: task,
                          category: cat,
                          onToggle: (newVal) =>
                              taskProvider.toggleTaskCompletion(task.id, newVal),
                          onTap: () => openAddEdit(task),
                          onDelete: () => handleDelete(task),
                        );
                      },
                      childCount: timedTasks.length,
                    ),
                  ),
                ),
              ],

              // Section 2: Untimed "Anytime" Tasks with ReorderableListView
              if (untimedTasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.m,
                      AppSpacing.m,
                      AppSpacing.m,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.wb_sunny_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Anytime (${untimedTasks.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                    child: ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: untimedTasks.length,
                      onReorderItem: (oldIndex, newIndex) {
                        taskProvider.reorderUntimedTasks(oldIndex, newIndex);
                      },
                      itemBuilder: (context, index) {
                        final task = untimedTasks[index];
                        final cat = task.categoryId != null
                            ? categories[task.categoryId]
                            : null;

                        return TaskCard(
                          key: ValueKey(task.id),
                          index: index,
                          showDragHandle: true,
                          task: task,
                          category: cat,
                          onToggle: (newVal) =>
                              taskProvider.toggleTaskCompletion(task.id, newVal),
                          onTap: () => openAddEdit(task),
                          onDelete: () => handleDelete(task),
                        );
                      },
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(
                child: SizedBox(height: 80), // padding for FAB
              ),
            ],
          ],
        ),
      ),
    );
  }
}
