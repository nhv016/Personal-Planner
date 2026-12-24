import 'package:flutter/material.dart';
import '../../domain/entities/event.dart';

class EventModel extends Event {

  EventModel({
  required String id,
  String? googleEventId,
  required String title,
  String description = '',
 required DateTime startTime,
  required DateTime endTime,
  Color color = const Color(0xFF2196F3),
  List<String> tags = const [],
   List<Map<String, dynamic>> reminders = const [], 
  bool isRecurring = false,
  String? recurrencePattern,
  EventCategory category = EventCategory.work,
  String? background,
  double opacity = 0.5,
  DateTime? deletedAt,
  bool isDeleted = false,
}) : super(
      id: id,
      googleEventId: googleEventId,
      title: title.trim(),
      description: description.trim(),
      startTime: startTime,
      endTime: endTime,
      color: color,
      tags: tags,
      reminders: reminders,
      isRecurring: isRecurring,
      recurrencePattern: recurrencePattern,
      category: category,
      background: background,
      opacity: opacity, // 👈 THÊM
      deletedAt: deletedAt,
      isDeleted: isDeleted,
    );

  static const _unset = Object();
  /// 🔁 COPY WITH (bắt buộc để resize / drag event)
  @override
  EventModel copyWith({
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
    Object? background = _unset, // 👈 THÊM
    double? opacity,
    DateTime? deletedAt, // 👈 Thêm
    bool? isDeleted,
  }) {
    return EventModel(
      id: id ?? this.id,
      googleEventId: googleEventId ?? this.googleEventId,
      title: title != null ? title.trim() : this.title,
      description: description != null ? description.trim() : this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      color: color ?? this.color,
      tags: tags ?? this.tags,
      reminders: reminders ?? this.reminders,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrencePattern: recurrencePattern ?? this.recurrencePattern,
      category: category ?? this.category,
     // 🔥 FIX CHUẨN
    background: background == _unset
        ? this.background     // không truyền → giữ nguyên
        : background as String?, // truyền null → xóa
      opacity: opacity ?? this.opacity, // 👈 THÊM
      deletedAt: deletedAt ?? this.deletedAt,
    isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  /// 🔄 FROM JSON
  /// 🔄 FROM JSON - Đã được sửa để chống lỗi Null
  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      // Sử dụng ?? '' để đảm bảo nếu null thì lấy chuỗi rỗng, không bao giờ văng lỗi
      id: (json['id'] as String?) ?? DateTime.now().millisecondsSinceEpoch.toString(),

      googleEventId: json['googleEventId'] as String?,

      // Chỗ này rất dễ lỗi nếu json['title'] bị null
      title: ((json['title'] as String?) ?? 'No Title').trim(),

      description: ((json['description'] as String?) ?? '').trim(),

      // Kiểm tra startTime và endTime trước khi parse
      startTime: json['startTime'] != null
          ? DateTime.parse(json['startTime'])
          : DateTime.now(),

      endTime: json['endTime'] != null
          ? DateTime.parse(json['endTime'])
          : DateTime.now().add(const Duration(hours: 1)),

      color: Color(json['color'] as int? ?? 0xFF2196F3),

      // 🔥 SỬA PHẦN TAGS: Kiểm tra nếu không phải List thì biến nó thành List rỗng hoặc List chứa 1 phần tử
      tags: json['tags'] is List
          ? List<String>.from(json['tags'])
          : (json['tags'] is String ? [json['tags'] as String] : const []),

      // 🔥 SỬA PHẦN REMINDERS: Kiểm tra chắc chắn là List mới map dữ liệu
      reminders: json['reminders'] is List
          ? (json['reminders'] as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
          : const [],

      isRecurring: json['isRecurring'] as bool? ?? false,

      recurrencePattern: json['recurrencePattern'] as String?,

      category: EventCategory.values.firstWhere(
            (e) => e.name == (json['category'] as String?),
        orElse: () => EventCategory.work,
      ),

      background: json['background'] as String?,

      // Chống lỗi null ở kiểu số
      opacity: (json['opacity'] as num?)?.toDouble() ?? 0.5,

      deletedAt: json['deletedAt'] != null ? DateTime.parse(json['deletedAt']) : null,

      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }

  /// 💾 TO JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'googleEventId': googleEventId,
        'title': title,
        'description': description,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'color': color.toARGB32(),
        'tags': tags,
        'reminders': reminders,
        'isRecurring': isRecurring,
        'recurrencePattern': recurrencePattern,
        'category': category.name,
        'background': background, // 👈 THÊM
        'opacity': opacity,
        'deletedAt': deletedAt?.toIso8601String(),
  'isDeleted': isDeleted,
      };

}
