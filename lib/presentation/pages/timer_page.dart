import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../providers/app_providers.dart';
import '../widgets/eisenhower_matrix_view.dart';

class TimerPage extends ConsumerStatefulWidget {
  const TimerPage({Key? key}) : super(key: key);

  @override
  ConsumerState<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends ConsumerState<TimerPage> {
  late int _selectedMinutes;
  late String _viewMode;

  @override
  void initState() {
    super.initState();
    // 📅 Khởi tạo view mode từ provider synchronously (không flash)
    _viewMode = ref.read(timerViewModeProvider);
    
    // 📅 Load từ SharedPreferences để cập nhật nếu có thay đổi
    ref.read(timerViewModeProvider.notifier).loadViewMode();
    
    // ⏱️ Khởi tạo duration từ provider
    _selectedMinutes = ref.read(selectedDurationProvider);
    
    // ⏱️ Load từ SharedPreferences
    ref.read(selectedDurationProvider.notifier).loadDuration();
  }

  void _toggleTimer(WidgetRef ref) {
    final pomodoroState = ref.read(pomodoroStateProvider);
    
    // Determine timerType based on _selectedMinutes
    String timerType = _getTimerType(_selectedMinutes);
    
    // Nếu timer chưa chạy lần nào, gọi startTimer
    if (pomodoroState.remainingSeconds == 0) {
      ref.read(pomodoroStateProvider.notifier).startTimer(_selectedMinutes, timerType: timerType);
    } else {
      // Nếu đã chạy rồi, toggle
      ref.read(pomodoroStateProvider.notifier).toggleTimer();
    }
  }

  void _resetTimer() {
    String timerType = _getTimerType(_selectedMinutes);
    ref.read(pomodoroStateProvider.notifier).resetTimer(_selectedMinutes, timerType: timerType);
  }

  String _getTimerType(int minutes) {
    if (minutes == 25) return 'work';
    if (minutes == 5) return 'break';
    if (minutes == 15) return 'long_break';
    return 'work'; // default
  }

  void _updateDuration(int minutes) {
    setState(() {
      _selectedMinutes = minutes;
    });
    // 💾 Save to provider
    ref.read(selectedDurationProvider.notifier).setDuration(minutes);
    _resetTimer();
  }

  @override
  Widget build(BuildContext context) {
    final pomodoroState = ref.watch(pomodoroStateProvider);
    
    final minutes = pomodoroState.remainingSeconds ~/ 60;
    final seconds = pomodoroState.remainingSeconds % 60;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đồng hồ'),
        flexibleSpace: AppColors.appBarGradient, 
        centerTitle: true,
        actions: [
          // 🔁 VIEW MODE BUTTON
          PopupMenuButton<String>(
            onSelected: (value) {
              // 🔒 Only update if view is actually changing
              if (_viewMode != value) {
                setState(() => _viewMode = value);
                // 💾 Save view mode to SharedPreferences
                ref.read(timerViewModeProvider.notifier).setViewMode(value);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'pomodoro',
                child: Row(
                  children: [
                    Icon(
                      Icons.timer,
                      size: 20,
                      color: _viewMode == 'pomodoro' ? Colors.black : AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Pomodoro',
                      style: TextStyle(
                        fontWeight: _viewMode == 'pomodoro' ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'eisenhower',
                child: Row(
                  children: [
                    Icon(
                      Icons.grid_3x3,
                      size: 20,
                      color: _viewMode == 'eisenhower' ? Colors.black : AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Ma trận Eisenhower',
                      style: TextStyle(
                        fontWeight: _viewMode == 'eisenhower' ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.view_agenda),
            ),
          ),
        ],
      ),
      body: _viewMode == 'pomodoro' 
        ? _buildPomodoroView(pomodoroState, minutes, seconds, ref)
        : const EisenhowerMatrixView(),
    );
  }

  Widget _buildPomodoroView(
    PomodoroState pomodoroState,
    int minutes,
    int seconds,
    WidgetRef ref,
  ) {
    return Column(
      children: [
          // Timer Display
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 72,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (pomodoroState.isRunning)
                    const Text(
                      'Đang chạy...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    )
                  else if (pomodoroState.remainingSeconds > 0)
                    const Text(
                      'Tạm dừng',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Controls
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () => _toggleTimer(ref),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                      child: Text(pomodoroState.isRunning ? 'Tạm dừng' : 'Bắt đầu'),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    ElevatedButton(
                      onPressed: _resetTimer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        foregroundColor: const Color.fromARGB(255, 0, 0, 0),
                      ),
                      child: const Text('Làm lại'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Duration Options
                const Text(
                  'Phương pháp Pomodoro',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildDurationButton(ref, 25, 'Làm việc'),
                      _buildDurationButton(ref, 5, 'Nghỉ'),
                      _buildDurationButton(ref, 15, 'Nghỉ dài'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  }

  Widget _buildDurationButton(WidgetRef ref, int minutes, String label) {
    final isSelected = _selectedMinutes == minutes;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: ElevatedButton(
        onPressed: () => _updateDuration(minutes),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? AppColors.primary : Colors.grey[300],
          foregroundColor: isSelected ? Colors.white : Colors.black,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$minutes'),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
