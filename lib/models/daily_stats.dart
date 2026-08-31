class DailyStats {
  final String date; // "YYYY-MM-DD"
  final int totalTasks;
  final int completedTasks;
  final int onTimeCompletedTasks;

  const DailyStats({
    required this.date,
    required this.totalTasks,
    required this.completedTasks,
    this.onTimeCompletedTasks = 0,
  });

  double get completionPercent {
    if (totalTasks == 0) return 0.0;
    return (completedTasks / totalTasks) * 100.0;
  }

  bool isQualifiedStreak({double threshold = 70.0}) {
    if (totalTasks == 0) return false;
    return completionPercent >= threshold;
  }
}
