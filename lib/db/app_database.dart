import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/task.dart';
import '../models/daily_stats.dart';

class ImportSummary {
  final int categoriesImported;
  final int categoriesSkipped;
  final int tasksImported;
  final int tasksSkipped;

  const ImportSummary({
    required this.categoriesImported,
    required this.categoriesSkipped,
    required this.tasksImported,
    required this.tasksSkipped,
  });
}

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  AppDatabase._internal();

  static Database? _database;
  static const _uuid = Uuid();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'dayflow.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        colorHex TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        notes TEXT,
        categoryId TEXT,
        priority TEXT NOT NULL,
        startTime TEXT,
        endTime TEXT,
        date TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        completedAt TEXT,
        FOREIGN KEY (categoryId) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // Seed default categories
    final defaultCategories = [
      Category(id: _uuid.v4(), name: 'Work', colorHex: '#4F6BFF'),
      Category(id: _uuid.v4(), name: 'Personal', colorHex: '#10B981'),
      Category(id: _uuid.v4(), name: 'Health', colorHex: '#F59E0B'),
      Category(id: _uuid.v4(), name: 'Learning', colorHex: '#8B5CF6'),
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', cat.toMap());
    }
  }

  // ================= CATEGORIES CRUD =================

  Future<List<Category>> getCategories() async {
    final db = await database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<Category?> getCategory(String id) async {
    final db = await database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return Category.fromMap(maps.first);
    }
    return null;
  }

  Future<void> insertCategory(Category category) async {
    final db = await database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCategory(Category category) async {
    final db = await database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> deleteCategory(String categoryId, {String? reassignToCategoryId}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (reassignToCategoryId != null) {
        await txn.update(
          'tasks',
          {'categoryId': reassignToCategoryId},
          where: 'categoryId = ?',
          whereArgs: [categoryId],
        );
      } else {
        await txn.update(
          'tasks',
          {'categoryId': null},
          where: 'categoryId = ?',
          whereArgs: [categoryId],
        );
      }
      await txn.delete(
        'categories',
        where: 'id = ?',
        whereArgs: [categoryId],
      );
    });
  }

  Future<int> getTaskCountForCategory(String categoryId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM tasks WHERE categoryId = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ================= TASKS CRUD =================

  Future<List<Task>> getTasksForDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'tasks',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'startTime ASC, priority ASC',
    );
    return maps.map((m) => Task.fromMap(m)).toList();
  }

  Future<List<Task>> getAllTasks() async {
    final db = await database;
    final maps = await db.query('tasks', orderBy: 'date DESC, startTime ASC');
    return maps.map((m) => Task.fromMap(m)).toList();
  }

  Future<List<Task>> getTasksInRange(String startDate, String endDate) async {
    final db = await database;
    final maps = await db.query(
      'tasks',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, startTime ASC',
    );
    return maps.map((m) => Task.fromMap(m)).toList();
  }

  Future<void> insertTask(Task task) async {
    final db = await database;
    await db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTask(Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleTaskCompletion(String id, bool isCompleted) async {
    final db = await database;
    final completedAt = isCompleted ? DateTime.now().toIso8601String() : null;
    await db.update(
      'tasks',
      {
        'isCompleted': isCompleted ? 1 : 0,
        'completedAt': completedAt,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DailyStats>> getDailyStatsForDates(List<String> dates) async {
    final db = await database;
    final List<DailyStats> list = [];

    for (final d in dates) {
      final tasks = await db.query(
        'tasks',
        where: 'date = ?',
        whereArgs: [d],
      );
      final taskList = tasks.map((m) => Task.fromMap(m)).toList();
      final total = taskList.length;
      final completed = taskList.where((t) => t.isCompleted).length;
      final onTime = taskList.where((t) => t.isOnTime).length;

      list.add(DailyStats(
        date: d,
        totalTasks: total,
        completedTasks: completed,
        onTimeCompletedTasks: onTime,
      ));
    }

    return list;
  }

  Future<List<DailyStats>> getAllDailyStatsHistory() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT date, 
             COUNT(*) as total,
             SUM(CASE WHEN isCompleted = 1 THEN 1 ELSE 0 END) as completed
      FROM tasks
      GROUP BY date
      ORDER BY date ASC
    ''');

    return maps.map((m) {
      final total = (m['total'] as int?) ?? 0;
      final completed = (m['completed'] as int?) ?? 0;
      return DailyStats(
        date: m['date'] as String,
        totalTasks: total,
        completedTasks: completed,
      );
    }).toList();
  }

  // ================= BACKUP & RESTORE =================

  Future<Map<String, dynamic>> exportBackupData() async {
    final List<Category> cats = await getCategories();
    final List<Task> allTasks = await getAllTasks();

    return {
      'app': 'DayFlow',
      'version': '1.0.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': cats.map((Category c) => c.toMap()).toList(),
      'tasks': allTasks.map((Task t) => t.toMap()).toList(),
    };
  }

  Future<ImportSummary> importBackupData(Map<String, dynamic> data) async {
    final db = await database;

    final categoriesRaw = data['categories'];
    final tasksRaw = data['tasks'];

    if (categoriesRaw is! List || tasksRaw is! List) {
      throw const FormatException('Invalid backup file format: missing categories or tasks');
    }

    int categoriesImported = 0;
    int categoriesSkipped = 0;
    int tasksImported = 0;
    int tasksSkipped = 0;

    await db.transaction((txn) async {
      // Import categories
      for (final item in categoriesRaw) {
        if (item is Map<String, dynamic> && item['id'] != null && item['name'] != null) {
          final existing = await txn.query(
            'categories',
            where: 'id = ?',
            whereArgs: [item['id']],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert('categories', {
              'id': item['id'],
              'name': item['name'],
              'colorHex': item['colorHex'] ?? '#4F6BFF',
            });
            categoriesImported++;
          } else {
            categoriesSkipped++;
          }
        }
      }

      // Import tasks
      for (final item in tasksRaw) {
        if (item is Map<String, dynamic> && item['id'] != null && item['title'] != null) {
          final existing = await txn.query(
            'tasks',
            where: 'id = ?',
            whereArgs: [item['id']],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert('tasks', {
              'id': item['id'],
              'title': item['title'],
              'notes': item['notes'],
              'categoryId': item['categoryId'],
              'priority': item['priority'] ?? 'Medium',
              'startTime': item['startTime'],
              'endTime': item['endTime'],
              'date': item['date'] ?? DateTime.now().toIso8601String().substring(0, 10),
              'isCompleted': (item['isCompleted'] == 1 || item['isCompleted'] == true) ? 1 : 0,
              'completedAt': item['completedAt'],
            });
            tasksImported++;
          } else {
            tasksSkipped++;
          }
        }
      }
    });

    return ImportSummary(
      categoriesImported: categoriesImported,
      categoriesSkipped: categoriesSkipped,
      tasksImported: tasksImported,
      tasksSkipped: tasksSkipped,
    );
  }
}
