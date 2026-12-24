import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../config/app_config.dart';
import '../providers/app_providers.dart';
import '../widgets/event_card.dart';
import '../widgets/day_view.dart';
import '../widgets/week_view.dart';
import 'event_detail_panel.dart';
import '../../data/models/event_model.dart';
import '../../l10n/app_localizations.dart';
import '../extensions/event_ui_extension.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({Key? key}) : super(key: key);

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  late PageController _dayPageController;
  final Key _dayViewKey = UniqueKey();

  CalendarFormat _calendarFormat = CalendarFormat.month;
  String _viewMode = 'month';

  late DateTime _anchorDate;
  static const int _initialPage = 10000;

  bool _ignorePageChange = false;

  @override
  void initState() {
    super.initState();

    _anchorDate = ref.read(selectedDateProvider);
    _dayPageController = PageController(initialPage: _initialPage);

    // 📅 Khởi tạo view mode từ provider synchronously (không flash)
    _viewMode = ref.read(calendarViewModeProvider);

    // 📅 Load từ SharedPreferences để cập nhật nếu có thay đổi
    ref.read(calendarViewModeProvider.notifier).loadViewMode();
  }

  Color? _getDominantColorForDay(
    DateTime day,
    List<EventModel> events,
  ) {
    final eventsInDay =
        events.where((e) => isSameDay(e.startTime, day)).toList();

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

  Widget _buildDayCell(
    DateTime day,
    DateTime selectedDate,
    List<EventModel> allEvents,
  ) {
    final isToday = isSameDay(day, DateTime.now());
    final isSelected = isSameDay(day, selectedDate);

    final theme = Theme.of(context);

    // 🔵 Lấy màu đại diện event
    final dominantColor = _getDominantColorForDay(day, allEvents);

    // 🎨 Màu text cuối cùng
    Color textColor;

    if (dominantColor != null) {
      textColor = dominantColor;
    } else {
      textColor = theme.colorScheme.onSurface; // 👈 chuẩn dark mode
    }

    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isToday
            ? AppColors.primary.withValues(alpha: 0.2)
            : Colors.transparent,
        shape: BoxShape.circle,
        border: isSelected
            ? Border.all(
                color: AppColors.primary,
                width: 2,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        '${day.day}',
        style: TextStyle(
          color: textColor,
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant CalendarPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    final selectedDate = ref.read(selectedDateProvider);

    // 👉 Đồng bộ anchorDate khi ngày thay đổi từ nơi khác
    if (!isSameDay(selectedDate, _anchorDate)) {
      _anchorDate = selectedDate;

      // 👉 Reset PageView về đúng vị trí trung tâm
      _dayPageController.jumpToPage(_initialPage);
    }
  }

  @override
  void dispose() {
    _dayPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // 👇 LẮNG NGHE WEEKVIEW DOUBLE-TAP DETECTION
    // Khi người dùng tap lần 2 vào cùng ngày trong weekview → chuyển sang dayview
    ref.listen<DateTime?>(weekViewLastTappedProvider, (prev, next) {
      if (next != null && _viewMode == 'week') {
        final selectedDate = ref.read(selectedDateProvider);
        if (isSameDay(next, selectedDate)) {
          setState(() => _viewMode = 'day');
        }
      }
    });

    // 👇 LẮNG NGHE NGÀY ĐƯỢC CHỌN
    ref.listen<DateTime>(selectedDateProvider, (prev, next) {
      if (prev != null) {
        // ✅ DOUBLE-TAP DETECTION: Nếu nhấp lần 2 vào cùng ngày → chuyển sang day view
        if (isSameDay(prev, next)) {
          setState(() => _viewMode = 'day');
          return;
        }

        // Nếu khác ngày → cập nhật bình thường
        _anchorDate = next;

        // ✅ CHỈ jump khi PageView đã tồn tại
        if (_dayPageController.hasClients) {
          _ignorePageChange = true;
          _dayPageController.jumpToPage(_initialPage);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            _ignorePageChange = false;
          });
        }
      } else {}
    });

    final selectedDate = ref.watch(selectedDateProvider);
    final eventsAsync = ref.watch(eventsProvider);
    final isQuickEditorOpen = ref.watch(quickEditorOpenProvider);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(l10n.calendar),
            flexibleSpace: AppColors.appBarGradient,
            centerTitle: true,
            actions: [
              // 🔵 TODAY BUTTON (viền trắng + hover + ripple)
              Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  splashColor: Colors.white.withValues(alpha: 0.3),
                  hoverColor: Colors.white.withValues(alpha: 0.15),
                  onTap: () {
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);

                    if (_viewMode == 'day') {
                      _ignorePageChange = true; // 🔒 KHÓA

                      ref.read(selectedDateProvider.notifier).state = today;
                      _anchorDate = today;

                      if (_dayPageController.hasClients) {
                        _dayPageController.jumpToPage(_initialPage);
                      }

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _ignorePageChange = false; // 🔓 MỞ
                      });

                      // 🆕 Trigger scroll to now (dù selectedDate có đổi hay không)
                      ref.read(scrollToNowTriggerProvider.notifier).state = now;
                    } else if (_viewMode == 'week') {
                      // Always navigate to current week
                      ref.read(selectedDateProvider.notifier).state = today;

                      // Trigger scroll to now after navigation
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        ref
                            .read(weekViewScrollToNowTriggerProvider.notifier)
                            .state = now;
                      });
                    } else if (_viewMode == 'month') {
                      // For month view, just set selected date to today
                      ref.read(selectedDateProvider.notifier).state = today;
                    }
                  },
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white, // 👈 VIỀN TRẮNG
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${DateTime.now().day}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              // 🔁 VIEW MODE BUTTON
              PopupMenuButton<String>(
                onSelected: (value) {
                  // 🔒 Only update if view is actually changing
                  if (_viewMode != value) {
                    // Đóng quicktab khi chuyển view
                    ref.read(quickEditorOpenProvider.notifier).state = false;
                    setState(() => _viewMode = value);
                    // 💾 Save view mode to SharedPreferences
                    ref
                        .read(calendarViewModeProvider.notifier)
                        .setViewMode(value);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'day',
                    child: Row(
                      children: [
                        Icon(
                          Icons.view_day,
                          size: 20,
                          color: _viewMode == 'day'
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.day,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: _viewMode == 'day'
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'week',
                    child: Row(
                      children: [
                        Icon(
                          Icons.view_week,
                          size: 20,
                          color: _viewMode == 'week'
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.week,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: _viewMode == 'week'
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'month',
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_view_month,
                          size: 20,
                          color: _viewMode == 'month'
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.month,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: _viewMode == 'month'
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(
                    Icons.view_agenda,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          // ================== BODY ==================
          body: Stack(
            children: [
              // ===== NẤC 1 + 2 =====
              _viewMode == 'day'
                  ? PageView.builder(
                      controller: _dayPageController,
                      physics:
                          const ClampingScrollPhysics(), // giống GG (không bounce)
                      onPageChanged: (index) {
                        if (_ignorePageChange) return; // ✅ CHẶN TẠI ĐÂY

                        final newDate = _anchorDate
                            .add(Duration(days: index - _initialPage));

                        ref.read(selectedDateProvider.notifier).state = newDate;
                        _anchorDate = newDate;
                      },
                      itemBuilder: (context, index) {
                        final date = _anchorDate
                            .add(Duration(days: index - _initialPage));
                        return DayView(key: _dayViewKey, selectedDate: date);
                      },
                    )
                  : _viewMode == 'week'
                      ? WeekView(selectedDate: selectedDate)
                      : Column(
                          children: [
                            // ===== TABLE CALENDAR =====
                            Container(
                              color: AppColors.primary.withValues(alpha: 0.05),
                              child: TableCalendar(
                                locale:
                                    Localizations.localeOf(context).toString(),
                                firstDay: DateTime.utc(2000),
                                lastDay: DateTime.utc(2100),
                                focusedDay: selectedDate,
                                calendarFormat: _calendarFormat,
                                selectedDayPredicate: (day) =>
                                    isSameDay(day, selectedDate),
                                onDaySelected: (selectedDay, focusedDay) {
                                  // ✅ Nếu nhấp lần 2 vào cùng ngày → chuyển sang day view
                                  if (isSameDay(selectedDay, selectedDate)) {
                                    setState(() => _viewMode = 'day');
                                  }
                                  ref
                                      .read(selectedDateProvider.notifier)
                                      .state = selectedDay;
                                },
                                onFormatChanged: (format) {
                                  setState(() => _calendarFormat = format);
                                },
                                headerStyle: const HeaderStyle(
                                  formatButtonVisible: false,
                                  titleCentered: true,
                                ),
                                calendarBuilders: CalendarBuilders(
                                  defaultBuilder: (context, day, focusedDay) {
                                    return eventsAsync.when(
                                      data: (allEvents) => _buildDayCell(
                                          day, selectedDate, allEvents),
                                      loading: () => const SizedBox.shrink(),
                                      error: (_, __) => const SizedBox.shrink(),
                                    );
                                  },
                                  todayBuilder: (context, day, focusedDay) {
                                    return eventsAsync.when(
                                      data: (allEvents) => _buildDayCell(
                                          day, selectedDate, allEvents),
                                      loading: () => const SizedBox.shrink(),
                                      error: (_, __) => const SizedBox.shrink(),
                                    );
                                  },
                                  selectedBuilder: (context, day, focusedDay) {
                                    return eventsAsync.when(
                                      data: (allEvents) => _buildDayCell(
                                          day, selectedDate, allEvents),
                                      loading: () => const SizedBox.shrink(),
                                      error: (_, __) => const SizedBox.shrink(),
                                    );
                                  },
                                ),
                              ),
                            ),

                            // ===== EVENTS LIST =====
                            Expanded(
                              child: eventsAsync.when(
                                data: (allEvents) {
                                  final events = allEvents
                                      .where((e) =>
                                          isSameDay(e.startTime, selectedDate))
                                      .toList();

                                  if (events.isEmpty) {
                                    return Center(
                                      child: Text(l10n.noEvents),
                                    );
                                  }

                                  return ListView.builder(
                                    itemCount: events.length,
                                    itemBuilder: (context, index) {
                                      final event = events[index];

                                      return EventCard(
                                        key:
                                            ValueKey(event.id), // 🔥 QUAN TRỌNG
                                        id: event.id,
                                        title: event.displayTitle(context),
                                        startTime: event.startTime,
                                        endTime: event.endTime,
                                        color: event.color,
                                        onTap: () async {
                                          // 1. Cập nhật provider để báo là đang mở chi tiết (Dùng để ẩn Bottom Nav nếu cần)
                                          ref
                                              .read(
                                                  calendarDetailPanelOpenProvider
                                                      .notifier)
                                              .state = true;

                                          // 2. Mở màn hình chi tiết bằng Navigator
                                          final result = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => EventDetailPanel(
                                                event:
                                                    event, // Truyền sự kiện hiện tại vào để chỉnh sửa
                                                isEditingExisting: true,
                                                onClose: () => Navigator.pop(
                                                    context,
                                                    false), // Đóng và trả về false
                                              ),
                                            ),
                                          );

                                          // 3. Sau khi đóng màn hình chi tiết và quay lại CalendarPage:
                                          // Đặt lại provider là false để hiện lại thanh Bottom Navigation
                                          ref
                                              .read(
                                                  calendarDetailPanelOpenProvider
                                                      .notifier)
                                              .state = false;
                                          if (result == "show_undo_snack" &&
                                              context.mounted) {
                                            // Gọi hàm static đã định nghĩa trong EventDetailPanel
                                            EventUiActions.showUndoSnackBar(
                                              context: context,
                                              ref: ref,
                                              event: event,
                                              l10n:
                                                  AppLocalizations.of(context)!,
                                            );
                                          }
                                        },
                                        onDelete: () {
                                          ref
                                              .read(eventsProvider.notifier)
                                              .deleteEvent(event.id);
                                        },
                                      );
                                    },
                                  );
                                },
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (err, st) => Center(
                                  child: Text('${l10n.error}: $err'),
                                ),
                              ),
                            ),
                          ],
                        ),
            ],
          ),
          floatingActionButton: (isQuickEditorOpen)
              ? null // 👈 đang mở tab hoặc chi tiết → ẨN nút +
              : FloatingActionButton(
                  onPressed: () async {
                    // 1. Chuẩn bị dữ liệu mới
                    final now = DateTime.now();
                    final startTime = DateTime(selectedDate.year,
                        selectedDate.month, selectedDate.day, now.hour);

                    // 2. Dùng Navigator để mở màn hình mới
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EventDetailPanel(
                          event: null, // Tạo mới
                          defaultDate: startTime,
                          onClose: () => Navigator.pop(context),
                        ),
                      ),
                    );

                    // 3. Nếu cần làm gì đó sau khi lưu thành công
                    if (result == true) {
                      // Refresh dữ liệu nếu cần
                    }
                  },
                  child: const Icon(Icons.add),
                ),
        ),
      ],
    );
  }
}
