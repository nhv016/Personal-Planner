
import 'package:flutter/material.dart'; // 👈 Sửa lỗi undefined 'Color' và 'EventCategory'
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as google; // 👈 Sửa lỗi undefined 'google'
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart'; // 👈 Sửa lỗi 'authenticatedClient'
import '../database/database_helper.dart';
import '../models/event_model.dart';
import '../models/habit_model.dart';
import '../models/user_model.dart';
import '../../domain/entities/event.dart';
import '../../utils/app_logger.dart';


class SyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String usersCollection = 'users'; 
  static const String eventsCollection = 'events'; 
  static const String habitsCollection = 'habits'; 
  static const String dayInfoCollection = 'day_info';
  // Khởi tạo GoogleSignIn với scope Calendar
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [google.CalendarApi.calendarEventsScope],
  );

  // 🔥 Hàm phụ trợ lấy Calendar API
  Future<google.CalendarApi?> _getCalendarApi() async {
    final client = await _googleSignIn.authenticatedClient();
    if (client == null) return null;
    return google.CalendarApi(client);
  }

  // 🔥 Hàm phụ trợ convert sang Google Event
  google.Event _convertToGoogleEvent(EventModel event) {
    return google.Event(
      summary: event.title,
      description: event.description,
      start: google.EventDateTime(dateTime: event.startTime.toUtc()),
      end: google.EventDateTime(dateTime: event.endTime.toUtc()),
    );
  }

  // ============================================================================
  // LOGIC DI CƯ DỮ LIỆU (GUEST -> USER)
  // ============================================================================
  Future<void> migrateDataAfterLogin(String userId) async {
    final dbHelper = DatabaseHelper();
    
    // 1. Lấy danh sách event của khách
    final List<Map<String, dynamic>> guestEventsJson = await dbHelper.getEventsByUserId('guest');
    
    for (var json in guestEventsJson) {
      EventModel event = EventModel.fromJson(json);

      // 2. Đồng bộ lên Google Calendar trước để lấy ID
      String? gId;
      if (await _googleSignIn.isSignedIn()) {
        gId = await _uploadToGoogleCalendar(event);
      }

      // 3. Cập nhật Model với dữ liệu mới
      final updatedEvent = event.copyWith(googleEventId: gId);

      // 4. Đẩy lên Firestore
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(eventsCollection)
          .doc(event.id)
          .set(updatedEvent.toJson());

      // 5. Cập nhật lại SQLite Local (Đổi chủ sở hữu từ guest -> userId thật)
      await dbHelper.updateEvent({
        'user_id': userId,
        'google_event_id': gId,
      }, event.id);
    }
  }

  Future<String?> _uploadToGoogleCalendar(EventModel event) async {
    try {
      final api = await _getCalendarApi();
      if (api == null) return null;

      final gEvent = _convertToGoogleEvent(event);
      final result = await api.events.insert(gEvent, 'primary');
      return result.id;
    } catch (e) {
      AppLogger.error("❌ Google Cal Error: $e");
      return null;
    }
  }

  // ============================================================================
  // ĐỒNG BỘ EVENT ĐƠN LẺ
  // ============================================================================
  Future<void> syncEventToCloud(String userId, EventModel event) async {
    try {
      // 1. Lưu Firestore
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(eventsCollection)
          .doc(event.id)
          .set(event.toJson());

      // 2. Lưu Google Calendar
      if (await _googleSignIn.isSignedIn()) {
        final api = await _getCalendarApi();
        if (api != null) {
          final gEvent = _convertToGoogleEvent(event);
          if (event.googleEventId == null) {
            final result = await api.events.insert(gEvent, 'primary');
            // Update ngược lại Google ID
            await _firestore
                .collection(usersCollection)
                .doc(userId)
                .collection(eventsCollection)
                .doc(event.id)
                .update({'googleEventId': result.id});
          } else {
            await api.events.patch(gEvent, 'primary', event.googleEventId!);
          }
        }
      }
    } catch (e) {
      AppLogger.error('❌ Sync Error: $e');
      rethrow;
    }
  }
  
  Future<void> syncAllEventsToCloud(String userId, List<EventModel> events) async {
    try {
      final batch = _firestore.batch();
      
      for (var event in events) {
        final docRef = _firestore
            .collection(usersCollection)
            .doc(userId)
            .collection(eventsCollection)
            .doc(event.id);
        
        batch.set(docRef, {
          'id': event.id,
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
          'background': event.background,
          'opacity': event.opacity,
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
      
      await batch.commit();
      AppLogger.info('All events synced to cloud (${events.length} items)');
    } catch (e) {
      AppLogger.error('Error syncing all events', e);
      rethrow;
    }
  }

  Future<void> syncPendingDayInfo(String userId) async {
  try {
    AppLogger.info('Retry pending day info...');

    // TO DO: đọc từ local DB (SharedPreferences hoặc SQLite)
    // rồi gọi lại:
    // await syncDayInfoToCloud(...)

    AppLogger.info('Retry done');
  } catch (e) {
    AppLogger.error('Retry failed', e);
  }
}

  Future<void> deleteEventFromCloud(String userId, String eventId) async {
    try {
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(eventsCollection)
          .doc(eventId)
          .delete();
      AppLogger.info('Event deleted from cloud: $eventId');
    } catch (e) {
      AppLogger.error('Error deleting event', e);
      rethrow;
    }
  }

Future<void> syncUserToCloud(String userId, UserModel user) async {
  try {
    await _firestore.collection(usersCollection).doc(userId).set({
      'id': user.id,
      'email': user.email,
      'name': user.name,
      'avatar': user.avatar,
      'createdAt': user.createdAt.toIso8601String(),
      'isLoggedIn': user.isLoggedIn,
      'themeMode': user.themeMode,
      'language': user.language,
      'lastSyncedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  } catch (e) {
    AppLogger.error('Error syncing user', e);
    rethrow;
  }
}
  // ============================================================================
  // HABITS SYNC
  // ============================================================================
  Future<void> syncHabitToCloud(String userId, HabitModel habit) async {
    try {
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(habitsCollection)
          .doc(habit.id)
          .set({
            'id': habit.id,
            'name': habit.name,
            'description': habit.description,
            'category': habit.category,
            'frequency': habit.frequency,
            'frequencyType': habit.frequencyType,
            'createdAt': habit.createdAt.toIso8601String(),
            'completedDates': habit.completedDates.map((d) => d.toIso8601String()).toList(),
            'isActive': habit.isActive,
            'streakCount': habit.streakCount,
          });
      AppLogger.info('Habit synced to cloud: ${habit.id}');
    } catch (e) {
      AppLogger.error('Error syncing habit', e);
      rethrow;
    }
  }

  Future<void> syncAllHabitsToCloud(String userId, List<HabitModel> habits) async {
    try {
      final batch = _firestore.batch();
      
      for (var habit in habits) {
        final docRef = _firestore
            .collection(usersCollection)
            .doc(userId)
            .collection(habitsCollection)
            .doc(habit.id);
        
        batch.set(docRef, {
          'id': habit.id,
          'name': habit.name,
          'description': habit.description,
          'category': habit.category,
          'frequency': habit.frequency,
          'frequencyType': habit.frequencyType,
          'createdAt': habit.createdAt.toIso8601String(),
          'completedDates': habit.completedDates.map((d) => d.toIso8601String()).toList(),
          'isActive': habit.isActive,
          'streakCount': habit.streakCount,
        });
      }
      
      await batch.commit();
      AppLogger.info('All habits synced to cloud (${habits.length} items)');
    } catch (e) {
      AppLogger.error('Error syncing all habits', e);
      rethrow;
    }
  }

  Future<void> deleteHabitFromCloud(String userId, String habitId) async {
    try {
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(habitsCollection)
          .doc(habitId)
          .delete();
      AppLogger.info('Habit deleted from cloud: $habitId');
    } catch (e) {
      AppLogger.error('Error deleting habit', e);
      rethrow;
    }
  }

  // ============================================================================
  // DAY INFO SYNC
  // ============================================================================
  Future<void> syncDayInfoToCloud(String userId, DateTime date, String dayName, String emotion) async {
    try {
      final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(dayInfoCollection)
          .doc(dateStr)
          .set({
            'date': dateStr,
            'dayName': dayName,
            'emotion': emotion,
            'lastUpdated': DateTime.now().toIso8601String(),
          });
      AppLogger.info('Day info synced to cloud: $dateStr');
    } catch (e) {
      AppLogger.error('Error syncing day info', e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> downloadDayInfoFromCloud(
  String userId,
  DateTime date,
) async {
  try {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final doc = await _firestore
        .collection(usersCollection)
        .doc(userId)
        .collection(dayInfoCollection)
        .doc(dateStr)
        .get();

    if (doc.exists) {
      return doc.data();
    }

    return null;
  } catch (e) {
    AppLogger.error('Error downloading day info', e);
    rethrow;
  }
}

  // ============================================================================
  // FULL SYNC - All data at once
  // ============================================================================
  Future<void> fullSyncToCloud({
    required String userId,
    required UserModel user,
    required List<EventModel> events,
    required List<HabitModel> habits,
  }) async {
    try {
      AppLogger.info('Starting full sync for user: $userId');
      
      // Sync user
      await syncUserToCloud(userId, user);
      
      // Sync events
      if (events.isNotEmpty) {
        await syncAllEventsToCloud(userId, events);
      }
      
      // Sync habits
      if (habits.isNotEmpty) {
        await syncAllHabitsToCloud(userId, habits);
      }
      
      // Update last sync timestamp
      await _firestore
          .collection(usersCollection)
          .doc(userId)
          .update({
            'lastFullSyncAt': DateTime.now().toIso8601String(),
          });
      
      AppLogger.info('✅ Full sync completed successfully');
    } catch (e) {
      AppLogger.error('Error during full sync', e);
      rethrow;
    }
  }

  // ============================================================================
  // DOWNLOAD - Get data from cloud
  // ============================================================================
  Future<List<EventModel>> downloadEventsFromCloud(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(eventsCollection)
          .get();
      
      final events = snapshot.docs.map((doc) {
        final data = doc.data();
        return EventModel(
          id: data['id'] as String,
          title: data['title'] as String,
          description: data['description'] as String? ?? '',
          startTime: DateTime.parse(data['startTime'] as String),
          endTime: DateTime.parse(data['endTime'] as String),
          color: Color(data['color'] as int == 0 ? 0xFF000000 : data['color'] as int),
          tags: List<String>.from(data['tags'] as List? ?? []),
          reminders: (data['reminders'] as List<dynamic>?)
                  ?.map((e) => Map<String, dynamic>.from(e))
                  .toList() ?? const [],
          isRecurring: data['isRecurring'] as bool? ?? false,
          recurrencePattern: data['recurrencePattern'] as String?,
          category: _getCategoryFromString(data['category'] as String?),
          background: data['background'] as String?,
          opacity: (data['opacity'] as num?)?.toDouble() ?? 0.5,
        );
      }).toList();
      
      AppLogger.info('✅ Downloaded ${events.length} events from cloud');
      return events;
    } catch (e) {
      AppLogger.error('Error downloading events', e);
      rethrow;
    }
  }

  Future<List<HabitModel>> downloadHabitsFromCloud(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(usersCollection)
          .doc(userId)
          .collection(habitsCollection)
          .get();
      
      final habits = snapshot.docs.map((doc) {
        final data = doc.data();
        return HabitModel(
          id: data['id'] as String,
          name: data['name'] as String,
          description: data['description'] as String? ?? '',
          category: data['category'] as String,
          frequency: data['frequency'] as int? ?? 1,
          frequencyType: data['frequencyType'] as String? ?? 'daily',
          createdAt: DateTime.parse(data['createdAt'] as String),
          completedDates: (data['completedDates'] as List? ?? [])
              .map((d) => DateTime.parse(d as String))
              .toList(),
          isActive: data['isActive'] as bool? ?? true,
          streakCount: data['streakCount'] as int? ?? 0,
        );
      }).toList();
      
      AppLogger.info('✅ Downloaded ${habits.length} habits from cloud');
      return habits;
    } catch (e) {
      AppLogger.error('Error downloading habits', e);
      rethrow;
    }
  }

  // ============================================================================
  // CONFLICT RESOLUTION
  // ============================================================================
  Future<void> resolveConflicts({
    required String userId,
    required List<EventModel> localEvents,
    required List<EventModel> cloudEvents,
  }) async {
    try {
      AppLogger.info('Resolving conflicts...');
      
      final conflictCount = _findConflicts(localEvents, cloudEvents);
      
      if (conflictCount > 0) {
        // Strategy: Cloud wins (or you can implement custom logic)
        await syncAllEventsToCloud(userId, cloudEvents);
        AppLogger.info('Conflicts resolved (Cloud version kept)');
      } else {
        AppLogger.info('No conflicts found');
      }
    } catch (e) {
      AppLogger.error('Error resolving conflicts', e);
      rethrow;
    }
  }

  int _findConflicts(List<EventModel> local, List<EventModel> cloud) {
    int conflicts = 0;
    
    for (var cloudEvent in cloud) {
      try {
        final localEvent = local.firstWhere((e) => e.id == cloudEvent.id);
        
        // Simple conflict detection: last modified date
      if (localEvent.startTime != cloudEvent.startTime ||
      localEvent.endTime != cloudEvent.endTime ||
      localEvent.title != cloudEvent.title ||
      localEvent.reminders.length != cloudEvent.reminders.length) { // 👈 Kiểm tra thêm độ dài mảng nhắc nhở
        conflicts++;
      }
      } catch (e) {
        // Event exists in cloud but not locally, not a conflict
      }
    }
    
    return conflicts;
  }

  // ============================================================================
  // UTILITIES
  // ============================================================================
  static EventCategory _getCategoryFromString(String? category) {
    if (category == null) return EventCategory.other;
    try {
      return EventCategory.values.firstWhere(
        (e) => e.toString().split('.').last == category,
      );
    } catch (e) {
      return EventCategory.other;
    }
  }

  Future<Map<String, dynamic>> getSyncStatus(String userId) async {
    try {
      final userDoc = await _firestore
          .collection(usersCollection)
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        return {
          'lastSyncedAt': userDoc['lastSyncedAt'],
          'lastFullSyncAt': userDoc['lastFullSyncAt'],
          'isSynced': true,
        };
      }
      
      return {'isSynced': false};
    } catch (e) {
      AppLogger.error('Error getting sync status', e);
      return {'isSynced': false};
    }
  }
}