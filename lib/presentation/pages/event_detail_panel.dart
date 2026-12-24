import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../config/app_config.dart';
import '../../data/models/event_model.dart';
import '../providers/app_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../domain/entities/event.dart';
import '../../data/services/notification_service.dart';
import '../../main.dart';
import 'dart:async';
import '../widgets/event_styling_widgets.dart';

class EventDetailPanel extends ConsumerStatefulWidget {
  final EventModel? event;
  final DateTime? defaultDate;
  final VoidCallback onClose;
  final bool showDragHandle;
  final bool isEditingExisting; // 👈 Biết đang edit event cũ hay không
  final bool isReadOnly;

  const EventDetailPanel({
    Key? key,
    this.event,
    this.defaultDate,
    required this.onClose,
    this.showDragHandle = true,
    this.isEditingExisting = false, // 👈 Default là tạo mới
    this.isReadOnly = false,
  }) : super(key: key);

  @override
  ConsumerState<EventDetailPanel> createState() => _EventDetailPanelState();
}

enum ReminderUnit { atStart, minute, hour, day, week }

class ReminderItem {
  final String id;
  int value;
  ReminderUnit unit;
  ReminderItem({required this.id, required this.value, required this.unit});
}

class _EventDetailPanelState extends ConsumerState<EventDetailPanel> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late FocusNode _titleFocusNode;
  late FocusNode _descriptionFocusNode;
  late DateTime _startTime;
  late DateTime _endTime;
  late Color _selectedColor;
  late EventCategory _selectedCategory;
  double? _dragStartY;
  late String? _selectedBackground;
  late double _opacity;
  bool _isReminderEnabled = true; // Mặc định bật
  List<ReminderItem> _reminders = [];
  final Map<String, String?> _reminderErrors = {};
  final Map<String, TextEditingController> _reminderControllers = {};
  late ScrollController _colorScrollController;
  late ScrollController _bgScrollController;

  List<int> _getPresetsForUnit(ReminderUnit unit) {
    switch (unit) {
      case ReminderUnit.minute:
        return [5, 10, 15, 30, 45];
      case ReminderUnit.hour:
        return [1, 2, 3, 5, 12];
      case ReminderUnit.day:
        return [1, 2, 3, 5, 7];
      case ReminderUnit.week:
        return [1, 2, 3, 4];
      default:
        return [];
    }
  }

  String _getUnitName(ReminderUnit unit, AppLocalizations l10n) {
    switch (unit) {
      case ReminderUnit.minute:
        return l10n.minutesUnit;
      case ReminderUnit.hour:
        return l10n.hoursUnit;
      case ReminderUnit.day:
        return l10n.daysUnit;
      case ReminderUnit.week:
        return l10n.weeksUnit;
      default:
        return '';
    }
  }

  String getCategoryText(EventCategory category, AppLocalizations l10n) {
    switch (category) {
      case EventCategory.work:
        return l10n.work;
      case EventCategory.personal:
        return l10n.personal;
      case EventCategory.health:
        return l10n.health;
      case EventCategory.study:
        return l10n.study;
      case EventCategory.other:
        return l10n.other;
    }
  }

  String? _getValidationError(AppLocalizations l10n) {
    if (_startTime.isAfter(_endTime) || _startTime.isAtSameMomentAs(_endTime)) {
      return l10n.errorTimeOrder;
    }
    final duration = _endTime.difference(_startTime).inMinutes;
    if (duration < 15) {
      return l10n.errorMinDuration;
    }
    return null;
  }

  void _updateMemory() {
    final String currentId = widget.event?.id ?? 'new_event';
    final data = _reminders
        .map((e) => {'value': e.value, 'unit': e.unit.index})
        .toList();
    // Cập nhật vào đúng "ngăn" của ID này trong Riverpod
    ref.read(reminderMemoryProvider(currentId).notifier).state = data;
  }

  @override
  void initState() {
    super.initState();

    _colorScrollController = ScrollController();
    _bgScrollController = ScrollController();

    final String currentId =
        widget.event?.id ?? 'new_event'; // ID của sự kiện hoặc nhãn 'new_event'

    if (widget.event != null) {
      _titleController = TextEditingController(text: widget.event!.title);
      _descriptionController =
          TextEditingController(text: widget.event!.description);
      _startTime = widget.event!.startTime;
      _endTime = widget.event!.endTime;
      _selectedColor = widget.event!.color;
      // Ensure category exists in list, otherwise use default
      _selectedCategory = widget.event?.category ?? EventCategory.work;
      _selectedBackground = widget.event!.background;
      _opacity = widget.event!.opacity;
      // TRƯỜNG HỢP 1: Sự kiện đã có sẵn nhắc nhở trong Database
      if (widget.event!.reminders.isNotEmpty) {
        _isReminderEnabled = true;
        _reminders = widget.event!.reminders
            .map((m) => ReminderItem(
                  id: const Uuid().v4(),
                  value: (m['value'] as num).toInt(),
                  unit: ReminderUnit.values[(m['unit'] as num).toInt()],
                ))
            .toList();

        // Đồng bộ dữ liệu từ DB vào bộ nhớ tạm ngay lập tức
        WidgetsBinding.instance.addPostFrameCallback((_) => _updateMemory());
      }
      // TRƯỜNG HỢP 2: Sự kiện có trong DB nhưng đang TẮT nhắc nhở
      else {
        _isReminderEnabled = false;
        // Lấy lại danh sách từ bộ nhớ tạm (có thể do người dùng vừa chỉnh ở QuickEditor)
        final memory = ref.read(reminderMemoryProvider(currentId));
        _reminders = memory
            .map((m) => ReminderItem(
                  id: const Uuid().v4(),
                  value: (m['value'] as num).toInt(),
                  unit: ReminderUnit.values[(m['unit'] as num).toInt()],
                ))
            .toList();
      }
    } else {
      _titleController = TextEditingController();
      _descriptionController = TextEditingController();

      // Use defaultDate if provided, otherwise use current time
      final baseDate = widget.defaultDate ?? DateTime.now();
      _startTime =
          DateTime(baseDate.year, baseDate.month, baseDate.day, baseDate.hour);
      _endTime = _startTime.add(const Duration(hours: 1));

      _selectedColor = AppColors.primary;
      _selectedCategory = EventCategory.work;
      _selectedBackground = null;
      _opacity = 0.5;

      _isReminderEnabled = true;
      _reminders = [
        ReminderItem(
            id: const Uuid().v4(), value: 0, unit: ReminderUnit.atStart)
      ];
      // Lưu mốc mặc định vào bộ nhớ tạm cho 'new_event'
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateMemory());
    }

    // Initialize FocusNodes
    _titleFocusNode = FocusNode();
    _descriptionFocusNode = FocusNode();

    // Add listeners to rebuild when text changes (for clear button visibility)
    _titleController.addListener(() => setState(() {}));
    _descriptionController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    _descriptionFocusNode.dispose();
    for (var c in _reminderControllers.values) {
      c.dispose();
    }
    _colorScrollController.dispose();
    _bgScrollController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _startTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        _startTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          _startTime.hour,
          _startTime.minute,
        );
      });
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _endTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        _endTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          _endTime.hour,
          _endTime.minute,
        );
      });
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final currentTime = isStart ? _startTime : _endTime;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentTime),
    );

    if (pickedTime != null) {
      setState(() {
        final newDateTime = DateTime(
          currentTime.year,
          currentTime.month,
          currentTime.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        if (isStart) {
          _startTime = newDateTime;
        } else {
          _endTime = newDateTime;
        }
      });
    }
  }

  void _saveEvent() {
    final l10n = AppLocalizations.of(context)!;
    // Kiểm tra lỗi trước khi lưu
    if (_getValidationError(l10n) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(_getValidationError(l10n)!),
            backgroundColor: Colors.red),
      );
      return;
    }

    // 🔥 2. KIỂM TRA LỖI NHẮC NHỞ: Nếu có bất kỳ dòng nào đang báo lỗi đỏ thì không cho lưu
    if (_isReminderEnabled &&
        _reminderErrors.values.any((msg) => msg != null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(l10n.invalidReminder), backgroundColor: Colors.red),
      );
      return;
    }

    // 1. CHỤP DỮ LIỆU (Bắt buộc phải làm đầu tiên)
    final title = _titleController.text;
    final description = _descriptionController.text;
    final reminderData = _isReminderEnabled
        ? _reminders
            .map((item) => {'value': item.value, 'unit': item.unit.index})
            .toList()
        : <Map<String, dynamic>>[];

    final bool isNotificationEnabled = ref.read(enableNotificationsProvider);
    final bool isSoundEnabled = ref.read(enableNotificationSoundProvider);

    // Chụp lại Notifier và danh sách sự kiện hiện tại
    final eventsNotifier = ref.read(eventsProvider.notifier);
    final eventsAsync = ref.read(eventsProvider);

    // 2. Xác định xem là sự kiện cũ hay mới (Logic của bạn)
    // Cách này cực kỳ an toàn:
    // - Nếu widget.event null -> Chắc chắn là mới.
    // - Nếu widget.event có data -> Kiểm tra xem ID của nó đã có trong List chưa.
    final bool isExisting = widget.event != null &&
        eventsAsync.maybeWhen(
          data: (list) => list.any((e) => e.id == widget.event!.id),
          orElse: () => false,
        );

    // 3. Tạo đối tượng Model mới
    final event = EventModel(
      id: widget.event?.id ?? const Uuid().v4(),
      title: title,
      description: description,
      startTime: _startTime,
      endTime: _endTime,
      color: _selectedColor,
      tags: widget.event?.tags ?? [],
      category: _selectedCategory,
      background: _selectedBackground,
      opacity: _opacity,
      reminders: reminderData,
    );

    // 4. THỰC HIỆN LƯU (Dựa trên kết quả isExisting đã tính ở trên)
    if (isExisting) {
      eventsNotifier.updateEvent(event);
    } else {
      eventsNotifier.addEvent(event);
    }

    // 5. LẬP LỊCH THÔNG BÁO (Chạy ngầm)
    if (_isReminderEnabled && isNotificationEnabled) {
      NotificationService().scheduleEventNotifications(
        eventId: event.id,
        title: title,
        startTime: _startTime,
        reminders: reminderData,
        enableSound: isSoundEnabled,
      );
    }

    // 6. ĐÓNG MÀN HÌNH
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context); 
    return GestureDetector(
      onVerticalDragStart: widget.showDragHandle
          ? (_) {
              _dragStartY = _.globalPosition.dy;
            }
          : null,
      onVerticalDragUpdate: widget.showDragHandle
          ? (details) {
              // Only allow dragging down from near the top
              if (_dragStartY != null &&
                  details.globalPosition.dy > _dragStartY! + 50) {
                // Drag down detected, close with false to indicate collapse
                Navigator.pop(context, false);
              }
            }
          : null,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.zero,
            ),
            child: Column(
              children: [
                // ===== HEADER PANEL WITH DRAG INDICATOR =====
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      // Drag indicator
                      if (widget.showDragHandle)
                        Container(
                          width: 40,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: widget.onClose,
                          ),
                          Expanded(
                            child: Row(
                              // 👈 Thay Text bằng Row
                              children: [
                                Text(
                                  widget.isReadOnly
                                      ? "Xem sự kiện" // Hoặc l10n.viewEvent
                                      : (widget.isEditingExisting
                                          ? l10n.editEvent
                                          : l10n.createEvent),
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                if (widget.isEditingExisting) ...[
                                  const SizedBox(width: 2),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 30, color: Colors.red),
                                    onPressed: () async {
                                      final isDeleted =
                                          await EventUiActions.handleSoftDelete(
                                        context: context,
                                        ref: ref,
                                        event: widget.event!,
                                        l10n: l10n,
                                      );

                                      if (isDeleted && context.mounted) {
                                        // Đóng trang chi tiết và gửi kèm một "tín hiệu" đã xóa
                                        Navigator.pop(
                                            context, "show_undo_snack");
                                      }
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (!widget.isReadOnly)
                            ElevatedButton(
                              onPressed: _saveEvent,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                              ),
                              child: Text(
                                widget.isEditingExisting
                                    ? l10n.save
                                    : l10n.saveEvent,
                                style: const TextStyle(fontSize: 17),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // ===== BODY =====
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: IgnorePointer(
                      // 2. Bọc nội dung bên trong ScrollView để khóa các ô nhập liệu
                      ignoring: widget.isReadOnly,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 🔥 GIỮ NGUYÊN TOÀN BỘ FORM BÊN DƯỚI CỦA BẠN
                          // Title Field
                          TextField(
                            controller: _titleController,
                            focusNode: _titleFocusNode,
                            decoration: InputDecoration(
                              labelText: l10n.eventTitle,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                              ),
                              prefixIcon: const Icon(Icons.title),
                              suffixIcon: _titleFocusNode.hasFocus &&
                                      _titleController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () => _titleController.clear(),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Description Field
                          TextField(
                            controller: _descriptionController,
                            focusNode: _descriptionFocusNode,
                            decoration: InputDecoration(
                              labelText: l10n.description,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                              ),
                              prefixIcon: const Icon(Icons.description),
                              suffixIcon: _descriptionFocusNode.hasFocus &&
                                      _descriptionController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () =>
                                          _descriptionController.clear(),
                                    )
                                  : null,
                            ),
                            maxLines: 3,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Start Date & Time
                          Text(l10n.startTime, style: const TextStyle(fontSize: 16)),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _selectStartDate(context),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_startTime.day.toString().padLeft(2, '0')}/${_startTime.month.toString().padLeft(2, '0')}/${_startTime.year}',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _selectTime(context, true),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.schedule, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // End Date & Time
                          Text(l10n.endTime, style: const TextStyle(fontSize: 16)),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _selectEndDate(context),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_endTime.day.toString().padLeft(2, '0')}/${_endTime.month.toString().padLeft(2, '0')}/${_endTime.year}',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _selectTime(context, false),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.schedule, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // 🔥 THÊM ĐOẠN NÀY VÀO ĐÂY:
                          if (_getValidationError(l10n) != null)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 8.0, left: 4.0),
                              child: Text(
                                _getValidationError(l10n)!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              SizedBox(
                                width: 100, // 👈 cố định độ rộng label cho đẹp
                                child: Text(
                                  l10n.category,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: DropdownButton<EventCategory>(
                                  value: _selectedCategory,
                                  isExpanded: true,
                                  items: EventCategory.values.map((category) {
                                    return DropdownMenuItem<EventCategory>(
                                      value: category,
                                      child:
                                          Text(getCategoryText(category, l10n)),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _selectedCategory = value!);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Color Picker
                          // --- COLOR PICKER (Đã rút gọn) ---
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text(l10n.color, style: const TextStyle(fontSize: 16)),
    const SizedBox(width: 6),
    Expanded(
      child: EventColorPicker(
        selectedColor: _selectedColor,
        onColorSelected: (color) => setState(() => _selectedColor = color),
      ),
    ),
  ],
),
const SizedBox(height: AppSpacing.lg),

// --- BACKGROUND PICKER (Đã rút gọn) ---
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text(l10n.background, style: const TextStyle(fontSize: 16)),
    const SizedBox(width: 6),
    Expanded(
      child: EventBackgroundPicker(
        selectedBackground: _selectedBackground,
        onBackgroundSelected: (bgId) {
          setState(() {
            _selectedBackground = bgId;
            if (bgId == null) _opacity = 0.5;
          });
        },
      ),
    ),
  ],
),
// --- OPACITY SLIDER (Chỉ hiện khi có ảnh nền) ---
// --- PHẦN ĐỘ MỜ (Chỉ hiện khi có nền) ---
if (_selectedBackground != null) ...[
  const SizedBox(height: AppSpacing.lg),
  EventOpacitySlider(
    opacity: _opacity,
    label: l10n.opacity,
    labelWidth: 60, 
    onChanged: (value) => setState(() => _opacity = value),
  ),
],
const SizedBox(height: AppSpacing.lg),
                          // ===== PHẦN NHẮC NHỞ =====
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.notifications_active_outlined,
                                      color: _isReminderEnabled
                                          ? AppColors.primary
                                          : Colors.grey),
                                  const SizedBox(width: 8),
                                  Text(l10n.notification,
                                      style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface)),
                                ],
                              ),
                              Switch(
                                value: _isReminderEnabled,
                                onChanged: (val) {
                                  setState(() {
                                    _isReminderEnabled = val;
                                    if (_isReminderEnabled &&
                                        _reminders.isEmpty) {
                                      _reminders.add(ReminderItem(
                                          id: const Uuid().v4(),
                                          value: 0,
                                          unit: ReminderUnit.atStart));
                                      _updateMemory(); // Cập nhật bộ nhớ
                                    }
                                  });
                                },
                              ),
                            ],
                          ),

                          if (_isReminderEnabled) ...[
                            const SizedBox(height: 12),
                            ..._reminders.asMap().entries.map((entry) {
                              int index = entry.key;
                              ReminderItem item = entry.value;

                              // --- ĐỊNH NGHĨA STYLE CHUNG CHO KHUNG Ô ---
                              final boxDecoration = BoxDecoration(
                                border: Border.all(
                                    color:
                                        theme.colorScheme.outlineVariant), // Màu viền xám nhẹ
                                borderRadius:
                                    BorderRadius.circular(8), // Bo góc 8px
                                color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.3),
                              );
                              const double fieldHeight =
                                  45; // Chiều cao cố định cho cả 2 ô
                              // 1. Lấy hoặc tạo controller (Dòng này bạn vừa thêm)
                              final controller =
                                  _reminderControllers.putIfAbsent(
                                item.id,
                                () => TextEditingController(
                                    text: item.value.toString()),
                              );

                              return Padding(
                                key: ValueKey(item.id),
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        // 1. Ô NHẬP SỐ (Kết hợp Chọn nhanh)
                                        // 1. Ô NHẬP SỐ (Kết hợp TextField và Popup mũi tên)
                                        if (item.unit !=
                                            ReminderUnit.atStart) ...[
                                          Container(
                                            width:
                                                85, // Tăng chiều rộng lên một chút để đủ chỗ cho mũi tên
                                            height: fieldHeight,
                                            decoration: BoxDecoration(
                                              color: theme.colorScheme.surfaceContainer.withValues(alpha: 0.3),
                                              border: Border.all(
                                                color: _reminderErrors[
                                                            item.id] !=
                                                        null
                                                    ? Colors.red
                                                    : 
                                        theme.colorScheme.outlineVariant, // Viền đỏ nếu lỗi
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              children: [
                                                // PHẦN NHẬP SỐ
                                                Expanded(
                                                  child: TextFormField(
                                                    controller: controller,
                                                    key: ValueKey(
                                                        'input_${item.id}'),
                                                    keyboardType:
                                                        TextInputType.number,
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.bold, color: theme.colorScheme.onSurface),
                                                    decoration:
                                                        const InputDecoration(
                                                      isDense: true,
                                                      border: InputBorder.none,
                                                      contentPadding:
                                                          EdgeInsets.zero,
                                                    ),
                                                    onChanged: (val) {
                                                      setState(() {
                                                        // 🔍 KIỂM TRA LỖI NHƯNG KHÔNG CHẶN NHẬP
                                                        final parsed =
                                                            int.tryParse(val);

                                                        // Điều kiện lỗi: Trống, không phải số, số âm, hoặc có dấu thập phân
                                                        bool isInvalid = val
                                                                .isEmpty ||
                                                            parsed == null ||
                                                            parsed < 0 ||
                                                            val.contains('.') ||
                                                            val.contains(',');

                                                        if (isInvalid) {
                                                          _reminderErrors[
                                                              item
                                                                  .id] = l10n
                                                              .invalidReminder; // Hiện lỗi đỏ
                                                          // Không cập nhật item.value khi đang sai để bảo vệ dữ liệu gốc
                                                        } else {
                                                          _reminderErrors[
                                                                  item.id] =
                                                              null; // Xóa lỗi
                                                          item.value =
                                                              parsed; // Cập nhật dữ liệu xịn
                                                          _updateMemory();
                                                        }
                                                      });
                                                    },
                                                  ),
                                                ),

                                                // NÚT MŨI TÊN SỔ XUỐNG
                                                PopupMenuButton<int>(
                                                  icon: Icon(
                                                      Icons.arrow_drop_down,
                                                      color: theme.colorScheme.onSurfaceVariant),
                                                  padding: EdgeInsets.zero,
                                                  onSelected: (val) {
                                                    setState(() {
                                                      item.value = val;
                                                      _reminderErrors[item.id] =
                                                          null;
                                                      // 🔥 CẬP NHẬT CHỮ TRONG Ô KHI CHỌN POPUP
                                                      controller.text =
                                                          val.toString();
                                                    });
                                                    _updateMemory();
                                                  },
                                                  offset: const Offset(0, 45),
                                                  itemBuilder: (context) =>
                                                      _getPresetsForUnit(
                                                              item.unit)
                                                          .map((val) =>
                                                              PopupMenuItem(
                                                                value: val,
                                                                child: Text(
                                                                    '$val ${_getUnitName(item.unit, l10n)}'),
                                                              ))
                                                          .toList(),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],

                                        // 2. Ô CHỌN ĐƠN VỊ (Phút, Giờ, Ngày...)
                                        Expanded(
                                          child: Container(
                                            height: fieldHeight,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            decoration: boxDecoration,
                                            child: DropdownButtonHideUnderline(
                                              child:
                                                  DropdownButton<ReminderUnit>(
                                                value: item.unit,
                                                isExpanded: true,
                                                icon: Icon(
                                                    Icons.arrow_drop_down,
                                                    color: theme.colorScheme.onSurfaceVariant),
                                                onChanged: (newUnit) {
                                                  setState(() {
                                                    item.unit = newUnit!;
                                                    // ✅ THIẾT LẬP GIÁ TRỊ MẶC ĐỊNH THEO YÊU CẦU
                                                    if (newUnit ==
                                                        ReminderUnit.atStart) {
                                                      item.value = 0;
                                                    } else if (newUnit ==
                                                        ReminderUnit.minute) {
                                                      item.value =
                                                          5; // Mặc định 5 phút
                                                    } else {
                                                      item.value =
                                                          1; // Mặc định 1 cho Giờ, Ngày, Tuần
                                                    }
                                                    _reminderControllers[
                                                                item.id]
                                                            ?.text =
                                                        item.value.toString();
                                                    _reminderErrors[item.id] =
                                                        null;
                                                    _updateMemory();
                                                  });
                                                },
                                                items: [
                                                  DropdownMenuItem(
                                                      value:
                                                          ReminderUnit.atStart,
                                                      child: Text(
                                                          l10n.atStartOfEvent)),
                                                  DropdownMenuItem(
                                                      value:
                                                          ReminderUnit.minute,
                                                      child: Text(
                                                          l10n.minutesBefore)),
                                                  DropdownMenuItem(
                                                      value: ReminderUnit.hour,
                                                      child: Text(
                                                          l10n.hoursBefore)),
                                                  DropdownMenuItem(
                                                      value: ReminderUnit.day,
                                                      child: Text(
                                                          l10n.daysBefore)),
                                                  DropdownMenuItem(
                                                      value: ReminderUnit.week,
                                                      child: Text(
                                                          l10n.weeksBefore)),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),

                                        // 3. NÚT XÓA (Hiện dấu trừ hoặc thùng rác)
                                        const SizedBox(width: 4),
                                        IconButton(
                                          // Dùng icon Icons.close hoặc Icons.clear
                                          icon: Icon(Icons.close,
                                              color: theme.colorScheme.onSurfaceVariant, size: 25),
                                          // Loại bỏ padding mặc định để dấu X nằm sát ô chọn đơn vị cho gọn

                                          constraints: const BoxConstraints(),
                                          onPressed: () {
                                            setState(() {
                                              // 1. Giải phóng bộ nhớ của chính nó
                                              _reminderControllers[item.id]
                                                  ?.dispose();
                                              _reminderControllers
                                                  .remove(item.id);
                                              _reminderErrors.remove(item.id);

                                              // 2. Xóa khỏi danh sách chính
                                              _reminders.removeAt(index);
                                              // ✅ LOGIC MỚI: Nếu xóa hết thì tự tắt Switch
                                              if (_reminders.isEmpty) {
                                                _isReminderEnabled = false;
                                              }
                                              _updateMemory();
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                    // 🔥 HIỂN THỊ THÔNG BÁO LỖI ĐỎ NGAY BÊN DƯỚI
                                    if (_reminderErrors[item.id] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            top: 4, left: 4),
                                        child: Text(
                                          _reminderErrors[item.id]!,
                                          style: const TextStyle(
                                              color: Colors.red, fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),

                            // NÚT THÊM NHẮC NHỞ
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _reminders.add(ReminderItem(
                                        id: const Uuid().v4(),
                                        value: 5,
                                        unit: ReminderUnit.minute));
                                    _updateMemory();
                                  });
                                },
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 20),
                                label: Text(l10n.addReminder,  style: TextStyle(color: theme.colorScheme.primary)),
                              ),
                            ),
                          ],
                          const SizedBox(
                              height:
                                  100), // Khoảng trống cuối để không bị che bởi bàn phím
                        ],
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
}

class EventUiActions {
  static Timer? _snackTimer;
  static Future<bool> handleSoftDelete({
    // 👈 Đổi thành Future<bool>
    required BuildContext context,
    required WidgetRef ref,
    required EventModel event,
    required AppLocalizations l10n,
  }) async {
    // 1. Hiện Dialog xác nhận
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmTrashTitle),
        content: Text(l10n.confirmTrashMessage),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return false; // Trả về false nếu hủy

    // 2. Thực hiện Xóa tạm
    await ref.read(eventsProvider.notifier).softDeleteEvent(event.id);

    return true; // 👈 Trả về true để báo đã xóa thành công
  }

  // 🔥 Tách hàm hiện SnackBar ra riêng
  // Trong file event_detail_panel.dart (hoặc nơi định nghĩa EventUiActions)

  static void showUndoSnackBar({
    required BuildContext context,
    required WidgetRef ref,
    required EventModel event,
    required AppLocalizations l10n,
  }) {
    final state = rootScaffoldMessengerKey.currentState;
    if (state == null) return;

    _snackTimer?.cancel();

    // 1. Dọn dẹp tuyệt đối các thông báo cũ
    state.clearSnackBars();

    // 2. Định nghĩa hằng số thời gian
    const snackDuration = Duration(seconds: 3);

    // 3. Hiển thị SnackBar
    state.showSnackBar(
      SnackBar(
        duration: snackDuration, // Vẫn giữ để Flutter biết
        behavior: SnackBarBehavior.floating, // 🔥 Chuyển lại thành floating
        width: 420, // Thêm khoảng cách cho đẹp (chỉ dùng được với floating)
        shape: RoundedRectangleBorder(
          // Bo góc cho chuyên nghiệp
          borderRadius: BorderRadius.circular(10),
        ),
        content: Text(l10n.movedToTrash),
        showCloseIcon: true,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () {
            _snackTimer?.cancel();
            ref.read(eventsProvider.notifier).restoreEvent(event.id);
            state.hideCurrentSnackBar();
          },
        ),
      ),
    );

    // 4. 🔥 BIỆN PHÁP MẠNH: Tự tạo Timer để ép đóng
    _snackTimer = Timer(snackDuration, () {
      rootScaffoldMessengerKey.currentState?.hideCurrentSnackBar();
    });
  }


  static void showRestoreSnackBar({
  required BuildContext context,
  required WidgetRef ref,
  required EventModel event,
  required AppLocalizations l10n,
}) {
  final state = rootScaffoldMessengerKey.currentState;
  if (state == null) return;

  // 1. Dọn dẹp các snackbar cũ và timer cũ
  _snackTimer?.cancel();
  state.clearSnackBars();

  const snackDuration = Duration(seconds: 3);

  state.showSnackBar(
    SnackBar(
      duration: snackDuration,
      behavior: SnackBarBehavior.floating,
      width: 420,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: Colors.green.shade800, // Màu xanh lá cho khôi phục
      showCloseIcon: true, // Nút đóng (X)
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(l10n.eventRestored)),
        ],
      ),
      action: SnackBarAction(
        label: l10n.undo, // Nút hoàn tác
        textColor: Colors.white,
        onPressed: () {
          _snackTimer?.cancel();
          // Hoàn tác của "Khôi phục" chính là "Xóa tạm" lại vào thùng rác
          ref.read(eventsProvider.notifier).softDeleteEvent(event.id);
          state.hideCurrentSnackBar();
        },
      ),
    ),
  );

  // 2. Thiết lập Timer để tự động đóng sau 3 giây (đồng bộ với duration)
  _snackTimer = Timer(snackDuration, () {
    rootScaffoldMessengerKey.currentState?.hideCurrentSnackBar();
  });
}
}
