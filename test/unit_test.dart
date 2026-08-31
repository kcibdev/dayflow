import 'package:dayflow/models/category.dart';
import 'package:dayflow/models/daily_stats.dart';
import 'package:dayflow/models/task.dart';
import 'package:dayflow/utils/contrast_utils.dart';
import 'package:dayflow/utils/date_utils.dart';
import 'package:dayflow/utils/productivity_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ContrastUtils Tests', () {
    test('relativeLuminance returns expected values for pure black and white', () {
      final lumBlack = ContrastUtils.relativeLuminance(Colors.black);
      final lumWhite = ContrastUtils.relativeLuminance(Colors.white);

      expect(lumBlack, closeTo(0.0, 0.001));
      expect(lumWhite, closeTo(1.0, 0.001));
    });

    test('contrastRatio computes 21:1 for black and white', () {
      final ratio = ContrastUtils.contrastRatio(Colors.black, Colors.white);
      expect(ratio, closeTo(21.0, 0.1));
    });

    test('contrastRatio computes 1:1 for identical colors', () {
      const c = Color(0xFF4F6BFF);
      final ratio = ContrastUtils.contrastRatio(c, c);
      expect(ratio, closeTo(1.0, 0.01));
    });

    test('generateAccessibleColor produces >= 4.5:1 contrast', () {
      for (int i = 0; i < 20; i++) {
        final result = ContrastUtils.generateAccessibleColor();
        expect(result.contrastRatio, greaterThanOrEqualTo(4.5));
        expect(
          result.textColor == Colors.white || result.textColor == Colors.black,
          isTrue,
        );
      }
    });

    test('Hex color parsing and formatting roundtrip', () {
      const hex = '#4F6BFF';
      final color = ContrastUtils.parseHex(hex);
      final formatted = ContrastUtils.toHex(color);
      expect(formatted, equals(hex));
    });
  });

  group('ProductivityUtils Tests', () {
    test('dailyCompletionPercent calculates correct ratio', () {
      final tasks = [
        const Task(id: '1', title: 'T1', date: '2026-08-28', isCompleted: true),
        const Task(id: '2', title: 'T2', date: '2026-08-28', isCompleted: true),
        const Task(id: '3', title: 'T3', date: '2026-08-28', isCompleted: false),
        const Task(id: '4', title: 'T4', date: '2026-08-28', isCompleted: false),
      ];

      expect(ProductivityUtils.dailyCompletionPercent(tasks), equals(50.0));
      expect(ProductivityUtils.dailyCompletionPercent([]), equals(0.0));
    });

    test('productivityScore follows exact formula and clamps', () {
      // score = (completed/total * 50) + (onTime/total * 30) + min(streak, 10) * 2
      // 10 tasks, 8 completed, 6 on-time, streak 5
      // (8/10 * 50) = 40
      // (6/10 * 30) = 18
      // min(5, 10) * 2 = 10
      // total = 68
      final score = ProductivityUtils.productivityScore(
        completedTasks: 8,
        totalTasks: 10,
        onTimeCompletedTasks: 6,
        currentStreak: 5,
      );
      expect(score, equals(68.0));

      // 0 total tasks should return 0.0
      expect(
        ProductivityUtils.productivityScore(
          completedTasks: 0,
          totalTasks: 0,
          onTimeCompletedTasks: 0,
          currentStreak: 5,
        ),
        equals(0.0),
      );

      // Perfect score clamped to 100
      expect(
        ProductivityUtils.productivityScore(
          completedTasks: 10,
          totalTasks: 10,
          onTimeCompletedTasks: 10,
          currentStreak: 15,
        ),
        equals(100.0),
      );
    });

    test('calculateStreak calculates consecutive qualified days', () {
      final history = [
        const DailyStats(date: '2026-08-25', totalTasks: 4, completedTasks: 4), // 100%
        const DailyStats(date: '2026-08-26', totalTasks: 5, completedTasks: 4), // 80%
        const DailyStats(date: '2026-08-27', totalTasks: 4, completedTasks: 3), // 75%
        const DailyStats(date: '2026-08-28', totalTasks: 3, completedTasks: 3), // 100%
      ];

      final ref = DateTime(2026, 8, 28);
      final result = ProductivityUtils.calculateStreak(history, referenceDate: ref);
      expect(result.currentStreak, equals(4));
      expect(result.longestStreak, equals(4));
    });
  });

  group('Models Serialization', () {
    test('Task model serialization roundtrip', () {
      const task = Task(
        id: 't-123',
        title: 'Complete implementation plan',
        notes: 'Important notes here',
        categoryId: 'c-work',
        priority: Priority.high,
        startTime: '09:00',
        endTime: '11:30',
        date: '2026-08-28',
        isCompleted: true,
        completedAt: '2026-08-28T10:15:00.000Z',
      );

      final map = task.toMap();
      final fromMap = Task.fromMap(map);

      expect(fromMap.id, equals(task.id));
      expect(fromMap.title, equals(task.title));
      expect(fromMap.notes, equals(task.notes));
      expect(fromMap.priority, equals(Priority.high));
      expect(fromMap.isCompleted, isTrue);
      expect(fromMap.timeRangeDisplay, equals('09:00 – 11:30'));
    });

    test('Category model serialization roundtrip', () {
      const cat = Category(
        id: 'cat-1',
        name: 'Work & Projects',
        colorHex: '#4F6BFF',
      );

      final map = cat.toMap();
      final fromMap = Category.fromMap(map);

      expect(fromMap.id, equals(cat.id));
      expect(fromMap.name, equals(cat.name));
      expect(fromMap.colorHex, equals(cat.colorHex));
    });
  });

  group('AppDateUtils Tests', () {
    test('toDbDate and fromDbDate formatting', () {
      final dt = DateTime(2026, 8, 28);
      final str = AppDateUtils.toDbDate(dt);
      expect(str, equals('2026-08-28'));

      final parsed = AppDateUtils.fromDbDate('2026-08-28');
      expect(parsed.year, equals(2026));
      expect(parsed.month, equals(8));
      expect(parsed.day, equals(28));
    });

    test('compareTimeString handles ordering', () {
      expect(AppDateUtils.compareTimeString('09:00', '10:00'), lessThan(0));
      expect(AppDateUtils.compareTimeString('12:30', '12:30'), equals(0));
      expect(AppDateUtils.compareTimeString('14:00', '11:00'), greaterThan(0));
    });
  });
}
