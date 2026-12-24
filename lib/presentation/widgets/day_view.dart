import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../config/app_config.dart';
import '../../data/models/event_model.dart';
import '../providers/app_providers.dart';
import '../pages/event_detail_panel.dart';
import '../widgets/quick_event_editor.dart';
import '../../l10n/app_localizations.dart'; 
import '../../domain/entities/event.dart';
import '../extensions/event_ui_extension.dart';
import '../providers/auth_providers.dart'; 
import '../../data/services/sync_service.dart';
import '../../utils/app_logger.dart';


class DayView extends ConsumerStatefulWidget {
  final DateTime selectedDate;

  const DayView({
    super.key,
    required this.selectedDate,
  });

  @override
  ConsumerState<DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<DayView> {
  // ===== CONFIG =====
  static const int slotMinutes = 30;
  static const double pixelsPerMinute = 2.0;
  static const double timeLabelWidth = 60;
  static const double emotionSectionHeight = 60; // 👈 NEW

  double _editorHeight = 0;

  static const double _quickHeight = 180;
  static const double _fullHeightFactor = 1.0;
  static const double _handleHeight = 60; // 👈 chỉ còn ngăn kéo

  double? _dragStartDy;
  DateTime? _dragStartTime;
  DateTime? _dragEndTime;
  EventModel? _activeEvent; // 👈 event đã tồn tại, KHÔNG vẽ box
  double? _resizeStartDy;
  DateTime? _resizeStartTime;
  DateTime? _resizeEndTime;
  DateTime? _draftForDate;
  double _lastSnapHeight = _handleHeight;
  double _quickTabHeightBeforeDetail = _handleHeight; // 👈 Lưu height trước khi mở detail
  final List<EventModel> _undoStack = [];
  final List<EventModel> _redoStack = [];
  late AppLocalizations l10n;
  late final ScrollController _scrollController;
  static const int _minDurationMinutes = 15;
  Timer? _saveDebounce;
  EventModel? _draftEvent;
  
  // 👇 State cho ngày + cảm xúc
  late TextEditingController _dayNameController;
  String _selectedEmotion = '☻'; // Default emoji
  bool _isLongTermExpanded = true; // Mặc định là mở

  String _formatLongTermDate(DateTime start, DateTime end) {
  return "(${start.day}/${start.month} - ${end.day}/${end.month})";
}

  // Helper định dạng giờ có kèm ngày nếu khác ngày
String _formatEventTime(DateTime start, DateTime end) {
  String startStr = "${start.hour}:${start.minute.toString().padLeft(2, '0')}";
  String endStr = "${end.hour}:${end.minute.toString().padLeft(2, '0')}";
  
  if (start.day != end.day || start.month != end.month) {
    startStr += " (${start.day}/${start.month})";
    endStr += " (${end.day}/${end.month})";
  }
  return "$startStr - $endStr";
}
  
  bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;
}

bool _isSamePosition(EventModel a, EventModel b) {
  return a.startTime == b.startTime &&
         a.endTime == b.endTime;
}

// Thêm hàm này vào trong _DayViewState
void _handleDetailPanelResult(dynamic result, EventModel? event) {
  if (result == null) return;

  if (result == "show_undo_snack" && event != null) {
    // 1. Hiển thị SnackBar hoàn tác
    EventUiActions.showUndoSnackBar(
      context: context,
      ref: ref,
      event: event,
      l10n: l10n,
    );
    
    // 2. Đóng panel soạn thảo nhanh nếu đang mở
    ref.read(quickEditorOpenProvider.notifier).state = false;
    setState(() {
      _draftEvent = null;
      _activeEvent = null;
      _editorHeight = 0;
    });
  } else if (result == true) {
    // Trường hợp bấm Save thành công
    ref.read(quickEditorOpenProvider.notifier).state = false;
    setState(() {
      _draftEvent = null;
      _activeEvent = null;
      _editorHeight = 0;
    });
  } else if (result == false) {
    // Trường hợp bấm X (Close) - quay lại quick tab
    setState(() {
      _editorHeight = _quickTabHeightBeforeDetail;
      _lastSnapHeight = _quickTabHeightBeforeDetail;
    });
  }
}

void _undoEdit() {
  if (_undoStack.isEmpty) return;

  setState(() {
    _redoStack.add(_draftEvent!);
    _draftEvent = _undoStack.removeLast();
    
    // 🎯 PHỤC HỒI NGÀY CŨ KHI UNDO (nếu event bị di chuyển sang ngày khác)
    _draftForDate = _draftEvent!.startTime;
    
    // 🎯 NẾU NGÀY KHÁC HIỆN TẠI, TỰ ĐỘNG NAVIGATE
    if (!isSameDay(_draftForDate!, widget.selectedDate)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(selectedDateProvider.notifier).state = _draftForDate!;
      });
    }
  });
}

void _redoEdit() {
  if (_redoStack.isEmpty) return;

  setState(() {
    _undoStack.add(_draftEvent!);
    _draftEvent = _redoStack.removeLast();
    
    // 🎯 PHỤC HỒI NGÀY MỚI KHI REDO (nếu event bị di chuyển sang ngày khác)
    _draftForDate = _draftEvent!.startTime;
    
    // 🎯 NẾU NGÀY KHÁC HIỆN TẠI, TỰ ĐỘNG NAVIGATE
    if (!isSameDay(_draftForDate!, widget.selectedDate)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(selectedDateProvider.notifier).state = _draftForDate!;
      });
    }
  });
}

@override
void didUpdateWidget(covariant DayView oldWidget) {
  super.didUpdateWidget(oldWidget);

  if (oldWidget.selectedDate != widget.selectedDate) {
    // Save day info before switching date
    _saveDayInfo(oldWidget.selectedDate);

    setState(() {
      // ✅ Ẩn box trên lưới
      _editorHeight = _handleHeight; // hoặc giữ nguyên nếu bạn muốn
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return; // ✅ BẮT BUỘC

      // Load day info for new date
      _loadDayInfo();

      // ✅ Luôn giữ offset cũ (không scroll khi kéo trái/phải)
      // Scroll to now chỉ được handle bởi trigger từ today button
      final offset = ref.read(dayViewScrollOffsetProvider);
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(
          offset.clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          ),
        );
      }
    });
  }
}


  DateTime _nowOnSelectedDate() {
    final now = DateTime.now();
    return DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
      now.hour,
      now.minute,
    );
  }

void _scrollToEvent(EventModel event) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;

    _scrollToTime(event.startTime);
  });
}

  // ✅ Luôn cập nhật scrollFn mới nhất trong build
  void _updateScrollToNowProvider() {
    ref.read(dayViewScrollToNowProvider.notifier).state = () {
      _scrollToTime(_nowOnSelectedDate());
    };
  }

  void _scrollToTime(DateTime time) {
  if (!_scrollController.hasClients) return;

  final minutes = time.hour * 60 + time.minute;
  final screenHeight = MediaQuery.of(context).size.height;

  // 📏 Chiều cao các phần cố định
  double headerHeight = 56.0;        // Header ngày tháng
  double emotionHeight = emotionSectionHeight; // 60.0
  
  // 🔥 TÍNH TOÁN CHIỀU CAO PHẦN DÀI HẠN
  double longTermHeight = 0;
  
  // Lấy danh sách sự kiện dài hạn từ logic build của bạn
  final allEvents = ref.read(eventsProvider).value ?? [];
  final longTermCount = allEvents.where((e) => 
      e.startTime.isBefore(widget.selectedDate.add(const Duration(days: 1))) && 
      e.endTime.isAfter(widget.selectedDate) &&
      e.endTime.difference(e.startTime).inHours >= 24
  ).length;

  if (longTermCount > 0) {
    // Vì chúng ta đã đóng nó lại khi bấm vào lưới, 
    // nên chiều cao của nó lúc này là chiều cao của thanh "Thu gọn"
    longTermHeight = 120.0; 
  }

  // Tổng diện tích bị chiếm bởi các thành phần cố định (gồm cả Editor đang mở)
  final occupiedHeight = headerHeight + emotionHeight + _editorHeight + longTermHeight;
  
  // Không gian thực tế còn lại để nhìn thấy lưới giờ
  final visibleHeight = screenHeight - occupiedHeight;

  // Tính toán vị trí cuộn sao cho sự kiện nằm ở khoảng 35% từ trên xuống trong vùng nhìn thấy
  double offset = (minutes * pixelsPerMinute) - (visibleHeight * 0.35);

  offset = offset.clamp(0.0, _scrollController.position.maxScrollExtent);

  _scrollController.animateTo(
    offset,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );
}

  Widget _buildEditorPanel() {
  final event = _draftEvent ?? _activeEvent;
  if (event == null) return const SizedBox();

  final fullHeight =
      MediaQuery.of(context).size.height * _fullHeightFactor;

  return GestureDetector(
    onVerticalDragUpdate: (d) {
      setState(() {
        _editorHeight -= d.delta.dy;
        _editorHeight =
            _editorHeight.clamp(_handleHeight, fullHeight);

      });
    },
    onVerticalDragEnd: (_) async {
      final screenHeight = MediaQuery.of(context).size.height;
      final fullHeight = screenHeight * _fullHeightFactor;

      const snapToHandle = (_handleHeight + _quickHeight) / 2;
      final snapToQuick = (_quickHeight + fullHeight) / 2;

      // ✅ SNAP + LƯU NẤC
      setState(() {
        if (_editorHeight > snapToQuick) {
          _quickTabHeightBeforeDetail = _lastSnapHeight; // 👈 Lưu nấc trước khi fullHeight
          _editorHeight = fullHeight;
          _lastSnapHeight = fullHeight;
        } else if (_editorHeight > snapToHandle) {
          _editorHeight = _quickHeight;
          _lastSnapHeight = _quickHeight;
        } else {
          _editorHeight = _handleHeight;
          _lastSnapHeight = _handleHeight;
        }
      });

      // ✅ CHỈ mở detail khi FULL
      if (_lastSnapHeight == fullHeight && _draftEvent != null) {
        final event = _draftEvent!;
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailPanel(
              event: _draftEvent, // Truyền _draftEvent để preserve data từ quicktab
              defaultDate: event.startTime,
              isEditingExisting: _activeEvent != null, // Biết đang edit event cũ hay tạo mới
              onClose: () {
                Navigator.pop(context, false); // Return false to collapse to quick tab
              },
            ),
          ),
        );

        _handleDetailPanelResult(result, _draftEvent ?? _activeEvent); // Sử dụng hàm chung

        // If detail panel returns false (X clicked), restore previous quick tab height
        if (result == false) {
          setState(() {
            _editorHeight = _quickTabHeightBeforeDetail;
            _lastSnapHeight = _quickTabHeightBeforeDetail;
          });
        } else if (result == true) {
          // Save clicked - close quicktab entirely
          ref.read(quickEditorOpenProvider.notifier).state = false;
          setState(() {
            _draftEvent = null;
            _activeEvent = null;
            _editorHeight = _handleHeight;
            _lastSnapHeight = _handleHeight;
          });
        }
      }
    },
    child: QuickEventEditor(
      event: event,
      height: _editorHeight,
      scrollController: ScrollController(),
      onCancel: () {
        ref.read(quickEditorOpenProvider.notifier).state = false;

        setState(() {
          _draftEvent = null;
          _activeEvent = null;
          _undoStack.clear();
          _redoStack.clear();
          _editorHeight = 0;
        });
      },
      onTextChanged: (updatedEvent) {
        // Update _draftEvent with new title/description from quicktab
        setState(() {
          _draftEvent = updatedEvent;
        });
      },
      onSave: (e) {
        final notifier = ref.read(eventsProvider.notifier);
      
        if (_activeEvent != null) {
          notifier.updateEvent(e); // ✅ SỬA BOX CŨ
        } else {
          notifier.addEvent(e);    // ✅ TẠO BOX MỚI
        }

        ref.read(activeEventProvider.notifier).state = null;
        ref.read(draftEventProvider.notifier).state = null;
        ref.read(quickEditorOpenProvider.notifier).state = false;

        setState(() {
          _draftEvent = null;
          _activeEvent = null;
          _editorHeight = 0;
        });
      },
      // 🗑️ DELETE + CONFIRM
       onDelete: _activeEvent == null
    ? null
    : () async {
        // 1. Lưu lại event đang định xóa để truyền vào SnackBar
        final eventToDelete = _activeEvent!;

        // 2. Hiện Dialog hỏi xác nhận và thực hiện xóa tạm
        final bool isDeleted = await EventUiActions.handleSoftDelete(
          context: context,
          ref: ref,
          event: eventToDelete,
          l10n: l10n,
        );

        // 3. Nếu người dùng thực sự chọn "Xóa"
        if (isDeleted) {
          // HIỆN SNACKBAR NGAY LẬP TỨC
          if (context.mounted) {
            EventUiActions.showUndoSnackBar(
              context: context,
              ref: ref,
              event: eventToDelete,
              l10n: l10n,
            );
          }

          // DỌN DẸP UI: Đóng thanh soạn thảo nhanh
          ref.read(quickEditorOpenProvider.notifier).state = false;
          setState(() {
            _activeEvent = null;
            _draftEvent = null;
            _editorHeight = 0;
            _lastSnapHeight = _handleHeight; // Reset nấc kéo về mặc định
          });
        }
      },
        onUndo: _undoEdit,
        onRedo: _redoEdit,
        onDragHandleTap: () async {
          final fullHeight = MediaQuery.of(context).size.height * _fullHeightFactor;
          setState(() {
            _quickTabHeightBeforeDetail = _lastSnapHeight;
            _editorHeight = fullHeight;
            _lastSnapHeight = fullHeight;
          });

          // Delay to allow rebuild before opening detail panel
          await Future.delayed(const Duration(milliseconds: 100));

          // Open detail panel if draft event exists
          if (_draftEvent != null) {
            final event = _draftEvent!;
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EventDetailPanel(
                  event: _draftEvent,
                  defaultDate: event.startTime,
                  isEditingExisting: _activeEvent != null,
                  onClose: () {
                    Navigator.pop(context, false);
                  },
                ),
              ),
            );
            _handleDetailPanelResult(result, _draftEvent);
            // Handle detail panel result
            if (result == false) {
              setState(() {
                _editorHeight = _quickTabHeightBeforeDetail;
                _lastSnapHeight = _quickTabHeightBeforeDetail;
              });
            } else if (result == true) {
              ref.read(quickEditorOpenProvider.notifier).state = false;
              setState(() {
                _draftEvent = null;
                _activeEvent = null;
                _editorHeight = 0;
              });
            }
          }
        },
        canUndo: _undoStack.isNotEmpty,
        canRedo: _redoStack.isNotEmpty,
    ),
  );
}


  @override
void initState() {
  super.initState();

  _scrollController = ScrollController();
  _dayNameController = TextEditingController();

  _scrollController.addListener(() {
    if (!mounted) return;
    ref.read(dayViewScrollOffsetProvider.notifier).state =
        _scrollController.offset;
  });

  WidgetsBinding.instance.addPostFrameCallback((_) async {
  if (!mounted) return;

  final user = await ref.read(currentUserProvider.future);

  final userId = user?.uid;

  if (userId != null) {
    try {
      final syncService = SyncService();
      await syncService.syncPendingDayInfo(userId);
    } catch (e) {
      AppLogger.error('Retry sync failed', e);
    }
  }

  _updateScrollToNowProvider();
  await _loadDayInfo();
  ref.read(recentEmojisProvider.notifier).loadEmojis();
});
}

@override
void dispose() {
  // ✅ HỦY TIMER NGAY LẬP TỨC
  _saveDebounce?.cancel(); 
  
  // Thực hiện lưu lần cuối (Hàm này đã có check mounted nên sẽ không gây lỗi)
  _saveDayInfo(widget.selectedDate);
  
  // Giải phóng các tài nguyên khác
  _dayNameController.dispose();
  _scrollController.dispose();
  super.dispose();
}

 Future<void> _loadDayInfo() async {
  try {
    final user = await ref.read(currentUserProvider.future);
    final userId = user?.uid;
    Map<String, dynamic>? localData;
    Map<String, dynamic>? cloudData;

    final localDataSource =
        await ref.read(localDataSourceProvider);

    localData =
        await localDataSource.getDayInfo(widget.selectedDate);

    if (mounted && localData != null) {
      setState(() {
        _dayNameController.text = localData?['dayName'] ?? '';
        _selectedEmotion = localData?['emotion'] ?? '☻';
      });
    }

    // 🔥 LOAD CLOUD SAU (override nếu có)
    if (userId != null) {
      final syncService = SyncService();

      cloudData = await syncService.downloadDayInfoFromCloud(
        userId,
        widget.selectedDate,
      );

      if (mounted && cloudData != null) {
        setState(() {
          _dayNameController.text = cloudData?['dayName'] ?? '';
          _selectedEmotion = cloudData?['emotion'] ?? '☻';
        });

        // 🔥 SYNC NGƯỢC VỀ LOCAL
        await localDataSource.saveDayInfo(
          widget.selectedDate,
          cloudData['dayName'] ?? '',
          cloudData['emotion'] ?? '☻',
        );
      }
    }
  } catch (e) {
    AppLogger.error('Error loading day info', e);
  }
}

Future<void> _saveDayInfo(DateTime date) async {
  // 1. Lấy dữ liệu tức thì
  final String nameToSave = _dayNameController.text;
  final String emotionToSave = _selectedEmotion;

  if (!mounted) return;

  try {
    // 2. Lưu Local (Cực nhanh, nên làm ngay)
    final localDataSource = await ref.read(localDataSourceProvider);
    await localDataSource.saveDayInfo(date, nameToSave, emotionToSave);

    // 3. Sync Cloud - Đưa vào một hàm riêng và không đợi nó (non-blocking)
    // Hoặc kiểm tra kĩ userId
    _syncToCloudInBackground(date, nameToSave, emotionToSave);

  } catch (e) {
    AppLogger.error('Error saving locally', e);
  }
}

// Hàm bổ trợ để sync mà không làm treo UI
void _syncToCloudInBackground(DateTime date, String name, String emotion) async {
  try {
    final user = await ref.read(currentUserProvider.future);
    final userId = user?.uid;
    if (userId != null) {
      final syncService = SyncService();
      await syncService.syncDayInfoToCloud(userId, date, name, emotion);
    }
  } catch (e) {
    AppLogger.error('Cloud sync failed in background', e);
  }
}

  void _addRecentEmoji(String emoji) {
    ref.read(recentEmojisProvider.notifier).addEmoji(emoji);
  }

  void _showEmojiPicker(BuildContext context) {
    const allEmojis = [
      // Cảm xúc vui
      '😀', '😃', '😄', '😁', '😆', '😅', '🤣', '😂',
      // Cảm xúc yêu thích
      '🥰', '😍', '🤩', '😘', '😗', '😚', '😙',
      // Cảm xúc buồn/lo lắng
      '🙁', '☹️', '😲', '😞', '😖', '😢', '😭', '😱',
      // Cảm xúc tức giận
      '😠', '😡', '🤬', '😤',
      // Cảm xúc khác
      '😏', '😒', '😑', '😐', '😶', '🤐', '😴', '😪',
      '😷', '🤓', '🤑', '🤠',
      // Tay
      '👋', '🤚', '🖐️', '✋', '🖖', '👌', '🤌', '🤏',
      '✌️', '🤞', '🫰', '🤟', '🤘', '🤙', '💪', '👍',
      '👎', '👊', '✊', '👏', '🙌', '👐', '🤲', '🤝',
      // Trái tim
      '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '🤍',
      '🤎', '💔', '💕', '💞', '💓', '💗', '💖',
      // Con vật
      '😺', '😸', '😹', '😻', '😼', '😽', '🙀', '😿',
      '😾', '🐶', '🐱', '🐭', '🐹', '🐰', '🦊',
      '🐻', '🐼', '🐨', '🐯', '🦁', '🐮', '🐷',
      '🐸', '🐵', '🐔', '🐧', '🐦', '🐤', '🦆', '🦅',
      // Đặc biệt
      '⭐', '✨', '🌟', '💫', '🔥', '👑', '💎', '🎉',
      '🎊', '🎈', '☀️', '🌙', '⚡', '💥', '❄️', '☔',
      '🎭', '🎪', '🎨', '🎬', '🎤', '🎧', '🎮', '🎯',
    ];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.selectEmotion),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              // Recent emojis header
              if (ref.watch(recentEmojisProvider).isNotEmpty) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.recentEmotions, style: TextStyle(fontSize: 13, color: Colors.blue.shade900, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 100,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                          ),
                          itemCount: ref.watch(recentEmojisProvider).length,
                          itemBuilder: (context, index) {
                            final emoji = ref.watch(recentEmojisProvider)[index];
                            return GestureDetector(
                              onTap: () {
                                setState(() => _selectedEmotion = emoji);
                                _addRecentEmoji(emoji);
                                _saveDayInfo(widget.selectedDate);
                                Navigator.pop(context);
                              },
                              child: Center(
                                child: Text(emoji, style: const TextStyle(fontSize: 24)),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(color: Colors.grey.shade300, thickness: 1),
                const SizedBox(height: 12),
              ],
              // All emojis
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: allEmojis.length,
                  itemBuilder: (context, index) {
                    final emoji = allEmojis[index];
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedEmotion = emoji);
                        _addRecentEmoji(emoji);
                        _saveDayInfo(widget.selectedDate);
                        Navigator.pop(context);
                      },
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 22)),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

String _formatDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();

  return DateFormat.yMMMMEEEEd(locale).format(date);
}

 void _createDraft(DateTime start) {
  ref.read(quickEditorOpenProvider.notifier).state = true;

  setState(() {
    _isLongTermExpanded = false;
    _draftForDate = widget.selectedDate;
    
    // 🔒 Giới hạn: endTime không được vượt quá 00:00 ngày tiếp theo
    final dayEnd = DateTime(
    widget.selectedDate.year,
    widget.selectedDate.month,
    widget.selectedDate.day,
  ).add(const Duration(days: 1));
    
    if (_draftEvent != null) {
      // 🎯 THÊM UNDO TRACKING KHI DI CHUYỂN EVENT VÀ CLICK TRÊN LƯỚI GIỜ
      _undoStack.add(_draftEvent!);
      _redoStack.clear();
      
      // ✅ GIỮ draft cũ, chỉ update thời gian + ngày
      final duration =
          _draftEvent!.endTime.difference(_draftEvent!.startTime);

      var newEnd = start.add(duration);
      
      // 🔒 Nếu endTime vượt quá 00:00, giới hạn lại
      if (newEnd.isAfter(dayEnd)) {
        newEnd = dayEnd;
      }

      _draftEvent = _draftEvent!.copyWith(
        startTime: start,
        endTime: newEnd,
      );
    } else {
      // ✅ CHỈ tạo mới khi chưa có draft
      // 🎯 CLEAR UNDO STACK KHI TẠO MỚI (không có state cũ để undo)
      _undoStack.clear();
      _redoStack.clear();
      
      var newEnd = start.add(const Duration(hours: 1));
      
      // 🔒 Nếu endTime vượt quá 00:00, giới hạn lại
      if (newEnd.isAfter(dayEnd)) {
        newEnd = dayEnd;
      }
      
      _draftEvent = EventModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: '',
        description: '',
        startTime: start,
        endTime: newEnd,
        color: AppColors.primary,
        tags: const [],
        category: EventCategory.other,
        background: null,
        opacity: 0.5,
        reminders: [
          {'value': 0, 'unit': ReminderUnit.atStart.index} 
        ], 
      );
    }

  _editorHeight =_lastSnapHeight == _handleHeight
        ? _quickHeight
        : _lastSnapHeight;
  });

  // ✅ scroll không bị che bởi quick tab
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _scrollToTime(start);
  });
}


@override
Widget build(BuildContext context) {
  l10n = AppLocalizations.of(context)!;
  final theme = Theme.of(context); 
  
  // 🔥 Lắng nghe trigger collapse từ calendar_page
  ref.listen<DateTime?>(quickTabCollapseTriggerProvider, (prev, next) {
    if (next != null) {
      // ✅ Collapse luôn luôn khi trigger được gọi (dù quicktab mở hay không)
      if (_draftEvent != null || _activeEvent != null) {
        setState(() {
          _editorHeight = _handleHeight;
          _lastSnapHeight = _handleHeight;
        });
      } else {
        // 👉 Nếu không có event mở nhưng trigger vẫn được gọi, đặt lại về mặc định
        // để chuẩn bị cho event tiếp theo
        setState(() {
          _lastSnapHeight = _handleHeight;
        });
      }
    }
  });

  // 🔥 Lắng nghe trigger scroll to now từ today button
  ref.listen<DateTime?>(scrollToNowTriggerProvider, (prev, next) {
    if (next != null) {
      setState(() {
        _isLongTermExpanded = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToTime(_nowOnSelectedDate());
      });
    }
  });
  
      // Luôn cập nhật scrollFn mới nhất mỗi lần build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _updateScrollToNowProvider();
      });

  final dayStart = DateTime(widget.selectedDate.year, widget.selectedDate.month, widget.selectedDate.day);
  final dayEnd = dayStart.add(const Duration(days: 1));
  final allEventsAsync = ref.watch(eventsProvider);

   final allEventsInDay = allEventsAsync.maybeWhen(
    data: (allEvents) => allEvents.where((e) {
      if (e.isDeleted) return false; // Nếu đã bị xóa tạm thì bỏ qua không vẽ
      return e.startTime.isBefore(dayEnd) && e.endTime.isAfter(dayStart);
    }).toList().cast<EventModel>(),
    orElse: () => <EventModel>[],
  );

// 🚩 Nhóm 1: Sự kiện dài >= 24h
  final longTermEvents = allEventsInDay.where((e) => 
      e.endTime.difference(e.startTime).inHours >= 24).toList();

  // 🚩 Nhóm 2: Sự kiện bình thường < 24h (vẽ trên lưới giờ)
  final gridEvents = allEventsInDay.where((e) => 
      e.endTime.difference(e.startTime).inHours < 24).toList();


  return Column(
    mainAxisSize: MainAxisSize.max,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // ===== HEADER =====
      Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.2),
              width: 1.0,
            ),
          ),
        ),
        child: Row(
          children: [
            // 🔵 NÚT TRÁI - ngày trước
            IconButton(
              icon: const Icon(Icons.chevron_left, color: AppColors.primary),
              onPressed: () {
                final prevDate = widget.selectedDate.subtract(const Duration(days: 1));
                ref.read(selectedDateProvider.notifier).state = prevDate;
              },
            ),
            
            // 📅 NGÀY THÁNG NĂM
            Expanded(
              child: Center(
                child: Text(
                  _formatDate(context, widget.selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            
            // 🔵 NÚT PHẢI - ngày sau
            IconButton(
              icon: const Icon(Icons.chevron_right, color: AppColors.primary),
              onPressed: () {
                final nextDate = widget.selectedDate.add(const Duration(days: 1));
                ref.read(selectedDateProvider.notifier).state = nextDate;
              },
            ),
          ],
        ),
      ),

      // ===== EMOTION SECTION (FIXED - NOT SCROLLABLE) =====
      SizedBox(
        height: emotionSectionHeight,
        child: _buildEmotionSection(),
      ),

       // 🔥 THÊM: Khu vực sự kiện dài hạn (All-day)
      if (longTermEvents.isNotEmpty)
        _buildLongTermSection(longTermEvents),

      // ===== DAY GRID (EXPANDED - SCROLLABLE) =====
      Expanded(
        child: Stack(
          children: [
            // 1️⃣ CALENDAR CONTENT (SCROLLABLE)
            SingleChildScrollView(
              controller: _scrollController,
              child: Stack(
                children: [
                  Column(children: _buildTimeGrid()),
                  Positioned(
                    top: 0,
                    left: 0,
                    bottom: 0,
                    width: timeLabelWidth,
                    child: Container(
                    color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.5),
                  ),
                  ),
                  ..._buildHourLabels(),
                  ..._buildEventWidgets(gridEvents),
                  NowIndicator(
                    selectedDate: widget.selectedDate,
                    pixelsPerMinute: pixelsPerMinute,
                    timeLabelWidth: timeLabelWidth,
                  ),
                  NowTimeLabel(
                    selectedDate: widget.selectedDate,
                    pixelsPerMinute: pixelsPerMinute,
                    timeLabelWidth: timeLabelWidth,
                  ),
                  if (_draftEvent != null &&
                    _draftForDate != null &&
                    isSameDay(_draftForDate!, widget.selectedDate))
                  _buildDraftEventWidget(),
                ],
              ),
            ),
          ],
        ),
      ),

      // 2️⃣ QUICK / FULL EDITOR PANEL (BELOW GRID - NOT OVERLAY) ⬇️ GOOGLE CALENDAR STYLE
      if (_draftEvent != null || _activeEvent != null)
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        height: _editorHeight,
        child: _buildEditorPanel(),
      ),
    ],
  );
  }

  // ===== GRID =====
  List<Widget> _buildTimeGrid() {
    final List<Widget> slots = [];
    const slotHeight = slotMinutes * pixelsPerMinute;
    final theme = Theme.of(context);

    // 🆕 ADD 10PX PADDING ABOVE 00:00 (top padding slot)
     slots.add(
      SizedBox(
        height: 10,
        child: Row(
          children: [
            // 1. Phần cột giờ (Bên trái): Để trống để hiện màu nền từ lớp dưới (Positioned)
            const SizedBox(width: timeLabelWidth), 

            // 2. Phần lưới (Bên phải): Tô màu ở đây
            Expanded(
              child: Container(
               
                color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.5), 
              ),
            ),
          ],
        ),
      ),
    );

    for (int hour = 0; hour < 24; hour++) {
      for (int minute = 0; minute < 60; minute += slotMinutes) {
        final start = DateTime(
          widget.selectedDate.year,
          widget.selectedDate.month,
          widget.selectedDate.day,
          hour,
          minute,
        );

        slots.add(
          SizedBox(
            height: slotHeight,
            child: Row(
              children: [
                const SizedBox(width: timeLabelWidth),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _createDraft(start),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    // 🆕 TRAILING FOOTER SECTION - Ngày mới (Căn giữa vùng lưới)
    slots.add(
      SizedBox(
        height: emotionSectionHeight,
        child: Row( // Sử dụng Row để phân chia 2 phần trái/phải
          children: [
            // 1. Phần bên trái (Cùng độ rộng với cột giờ)
            Container(
              width: timeLabelWidth,
              // Đảm bảo màu nền trùng khớp với cột giờ để tạo sự liền mạch
              color: Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: 0.3),
            ),

            // 2. Phần bên phải (Vùng lưới - Chứa nút bấm)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final nextDate = widget.selectedDate.add(const Duration(days: 1));
                  ref.read(selectedDateProvider.notifier).state = nextDate;
                  
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scrollController.hasClients) {
                      _scrollController.jumpTo(0);
                    }
                  });
                },
                child: Container(
                  // Màu nền nhẹ cho vùng nút bấm (tùy chỉnh màu theo ý bạn)
                  color: Theme.of(context).colorScheme.surfaceContainer.withValues(alpha: 0.4),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n.nextDay,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary.withValues(alpha: 0.45),
                            letterSpacing: 1.5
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
      ),
    );

    return slots;
  }

  // 🆕 EMOTION SECTION WIDGET
  Widget _buildEmotionSection() {
    final theme = Theme.of(context); // Khai báo theme để dùng bên dưới
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.5),
      ),
      child: Row(
        children: [
          // 👈 Time label column with "Hour" text (outside padding)
          SizedBox(
            width: timeLabelWidth,
            child: Container(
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
          
          // Expanded content with padding
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  //  Tên ngày
                  Expanded(
                    flex: 8,
                    child: TextField(
                      controller: _dayNameController,
                      textAlign: TextAlign.center,
                      onChanged: (_) {
                        _saveDebounce?.cancel();
                        _saveDebounce = Timer(const Duration(milliseconds: 500), () {
                          _saveDayInfo(widget.selectedDate);
                        });
                      },
                      decoration: InputDecoration(
                        hintText: l10n.dayNameHint,
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.6)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface),
                    ),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  //  Cảm xúc
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: GestureDetector(
                        onTap: () => _showEmojiPicker(context),
                        child: Padding(
                          padding: const EdgeInsets.all(0),
                          child: Center(
                            child: Text(_selectedEmotion, style: const TextStyle(fontSize: 20)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

Widget _buildLongTermSection(List<EventModel> events) {
  final theme = Theme.of(context);
  return Container(
    decoration: BoxDecoration(
      color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.5),
      border: Border(bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. NÚT NGĂN KÉO (Thay cho dấu vô cực)
        SizedBox(
          width: 60,
          child: IconButton(
            icon: Icon(
              _isLongTermExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
            onPressed: () => setState(() => _isLongTermExpanded = !_isLongTermExpanded),
          ),
        ),
        
        // 2. DANH SÁCH SỰ KIỆN
        Expanded(
          child: AnimatedCrossFade(
            firstChild: Column(
              children: events.map((event) => GestureDetector(
                onTap: () async {
                  // BẤM VÀO MỞ TRANG CHI TIẾT (Giống như nút +)
                 final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => EventDetailPanel(event: event, isEditingExisting: true, onClose: () => Navigator.pop(context, false))),
                  );

                  _handleDetailPanelResult(result, event);
                },
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 6, right: 8, bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: event.color.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.displayTitle(context),
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // HIỆN THỜI GIAN DẠNG (2/4 - 4/4)
                      Text(
                        _formatLongTermDate(event.startTime, event.endTime),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              )).toList(),
            ),
            secondChild: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                "${events.length} sự kiện dài hạn...",
                style: const TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ),
            crossFadeState: _isLongTermExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 200),
          ),
        ),
      ],
    ),
  );
}

  List<Widget> _buildHourLabels() {
    final List<Widget> labels = [];
    final theme = Theme.of(context);
    final labelStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
    );
    // Hour labels (10px padding at top for 00:00)
    labels.addAll(
      List.generate(24, (hour) {
        final top = 10 + hour * 60 * pixelsPerMinute;
        return Positioned(
          top: top - 10,
          left: 0,
          width: timeLabelWidth,
          child: Center(
              child: Text(
                '${hour.toString().padLeft(2, '0')}:00',
                style: labelStyle,
              ),
            
          ),
        );
      }),
    );

    // 🆕 ADD 00:00 LABEL AT END (after 23:00)
    const endLabelTop = 10 + 24 * 60 * pixelsPerMinute;
    labels.add(
      Positioned(
        top: endLabelTop - 10,
        left: 0,
        width: timeLabelWidth,
        child: Center(
            child: Text(
              '00:00',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
        ),
      ),
    );
    
    
    
    return labels;
  }

  // ===== EVENTS =====
  List<Widget> _buildEventWidgets(List<EventModel> events) {
    final dayStart = DateTime(widget.selectedDate.year, widget.selectedDate.month, widget.selectedDate.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    return events.map((event) {
      final isEditingThis = _activeEvent?.id == event.id && _draftEvent != null;

      final st = event.startTime.toLocal();
      final et = event.endTime.toLocal();

      // 1. Tính toán start/end bị cắt tỉa trong phạm vi 0-1440 phút
      int startMin = st.isBefore(dayStart) ? 0 : (st.hour * 60 + st.minute);
      int endMin;
      if (et.isAfter(dayEnd)) {
        endMin = 1440;
      } else {
        endMin = et.hour * 60 + et.minute;
        if (endMin == 0 && (et.isAtSameMomentAs(dayEnd) || et.isAfter(dayEnd))) endMin = 1440;
      }

      // 2. 🔥 Logic đảm bảo chiều cao tối thiểu 15 phút cho phần hiển thị
      int visualDuration = endMin - startMin;
      if (visualDuration < 15) {
        visualDuration = 15;
        // Nếu bị ép 15 phút ở cuối ngày, phải đẩy startMin lên để không tràn
        if (startMin + visualDuration > 1440) startMin = 1440 - 15;
      }

      final isDraftSamePosition = isEditingThis && _isSamePosition(event, _draftEvent!);
      if (isDraftSamePosition) return const SizedBox.shrink();

      return Positioned(
        top: 10 + startMin * pixelsPerMinute,
        left: timeLabelWidth + 4, right: 4,
        height: visualDuration * pixelsPerMinute,
        child: IgnorePointer(
          ignoring: isEditingThis,
          child: Opacity(
            opacity: isEditingThis ? 0.3 : 1.0,
            child: GestureDetector(
              onTap: () {
              if (isEditingThis) return;

              final bool needsNavigation = !isSameDay(event.startTime, widget.selectedDate);
              // 1. Chuyển ngày nếu cần
              if (needsNavigation) {
                ref.read(selectedDateProvider.notifier).state = event.startTime;
              }

              ref.read(activeEventProvider.notifier).state = event;
              ref.read(quickEditorOpenProvider.notifier).state = true;

              setState(() {
                _isLongTermExpanded = false;
                _activeEvent = event;
                _draftEvent = event.copyWith();
                _draftForDate = event.startTime;
                _editorHeight = _quickHeight;
                _lastSnapHeight = _quickHeight;
              });
               // 3. 🎯 Lệnh cuộn (Scroll)
            if (needsNavigation) {
              // Nếu phải chuyển trang: Đợi khung hình tiếp theo + một chút delay để PageView trượt xong
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Future.delayed(const Duration(milliseconds: 200), () {
                  if (mounted) {
                    _scrollToEvent(event);
                  }
                });
              });
            } else {
              // Nếu ở cùng ngày: Cuộn ngay lập tức
              _scrollToEvent(event);
            }
            },
            child: _buildEventBox(
              event,
              isEditingExisting: false,
              isContinuingBefore: st.isBefore(dayStart),
              // 🔥 CHỈ bỏ bo tròn nếu kết thúc SAU 00:00 ngày kế tiếp
              isContinuingAfter: et.isAfter(dayEnd),
              forcedVisualDuration: visualDuration,
            ),
 // 👈 tách UI box ra
          ),
        ),
      ),
    );
  }).toList();
}
Widget _buildEventBox(
  EventModel event, {
  bool isDraft = false,
  bool isEditingExisting = false,
  bool isResizing = false,
  bool isContinuingBefore = false,
  bool isContinuingAfter = false,
  int? forcedVisualDuration,

}) {

return Container(
  padding: const EdgeInsets.symmetric(horizontal: 6),
  decoration: BoxDecoration(
    color: event.background == null
        ? (isDraft
            ? event.color.withValues(alpha: 0.35)
            : event.color.withValues(alpha: 0.85))
        : null,

    image: event.background != null
        ? DecorationImage(
            image: AssetImage(
              AppColors.getBackgroundPath(event.background!),
            ),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
            event.color.withValues(alpha: event.opacity), // 👈 chỉnh opacity tại đây
            BlendMode.lighten, // hoặc dstATop / modulate
          ),
          )
        : null,

    border: isEditingExisting
        ? Border.all(
            color: const Color.fromARGB(255, 41, 109, 144),
            width: 2.5,
          )
        : isDraft
            ? Border.all(color: event.color, width: 2)
            : null,

    // 🔥 Chỉnh bo góc: Nếu kéo dài về trước/sau thì không bo góc đầu/cuối đó
      borderRadius: BorderRadius.only(
        topLeft: isContinuingBefore ? Radius.zero : const Radius.circular(6),
        topRight: isContinuingBefore ? Radius.zero : const Radius.circular(6),
        bottomLeft: isContinuingAfter ? Radius.zero : const Radius.circular(6),
        bottomRight: isContinuingAfter ? Radius.zero : const Radius.circular(6),
      ),
  ),

   child: LayoutBuilder(
  builder: (context, constraints) {

    final durationMinutes =
        forcedVisualDuration ?? event.endTime.difference(event.startTime).inMinutes;

    final bool isShortEvent = durationMinutes < 25;

    /// 🔥 LOGIC CHUẨN THEO YÊU CẦU CỦA BẠN
    bool showTime = true;
    bool showTitle = true;

    if (isDraft) {
      // Box tạm → luôn chỉ hiện giờ
      showTime = true;
      showTitle = false;
    } else {
      // Event đã tạo
      if (isShortEvent) {
        if (isResizing) {
          // Đang resize → hiện giờ để chỉnh
          showTime = true;
          showTitle = false;
        } else {
          // Bình thường <25 → ẩn giờ, hiện title
          showTime = false;
          showTitle = true;
        }
      } else {
        showTime = true;
        showTitle = true;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        if (showTime)
          Text(
            _formatEventTime(event.startTime, event.endTime),
            style: TextStyle(
              color: isDraft ? event.color : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

        if (showTitle)
          Expanded(
            child: Align(
              alignment: isShortEvent
                  ? Alignment.centerLeft   // <25 phút → căn giữa dọc
                  : Alignment.topLeft,
              child: Text(
                event.displayTitle(context),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  },
),
  );
}

  // ===== DRAFT EVENT =====
  Widget _buildDraftEventWidget() {
    final event = _draftEvent!;
    final bool isEditingExisting = _activeEvent != null;
    final startMin = event.startTime.hour * 60 + event.startTime.minute;

    // 🆕 FIX: Handle midnight crossing (e.g., 23:00-00:00)
    int endMin = event.endTime.hour * 60 + event.endTime.minute;

    if (!isSameDay(event.startTime, event.endTime)) {
      // Nếu không cùng ngày, ta coi như nó kết thúc ở mốc 24:00 của ngày bắt đầu
      endMin = 24 * 60;
    }

    return Positioned(
      top: 10 + startMin * pixelsPerMinute, // 👈 ADD 10px top padding
      left: timeLabelWidth + 4,
      right: 4,
      height: (endMin - startMin) * pixelsPerMinute,
      child: GestureDetector(
        onTap: () async {
          // Save quick tab height before opening detail
          _quickTabHeightBeforeDetail = _editorHeight;

          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EventDetailPanel(
                event: _draftEvent, // Pass draft event to preserve data
                defaultDate: _draftEvent!.startTime,
                isEditingExisting: _activeEvent != null, // Know if editing existing
                onClose: () {
                  Navigator.pop(context, false); // Return false to go back to quick tab
                },
              ),
            ),
          );
          _handleDetailPanelResult(result, _draftEvent);
          // If detail panel returns false (X clicked), restore previous quick tab height
          if (result == false) {
            setState(() {
              _editorHeight = _quickTabHeightBeforeDetail;
              _lastSnapHeight = _quickTabHeightBeforeDetail;
            });
          } else if (result == true) {
            // Save clicked - close quicktab entirely
             ref.read(quickEditorOpenProvider.notifier).state = false;
            setState(() {
              _draftEvent = null;
              _activeEvent = null;
              _editorHeight = _handleHeight;
              _lastSnapHeight = _handleHeight;
            });
          }

        },
        onPanStart: (details) {
          _undoStack.add(_draftEvent!); // 🔥 LƯU STATE
          _redoStack.clear();

          _dragStartDy = details.globalPosition.dy;
          _dragStartTime = event.startTime;
          _dragEndTime = event.endTime;
        },
        onPanUpdate: (details) {
          if (_dragStartDy == null) return;

          final dy = details.globalPosition.dy - _dragStartDy!;
          final deltaMinutes = (dy / pixelsPerMinute).round();

          DateTime newStart = _dragStartTime!.add(Duration(minutes: deltaMinutes));
          DateTime newEnd = _dragEndTime!.add(Duration(minutes: deltaMinutes));

          // 🔒 Giới hạn: không cho phép kéo lên trước 00:00
          final dayStart = DateTime(
            widget.selectedDate.year,
            widget.selectedDate.month,
            widget.selectedDate.day,
            0,
            0,
          );

          // 🔒 Giới hạn: không cho phép kéo xuống quá 00:00 ngày tiếp theo
          final dayEnd = DateTime(
            widget.selectedDate.year,
            widget.selectedDate.month,
            widget.selectedDate.day + 1,
            0,
            0,
          );

          // 🔒 KHÓA BIÊN GIỚI: Không cho phép vượt mốc 00:00 - 24:00
          if (newStart.isBefore(dayStart)) newStart = dayStart;
          if (newEnd.isAfter(dayEnd)) newEnd = dayEnd;

          // Nếu sau khi ép biên giới mà duration < 15p thì không cho kéo nữa (giữ vị trí cũ)
          if (newEnd.difference(newStart).inMinutes < 15) return;

          setState(() {
            _draftEvent = event.copyWith(
              startTime: newStart,
              endTime: newEnd,
            );
          });
        },
        onPanEnd: (_) {
          _dragStartDy = null;
        },
          child: Stack(
  children: [
    // BOX
    Positioned.fill(


child: _buildEventBox(
  event,
  isDraft: !isEditingExisting, // chỉ draft khi tạo mới
  isEditingExisting: isEditingExisting, // VIỀN TÍM Ở BOX TRÊN
  isResizing: _resizeStartDy != null,
),

    ),

    // 🔼 resize trên
    Positioned(
      top: 0,
      left: 6,   // 👈 TRÙNG padding box
      right: 6,
      child: _resizeHandle(top: true),
    ),

    // 🔽 resize dưới
    Positioned(
      bottom: 0,
      left: 6,   // 👈 TRÙNG padding box
      right: 6,
      child: _resizeHandle(top: false),
    ),
  ],
),



      ),
    );
  }

  Widget _resizeHandle({required bool top}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (details) {
        _undoStack.add(_draftEvent!); // 🔥
        _redoStack.clear();

        _resizeStartDy = details.globalPosition.dy;
        _resizeStartTime = _draftEvent!.startTime;
        _resizeEndTime = _draftEvent!.endTime;
      },
      onPanUpdate: (details) {
        if (_resizeStartDy == null) return;

        final dy = details.globalPosition.dy - _resizeStartDy!;
        final deltaMinutes =
    ((dy / pixelsPerMinute) / 1).round() * 1;

        // 🔒 Giới hạn mốc 00:00
        final dayStart = DateTime(
          widget.selectedDate.year,
          widget.selectedDate.month,
          widget.selectedDate.day,
          0,
          0,
        );

        // 🔒 Giới hạn: không cho phép endTime vượt quá 00:00 ngày tiếp theo
        final dayEnd = DateTime(
          widget.selectedDate.year,
          widget.selectedDate.month,
          widget.selectedDate.day + 1,
          0,
          0,
        );

        setState(() {
          if (top) {
            final newStart = _resizeStartTime!
                .add(Duration(minutes: deltaMinutes));

            final minStart = _resizeEndTime!
                .subtract(const Duration(minutes: _minDurationMinutes));

            // 🔒 Không cho phép start vượt lên trước 00:00
            if (newStart.isBefore(dayStart)) {
              _draftEvent = _draftEvent!.copyWith(
                startTime: dayStart,
              );
            } else {
              _draftEvent = _draftEvent!.copyWith(
                startTime: newStart.isAfter(minStart)
                    ? minStart
                    : newStart,
              );
            }
          } else {
            final newEnd = _resizeEndTime!
                .add(Duration(minutes: deltaMinutes));

            final minEnd = _resizeStartTime!
                .add(const Duration(minutes: _minDurationMinutes));

            // 🔒 Không cho phép end vượt quá 00:00 ngày tiếp theo
            final limitedEnd = newEnd.isAfter(dayEnd) ? dayEnd : newEnd;

            _draftEvent = _draftEvent!.copyWith(
              endTime: limitedEnd.isBefore(minEnd)
                  ? minEnd
                  : limitedEnd,
            );
          }
        });
      },
      onPanEnd: (_) {
        setState(() {
          _resizeStartDy = null;
        });
      },

      child: Container(
        height: 16,
        alignment: Alignment.center,
        child: Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

}

class NowTimeLabel extends StatefulWidget {
  final DateTime selectedDate;
  final double pixelsPerMinute;
  final double timeLabelWidth;

  const NowTimeLabel({
    super.key,
    required this.selectedDate,
    required this.pixelsPerMinute,
    required this.timeLabelWidth,
  });

  @override
  State<NowTimeLabel> createState() => _NowTimeLabelState();
}

class _NowTimeLabelState extends State<NowTimeLabel> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  bool _isToday() {
    final today = DateTime.now();
    return widget.selectedDate.year == today.year &&
        widget.selectedDate.month == today.month &&
        widget.selectedDate.day == today.day;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isToday()) return const SizedBox.shrink();

    final minutesNow = _now.hour * 60 + _now.minute;
    final timeString =
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';

    return Positioned(
      top: 10 + minutesNow * widget.pixelsPerMinute - 10,
      left: 0,
      width: widget.timeLabelWidth,
      child: Center(
        child: Text(
          timeString,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.red,
          ),
        ),
      ),
    );
  }
}


class NowIndicator extends StatefulWidget {
  final DateTime selectedDate;
  final double pixelsPerMinute;
  final double timeLabelWidth;

  const NowIndicator({
    super.key,
    required this.selectedDate,
    required this.pixelsPerMinute,
    required this.timeLabelWidth,
  });

  @override
  State<NowIndicator> createState() => _NowIndicatorState();
}

class _NowIndicatorState extends State<NowIndicator> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  static const double dotRadius = 4;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  bool _isToday() {
    final today = DateTime.now();
    return widget.selectedDate.year == today.year &&
        widget.selectedDate.month == today.month &&
        widget.selectedDate.day == today.day;
  }

  @override
  Widget build(BuildContext context) {
    if (!_isToday()) {
      return const SizedBox.shrink();
    }

    final minutesNow = _now.hour * 60 + _now.minute;

    return Positioned(
      top: 10 + minutesNow * widget.pixelsPerMinute - dotRadius,
      left: widget.timeLabelWidth - dotRadius,
      right: 0,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // 🔴 LINE
          Positioned(
            left: dotRadius,
            right: 0,
            child: Container(
              height: 1.5,
              color: Colors.red,
            ),
          ),

          // 🔴 DOT
          Container(
            width: dotRadius * 2,
            height: dotRadius * 2,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}


