import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum TaskPriority { high, medium, low }

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
        return 'Low';
    }
  }

  Color get color {
    switch (this) {
      case TaskPriority.high:
        return const Color(0xFFE53935); // Red
      case TaskPriority.medium:
        return const Color(0xFFFB8C00); // Orange
      case TaskPriority.low:
        return const Color(0xFF43A047); // Green
    }
  }

  int get rank {
    switch (this) {
      case TaskPriority.high:
        return 3;
      case TaskPriority.medium:
        return 2;
      case TaskPriority.low:
        return 1;
    }
  }
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final DateTime dueDateTime;
  final TaskPriority priority;
  final String category;
  final DateTime? reminderAt;
  final bool isCompleted;
  final String recurrence; // 'none', 'daily', 'weekly', 'monthly', 'custom'
  final int customIntervalDays;
  final DateTime createdAt;

  TaskModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDateTime,
    this.priority = TaskPriority.medium,
    this.category = 'Personal',
    this.reminderAt,
    this.isCompleted = false,
    this.recurrence = 'none',
    this.customIntervalDays = 2,
    required this.createdAt,
  });

  bool get isOverdue => !isCompleted && dueDateTime.isBefore(DateTime.now());

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDateTime,
    TaskPriority? priority,
    String? category,
    DateTime? reminderAt,
    bool clearReminder = false,
    bool? isCompleted,
    String? recurrence,
    int? customIntervalDays,
    DateTime? createdAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDateTime: dueDateTime ?? this.dueDateTime,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
      isCompleted: isCompleted ?? this.isCompleted,
      recurrence: recurrence ?? this.recurrence,
      customIntervalDays: customIntervalDays ?? this.customIntervalDays,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'dueDateTime': Timestamp.fromDate(dueDateTime),
      'priority': priority.name,
      'category': category,
      'reminderAt': reminderAt != null ? Timestamp.fromDate(reminderAt!) : null,
      'isCompleted': isCompleted,
      'recurrence': recurrence,
      'customIntervalDays': customIntervalDays,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory TaskModel.fromMap(String id, Map<String, dynamic> map) {
    return TaskModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      dueDateTime: (map['dueDateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == (map['priority'] ?? 'medium'),
        orElse: () => TaskPriority.medium,
      ),
      category: map['category'] ?? 'Personal',
      reminderAt: (map['reminderAt'] as Timestamp?)?.toDate(),
      isCompleted: map['isCompleted'] ?? false,
      recurrence: map['recurrence'] ?? 'none',
      customIntervalDays: map['customIntervalDays'] ?? 2,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
