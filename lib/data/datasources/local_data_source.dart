import 'dart:convert';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/event_model.dart';
import '../models/habit_model.dart';
import '../models/user_model.dart';
import '../../domain/entities/event.dart';
import '../../utils/app_logger.dart';

abstract class LocalDataSource {
  Future<void> saveEvent(EventModel event);
  Future<void> deleteEvent(String eventId);
  Future<List<EventModel>> getEventsForDate(DateTime date);
  Future<List<EventModel>> getAllEvents();
  Future<void> updateEvent(EventModel event);

  Future<void> saveHabit(HabitModel habit);
  Future<void> deleteHabit(String habitId);
  Future<List<HabitModel>> getAllHabits();
  Future<void> updateHabit(HabitModel habit);

  Future<void> saveUser(UserModel user);
  Future<UserModel?> getUser();

  Future<void> saveDayInfo(DateTime date, String dayName, String emotion);
  Future<Map<String, dynamic>?> getDayInfo(DateTime date);
  Future<List<EventModel>> getDeletedEvents(); 

  Future<void> migrateGuestData(String newUserId); // 👈 THÊM DÒNG NÀY
  Future<List<EventModel>> getEventsByUserId(String userId);
}

class LocalDataSourceImpl implements LocalDataSource {
  final DatabaseHelper _dbHelper;

  LocalDataSourceImpl(this._dbHelper);

  String _formatDateForDb(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> _eventModelToMap(EventModel event) {
    return {
      DatabaseHelper.colEventId: event.id,
       DatabaseHelper.colEventGoogleId: event.googleEventId,
      DatabaseHelper.colEventTitle: event.title,
      DatabaseHelper.colEventDescription: event.description,
      DatabaseHelper.colEventStartTime: event.startTime.toIso8601String(),
      DatabaseHelper.colEventEndTime: event.endTime.toIso8601String(),
      DatabaseHelper.colEventColor: event.color.toARGB32(),
      DatabaseHelper.colEventTags: jsonEncode(event.tags),
      DatabaseHelper.colEventReminders: jsonEncode(event.reminders),
      DatabaseHelper.colEventIsRecurring: event.isRecurring ? 1 : 0,
      DatabaseHelper.colEventRecurrencePattern: event.recurrencePattern,
      DatabaseHelper.colEventCategory: event.category.toString().split('.').last,
      DatabaseHelper.colEventCreatedAt: DateTime.now().toIso8601String(),
      DatabaseHelper.colEventBackground: event.background,
      DatabaseHelper.colEventOpacity: event.opacity,
      DatabaseHelper.colEventIsDeleted: event.isDeleted ? 1 : 0,
      DatabaseHelper.colEventDeletedAt: event.deletedAt?.toIso8601String()
    };
  }

  EventModel _mapToEventModel(Map<String, dynamic> map) {
    return EventModel(
      id: map[DatabaseHelper.colEventId] as String,
      googleEventId: map[DatabaseHelper.colEventGoogleId] as String?, 
      title: map[DatabaseHelper.colEventTitle] as String,
      description: map[DatabaseHelper.colEventDescription] as String? ?? '',
      startTime: DateTime.parse(map[DatabaseHelper.colEventStartTime] as String),
      endTime: DateTime.parse(map[DatabaseHelper.colEventEndTime] as String),
      color: _colorFromInt(map[DatabaseHelper.colEventColor] as int),
      tags: _tagsFromJson(map[DatabaseHelper.colEventTags] as String?),
      reminders: _remindersFromJson(map[DatabaseHelper.colEventReminders] as String?),
      isRecurring: (map[DatabaseHelper.colEventIsRecurring] as int? ?? 0) == 1,
      recurrencePattern: map[DatabaseHelper.colEventRecurrencePattern] as String?,
      category: _categoryFromString(map[DatabaseHelper.colEventCategory] as String?),
      background: map[DatabaseHelper.colEventBackground] as String?,
      opacity: (map[DatabaseHelper.colEventOpacity] as num?)?.toDouble() ?? 0.5,
      isDeleted: (map[DatabaseHelper.colEventIsDeleted] as int? ?? 0) == 1,
      deletedAt: map[DatabaseHelper.colEventDeletedAt] != null 
          ? DateTime.parse(map[DatabaseHelper.colEventDeletedAt] as String) 
          : null,
    );
  }

  Map<String, dynamic> _habitModelToMap(HabitModel habit) {
    return {
      DatabaseHelper.colHabitId: habit.id,
      DatabaseHelper.colHabitName: habit.name,
      DatabaseHelper.colHabitDescription: habit.description,
      DatabaseHelper.colHabitCategory: habit.category,
      DatabaseHelper.colHabitFrequency: habit.frequency,
      DatabaseHelper.colHabitFrequencyType: habit.frequencyType,
      DatabaseHelper.colHabitCreatedAt: habit.createdAt.toIso8601String(),
      DatabaseHelper.colHabitCompletedDates: jsonEncode(
        habit.completedDates.map((d) => d.toIso8601String()).toList(),
      ),
      DatabaseHelper.colHabitIsActive: habit.isActive ? 1 : 0,
      DatabaseHelper.colHabitStreakCount: habit.streakCount,
    };
  }

  HabitModel _mapToHabitModel(Map<String, dynamic> map) {
    return HabitModel(
      id: map[DatabaseHelper.colHabitId] as String,
      name: map[DatabaseHelper.colHabitName] as String,
      description: map[DatabaseHelper.colHabitDescription] as String? ?? '',
      category: map[DatabaseHelper.colHabitCategory] as String,
      frequency: map[DatabaseHelper.colHabitFrequency] as int? ?? 1,
      frequencyType: map[DatabaseHelper.colHabitFrequencyType] as String? ?? 'daily',
      createdAt: DateTime.parse(map[DatabaseHelper.colHabitCreatedAt] as String),
      completedDates: _completedDatesFromJson(
        map[DatabaseHelper.colHabitCompletedDates] as String?,
      ),
      isActive: (map[DatabaseHelper.colHabitIsActive] as int? ?? 1) == 1,
      streakCount: map[DatabaseHelper.colHabitStreakCount] as int? ?? 0,
    );
  }

  Map<String, dynamic> _userModelToMap(UserModel user) {
    return {
      DatabaseHelper.colUserId: user.id,
      DatabaseHelper.colUserEmail: user.email,
      DatabaseHelper.colUserName: user.name,
      DatabaseHelper.colUserAvatar: user.avatar,
      DatabaseHelper.colUserCreatedAt: user.createdAt.toIso8601String(),
      DatabaseHelper.colUserIsLoggedIn: user.isLoggedIn ? 1 : 0,
      DatabaseHelper.colUserThemeMode: user.themeMode,
      DatabaseHelper.colUserLanguage: user.language,
    };
  }

  UserModel _mapToUserModel(Map<String, dynamic> map) {
    return UserModel(
      id: map[DatabaseHelper.colUserId] as String,
      email: map[DatabaseHelper.colUserEmail] as String,
      name: map[DatabaseHelper.colUserName] as String,
      avatar: map[DatabaseHelper.colUserAvatar] as String?,
      createdAt: DateTime.parse(map[DatabaseHelper.colUserCreatedAt] as String),
      isLoggedIn: (map[DatabaseHelper.colUserIsLoggedIn] as int? ?? 0) == 1,
      themeMode: map[DatabaseHelper.colUserThemeMode] as String? ?? 'light',
      language: map[DatabaseHelper.colUserLanguage] as String? ?? 'vi',
    );
  }

  // ✨ Helper methods
  Color _colorFromInt(int value) {
    return Color(value);
  }

  List<String> _tagsFromJson(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => e as String).toList();
    } catch (e) {
      return [];
    }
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

  List<Map<String, dynamic>> _remindersFromJson(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      return [];
    }
  }
  
  @override
  Future<void> migrateGuestData(String newUserId) async {
    final db = await _dbHelper.database;
    
    // Cập nhật tất cả event của 'guest' sang userId mới
    await db.update(
      DatabaseHelper.eventsTable,
      {DatabaseHelper.colEventUserId: newUserId}, // Giả sử cột này tên là user_id
      where: '${DatabaseHelper.colEventUserId} = ?',
      whereArgs: ['guest'],
    );
    AppLogger.info('Local data migrated to user: $newUserId');
  }

  @override
  Future<List<EventModel>> getEventsByUserId(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.eventsTable,
      where: '${DatabaseHelper.colEventUserId} = ?',
      whereArgs: [userId],
    );
    return maps.map((map) => _mapToEventModel(map)).toList();
  }

  // ============================================================================
  // EVENTS
  // ============================================================================
  @override
  Future<void> saveEvent(EventModel event) async {
    await _dbHelper.insertEvent(_eventModelToMap(event));
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    await _dbHelper.deleteEvent(eventId);
  }

  @override
  Future<void> updateEvent(EventModel event) async {
    await _dbHelper.updateEvent(_eventModelToMap(event), event.id);
  }

  @override
  Future<List<EventModel>> getEventsForDate(DateTime date) async {
    final maps = await _dbHelper.getEventsForDate(date);
    return maps.map((map) => _mapToEventModel(map)).toList();
  }

  @override
  Future<List<EventModel>> getAllEvents() async {
    final maps = await _dbHelper.getAllEvents();
    return maps.map((map) => _mapToEventModel(map)).toList();
  }

  @override
  Future<List<EventModel>> getDeletedEvents() async {
    final db = await _dbHelper.database;
    // Truy vấn những dòng có is_deleted = 1
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.eventsTable,
      where: '${DatabaseHelper.colEventIsDeleted} = ?',
      whereArgs: [1],
      orderBy: '${DatabaseHelper.colEventDeletedAt} DESC',
    );
    return maps.map((map) => _mapToEventModel(map)).toList();
  }
  // ============================================================================
  // HABITS
  // ============================================================================
  @override
  Future<void> saveHabit(HabitModel habit) async {
    await _dbHelper.insertHabit(_habitModelToMap(habit));
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    await _dbHelper.deleteHabit(habitId);
  }

  @override
  Future<void> updateHabit(HabitModel habit) async {
    await _dbHelper.updateHabit(_habitModelToMap(habit), habit.id);
  }

  @override
  Future<List<HabitModel>> getAllHabits() async {
    final maps = await _dbHelper.getAllHabits();
    return maps.map((map) => _mapToHabitModel(map)).toList();
  }

  // ============================================================================
  // USERS
  // ============================================================================
  @override
  Future<void> saveUser(UserModel user) async {
    await _dbHelper.insertUser(_userModelToMap(user));
  }

  @override
  Future<UserModel?> getUser() async {
    final map = await _dbHelper.getCurrentUser();
    if (map != null) {
      return _mapToUserModel(map);
    }
    return null;
  }

  // ============================================================================
  // DAY INFO
  // ============================================================================
  @override
  Future<void> saveDayInfo(DateTime date, String dayName, String emotion) async {
    final dateStr = _formatDateForDb(date);
    await _dbHelper.insertDayInfo({
      DatabaseHelper.colDayInfoDate: dateStr,
      DatabaseHelper.colDayInfoDayName: dayName,
      DatabaseHelper.colDayInfoEmotion: emotion,
    });
  }

  @override
  Future<Map<String, dynamic>?> getDayInfo(DateTime date) async {
    final dateStr = _formatDateForDb(date);
    final map = await _dbHelper.getDayInfo(dateStr);
    if (map != null) {
      return {
        'dayName': map[DatabaseHelper.colDayInfoDayName] as String? ?? '',
        'emotion': map[DatabaseHelper.colDayInfoEmotion] as String? ?? '☻',
      };
    }
    return null;
  }
}
