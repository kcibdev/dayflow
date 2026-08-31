import 'package:flutter/foundation.dart';
import '../db/app_database.dart';
import '../models/daily_stats.dart';
import '../models/task.dart';
import '../utils/date_utils.dart';
import '../utils/productivity_utils.dart';

class TaskProvider extends ChangeNotifier {
  List<Task> _allTasks = [];
  List<Task> _currentDateTasks = [];
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  List<Task> get allTasks => _allTasks;
  List<Task> get currentDateTasks => _currentDateTasks;
  DateTime get selectedDate => _selectedDate;
  String get selectedDateStr => AppDateUtils.toDbDate(_selectedDate);
  bool get isLoading => _isLoading;

  // Timed tasks sorted chronologically
  List<Task> get timedTasks {
    final list = _currentDateTasks.where((t) => t.isTimed).toList();
    list.sort((a, b) => AppDateUtils.compareTimeString(a.startTime, b.startTime));
    return list;
  }

  // Untimed anytime tasks
  List<Task> get untimedTasks => _currentDateTasks.where((t) => !t.isTimed).toList();

  int get completedCount => _currentDateTasks.where((t) => t.isCompleted).length;
  int get totalCount => _currentDateTasks.length;

  Future<void> init() async {
    await loadTasksForSelectedDate();
    await loadAllTasks();
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    loadTasksForSelectedDate();
  }

  Future<void> loadTasksForSelectedDate() async {
    _isLoading = true;
    notifyListeners();

    try {
      final tasks = await AppDatabase.instance.getTasksForDate(selectedDateStr);
      _currentDateTasks = tasks;
    } catch (e) {
      debugPrint('Error loading tasks for date: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAllTasks() async {
    try {
      final tasks = await AppDatabase.instance.getAllTasks();
      _allTasks = tasks;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading all tasks: $e');
    }
  }

  Future<void> addTask(Task task) async {
    await AppDatabase.instance.insertTask(task);
    if (task.date != selectedDateStr) {
      _selectedDate = AppDateUtils.fromDbDate(task.date);
    }
    await loadTasksForSelectedDate();
    await loadAllTasks();
  }

  Future<void> updateTask(Task task) async {
    await AppDatabase.instance.updateTask(task);
    if (task.date != selectedDateStr) {
      _selectedDate = AppDateUtils.fromDbDate(task.date);
    }
    await loadTasksForSelectedDate();
    await loadAllTasks();
  }

  Future<void> deleteTask(String id) async {
    await AppDatabase.instance.deleteTask(id);
    await loadTasksForSelectedDate();
    await loadAllTasks();
  }

  Future<void> toggleTaskCompletion(String id, bool isCompleted) async {
    // Optimistic local update for instant UI feedback
    final idx = _currentDateTasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      final current = _currentDateTasks[idx];
      final completedAt = isCompleted ? DateTime.now().toIso8601String() : null;
      _currentDateTasks[idx] = current.copyWith(
        isCompleted: isCompleted,
        completedAt: completedAt,
      );
      notifyListeners();
    }

    await AppDatabase.instance.toggleTaskCompletion(id, isCompleted);
    await loadAllTasks();
  }

  void reorderUntimedTasks(int oldIndex, int newIndex) {
    final untimed = untimedTasks;
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = untimed.removeAt(oldIndex);
    untimed.insert(newIndex, item);

    // Merge timed and untimed back
    final timed = timedTasks;
    _currentDateTasks = [...timed, ...untimed];
    notifyListeners();
  }

  // Analytics Helpers
  Future<List<DailyStats>> getWeeklyStats(List<String> dates) async {
    return await AppDatabase.instance.getDailyStatsForDates(dates);
  }

  Future<StreakResult> getStreakResult() async {
    final allHistory = await AppDatabase.instance.getAllDailyStatsHistory();
    return ProductivityUtils.calculateStreak(allHistory);
  }

  Future<List<Task>> getTasksInRange(String start, String end) async {
    return await AppDatabase.instance.getTasksInRange(start, end);
  }
}
