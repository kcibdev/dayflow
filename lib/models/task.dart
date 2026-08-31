import 'package:flutter/material.dart';

enum Priority {
  low('Low', Color(0xFF6B7280), Color(0xFFE5E7EB)),
  medium('Medium', Color(0xFFD97706), Color(0xFFFEF3C7)),
  high('High', Color(0xFFDC2626), Color(0xFFFEE2E2));

  final String label;
  final Color color;
  final Color backgroundColor;

  const Priority(this.label, this.color, this.backgroundColor);

  static Priority fromString(String? val) {
    if (val == null) return Priority.medium;
    switch (val.toLowerCase().trim()) {
      case 'high':
        return Priority.high;
      case 'low':
        return Priority.low;
      case 'medium':
      default:
        return Priority.medium;
    }
  }

  int get sortWeight {
    switch (this) {
      case Priority.high:
        return 1;
      case Priority.medium:
        return 2;
      case Priority.low:
        return 3;
    }
  }
}

class Task {
  final String id;
  final String title;
  final String? notes;
  final String? categoryId;
  final Priority priority;
  final String? startTime; // "HH:mm" (e.g. "09:00")
  final String? endTime;   // "HH:mm" (e.g. "10:30")
  final String date;       // "YYYY-MM-DD"
  final bool isCompleted;
  final String? completedAt; // ISO-8601 string

  const Task({
    required this.id,
    required this.title,
    this.notes,
    this.categoryId,
    this.priority = Priority.medium,
    this.startTime,
    this.endTime,
    required this.date,
    this.isCompleted = false,
    this.completedAt,
  });

  bool get isTimed => startTime != null && startTime!.isNotEmpty;
  bool get hasNotes => notes != null && notes!.trim().isNotEmpty;

  /// Formatted time string like "09:00 - 10:30" or "09:00"
  String? get timeRangeDisplay {
    if (!isTimed) return null;
    if (endTime != null && endTime!.isNotEmpty) {
      return '$startTime – $endTime';
    }
    return startTime;
  }

  /// Calculates whether this task was completed on or before scheduled end time.
  bool get isOnTime {
    if (!isCompleted) return false;
    if (completedAt == null) return true;
    if (endTime == null || endTime!.isEmpty) return true;

    try {
      final completionDt = DateTime.parse(completedAt!).toLocal();
      final taskDateParts = date.split('-').map(int.parse).toList();
      final endTimeParts = endTime!.split(':').map(int.parse).toList();
      final scheduledEnd = DateTime(
        taskDateParts[0],
        taskDateParts[1],
        taskDateParts[2],
        endTimeParts[0],
        endTimeParts[1],
      );
      // Give a generous 15-minute grace window for user completing the task in app
      return completionDt.isBefore(scheduledEnd.add(const Duration(minutes: 15)));
    } catch (_) {
      return true;
    }
  }

  Task copyWith({
    String? id,
    String? title,
    String? notes,
    String? categoryId,
    Priority? priority,
    String? startTime,
    String? endTime,
    String? date,
    bool? isCompleted,
    String? completedAt,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      categoryId: categoryId ?? this.categoryId,
      priority: priority ?? this.priority,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      date: date ?? this.date,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'notes': notes,
      'categoryId': categoryId,
      'priority': priority.label,
      'startTime': startTime,
      'endTime': endTime,
      'date': date,
      'isCompleted': isCompleted ? 1 : 0,
      'completedAt': completedAt,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      notes: map['notes'] as String?,
      categoryId: map['categoryId'] as String?,
      priority: Priority.fromString(map['priority'] as String?),
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      date: map['date'] as String? ?? '',
      isCompleted: (map['isCompleted'] is int)
          ? (map['isCompleted'] as int) == 1
          : (map['isCompleted'] as bool? ?? false),
      completedAt: map['completedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Task.fromJson(Map<String, dynamic> json) => Task.fromMap(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Task &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
