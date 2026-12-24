import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../data/models/event_model.dart';
import '../providers/app_providers.dart';
import '../pages/event_detail_panel.dart';
import '../../l10n/app_localizations.dart';
import 'package:intl/intl.dart';

// ============================================================================
// 📍 NOW INDICATOR - Widget riêng để tránh rebuild toàn bộ week
// ============================================================================
class NowIndicator extends StatefulWidget {
  final bool isCurrentWeek;
  final int todayIndex;
  final ValueNotifier<int> hourNotifier;

  const NowIndicator({
    super.key,
    required this.isCurrentWeek,
    required this.todayIndex,
    required this.hourNotifier,
  });

  @override
  State<NowIndicator> createState() => _NowIndicatorState();
}

class _NowIndicatorState extends State<NowIndicator> {
  late Timer _timer;
  late DateTime _now;

  static const double pixelsPerMinute = 2.0;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();

    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        final now = DateTime.now();
        setState(() => _now = now);

        /// update hour label
        widget.hourNotifier.value = now.hour;
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    /// 🚫 Không phải tuần hiện tại → không vẽ indicator
    if (!widget.isCurrentWeek || widget.todayIndex == -1) {
      return const SizedBox();
    }

    final minutesNow = _now.hour * 60 + _now.minute;

    return Positioned(
      top: _WeekViewState.topTimePadding + minutesNow * pixelsPerMinute,
      left: _WeekViewState.timeLabelWidth, // ❗ không vẽ vào cột hour
      right: 0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dayWidth = constraints.maxWidth / 7;
          const double dotRadius = 4;
          const heightLine = 1.5;
          return SizedBox(
            height: 16,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  children: List.generate(7, (index) {
                    final isToday = index == widget.todayIndex;

                    return SizedBox(
                      width: dayWidth,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          /// dashed line
                          if (!isToday)
                            Positioned(
                              top: -1,
                              left: 0,
                              right: 0,
                              child: Row(
                                children: List.generate(
                                  8,
                                  (_) => Expanded(
                                    child: Container(
                                      height: heightLine,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      color: Colors.red.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          /// solid line
                          if (isToday)
                            Positioned(
                              top: -1,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: heightLine,
                                color: Colors.red,
                              ),
                            ),

                          /// red dot
                          if (isToday)
                            Positioned(
                              left: -5,
                              top: -1 - dotRadius + heightLine / 2,
                              child: Container(
                                width: dotRadius * 2,
                                height: dotRadius * 2,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// 🗓️ WEEK VIEW - Main Calendar Widget
// ============================================================================
class WeekView extends ConsumerStatefulWidget {
  final DateTime selectedDate;

  const WeekView({
    Key? key,
    required this.selectedDate,
  }) : super(key: key);

  @override
  ConsumerState<WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends ConsumerState<WeekView> {
  late ScrollController _scrollController;
  late DateTime _weekStart;

  static const double pixelsPerMinute = 2.0;
  static const double timeLabelWidth = 60;
  static const double dayHeaderHeight = 60;
  static const double topHeaderHeight = 56;
  static const double footerHeight = 60;
  static const double topTimePadding = 10;
  final ValueNotifier<int> _currentHour = ValueNotifier(DateTime.now().hour);
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  int _getTodayIndexInWeek() {
    final today = DateTime.now();

    for (int i = 0; i < 7; i++) {
      final d = _weekStart.add(Duration(days: i));
      if (_isSameDay(d, today)) {
        return i;
      }
    }

    return -1; // không thuộc tuần
  }

  Color? _getDominantColorForDay(DateTime day, List<EventModel> events) {
    final eventsInDay =
        events.where((e) => _isSameDay(e.startTime, day)).toList();

    if (eventsInDay.isEmpty) return null;

    // 1️⃣ Đếm số lượng theo màu
    final Map<Color, List<EventModel>> grouped = {};

    for (var e in eventsInDay) {
      grouped.putIfAbsent(e.color, () => []).add(e);
    }

    // 2️⃣ Tìm màu có nhiều event nhất
    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) {
        // So theo số lượng
        if (b.value.length != a.value.length) {
          return b.value.length.compareTo(a.value.length);
        }

        // Nếu bằng nhau → so theo thời lượng dài nhất trong nhóm
        final aLongest = a.value
            .map((e) => e.endTime.difference(e.startTime).inMinutes)
            .reduce((x, y) => x > y ? x : y);

        final bLongest = b.value
            .map((e) => e.endTime.difference(e.startTime).inMinutes)
            .reduce((x, y) => x > y ? x : y);

        if (bLongest != aLongest) {
          return bLongest.compareTo(aLongest);
        }

        return 0;
      });

    return sortedEntries.first.key;
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _weekStart = _getWeekStart(widget.selectedDate);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Only scroll to now if viewing current week
        if (_isCurrentWeek()) {
          _scrollToNow();
        }
        ref.read(recentEmojisProvider.notifier).loadEmojis();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _currentHour.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant WeekView oldWidget) {
    super.didUpdateWidget(oldWidget);

    // When selectedDate changes (e.g., from "today" button), update _weekStart
    if (oldWidget.selectedDate != widget.selectedDate) {
      setState(() {
        _weekStart = _getWeekStart(widget.selectedDate);
      });

      // Scroll to now if in current week
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isCurrentWeek()) {
          _scrollToNow();
        }
      });
    }
  }

  /// Get Monday of the week for a given date
  DateTime _getWeekStart(DateTime date) {
    final dayOfWeek = date.weekday; // 1=Monday, 7=Sunday
    return date.subtract(Duration(days: dayOfWeek - 1));
  }

  /// Scroll to current time (now)
  void _scrollToNow() {
    final now = DateTime.now();
    final minutesNow = now.hour * 60 + now.minute;
    final targetScroll = (minutesNow * pixelsPerMinute) - 200;

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        targetScroll.clamp(0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Check if the displayed week is the current week
  bool _isCurrentWeek() {
    final now = DateTime.now();
    final nowWeekStart = _getWeekStart(now);
    return _isSameDay(_weekStart, nowWeekStart);
  }

  /// Get month/year header text
  String _getMonthYearHeader(BuildContext context) {
    // Thêm BuildContext context
    final weekEnd = _weekStart.add(const Duration(days: 6));

    if (_weekStart.month == weekEnd.month && _weekStart.year == weekEnd.year) {
      return '${_getMonthName(_weekStart.month, context)} ${_weekStart.year}'; // Thêm context
    } else if (_weekStart.year == weekEnd.year) {
      return '${_getMonthName(_weekStart.month, context)} - ${_getMonthName(weekEnd.month, context)} ${_weekStart.year}'; // Thêm context
    } else {
      return '${_getMonthName(_weekStart.month, context)} ${_weekStart.year} - ${_getMonthName(weekEnd.month, context)} ${weekEnd.year}'; // Thêm context
    }
  }

  String _getMonthName(int month, BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final date = DateTime(2024, month, 1);
    return DateFormat.MMM(locale).format(date);
  }

  /// Navigate to previous week
  void _previousWeek() {
    final newDate = _weekStart.subtract(const Duration(days: 7));
    setState(() {
      _weekStart = newDate;
    });
    ref.read(selectedDateProvider.notifier).state = newDate;
  }

  /// Navigate to next week
  void _nextWeek() {
    final newDate = _weekStart.add(const Duration(days: 7));
    setState(() {
      _weekStart = newDate;
    });
    ref.read(selectedDateProvider.notifier).state = newDate;
  }

  /// Build header with day names
  Widget _buildDayHeader(List<EventModel> allEvents) {
    final theme = Theme.of(context);
    final List<Widget> dayHeaders = [
      // Time label space
      SizedBox(
        width: timeLabelWidth,
        height: dayHeaderHeight,
        child: Container(
          decoration: BoxDecoration(
            // THÊM decoration
            color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.5),
            // --- THÊM VIỀN PHẢI TẠI ĐÂY ---
            border: Border(
              right: BorderSide(
                color: theme.colorScheme.outlineVariant
                    .withValues(alpha: 0.2), // Màu viền mờ của hệ thống
                width: 1,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            l10n.hourLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
    ];

    // 7 days of the week
    for (int i = 0; i < 7; i++) {
      final dayDate = _weekStart.add(Duration(days: i));
      final isToday = _isSameDay(dayDate, DateTime.now());
      final isSelected = _isSameDay(dayDate, widget.selectedDate);

      // Get dominant color for this day (month view logic)
      final dominantColor = _getDominantColorForDay(dayDate, allEvents);

      // Determine text color based on dominant color or today status
      Color textColor;
      if (dominantColor != null) {
        textColor = dominantColor;
      } else {
        textColor = theme.colorScheme.onSurface;
      }

      dayHeaders.add(
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: isToday
                  ? theme.colorScheme.primary.withValues(alpha: 0.1)
                  : AppColors.getUniformBg(context),
              border: Border(
                right: BorderSide(
                  color:
                      theme.colorScheme.outlineVariant.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
            child: GestureDetector(
              onTap: () {
                if (!mounted) return; // ✅ Check nếu widget còn mounted

                // ✅ DOUBLE-TAP DETECTION: Check if same day was tapped
                final lastTapped = ref.read(weekViewLastTappedProvider);
                final isSameTap =
                    lastTapped != null && _isSameDay(lastTapped, dayDate);

                // ✅ Update last tapped date
                ref.read(weekViewLastTappedProvider.notifier).state = dayDate;

                // ✅ If same day tapped twice, set selectedDate again to trigger logic in calendar_page
                if (isSameTap) {
                  // Trigger a small delay then set to ensure listener detects it
                  Future.delayed(const Duration(milliseconds: 50), () {
                    if (!mounted) return; // ✅ Check again sau delay
                    ref.read(selectedDateProvider.notifier).state = dayDate;
                  });
                } else {
                  ref.read(selectedDateProvider.notifier).state = dayDate;
                }
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _getWeekdayName(dayDate.weekday, context),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isToday
                            ? AppColors.primary.withValues(alpha: 0.2)
                            : isSelected
                                ? AppColors.primary.withValues(alpha: 0.2)
                                : Colors.transparent,
                        border: isSelected
                            ? Border.all(
                                color: AppColors.primary,
                                width: 2,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${dayDate.day}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: dayHeaderHeight,
      color: theme.colorScheme.surface,
      child: Row(children: dayHeaders),
    );
  }

  String _getWeekdayName(int weekday, BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    // Tạo một ngày bất kỳ tương ứng với thứ đó để lấy tên
    final date = DateTime(2024, 1, weekday); // Ngày 1/1/2024 là Thứ 2
    return DateFormat.E(locale)
        .format(date); // Tự ra: T2, T3... hoặc Mon, Tue...
  }

  /// Check if two dates are the same day
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Build the week grid with time slots
  Widget _buildWeekGrid(List<EventModel> allEvents) {
    // Lọc sự kiện dài hạn (>= 24h) và sự kiện lưới (< 24h)
    final longTermEvents = allEvents
        .where((e) =>
            !e.isDeleted && e.endTime.difference(e.startTime).inHours >= 24)
        .toList();

    // Sự kiện bình thường hiển thị trên lưới giờ
    final gridEvents = allEvents
        .where((e) =>
            !e.isDeleted && e.endTime.difference(e.startTime).inHours < 24)
        .toList();
    return Expanded(
      child: Column(
        children: [
          // ✅ HEADER cố định
          _buildDayHeader(allEvents),

          if (longTermEvents.isNotEmpty) _buildLongTermHeader(longTermEvents),

          // ✅ Chỉ phần grid được scroll
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Stack(
                children: [
                  Row(
                    children: [
                      _buildTimeLabels(),
                      Expanded(
                        child: Row(
                          children: List.generate(7, (dayIndex) {
                            final dayDate =
                                _weekStart.add(Duration(days: dayIndex));

                            // Chỉ lấy các sự kiện giao thoa với ngày này
                            final dayEvents = gridEvents.where((e) {
                              final dayEnd =
                                  dayDate.add(const Duration(days: 1));
                              return e.startTime.isBefore(dayEnd) &&
                                  e.endTime.isAfter(dayDate);
                            }).toList();

                            return Expanded(
                              child: _buildDayColumn(dayDate, dayEvents),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),

                  NowIndicator(
                    isCurrentWeek: _isCurrentWeek(),
                    todayIndex: _getTodayIndexInWeek(),
                    hourNotifier: _currentHour,
                  ),
                  // Next week button overlay on footer slot
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: footerHeight,
                    child: Row(
                      // Sử dụng Row để phân chia Trái/Phải
                      children: [
                        // 1. Khoảng trống bên trái (Trùng độ rộng cột giờ)
                        const SizedBox(width: timeLabelWidth),

                        // 2. Vùng nút bấm (Chiếm trọn vùng lưới còn lại)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final nextWeekStart =
                                  _weekStart.add(const Duration(days: 7));
                              setState(() {
                                _weekStart = nextWeekStart;
                              });
                              ref.read(selectedDateProvider.notifier).state =
                                  nextWeekStart;

                              // Scroll to top of week (00:00)
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (_scrollController.hasClients) {
                                  _scrollController.jumpTo(0);
                                }
                              });
                            },
                            child: Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer
                                  .withValues(alpha: 0.4),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      l10n.nextWeek,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary
                                            .withValues(alpha: 0.45),
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

// 2️⃣ HÀM VẼ LINE DÀI HẠN DƯỚI HEADER
  Widget _buildLongTermHeader(List<EventModel> events) {
    final weekEnd = _weekStart.add(const Duration(days: 7));

    // Lọc những sự kiện có dính dáng đến tuần này
    final eventsInWeek = events
        .where((e) =>
            e.startTime.isBefore(weekEnd) && e.endTime.isAfter(_weekStart))
        .toList();

    if (eventsInWeek.isEmpty) return const SizedBox();

    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.getUniformBg(context),
      ),
      child: Row(
        children: [
          const SizedBox(width: timeLabelWidth), // Khớp với cột giờ
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                double columnWidth = constraints.maxWidth / 7;
                return Column(
                  children: eventsInWeek.map((event) {
                    // Tính toán vị trí bắt đầu và kết thúc trong 7 ngày
                    int startIdx =
                        event.startTime.difference(_weekStart).inDays;
                    if (startIdx < 0) startIdx = 0;

                    int endIdx = event.endTime.difference(_weekStart).inDays;
                    if (endIdx > 6) endIdx = 6;

                    // 🔥 BỌC GESTURE DETECTOR ĐỂ BẤM ĐƯỢC
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque, // Đảm bảo vùng bấm nhạy
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EventDetailPanel(
                              event: event,
                              isEditingExisting: true, // Mở chế độ chỉnh sửa
                              onClose: () => Navigator.pop(context),
                            ),
                          ),
                        );

                        if (result == "show_undo_snack" && context.mounted) {
                          EventUiActions.showUndoSnackBar(
                            context: context,
                            ref: ref,
                            event: event,
                            l10n: l10n,
                          );
                        }
                      },

                      child: Container(
                        margin: EdgeInsets.only(
                          top: 2,
                          left: startIdx * columnWidth + 4,
                          right: (6 - endIdx) * columnWidth + 4,
                        ),
                        height: 4, // Độ dày của line màu
                        decoration: BoxDecoration(
                          color: event.color.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Build time labels (00:00 - 23:00 + 00:00 footer)
  Widget _buildTimeLabels() {
    const double totalHeight = 24 * 60 * pixelsPerMinute;

    return ValueListenableBuilder<int>(
      valueListenable: _currentHour,
      builder: (_, nowHour, __) {
        final now = DateTime.now();
        final minutesNow = now.hour * 60 + now.minute;
        final theme = Theme.of(context);

        return SizedBox(
          width: timeLabelWidth,
          height: totalHeight + footerHeight + topTimePadding,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                width: timeLabelWidth,
                height: totalHeight + footerHeight + topTimePadding,
                child: Container(
                  decoration: BoxDecoration(
                    // THÊM decoration
                    color: theme.colorScheme.surfaceContainer
                        .withValues(alpha: 0.5),
                    // --- THÊM VIỀN PHẢI TẠI ĐÂY ---
                    border: Border(
                      right: BorderSide(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
              ...List.generate(24, (hour) {
                final top = topTimePadding + hour * 60 * pixelsPerMinute - 10;

                return Positioned(
                  top: top,
                  left: 0,
                  width: timeLabelWidth,
                  child: Center(
                    child: Text(
                      '${hour.toString().padLeft(2, '0')}:00',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                );
              }),
              if (_isCurrentWeek())
                Positioned(
                  top: topTimePadding + minutesNow * pixelsPerMinute - 10,
                  left: 0,
                  width: timeLabelWidth,
                  child: Center(
                    child: Text(
                      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: totalHeight + topTimePadding - 10,
                left: 0,
                width: timeLabelWidth,
                child: Center(
                  child: Text(
                    '00:00',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build a single day column
  Widget _buildDayColumn(DateTime dayDate, List<EventModel> dayEvents) {
    final isToday = _isSameDay(dayDate, DateTime.now());
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: Stack(
        children: [
          // Time slot grid (base container)
          Column(children: [
            Container(
              color: isToday
                  ? const Color.fromARGB(255, 123, 145, 233)
                      .withValues(alpha: 0.05) // nền nhẹ cho hôm nay
                  : Colors.transparent,
              child: Column(
                children: [
                  Container(
                    height: topTimePadding,
                    decoration: BoxDecoration(
                      color: AppColors.getUniformBg(context),
                      border: Border(
                        right: BorderSide(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.2),
                          width: 1,
                        ),
                        bottom: BorderSide(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                    ),
                  ),

                  ...List.generate(24, (hour) {
                    return Container(
                      height: 60 * pixelsPerMinute,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.2),
                            width: 1,
                          ),
                          right: BorderSide(
                            color: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                      ),
                      // Tap to create event
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          final startTime = DateTime(
                            dayDate.year,
                            dayDate.month,
                            dayDate.day,
                            hour,
                            0,
                          );
                          final endTime =
                              startTime.add(const Duration(hours: 1));

                          // Create new event and navigate to detail
                          final newEvent = EventModel(
                            id: DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            title: '',
                            startTime: startTime,
                            endTime: endTime,
                            color: AppColors.primary,
                            description: '',
                          );

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventDetailPanel(
                                event: newEvent,
                                onClose: () => Navigator.pop(context),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  // Footer slot
                ],
              ),
            ),
            Container(
              height: footerHeight,
            ),
          ]),

          // Events overlay
          ..._buildEventWidgets(dayDate, dayEvents),
        ],
      ),
    );
  }

  /// Build event widgets for the day
  List<Widget> _buildEventWidgets(DateTime dayDate, List<EventModel> events) {
    // dayStart: 00:00:00 của ngày đang vẽ
    final dayStart = DateTime(dayDate.year, dayDate.month, dayDate.day);
    // dayEnd: 00:00:00 của ngày hôm sau
    final dayEnd = dayStart.add(const Duration(days: 1));

    return events.map((event) {
      final localStart = event.startTime.toLocal();
      final localEnd = event.endTime.toLocal();

      // --- TÍNH TOÁN TỌA ĐỘ DỰA TRÊN KHOẢNG CÁCH THỜI GIAN (DIFFERENCE) ---

      // Tính số phút từ đầu ngày đến khi bắt đầu sự kiện (Clamped 0 -> 1440)
      // Nếu sự kiện bắt đầu từ hôm trước, startDiff sẽ âm -> clamp về 0
      final startDiff = localStart.difference(dayStart).inMinutes;
      final int startMin = startDiff.clamp(0, 1440);

      // Tính số phút từ đầu ngày đến khi kết thúc sự kiện (Clamped 0 -> 1440)
      // Nếu sự kiện kết thúc ở ngày mai, endDiff sẽ > 1440 -> clamp về 1440
      final endDiff = localEnd.difference(dayStart).inMinutes;
      final int endMin = endDiff.clamp(0, 1440);

      // Tính chiều cao dựa trên số phút thực tế hiển thị trong ngày này
      double boxHeight = (endMin - startMin) * pixelsPerMinute;

      // Tránh lỗi box quá nhỏ không thể nhấn (tối thiểu 15 phút)
      if (boxHeight < 10) boxHeight = 15;

      return Positioned(
        top: topTimePadding + (startMin * pixelsPerMinute),
        left: 2,
        right: 2,
        height: boxHeight,
        child: GestureDetector(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EventDetailPanel(
                  event: event,
                  isEditingExisting: true,
                  onClose: () => Navigator.pop(context),
                ),
              ),
            );

            if (!mounted) return;
            if (result == "show_undo_snack" && context.mounted) {
              EventUiActions.showUndoSnackBar(

                context: context,
                ref: ref,
                event: event,
                l10n: l10n,
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: event.color.withValues(alpha: 0.85),
              border: Border.all(
                color: event.color.withValues(alpha: 0.95),
                width: 0.5,
              ),
              borderRadius: BorderRadius.only(
                // Chỉ bo góc nếu sự kiện thực sự bắt đầu/kết thúc trong ngày này
                topLeft: localStart.isBefore(dayStart) ? Radius.zero : const Radius.circular(4),
                topRight: localStart.isBefore(dayStart) ? Radius.zero : const Radius.circular(4),
                bottomLeft: localEnd.isAfter(dayEnd) ? Radius.zero : const Radius.circular(4),
                bottomRight: localEnd.isAfter(dayEnd) ? Radius.zero : const Radius.circular(4),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (boxHeight > 30)
                  Text(
                    _formatTime(localStart),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                Expanded(
                  child: Text(
                    event.title.isEmpty ? l10n.noTitle : event.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: boxHeight < 25 ? 9 : 11,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }
  /// Format time to HH:MM
  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final allEventsAsync = ref.watch(eventsProvider);

    // 🔥 Listen to scroll to now trigger from today button
    ref.listen<DateTime?>(weekViewScrollToNowTriggerProvider, (prev, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) {
            _scrollToNow();
          }
        });
      }
    });

    return allEventsAsync.when(
      data: (allEvents) {
        return Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopHeader(),
            _buildWeekGrid(allEvents),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  /// Build top header with month/year and navigation buttons
  Widget _buildTopHeader() {
    return Container(
      height: topHeaderHeight,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.2),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          // Previous week button
          IconButton(
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
            onPressed: _previousWeek,
          ),

          // Month/Year text - centered
          Expanded(
            child: Center(
              child: Text(
                _getMonthYearHeader(context),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),

          // Next week button
          IconButton(
            icon: const Icon(Icons.chevron_right, color: AppColors.primary),
            onPressed: _nextWeek,
          ),
        ],
      ),
    );
  }
}
