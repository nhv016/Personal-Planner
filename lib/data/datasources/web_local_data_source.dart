import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../models/habit_model.dart';
import '../models/user_model.dart';
import '../../domain/entities/event.dart';
import '../../utils/app_logger.dart';
import 'local_data_source.dart';

/// Web-compatible implementation of LocalDataSource using SharedPreferences
/// Used only on web platform where SQLite is not available
class WebLocalDataSourceImpl implements LocalDataSource {
  final SharedPreferences _prefs;

  WebLocalDataSourceImpl(this._prefs);

  static const String _eventsKey = 'events_list';
  static const String _habitsKey = 'habits_list';
  static const String _userKey = 'user_data';
  static const String _dayInfoKey = 'day_info_';

  String _formatDateForDb(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> _eventModelToMap(EventModel event) {
    return {
      'id': event.id,
      'googleEventId': event.googleEventId, // 👈 THÊM DÒNG NÀY
      'userId': 'guest',
      'title': event.title,
      'description': event.description,
      'startTime': event.startTime.toIso8601String(),
      'endTime': event.endTime.toIso8601String(),
      'color': event.color.toARGB32(),
      'tags': event.tags,
      'reminders': event.reminders,
      'isRecurring': event.isRecurring,
      'recurrencePattern': event.recurrencePattern,
      'category': event.category.toString().split('.').last,
      'createdAt': DateTime.now().toIso8601String(),
      'background': event.background,
      'opacity': event.opacity,
      'isDeleted': event.isDeleted,
      'deletedAt': event.deletedAt?.toIso8601String(),
    };
  }

  EventModel _mapToEventModel(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] as String,
      googleEventId: map['googleEventId'] as String?,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      startTime: DateTime.parse(map['startTime'] as String),
      endTime: DateTime.parse(map['endTime'] as String),
      color: _colorFromInt(map['color'] as int),
      tags: _tagsFromJson(map['tags']),
      reminders: (map['reminders'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ?? const [],
      isRecurring: map['isRecurring'] as bool? ?? false,
      recurrencePattern: map['recurrencePattern'] as String?,
      category: _categoryFromString(map['category'] as String?),
      background: map['background'] as String?,
      opacity: (map['opacity'] as num?)?.toDouble() ?? 0.5,
      isDeleted: map['isDeleted'] as bool? ?? false,
      deletedAt: map['deletedAt'] != null ? DateTime.parse(map['deletedAt'] as String) : null,
    );
  }

  Map<String, dynamic> _habitModelToMap(HabitModel habit) {
    return {
      'id': habit.id,
      'name': habit.name,
      'description': habit.description,
      'category': habit.category,
      'frequency': habit.frequency,
      'frequencyType': habit.frequencyType,
      'createdAt': habit.createdAt.toIso8601String(),
      'completedDates': jsonEncode(
        habit.completedDates.map((d) => d.toIso8601String()).toList(),
      ),
      'isActive': habit.isActive,
      'streakCount': habit.streakCount,
    };
  }

  HabitModel _mapToHabitModel(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      category: map['category'] as String,
      frequency: map['frequency'] as int? ?? 1,
      frequencyType: map['frequencyType'] as String? ?? 'daily',
      createdAt: DateTime.parse(map['createdAt'] as String),
      completedDates: _completedDatesFromJson(
        map['completedDates'] as String?,
      ),
      isActive: map['isActive'] as bool? ?? true,
      streakCount: map['streakCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> _userModelToMap(UserModel user) {
    return {
      'id': user.id,
      'email': user.email,
      'name': user.name,
      'avatar': user.avatar,
      'createdAt': user.createdAt.toIso8601String(),
      'isLoggedIn': user.isLoggedIn,
      'themeMode': user.themeMode,
      'language': user.language,
    };
  }

  UserModel _mapToUserModel(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      email: map['email'] as String,
      name: map['name'] as String,
      avatar: map['avatar'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isLoggedIn: map['isLoggedIn'] as bool? ?? false,
      themeMode: map['themeMode'] as String? ?? 'light',
      language: map['language'] as String? ?? 'vi',
    );
  }

  // ✨ Helper methods
  Color _colorFromInt(int value) {
    return Color(value);
  }

  List<String> _tagsFromJson(dynamic json) {
    if (json == null) return [];
    if (json is String) {
      try {
        final list = jsonDecode(json) as List;
        return list.map((e) => e as String).toList();
      } catch (e) {
        return [];
      }
    }
    if (json is List) {
      return json.map((e) => e.toString()).toList();
    }
    return [];
  }

  EventCategory _categoryFromString(String? category) {
    if (category == null) return EventCategory.other;
    try {
      return EventCategory.values.firstWhere((e) => e.toString().split('.').last == category);
    } catch (e) {
      return EventCategory.other;
    }
  }

  List<DateTime> _completedDatesFromJson(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => DateTime.parse(e as String)).toList();
    } catch (e) {
      return [];
    }
  }

  // ============================================================================
  // EVENTS
  // ============================================================================
  @override
  Future<void> saveEvent(EventModel event) async {
    final maps = await _getAllEventsRaw();
    maps.removeWhere((e) => e['id'] == event.id);
    
    // Khi lưu, ta cần giữ lại userId hiện tại nếu có
    final eventMap = _eventModelToMap(event);
    // Ở đây bạn có thể cần logic để lấy currentUserId từ một biến global hoặc provider
    // Tạm thời để mặc định xử lý qua migrateGuestData.
    
    maps.add(eventMap);
    await _prefs.setString(_eventsKey, jsonEncode(maps));
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    final events = await getAllEvents();
    events.removeWhere((e) => e.id == eventId);
    await _prefs.setString(_eventsKey, jsonEncode(
      events.map((e) => _eventModelToMap(e)).toList(),
    ));
  }

  @override
  Future<void> updateEvent(EventModel event) async {
    await saveEvent(event);
  }

  @override
  Future<List<EventModel>> getEventsForDate(DateTime date) async {
    final allEvents = await getAllEvents();
    return allEvents.where((event) {
      final eventDate = event.startTime;
      return !event.isDeleted &&
          eventDate.year == date.year &&
          eventDate.month == date.month &&
          eventDate.day == date.day;
    }).toList();
  }

  @override
  Future<List<EventModel>> getAllEvents() async {
    try {
      final data = _prefs.getString(_eventsKey);
      if (data == null || data.isEmpty) return [];
      final list = jsonDecode(data) as List;
      return list.map((e) => _mapToEventModel(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<EventModel>> getDeletedEvents() async {
    final allEvents = await getAllEvents();
    // Chỉ lấy những sự kiện có isDeleted là true
    return allEvents.where((e) => e.isDeleted).toList();
  }

  // ============================================================================
  // HABITS
  // ============================================================================
  @override
  Future<void> saveHabit(HabitModel habit) async {
    final habits = await getAllHabits();
    habits.removeWhere((h) => h.id == habit.id);
    habits.add(habit);
    await _prefs.setString(_habitsKey, jsonEncode(
      habits.map((h) => _habitModelToMap(h)).toList(),
    ));
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    final habits = await getAllHabits();
    habits.removeWhere((h) => h.id == habitId);
    await _prefs.setString(_habitsKey, jsonEncode(
      habits.map((h) => _habitModelToMap(h)).toList(),
    ));
  }

  @override
  Future<void> updateHabit(HabitModel habit) async {
    await saveHabit(habit);
  }

  @override
  Future<List<HabitModel>> getAllHabits() async {
    try {
      final data = _prefs.getString(_habitsKey);
      if (data == null || data.isEmpty) return [];
      final list = jsonDecode(data) as List;
      return list.map((e) => _mapToHabitModel(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  // ============================================================================
  // USERS
  // ============================================================================
  @override
  Future<void> saveUser(UserModel user) async {
    await _prefs.setString(_userKey, jsonEncode(_userModelToMap(user)));
  }

  @override
  Future<UserModel?> getUser() async {
    try {
      final data = _prefs.getString(_userKey);
      if (data == null || data.isEmpty) return null;
      return _mapToUserModel(jsonDecode(data) as Map<String, dynamic>);
    } catch (e) {
      return null;
    }
  }

  // ============================================================================
  // DAY INFO
  // ============================================================================
  @override
  Future<void> saveDayInfo(DateTime date, String dayName, String emotion) async {
    final dateStr = _formatDateForDb(date);
    final dayInfo = {
      'date': dateStr,
      'dayName': dayName,
      'emotion': emotion,
      'lastUpdated': DateTime.now().toIso8601String(),
    };
    await _prefs.setString('$_dayInfoKey$dateStr', jsonEncode(dayInfo));
  }

  @override
  Future<Map<String, dynamic>?> getDayInfo(DateTime date) async {
    try {
      final dateStr = _formatDateForDb(date);
      final data = _prefs.getString('$_dayInfoKey$dateStr');
      if (data == null || data.isEmpty) return null;
      final map = jsonDecode(data) as Map<String, dynamic>;
      return {
        'dayName': map['dayName'] as String? ?? '',
        'emotion': map['emotion'] as String? ?? '☻',
      };
    } catch (e) {
      return null;
    }
  }

   @override
  Future<void> migrateGuestData(String newUserId) async {
    final data = _prefs.getString(_eventsKey);
    if (data == null || data.isEmpty) return;

    List<dynamic> list = jsonDecode(data) as List;
    
    // Duyệt qua danh sách và đổi tất cả 'guest' thành userId mới
    final updatedList = list.map((item) {
      Map<String, dynamic> map = Map<String, dynamic>.from(item);
      if (map['userId'] == 'guest' || map['userId'] == null) {
        map['userId'] = newUserId;
      }
      return map;
    }).toList();

    await _prefs.setString(_eventsKey, jsonEncode(updatedList));
    AppLogger.info('Web Data migrated to user: $newUserId');
  }

  @override
  Future<List<EventModel>> getEventsByUserId(String userId) async {
    final allEventsMap = await _getAllEventsRaw();
    // Lọc những sự kiện thuộc về userId này
    return allEventsMap
        .where((map) => map['userId'] == userId)
        .map((map) => _mapToEventModel(map))
        .toList();
  }

   Future<List<Map<String, dynamic>>> _getAllEventsRaw() async {
    final data = _prefs.getString(_eventsKey);
    if (data == null || data.isEmpty) return [];
    final list = jsonDecode(data) as List;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
