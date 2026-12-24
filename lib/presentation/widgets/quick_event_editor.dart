import 'package:flutter/material.dart';
import '../../data/models/event_model.dart';
import '../../l10n/app_localizations.dart'; // 👈 THÊM
import '../providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'event_styling_widgets.dart';

class QuickEventEditor extends ConsumerStatefulWidget {
  final EventModel event;
  final ScrollController scrollController;
  final VoidCallback onCancel;
  final ValueChanged<EventModel> onSave;
  final VoidCallback? onDelete;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final ValueChanged<EventModel>? onTextChanged; // 👈 Callback khi text change
  final VoidCallback? onDragHandleTap; // 👈 Callback khi tap drag handle
  final bool canUndo;
  final bool canRedo;
  final double height;
  const QuickEventEditor({
    super.key,
    required this.event,
    required this.height,
    required this.scrollController,
    required this.onCancel,
    required this.onSave,
    this.onDelete,
    this.onUndo,
    this.onRedo,
    this.onTextChanged, // 👈 THÊM
    this.onDragHandleTap, // 👈 THÊM
    this.canUndo = false,
    this.canRedo = false,
  });

  @override
  ConsumerState<QuickEventEditor> createState() => _QuickEventEditorState(); 
}

class _QuickEventEditorState extends ConsumerState<QuickEventEditor> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late FocusNode _titleFocusNode;
  late FocusNode _descFocusNode;
  late Color _selectedColor;
  bool get isCollapsed => widget.height <= 60;
  late String? _selectedBackground;
  late double _opacity;
  late bool _isBellOn;
  AppLocalizations get l10n => AppLocalizations.of(context)!;
void _notifyChange() {
  if (widget.onTextChanged != null) {
    widget.onTextChanged!(
      widget.event.copyWith(
        title: _titleController.text,
        description: _descController.text,
        color: _selectedColor,
        background: _selectedBackground,
        opacity: _opacity,
        reminders: _isBellOn ? ref.read(reminderMemoryProvider(widget.event.id)) : [],
      ),
    );
  }
}
@override
void didUpdateWidget(covariant QuickEventEditor oldWidget) {
  super.didUpdateWidget(oldWidget);
  
  // 🎯 Sync controllers CHỈ khi event ID thay đổi (editing different event)
  // KHÔNG sync khi title/description thay đổi do callback (tránh conflict)
  if (oldWidget.event.id != widget.event.id ||
      oldWidget.event.startTime != widget.event.startTime ||
      oldWidget.event.endTime != widget.event.endTime) {
    _titleController.text = widget.event.title;
    _descController.text = widget.event.description;
    _selectedColor = widget.event.color;
   _selectedBackground = widget.event.background; // 👈 Không có default value
   _opacity = widget.event.opacity;
    
  }
  
}

void _toggleBell() {
    setState(() {
      _isBellOn = !_isBellOn;
      
      List<Map<String, dynamic>> updatedReminders;
      
      if (_isBellOn) {
        // BẬT: Lấy lại danh sách từ bộ nhớ tạm của đúng ID này
        updatedReminders = ref.read(reminderMemoryProvider(widget.event.id));
      } else {
        // TẮT: Gửi mảng rỗng ra ngoài để UI và DB hiểu là tắt
        updatedReminders = [];
      }

      if (widget.onTextChanged != null) {
        widget.onTextChanged!(
          widget.event.copyWith(
            title: _titleController.text,
            description: _descController.text,
            reminders: updatedReminders, // ✅ Đồng bộ reminders
            color: _selectedColor,
            background: _selectedBackground,
            opacity: _opacity,
          ),
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.event.title);
    _descController =
        TextEditingController(text: widget.event.description);
    _titleFocusNode = FocusNode();
    _descFocusNode = FocusNode();
    _selectedColor = widget.event.color;
   _selectedBackground = widget.event.background; // 👈 Không có default value
  _opacity = widget.event.opacity;
  
    // Listen to text changes and notify parent + rebuild for clear button
    _titleController.addListener(() {
      setState(() {}); // Rebuild for clear button visibility
      if (widget.onTextChanged != null) {
        widget.onTextChanged!(
          widget.event.copyWith(
            title: _titleController.text,
            description: _descController.text,
            background: _selectedBackground,
          ),
        );
      }
    });

    // Kiểm tra xem sự kiện truyền vào có nhắc nhở không
    _isBellOn = widget.event.reminders.isNotEmpty;

    // Nếu có dữ liệu, hãy cập nhật nó vào bộ nhớ tạm của ID này ngay lập tức
    if (_isBellOn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(reminderMemoryProvider(widget.event.id).notifier).state = 
            List.from(widget.event.reminders);
      });
    }

    _descController.addListener(() {
      setState(() {}); // Rebuild for clear button visibility
      if (widget.onTextChanged != null) {
        widget.onTextChanged!(
          widget.event.copyWith(
            title: _titleController.text,
            description: _descController.text,
            background: _selectedBackground,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _titleFocusNode.dispose();
    _descFocusNode.dispose();
    super.dispose();
  }
String _timeRange() {
  final s = widget.event.startTime;
  final e = widget.event.endTime;

  // Kiểm tra xem có cùng ngày/tháng/năm không
  bool isSameDay = s.year == e.year && s.month == e.month && s.day == e.day;

  // Hàm helper format giờ:phút
  String fTime(DateTime t) =>
      '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  
  // Hàm helper format ngày/tháng
  String fDate(DateTime t) => '(${t.day}/${t.month})';

  if (isSameDay) {
    // Định dạng cũ nếu cùng ngày: 08:00 – 09:00
    return '${fTime(s)} – ${fTime(e)}';
  } else {
    // Định dạng liên ngày: 1:00 (2/4) – 2:00 (3/4)
    return '${fTime(s)} ${fDate(s)} – ${fTime(e)} ${fDate(e)}';
  }
}

@override
Widget build(BuildContext context) {
  final isCollapsed = widget.height <= 60;
  final theme = Theme.of(context);

  return Material(
    elevation: 12,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    child: Stack(
      children: [
        // Top border
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 1,
          child: Container(
            color: Colors.grey[400],
          ),
        ),

        Positioned.fill(
          top: 58,
          child: SingleChildScrollView(
            controller: widget.scrollController,
            physics: const ClampingScrollPhysics(),
            child: Opacity(
              opacity: isCollapsed ? 0 : 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 🔥 PHẦN THỜI GIÁN ĐÃ SỬA:
                    InkWell(
                      onTap: widget.onDragHandleTap, // Kích hoạt mở full ngăn kéo
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        child: Text(
                          _timeRange(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary, // Đổi màu để báo hiệu có thể nhấn
                          ),
                        ),
                      ),
                    ),

                    TextField(
                      controller: _titleController,
                      focusNode: _titleFocusNode,
                      decoration: InputDecoration(
                        hintText: l10n.eventTitle,
                        border: InputBorder.none,
                        suffixIcon: _titleFocusNode.hasFocus && _titleController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () => _titleController.clear(),
                              )
                            : null,
                      ),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    TextField(
                      controller: _descController,
                      focusNode: _descFocusNode,
                      decoration: InputDecoration(
                        hintText: l10n.description,
                        hintStyle: const TextStyle(fontSize: 15),
                        border: InputBorder.none,
                        suffixIcon: _descFocusNode.hasFocus && _descController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () => _descController.clear(),
                              )
                            : null,
                      ),
                      maxLines: 2,
                    ),

                    // Color Picker

// 1. Color Picker
Row(
  children: [
    SizedBox(width: 80, child: Text(l10n.color, style: const TextStyle(fontSize: 15))),
    Expanded(
      child: EventColorPicker(
        selectedColor: _selectedColor,
        onColorSelected: (color) {
          setState(() => _selectedColor = color);
          _notifyChange(); // Hàm helper để gửi callback onTextChanged
        },
      ),
    ),
  ],
),

const SizedBox(height: 16),

// 2. Background Picker
Row(
  children: [
    SizedBox(width: 80, child: Text(l10n.background, style: const TextStyle(fontSize: 15))),
    Expanded(
      child: EventBackgroundPicker(
        selectedBackground: _selectedBackground,
        onBackgroundSelected: (bgId) {
          setState(() {
            _selectedBackground = bgId;
            if (bgId == null) _opacity = 0.5;
          });
          _notifyChange();
        },
      ),
    ),
  ],
),

// --- OPACITY SLIDER (Dùng trong QuickEventEditor) ---
if (_selectedBackground != null) ...[
  const SizedBox(height: 12), // Khoảng cách nhỏ hơn bên Detail một chút cho gọn
  EventOpacitySlider(
    opacity: _opacity,
    label: l10n.opacity,
    labelWidth: 60, 
    fontSize: 15,
    onChanged: (value) {
      setState(() => _opacity = value);
      
      // 🔥 QUAN TRỌNG: Gọi hàm này để báo cho Parent (Calendar) 
      // cập nhật độ mờ của sự kiện ngay lập tức khi đang kéo
      _notifyChange(); 
    },
  ),
],
const SizedBox(height: 12),
]
                
                ),
              ),
            ),
          ),
        ),

        // DRAG HANDLE
        Positioned(
          top: 6,
          left: 0,
          right: 0,
          height: 8,
          child: GestureDetector(
            onTap: widget.onDragHandleTap,
            child: Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),
          ),
        ),

        // HEADER
        Positioned(
          top: 16,
          left: 0,
          right: 0,
          height: 40,
          child: Row(
            children: [
              if (widget.onDelete != null)
                IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete),
                  onPressed: widget.onDelete,
                ),

              const Spacer(),

              // ✅ NÚT HÌNH CÁI CHUÔNG (MỚI THÊM)
              IconButton(
                tooltip: l10n.notification,
                icon: Icon(
                  _isBellOn ? Icons.notifications_active : Icons.notifications_off_outlined,
                  color: _isBellOn ? theme.colorScheme.primary : Colors.grey, // Dùng theme cho chuẩn
                ),
                onPressed: _toggleBell,
              ),


              IconButton(
                tooltip: widget.canUndo ? l10n.undo : null,
                icon: const Icon(Icons.undo),
                onPressed: widget.canUndo ? widget.onUndo : null,
              ),

              IconButton(
                tooltip: widget.canRedo ? l10n.redo : null,
                icon: const Icon(Icons.redo),
                onPressed: widget.canRedo ? widget.onRedo : null,
              ),

              IconButton(
                tooltip: l10n.save,
                icon: const Icon(Icons.check),
                 onPressed: () {
                  widget.onSave(
                    widget.event.copyWith(
                      title: _titleController.text,
                      description: _descController.text,
                      color: _selectedColor,            // 🔥 THÊM
                      background: _selectedBackground,  // 🔥 THÊM
                      opacity: _opacity, 
                    ),
                  );
                },
              ),

              IconButton(
                tooltip: l10n.cancel,
                icon: const Icon(Icons.close),
                onPressed: widget.onCancel,
              ),

              const SizedBox(width: 8),
            ],
          ),
        ),
      ],
    ),
  );
}

}
