import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/event_model.dart';
import '../../data/models/habit_model.dart';
import '../../data/models/user_model.dart';
import '../../data/services/sync_service.dart';

// Enum for sync states
enum SyncState {
  idle,      // Not syncing
  syncing,   // Currently syncing
  success,   // Sync completed successfully
  error,     // Sync failed
  partial,   // Sync partially completed
}

class SyncNotifierState {
  final SyncState state;
  final String? message;
  final String? userId;
  final DateTime? lastSyncedAt;
  final int? itemsSynced;
  final String? error;

  const SyncNotifierState({
    this.state = SyncState.idle,
    this.message,
    this.userId,
    this.lastSyncedAt,
    this.itemsSynced,
    this.error,
  });

  SyncNotifierState copyWith({
    SyncState? state,
    String? message,
    String? userId,
    DateTime? lastSyncedAt,
    int? itemsSynced,
    String? error,
  }) {
    return SyncNotifierState(
      state: state ?? this.state,
      message: message ?? this.message,
      userId: userId ?? this.userId,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      itemsSynced: itemsSynced ?? this.itemsSynced,
      error: error ?? this.error,
    );
  }
}

class SyncNotifier extends StateNotifier<SyncNotifierState> {
  final SyncService _syncService;
  SyncNotifier(this._syncService) : super(const SyncNotifierState());
  
  /// Sync user profile to cloud
  Future<void> syncUser(String userId, UserModel user) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ hồ sơ...',
        userId: userId,
      );

      await _syncService.syncUserToCloud(userId, user);

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ hồ sơ thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: 1,
      );

      // Reset to idle after 2 seconds
      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ hồ sơ',
        error: e.toString(),
      );
    }
  }

  /// Sync single event to cloud
  Future<void> syncEvent(String userId, EventModel event) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ sự kiện...',
      );

      await _syncService.syncEventToCloud(userId, event);

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ sự kiện thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: 1,
      );

      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ sự kiện',
        error: e.toString(),
      );
    }
  }

  /// Sync all events to cloud
  Future<void> syncAllEvents(String userId, List<EventModel> events) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ ${events.length} sự kiện...',
      );

      if (events.isNotEmpty) {
        await _syncService.syncAllEventsToCloud(userId, events);
      }

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ ${events.length} sự kiện thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: events.length,
      );

      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ sự kiện',
        error: e.toString(),
      );
    }
  }

  /// Sync single habit to cloud
  Future<void> syncHabit(String userId, HabitModel habit) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ thói quen...',
      );

      await _syncService.syncHabitToCloud(userId, habit);

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ thói quen thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: 1,
      );

      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ thói quen',
        error: e.toString(),
      );
    }
  }

  /// Sync all habits to cloud
  Future<void> syncAllHabits(String userId, List<HabitModel> habits) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ ${habits.length} thói quen...',
      );

      if (habits.isNotEmpty) {
        await _syncService.syncAllHabitsToCloud(userId, habits);
      }

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ ${habits.length} thói quen thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: habits.length,
      );

      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ thói quen',
        error: e.toString(),
      );
    }
  }

  /// Full sync: upload all data to cloud
  Future<void> fullSync({
    required String userId,
    required UserModel user,
    required List<EventModel> events,
    required List<HabitModel> habits,
  }) async {
    try {
      final totalItems = events.length + habits.length + 1; // +1 for user
      
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang đồng bộ toàn bộ dữ liệu ($totalItems mục)...',
        userId: userId,
      );

      await _syncService.fullSyncToCloud(
        userId: userId,
        user: user,
        events: events,
        habits: habits,
      );

      state = state.copyWith(
        state: SyncState.success,
        message: 'Đồng bộ toàn bộ dữ liệu thành công!',
        lastSyncedAt: DateTime.now(),
        itemsSynced: totalItems,
      );

      await Future.delayed(const Duration(seconds: 2));
      state = state.copyWith(state: SyncState.idle, message: null);
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi đồng bộ dữ liệu',
        error: e.toString(),
      );
    }
  }

  /// Download events from cloud
  Future<List<EventModel>> downloadEvents(String userId) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang tải sự kiện từ đám mây...',
      );

      final events = await _syncService.downloadEventsFromCloud(userId);

      state = state.copyWith(
        state: SyncState.success,
        message: 'Tải ${events.length} sự kiện thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: events.length,
      );

      await Future.delayed(const Duration(seconds: 1));
      state = state.copyWith(state: SyncState.idle, message: null);

      return events;
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi tải sự kiện',
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Download habits from cloud
  Future<List<HabitModel>> downloadHabits(String userId) async {
    try {
      state = state.copyWith(
        state: SyncState.syncing,
        message: 'Đang tải thói quen từ đám mây...',
      );

      final habits = await _syncService.downloadHabitsFromCloud(userId);

      state = state.copyWith(
        state: SyncState.success,
        message: 'Tải ${habits.length} thói quen thành công',
        lastSyncedAt: DateTime.now(),
        itemsSynced: habits.length,
      );

      await Future.delayed(const Duration(seconds: 1));
      state = state.copyWith(state: SyncState.idle, message: null);

      return habits;
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        message: 'Lỗi tải thói quen',
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Get sync status from cloud
  Future<Map<String, dynamic>> getSyncStatus(String userId) async {
    try {
      final status = await _syncService.getSyncStatus(userId);
      return status;
    } catch (e) {
      state = state.copyWith(
        state: SyncState.error,
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Clear error message
  void clearError() {
    state = state.copyWith(state: SyncState.idle, error: null, message: null);
  }
}
