import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../../data/database/database_helper.dart';
import '../../data/datasources/local_data_source.dart';
import '../../data/datasources/web_local_data_source.dart';
import '../../data/models/event_model.dart';
import '../../data/models/habit_model.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/statistics.dart';
import '../../data/services/sync_service.dart';
import '../../data/repositories/smart_chat_repository.dart';
import '../../utils/app_logger.dart';
import 'sync_notifier.dart';

// ===== DAY VIEW PROVIDERS =====
final dayViewScrollToNowProvider =
    StateProvider.autoDispose<Function?>((ref) => null);

final dayViewScrollOffsetProvider = StateProvider<double>((ref) => 0.0);

final quickEditorOpenProvider = StateProvider<bool>((ref) => false);

final calendarDetailPanelOpenProvider = StateProvider<bool>((ref) => false);

final activeEventProvider = StateProvider<EventModel?>((ref) => null);

final draftEventProvider = StateProvider<EventModel?>((ref) => null);

// 🔥 Trigger collapse quicktab từ bên ngoài
final quickTabCollapseTriggerProvider = StateProvider<DateTime?>((ref) => null);

// 🔥 Trigger scroll to now từ today button
final scrollToNowTriggerProvider = StateProvider<DateTime?>((ref) => null);

// � Trigger scroll to now trong week view từ today button
final weekViewScrollToNowTriggerProvider = StateProvider<DateTime?>((ref) => null);

// �📅 Calendar view mode provider - persists with SharedPreferences
final calendarViewModeProvider = StateNotifierProvider<CalendarViewModeNotifier, String>((ref) {
  return CalendarViewModeNotifier('month');
});

class CalendarViewModeNotifier extends StateNotifier<String> {
  CalendarViewModeNotifier(String initialMode) : super(initialMode);

  Future<void> setViewMode(String mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('calendar_view_mode', mode);
    } catch (e) {
      AppLogger.error('Error saving view mode', e);
    }
  }
  
  Future<String> loadViewMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString('calendar_view_mode') ?? 'month';
      state = savedMode;
      return savedMode;
    } catch (e) {
      AppLogger.error('Error loading view mode', e);
      return 'month';
    }
  }
}

// 🎨 Timer view mode provider - persists with SharedPreferences
final timerViewModeProvider = StateNotifierProvider<TimerViewModeNotifier, String>((ref) {
  return TimerViewModeNotifier('pomodoro');
});

class TimerViewModeNotifier extends StateNotifier<String> {
  TimerViewModeNotifier(String initialMode) : super(initialMode);

  Future<void> setViewMode(String mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('timer_view_mode', mode);
    } catch (e) {
      AppLogger.error('Error saving timer view mode', e);
    }
  }
  
  Future<String> loadViewMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString('timer_view_mode') ?? 'pomodoro';
      state = savedMode;
      return savedMode;
    } catch (e) {
      AppLogger.error('Error loading timer view mode', e);
      return 'pomodoro';
    }
  }
}

// ⏱️ Selected duration provider - persists with SharedPreferences
final selectedDurationProvider = StateNotifierProvider<SelectedDurationNotifier, int>((ref) {
  return SelectedDurationNotifier(25);
});

class SelectedDurationNotifier extends StateNotifier<int> {
  SelectedDurationNotifier(int initialDuration) : super(initialDuration);

  Future<void> setDuration(int duration) async {
    state = duration;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('selected_duration', duration);
    } catch (e) {
      AppLogger.error('Error saving duration', e);
    }
  }
  
  Future<int> loadDuration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDuration = prefs.getInt('selected_duration') ?? 25;
      state = savedDuration;
      return savedDuration;
    } catch (e) {
      AppLogger.error('Error loading duration', e);
      return 25;
    }
  }
}

// 🎨 Recent emojis provider - persists with SharedPreferences
final recentEmojisProvider = StateNotifierProvider<RecentEmojisNotifier, List<String>>((ref) {
  return RecentEmojisNotifier([]);
});

class RecentEmojisNotifier extends StateNotifier<List<String>> {
  RecentEmojisNotifier(super.initialState);

  Future<void> addEmoji(String emoji) async {
    final updated = List<String>.from(state);
    updated.removeWhere((e) => e == emoji); // Remove if already exists
    updated.insert(0, emoji); // Add to front
    if (updated.length > 20) {
      updated.removeRange(20, updated.length); // Keep only 20 recent
    }
    state = updated;
    await _saveToPrefs(updated);
  }

  Future<void> loadEmojis() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('recent_emojis') ?? [];
      state = saved;
    } catch (e) {
      AppLogger.error('Error loading recent emojis', e);
    }
  }

  Future<void> _saveToPrefs(List<String> emojis) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('recent_emojis', emojis);
    } catch (e) {
      AppLogger.error('Error saving recent emojis', e);
    }
  }
}
// Shared Preferences Provider (for web)
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  // Sẽ được ghi đè (override) ở main.dart, nên throw lỗi nếu quên chưa override
  throw UnimplementedError();
});

// 1. Database Helper Provider (Đồng bộ)
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

// 2. Local Data Source Provider (Đồng bộ)
final localDataSourceProvider = Provider<LocalDataSource>((ref) {
  if (kIsWeb) {
    // Trên Web dùng SharedPreferences
    final prefs = ref.watch(sharedPreferencesProvider);
    return WebLocalDataSourceImpl(prefs);
  } else {
    // Trên Mobile dùng SQLite
    final dbHelper = ref.watch(databaseHelperProvider);
    return LocalDataSourceImpl(dbHelper);
  }
});

// Events Providers
final eventsProvider = StateNotifierProvider<EventsNotifier, AsyncValue<List<EventModel>>>((ref) {
  return EventsNotifier(ref);
});

class EventsNotifier extends StateNotifier<AsyncValue<List<EventModel>>> {
 final Ref ref;

  EventsNotifier(this.ref) : super(const AsyncValue.loading()) {
    _loadEvents();
  }

  // 🔥 SỬA HÀM XÓA TẠM: Phải lưu xuống Database
  Future<void> softDeleteEvent(String id) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final currentState = state.value ?? [];
      
      // Tìm event đó trong danh sách hiện tại
      final eventIndex = currentState.indexWhere((e) => e.id == id);
      if (eventIndex != -1) {
        // Tạo bản copy đã đánh dấu xóa
        final updatedEvent = currentState[eventIndex].copyWith(
          isDeleted: true, 
          deletedAt: DateTime.now()
        );

        // 1. Lưu bản cập nhật này xuống Database (Sqflite/Web)
        await dataSource.updateEvent(updatedEvent);
        
        // 2. Load lại toàn bộ danh sách từ DB để đảm bảo đồng bộ
        await _loadEvents();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // 🔥 SỬA HÀM KHÔI PHỤC: Cũng phải lưu xuống Database
  Future<void> restoreEvent(String id) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final currentState = state.value ?? [];
      
      final eventIndex = currentState.indexWhere((e) => e.id == id);
      if (eventIndex != -1) {
        final restoredEvent = currentState[eventIndex].copyWith(
          isDeleted: false, 
          deletedAt: null
        );

        // 1. Lưu xuống Database
        await dataSource.updateEvent(restoredEvent);
        
        // 2. Load lại
        await _loadEvents();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

    Future<void> clearTrash() async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final currentState = state.value ?? [];
      
      // Lọc lấy danh sách ID các sự kiện đã xóa
      final deletedIds = currentState
          .where((e) => e.isDeleted)
          .map((e) => e.id)
          .toList();

      // Xóa vĩnh viễn từng cái trong Database
      for (final id in deletedIds) {
        await dataSource.deleteEvent(id);
      }
      
      // Load lại dữ liệu
      await _loadEvents();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  // 🔥 3. HÀM TỰ ĐỘNG QUÉT VÀ XÓA VĨNH VIỄN
  Future<void> cleanOldTrash() async {
    final currentState = state.value ?? [];
    final now = DateTime.now();
    
    // Lọc bỏ những sự kiện đã ở trong thùng rác quá 30 ngày
    final updatedList = currentState.where((e) {
      if (e.isDeleted && e.deletedAt != null) {
        final difference = now.difference(e.deletedAt!).inDays;
        return difference < 30; // Chỉ giữ lại những thứ < 30 ngày
      }
      return true; // Giữ lại những thứ chưa bị xóa
    }).toList();

    if (updatedList.length != currentState.length) {
      state = AsyncData(updatedList);
      // Gọi service xóa vĩnh viễn khỏi Database/Cloud tại đây
    }
  }

  Future<void> _loadEvents() async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final events = await dataSource.getAllEvents();
      state = AsyncValue.data(events);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addEvent(EventModel event) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.saveEvent(event);
      await _loadEvents();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateEvent(EventModel event) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.updateEvent(event);
      await _loadEvents();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteEvent(String eventId) async {
    final current = state;

    if (current is AsyncData<List<EventModel>>) {
      final updatedList =
          current.value.where((e) => e.id != eventId).toList();

      // 🔥 REMOVE NGAY LẬP TỨC KHỎI UI
      state = AsyncValue.data(updatedList);
    }

    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.deleteEvent(eventId);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Selected Date Provider
final selectedDateProvider = StateProvider((ref) => DateTime.now());

// ✅ Track last tapped date in WeekView for double-tap detection
final weekViewLastTappedProvider = StateProvider<DateTime?>((ref) => null);

// Refresh trigger for events - increment to force refresh
final eventsRefreshTriggerProvider = StateProvider((ref) => 0);

// Events for Selected Date Provider
final eventsForDateProvider = FutureProvider((ref) async {
  final selectedDate = ref.watch(selectedDateProvider);
  // Watch the refresh trigger to invalidate cache when needed
  ref.watch(eventsRefreshTriggerProvider);
  final dataSource = await ref.read(localDataSourceProvider);
  return await dataSource.getEventsForDate(selectedDate);
});

// Habits Providers
final habitsProvider = StateNotifierProvider<HabitsNotifier, AsyncValue<List<HabitModel>>>((ref) {
  return HabitsNotifier(ref);
});

class HabitsNotifier extends StateNotifier<AsyncValue<List<HabitModel>>> {
  final Ref ref;

  HabitsNotifier(this.ref) : super(const AsyncValue.loading()) {
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final habits = await dataSource.getAllHabits();
      state = AsyncValue.data(habits);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addHabit(HabitModel habit) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.saveHabit(habit);
      await _loadHabits();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateHabit(HabitModel habit) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.updateHabit(habit);
      await _loadHabits();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteHabit(String habitId) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.deleteHabit(habitId);
      await _loadHabits();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// User Provider
final userProvider = StateNotifierProvider<UserNotifier, AsyncValue<UserModel?>>((ref) {
  return UserNotifier(ref);
});

class UserNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final Ref ref;

  UserNotifier(this.ref) : super(const AsyncValue.loading()) {
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      final user = await dataSource.getUser();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> saveUser(UserModel user) async {
    try {
      final dataSource = await ref.read(localDataSourceProvider);
      await dataSource.saveUser(user);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// Statistics Provider
final statisticsProvider = FutureProvider((ref) async {
  final eventsAsync = ref.watch(eventsProvider);

  return eventsAsync.when(
    data: (events) {
      final now = DateTime.now();

      int ended = 0;
      int upcoming = 0;
      int ongoing = 0;

      final Map<String, int> categoryStats = {};

      for (var event in events) {
        if (event.endTime.isBefore(now)) {
          ended++;
        } else if (event.startTime.isAfter(now)) {
          upcoming++;
        } else {
          ongoing++; // 🔥 đang diễn ra
        }

        final categoryKey = event.category.name;
        categoryStats[categoryKey] =
            (categoryStats[categoryKey] ?? 0) + 1;
      }

      return Statistics(
        totalEventsCompleted: ended,
        totalEventsPending: upcoming,
        totalEventsOngoing: ongoing, // ✅ thêm ở đây
        categoryStats: categoryStats,
        completionRate: events.isEmpty
            ? 0
            : (ended / events.length) * 100,
      );
    },

    loading: () => Statistics(
      totalEventsCompleted: 0,
      totalEventsPending: 0,
      totalEventsOngoing: 0, // ✅ thêm
      categoryStats: {},
      completionRate: 0,
    ),

    error: (_, __) => Statistics(
      totalEventsCompleted: 0,
      totalEventsPending: 0,
      totalEventsOngoing: 0, // ✅ thêm
      categoryStats: {},
      completionRate: 0,
    ),
  );
});
// Pomodoro State
class PomodoroState {
  final bool isRunning;
  final int totalSeconds;
  final int remainingSeconds;
  final bool isVisible;
  final Offset badgePosition;
  final String timerType; // ✅ 'work' | 'break' | 'long_break'

  PomodoroState({
    required this.isRunning,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.isVisible,
    this.badgePosition = const Offset(240, 300),
    this.timerType = 'work',
  });

  PomodoroState copyWith({
    bool? isRunning,
    int? totalSeconds,
    int? remainingSeconds,
    bool? isVisible,
    Offset? badgePosition,
    String? timerType,
  }) {
    return PomodoroState(
      isRunning: isRunning ?? this.isRunning,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isVisible: isVisible ?? this.isVisible,
      badgePosition: badgePosition ?? this.badgePosition,
      timerType: timerType ?? this.timerType,
    );
  }
}

// Pomodoro Notifier - Singleton timer management
class PomodoroNotifier extends StateNotifier<PomodoroState> {
  Timer? _timer;
  bool _isDisposed = false;

  PomodoroNotifier()
      : super(PomodoroState(
          isRunning: false,
          totalSeconds: 25 * 60, // ✅ Default 25 minutes (work mode)
          remainingSeconds: 25 * 60,
          isVisible: false,
          timerType: 'work',
        )) {
    _startInternalTimer();
  }

  void _startInternalTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isDisposed && state.isRunning && state.remainingSeconds > 0) {
        state = state.copyWith(
          remainingSeconds: state.remainingSeconds - 1,
        );
      }
    });
  }

  void toggleTimer() {
    if (!_isDisposed) {
      state = state.copyWith(
        isRunning: !state.isRunning,
        isVisible: true, // ✅ Tự động show badge khi toggle
      );
    }
  }

  void resetTimer(int minutes, {String timerType = 'work'}) {
    if (!_isDisposed) {
      state = state.copyWith(
        isRunning: false,
        totalSeconds: minutes * 60,
        remainingSeconds: minutes * 60,
        isVisible: true, // ✅ Show badge khi reset
        timerType: timerType,
      );
    }
  }

  void startTimer(int minutes, {String timerType = 'work'}) {
    if (!_isDisposed) {
      if (state.remainingSeconds == 0) {
        state = state.copyWith(
          isRunning: true,
          totalSeconds: minutes * 60,
          remainingSeconds: minutes * 60,
          isVisible: true,
          timerType: timerType,
        );
      } else {
        state = state.copyWith(isRunning: true, isVisible: true);
      }
    }
  }

  void pauseTimer() {
    if (!_isDisposed) {
      state = state.copyWith(isRunning: false);
    }
  }

  void closeBadge() {
    if (!_isDisposed) {
      // ✅ Ẩn badge và reset vị trí về mặc định
      state = state.copyWith(
        isVisible: false,
        isRunning: false,
        badgePosition: const Offset(240, 300),
      );
    }
  }

  void showBadge() {
    if (!_isDisposed) {
      // ✅ Nếu chưa có timer nào, khởi tạo với 25 phút (work mode)
      if (state.remainingSeconds == 0) {
        state = state.copyWith(
          isVisible: true,
          totalSeconds: 25 * 60,
          remainingSeconds: 25 * 60,
          timerType: 'work',
        );
      } else {
        state = state.copyWith(isVisible: true);
      }
    }
  }

  void updateBadgePosition(Offset position) {
    if (!_isDisposed) {
      state = state.copyWith(badgePosition: position);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

final pomodoroStateProvider =
    StateNotifierProvider<PomodoroNotifier, PomodoroState>((ref) {
  return PomodoroNotifier();
});

final localeProvider = StateProvider<Locale?>(
  (ref) => null, // null = theo hệ thống
);



// Theme Provider
final themeModeProvider = StateProvider((ref) => 'light');

// ===== NEW SETTINGS PROVIDERS =====
// Week start day (0 = Sunday, 1 = Monday)
final weekStartProvider = StateProvider<int>((ref) => 1); // Mặc định Thứ 2

// Timezone (UTC offset)
final timezoneProvider = StateProvider<String>((ref) => 'UTC+7'); // Mặc định Vietnam

// Date format (dd/mm/yyyy, mm/dd/yyyy, yyyy-mm-dd)
final dateFormatProvider = StateProvider<String>((ref) => 'dd/MM/yyyy');

final notificationTimeProvider = StateProvider<TimeOfDay>((ref) => const TimeOfDay(hour: 9, minute: 0));

// Chat bubble settings
final enableChatBubbleProvider = StateProvider<bool>((ref) => true);

// ===== SMART CHAT PROVIDERS =====
// Smart Chat Repository provider
final smartChatRepositoryProvider = Provider((ref) {
  return SmartChatRepository();
});

// 🤖 Generate smart response from user message
final generateSmartResponseProvider = FutureProvider.family<String, String>(
  (ref, userMessage) async {
    final chatRepo = ref.watch(smartChatRepositoryProvider);
    return await chatRepo.generateSmartResponse(userMessage);
  },
);

// 💬 Lưu vị trí của floating chat bubble
final chatBubblePositionProvider = StateProvider<Offset?>((ref) => null);

// Enable auto-sync to cloud
final enableAutoSyncProvider = StateProvider<bool>((ref) => true);

// ===== SYNC PROVIDERS =====
// Sync Service Provider
final syncServiceProvider = Provider((ref) {
  return SyncService();
});

// Sync Notifier Provider - manages sync state
final syncNotifierProvider = StateNotifierProvider<SyncNotifier, SyncNotifierState>((ref) {
  final syncService = ref.watch(syncServiceProvider);
  return SyncNotifier(syncService);
});

final reminderMemoryProvider = StateProvider.family<List<Map<String, dynamic>>, String>((ref, eventId) {
  return [{'value': 0, 'unit': 0}]; // Giá trị mặc định cho mỗi ID mới
});


// 1. Tạo một class quản lý trạng thái thông báo
class NotificationsNotifier extends StateNotifier<bool> {
  NotificationsNotifier() : super(false) {
    _loadFromPrefs(); // Tự động load khi khởi tạo app
  }

  // Hàm tải dữ liệu từ bộ nhớ máy lên giao diện
  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool('enable_notifications') ?? false;
  }

  // Hàm thay đổi trạng thái và lưu xuống bộ nhớ máy
  Future<void> setEnabled(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enable_notifications', value);
  }
}

// 2. Thay thế cái StateProvider cũ bằng StateNotifierProvider này
final enableNotificationsProvider = StateNotifierProvider<NotificationsNotifier, bool>((ref) {
  return NotificationsNotifier();
});

// 1. Tạo Notifier cho âm thanh
class NotificationSoundNotifier extends StateNotifier<bool> {
  NotificationSoundNotifier() : super(true) { // Mặc định là có âm thanh
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool('enable_notification_sound') ?? true;
  }

  Future<void> setSoundEnabled(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('enable_notification_sound', value);
  }
}

// 2. Khai báo Provider
final enableNotificationSoundProvider = StateNotifierProvider<NotificationSoundNotifier, bool>((ref) {
  return NotificationSoundNotifier();
});


final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) {
  return LanguageNotifier();
});

class LanguageNotifier extends StateNotifier<String> {
  LanguageNotifier() : super('vi') {
    _loadLanguage();
  }

  // Load ngôn ngữ đã lưu từ máy khi mở app
  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('language_code') ?? 'vi';
  }

  // Hàm thay đổi ngôn ngữ
  Future<void> setLanguage(String code) async {
    state = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', code);
  }
}