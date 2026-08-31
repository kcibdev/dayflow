import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:provider/provider.dart';

import '../models/daily_stats.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../utils/productivity_utils.dart';
import '../widgets/app_scaffold.dart';

class StatisticsScreen extends HookWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final taskProvider = context.watch<TaskProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final isLoading = useState<bool>(true);
    final weekStats = useState<List<DailyStats>>([]);
    final weekDates = useMemoized(() => AppDateUtils.getLast7Days());
    final streak = useState<StreakResult>(const StreakResult(currentStreak: 0, longestStreak: 0));
    final todayScore = useState<double>(0.0);
    final categoryBreakdown = useState<List<Map<String, dynamic>>>([]);

    useEffect(() {
      Future<void> loadStats() async {
        final dateStrings = weekDates.map(AppDateUtils.toDbDate).toList();
        final stats = await taskProvider.getWeeklyStats(dateStrings);
        weekStats.value = stats;

        // All history for streak calculation
        final streakResult = await taskProvider.getStreakResult();
        streak.value = streakResult;

        // Today's productivity score
        final todayTasks = taskProvider.currentDateTasks;
        final completed = todayTasks.where((t) => t.isCompleted).length;
        final onTime = todayTasks.where((t) => t.isOnTime).length;

        todayScore.value = ProductivityUtils.productivityScore(
          completedTasks: completed,
          totalTasks: todayTasks.length,
          onTimeCompletedTasks: onTime,
          currentStreak: streakResult.currentStreak,
        );

        // Category breakdown for past 7 days
        final weekTasks = await taskProvider.getTasksInRange(
          dateStrings.first,
          dateStrings.last,
        );
        final catMap = categoryProvider.categoryMap;

        final Map<String, int> catCounts = {};
        int totalCategorized = 0;
        for (final t in weekTasks) {
          final catId = t.categoryId ?? 'uncategorized';
          catCounts[catId] = (catCounts[catId] ?? 0) + 1;
          totalCategorized++;
        }

        final List<Map<String, dynamic>> breakdown = [];
        for (final entry in catCounts.entries) {
          final cat = catMap[entry.key];
          final name = cat?.name ?? 'Uncategorized';
          final color = cat?.color ?? const Color(0xFF9CA3AF);
          final count = entry.value;
          final percent = totalCategorized > 0 ? (count / totalCategorized) * 100 : 0.0;

          breakdown.add({
            'name': name,
            'color': color,
            'count': count,
            'percent': percent,
          });
        }
        breakdown.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
        categoryBreakdown.value = breakdown;

        isLoading.value = false;
      }

      loadStats();
      return null;
    }, [taskProvider.allTasks, categoryProvider.categories]);

    if (isLoading.value) {
      return const AppScaffold(
        titleText: 'Statistics & Insights',
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final barGroups = List.generate(weekStats.value.length, (i) {
      final stat = weekStats.value[i];
      final pct = stat.completionPercent;
      final isToday = i == weekStats.value.length - 1;

      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: pct,
            color: isToday
                ? theme.colorScheme.primary
                : theme.colorScheme.primary.withAlpha(160),
            width: 18,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 100,
              color: theme.colorScheme.surfaceContainerHigh.withAlpha(100),
            ),
          ),
        ],
      );
    });

    return AppScaffold(
      titleText: 'Statistics & Insights',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Productivity Score Card
            Container(
              padding: const EdgeInsets.all(AppSpacing.m),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withAlpha(200),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.card),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withAlpha(40),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Circular Score Display
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(35),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          todayScore.value.round().toString(),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const Text(
                          '/ 100',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Today's Productivity Score",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          todayScore.value >= 80
                              ? '🔥 Outstanding focus and execution!'
                              : todayScore.value >= 50
                                  ? '👍 Steady progress today. Keep flowing!'
                                  : '🌱 Complete scheduled tasks to boost your score.',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // 2. Streaks Row
            Row(
              children: [
                // Current Streak Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.m),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('🔥', style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Text(
                              'Current Streak',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          '${streak.value.currentStreak} ${streak.value.currentStreak == 1 ? 'day' : 'days'}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '≥70% completion',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                // Longest Streak Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.m),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('⚡', style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Text(
                              'Best Streak',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          '${streak.value.longestStreak} ${streak.value.longestStreak == 1 ? 'day' : 'days'}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'All-time record',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.m),

            // 3. Weekly Completion Rate Chart
            Container(
              padding: const EdgeInsets.all(AppSpacing.m),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Weekly Completion Rate',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Past 7 Days',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.l),
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: 100,
                        minY: 0,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) =>
                                theme.colorScheme.surfaceContainerHighest,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '${rod.toY.round()}%',
                                TextStyle(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 34,
                              interval: 25,
                              getTitlesWidget: (value, meta) => Text(
                                '${value.toInt()}%',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx >= 0 && idx < weekDates.length) {
                                  final isToday = idx == weekDates.length - 1;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      isToday
                                          ? 'Today'
                                          : AppDateUtils.formatWeekday(weekDates[idx]),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isToday
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isToday
                                            ? theme.colorScheme.primary
                                            : theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 25,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: theme.colorScheme.outlineVariant.withAlpha(80),
                            strokeWidth: 1,
                          ),
                        ),
                        barGroups: barGroups,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // 4. Category Breakdown
            Container(
              padding: const EdgeInsets.all(AppSpacing.m),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category Distribution',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  if (categoryBreakdown.value.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
                      child: Text(
                        'No categorized tasks found for this week.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ...categoryBreakdown.value.map((cat) {
                      final name = cat['name'] as String;
                      final color = cat['color'] as Color;
                      final count = cat['count'] as int;
                      final percent = (cat['percent'] as double).clamp(0.0, 100.0);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.m),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      name,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '$count ${count == 1 ? 'task' : 'tasks'} (${percent.toStringAsFixed(0)}%)',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: percent / 100.0,
                                minHeight: 6,
                                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
