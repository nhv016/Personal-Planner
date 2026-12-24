import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'utils/app_logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'firebase_options.dart';

import 'config/app_config.dart';
import 'l10n/app_localizations.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/widgets/pomodoro_floating_badge.dart';
import 'presentation/widgets/floating_chat_bubble.dart';
import 'presentation/pages/calendar_page.dart';
import 'presentation/pages/timer_page.dart';
import 'presentation/pages/habits_page.dart';
import 'presentation/pages/stats_page.dart';
import 'presentation/pages/chat_page.dart';
import 'presentation/pages/settings_page.dart';
import 'presentation/pages/login_page.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/providers/auth_providers.dart';
import 'data/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. KHỞI TẠO THÔNG BÁO
  try {
    final notificationService = NotificationService();
    await notificationService.init();
  } catch (e) {
    AppLogger.error('Notification Init Error', e);
  }

  // 2. KHỞI TẠO SQFLITE CHO DESKTOP (KHÔNG CHẠY TRÊN WEB)
  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.windows || 
      defaultTargetPlatform == TargetPlatform.linux || 
      defaultTargetPlatform == TargetPlatform.macOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // 3. KHỞI TẠO FIREBASE
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 4. KHỞI TẠO SHARED PREFERENCES (QUAN TRỌNG CHO WEB)
  final sharedPrefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        // Ép sharedPreferencesProvider sử dụng instance đã có sẵn, không cần async nữa
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(languageProvider);
    final authState = ref.watch(authStateProvider);

    final locale = language == 'vi'
        ? const Locale('vi')
        : language == 'en'
            ? const Locale('en')
            : null;

    ThemeData getTheme() {
      switch (themeMode) {
        case 'dark':
          return AppTheme.darkTheme();
        case 'night_stars':
          return AppTheme.nightStarsTheme();
        default:
          return AppTheme.lightTheme();
      }
    }

    return MaterialApp(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      onGenerateTitle: (context) =>
      AppLocalizations.of(context)!.appName,
      debugShowCheckedModeBanner: false,
      theme: getTheme(),

      // 🌍 LANGUAGE
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // 🔐 CONDITIONAL ROUTING BASED ON AUTH STATE
      home: authState.when(
        loading: () => const SplashScreen(nextScreen: MainScreen()),
        data: (user) {
          // User is logged in → always show MainScreen
          if (user != null) {
            return const SplashScreen(nextScreen: MainScreen());
          }
          // User is NOT logged in → check if they've skipped login
          return const _FirstLaunchHandler();
        },
        error: (err, stack) {
          // Error occurred → show first launch handler
          return const _FirstLaunchHandler();
        },
      ),
    );
  }
}

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    const CalendarPage(),
    const TimerPage(),
    const HabitsPage(),
    const StatsPage(),
    const ChatPage(),
    const SettingsPage(),
  ];

   @override
  void initState() {
    super.initState();

    // 🔥 KÍCH HOẠT QUÉT THÙNG RÁC NGAY KHI VÀO APP
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Đảm bảo eventsProvider đã sẵn sàng và gọi hàm dọn dẹp
      ref.read(eventsProvider.notifier).cleanOldTrash();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isQuickEditorOpen = ref.watch(quickEditorOpenProvider);
    final isCalendarDetailOpen = ref.watch(calendarDetailPanelOpenProvider);
    final pomodoroState = ref.watch(pomodoroStateProvider);

    return Stack(
      children: [
        Scaffold(
          body: _pages[_selectedIndex],
          bottomNavigationBar: (isQuickEditorOpen || isCalendarDetailOpen)
              ? null
              : BottomNavigationBar(
                  currentIndex: _selectedIndex,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: AppColors.primary,
                  unselectedItemColor: Colors.grey,
                  onTap: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.calendar_month),
                      label: l10n.calendar,
                    ),
                    BottomNavigationBarItem(
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.timer),
                          if (pomodoroState.isRunning)
                            Positioned(
                              right: -6,
                              top: -6,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.red,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.red.withValues(alpha: 0.5),
                                      blurRadius: 4,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Text(
                                    '●',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      label: l10n.timer,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.track_changes),
                      label: l10n.habits,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.bar_chart),
                      label: l10n.stats,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.chat),
                      label: l10n.chat,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.settings),
                      label: l10n.settings,
                    ),
                  ],
                ),
        ),
        _ConditionalPomodoroFeedback(isOnPomodoroPage: _selectedIndex == 1),
        _ConditionalChatBubble(isOnChatPage: _selectedIndex == 4),
      ],
    );
  }
}

/// Wraps PomodoroFloatingBadge conditionally
/// Hides badge when on Pomodoro page (index 1)
class _ConditionalPomodoroFeedback extends ConsumerWidget {
  final bool isOnPomodoroPage;

  const _ConditionalPomodoroFeedback({
    Key? key,
    required this.isOnPomodoroPage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ✅ Ẩn badge khi đang ở TimerPage (Pomodoro tab)
    return Opacity(
      opacity: !isOnPomodoroPage ? 1.0 : 0.0,
      child: IgnorePointer(
        ignoring: isOnPomodoroPage,
        child: const PomodoroFloatingBadge(),
      ),
    );
  }
}

/// Wraps FloatingChatBubble with conditionally based on settings
/// Hides bubble when on ChatPage (index 4)
class _ConditionalChatBubble extends ConsumerWidget {
  final bool isOnChatPage;

  const _ConditionalChatBubble({
    Key? key,
    required this.isOnChatPage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enableChatBubble = ref.watch(enableChatBubbleProvider);
    
    // ✅ Luôn render bubble nhưng ẩn/vô hình khi trên ChatPage
    // Cách này giữ vị trí của bubble khi quay lại
    return Opacity(
      opacity: (!isOnChatPage && enableChatBubble) ? 1.0 : 0.0,
      child: IgnorePointer(
        ignoring: isOnChatPage || !enableChatBubble,
        child: const FloatingChatBubble(),
      ),
    );
  }
}

/// Handles first-launch logic:
/// - If firstLaunchComplete → show MainScreen
/// - If NOT firstLaunchComplete → show LoginPage
class _FirstLaunchHandler extends ConsumerWidget {
  const _FirstLaunchHandler({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstLaunchComplete = ref.watch(firstLaunchCompleteProvider);

    return firstLaunchComplete.when(
      data: (isComplete) {
        if (isComplete) {
          // User already skipped/logged in before → show app
          return const SplashScreen(nextScreen: MainScreen());
        } else {
          // First time → show login page
          return const LoginPage();
        }
      },
      loading: () => const SplashScreen(nextScreen: MainScreen()),
      error: (err, stack) => const LoginPage(),
    );
  }
}
