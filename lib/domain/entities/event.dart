import 'package:flutter/material.dart';

enum EventCategory {
  work,
  personal,
  health,
  study,
  other,
}

class Event {
  final String id;
  final String? googleEventId;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final Color color;
  final List<String> tags;
  final List<Map<String, dynamic>> reminders; // 'mail', 'ringtone', 'push'
  final bool isRecurring;
  final String? recurrencePattern; // 'daily', 'weekly', 'monthly'
  final EventCategory category; // 'work', 'personal', 'habit', etc.
  final String? background; // 👈 THÊM
  final double opacity;
  // 🔥 THÊM 2 THUỘC TÍNH NÀY
  final bool isDeleted;      
  final DateTime? deletedAt;

  Event({
    required this.id,
    this.googleEventId,
    required this.title,
    this.description = '',
    required this.startTime,
    required this.endTime,
    this.color = const Color(0xFF2196F3),
    this.tags = const [],
    this.reminders = const [],
    this.isRecurring = false,
    this.recurrencePattern,
    this.category = EventCategory.work,
    this.background, // 👈 THÊM
    this.opacity = 0.5,
    this.isDeleted = false,
    this.deletedAt,
  });

  Event copyWith({
    String? id,
    String? googleEventId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    Color? color,
    List<String>? tags,
    List<Map<String, dynamic>>? reminders,
    bool? isRecurring,
    String? recurrencePattern,
    EventCategory? category,
    String? background, // 👈 THÊM
    double? opacity,
    bool? isDeleted,
    DateTime? deletedAt,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      color: color ?? this.color,
      tags: tags ?? this.tags,
      reminders: reminders ?? this.reminders,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrencePattern: recurrencePattern ?? this.recurrencePattern,
      category: category ?? this.category,
      background: background ?? this.background, // 👈 THÊM
      opacity: opacity ?? this.opacity,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Duration get duration => endTime.difference(startTime);
}
