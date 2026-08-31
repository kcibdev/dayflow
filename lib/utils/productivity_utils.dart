import 'dart:math' as math;
import '../models/task.dart';
import '../models/daily_stats.dart';

class StreakResult {
  final int currentStreak;
  final int longestStreak;

  const StreakResult({
    required this.currentStreak,
    required this.longestStreak,
  });
}

class ProductivityUtils {
  ProductivityUtils._();

  /// Calculates the completion percentage for a given list of tasks (0.0 to 100.0).
  static double dailyCompletionPercent(List<Task> tasksForDay) {
    if (tasksForDay.isEmpty) return 0.0;
    final completed = tasksForDay.where((t) => t.isCompleted).length;
    return (completed / tasksForDay.length) * 100.0;
  }

  /// Calculates the current and longest streaks (consecutive days with completion >= [threshold]%).
  /// [history] should be ordered chronologically by date ascending.
  static StreakResult calculateStreak(
    List<DailyStats> history, {
    double threshold = 70.0,
    DateTime? referenceDate,
  }) {
    if (history.isEmpty) {
      return const StreakResult(currentStreak: 0, longestStreak: 0);
    }

    // Map history by date string "YYYY-MM-DD"
    final statsMap = {for (var s in history) s.date: s};

    int longestStreak = 0;
    int currentRun = 0;

    // Sort dates ascending
    final sortedDates = statsMap.keys.toList()..sort();

    // Check historical consecutive streaks
    DateTime? prevDate;
    for (final dateStr in sortedDates) {
      final stat = statsMap[dateStr]!;
      final parts = dateStr.split('-').map(int.parse).toList();
      final dt = DateTime(parts[0], parts[1], parts[2]);

      final isConsecutive = prevDate != null &&
          dt.difference(prevDate).inDays == 1;

      if (stat.isQualifiedStreak(threshold: threshold)) {
        if (isConsecutive) {
          currentRun++;
        } else {
          currentRun = 1;
        }
        if (currentRun > longestStreak) {
          longestStreak = currentRun;
        }
      } else {
        currentRun = 0;
      }
      prevDate = dt;
    }

    // Calculate current active streak relative to reference date (today)
    final ref = referenceDate ?? DateTime.now();
    final todayStr = _formatDate(ref);
    final yesterdayStr = _formatDate(ref.subtract(const Duration(days: 1)));

    int activeStreak = 0;
    DateTime checkDate = ref;

    // Check if today qualifies
    final todayStat = statsMap[todayStr];
    bool startFromYesterday = false;
    if (todayStat != null && todayStat.isQualifiedStreak(threshold: threshold)) {
      // Today qualifies, count backward starting today
      checkDate = ref;
    } else {
      // Today is in progress; check if yesterday qualified to keep streak alive
      final yestStat = statsMap[yesterdayStr];
      if (yestStat != null && yestStat.isQualifiedStreak(threshold: threshold)) {
        checkDate = ref.subtract(const Duration(days: 1));
      } else {
        startFromYesterday = true;
      }
    }

    if (!startFromYesterday) {
      while (true) {
        final dStr = _formatDate(checkDate);
        final stat = statsMap[dStr];
        if (stat != null && stat.isQualifiedStreak(threshold: threshold)) {
          activeStreak++;
          checkDate = checkDate.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
    }

    return StreakResult(
      currentStreak: activeStreak,
      longestStreak: math.max(longestStreak, activeStreak),
    );
  }

  /// Calculates the productivity score (0 to 100):
  /// score = (completedTasks / totalTasks * 50) + (onTimeCompletedTasks / totalTasks * 30) + streakBonus
  /// streakBonus = min(currentStreak, 10) * 2, final score clamped 0–100.
  static double productivityScore({
    required int completedTasks,
    required int totalTasks,
    required int onTimeCompletedTasks,
    required int currentStreak,
  }) {
    if (totalTasks <= 0) return 0.0;

    final completionPortion = (completedTasks / totalTasks) * 50.0;
    final onTimePortion = (onTimeCompletedTasks / totalTasks) * 30.0;
    final streakBonus = math.min(currentStreak, 10) * 2.0;

    final rawScore = completionPortion + onTimePortion + streakBonus;
    return rawScore.clamp(0.0, 100.0);
  }

  static String _formatDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }
}
