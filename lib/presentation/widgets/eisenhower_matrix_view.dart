import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/app_providers.dart';
import '../../data/models/event_model.dart';
import '../pages/event_detail_panel.dart';
import '../../l10n/app_localizations.dart';
import 'package:uuid/uuid.dart'; // Để dùng được class Uuid
import '../../config/app_config.dart'; // Để dùng được AppColors (kiểm tra lại đường dẫn cho đúng dự án của bạn)

class EisenhowerMatrixView extends ConsumerWidget {
  const EisenhowerMatrixView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(eventsProvider);
    final l10n = AppLocalizations.of(context)!;

    return eventsAsync.when(
      data: (allEvents) {
        final activeEvents = allEvents.where((e) => !e.isDeleted).toList();

final q1 = activeEvents.where((e) => _getQuadrant(e) == 'Q1').toList();
final q2 = activeEvents.where((e) => _getQuadrant(e) == 'Q2').toList();
final q3 = activeEvents.where((e) => _getQuadrant(e) == 'Q3').toList();
final q4 = activeEvents.where((e) => _getQuadrant(e) == 'Q4').toList();

        return Column(
          children: [
            _buildTopAxis(l10n),
            Expanded(
              child: Row(
                children: [
                  _buildLeftAxis(l10n),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              _buildModernBox(context, ref, 'Làm ngay', 'Q1', const Color(0xFFFB3E3E), Icons.bolt_rounded, q1, activeEvents),
                              _buildModernBox(context, ref, 'Lên lịch', 'Q2', const Color(0xFF3E86FB), Icons.calendar_today_rounded, q2, activeEvents),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              _buildModernBox(context, ref, 'Ủy quyền', 'Q3', const Color(0xFFFBA33E), Icons.share_arrival_time_rounded, q3, activeEvents),
                              _buildModernBox(context, ref, 'Loại bỏ', 'Q4', const Color(0xFF3EFB7C), Icons.delete_outline_rounded, q4, activeEvents),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text("Lỗi: $err")),
    );
  }

  String? _getQuadrant(EventModel e) {
  // Kiểm tra xem trong tags có nhãn nào bắt đầu bằng 'matrix_' không
  try {
    final matrixTag = e.tags.firstWhere((tag) => tag.startsWith('matrix_'));
    return matrixTag.split('_')[1]; // Trả về 'Q1', 'Q2', 'Q3' hoặc 'Q4'
  } catch (e) {
    return null; // Không nằm trong ma trận
  }
}

  String _formatFullTime(DateTime start, DateTime end) {
  // Định dạng Giờ:Phút (Ngày/Tháng)
  String f(DateTime dt) => "${DateFormat('H:mm').format(dt)} (${dt.day}/${dt.month})";
  return "${f(start)} - ${f(end)}";
}

  Widget _buildModernBox(BuildContext context, WidgetRef ref, String title, String id, Color themeColor, IconData icon, List<EventModel> tasks, List<EventModel> allEvents) {
  return Expanded(
    child: DragTarget<EventModel>(
      onAcceptWithDetails: (details) => _moveEventToQuadrant(ref, details.data, id),
      builder: (context, candidateData, _) {
        return Container( // Bọc ngoài cùng để tránh GestureDetector xung đột
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(color: themeColor.withValues(alpha: 0.08), blurRadius: 15, offset: const Offset(0, 8)),
              if (candidateData.isNotEmpty) BoxShadow(color: themeColor.withValues(alpha: 0.3), spreadRadius: 2, blurRadius: 10),
            ],
            border: Border.all(color: candidateData.isNotEmpty ? themeColor : Colors.grey.shade200, width: 1.5),
          ),
          child: Column(
            children: [
              // --- HEADER BOX: Nơi chứa tiêu đề và nút THÊM ---
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
                child: Row(
                  children: [
                    Icon(icon, color: themeColor, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text("$title (${tasks.length})", style: TextStyle(fontWeight: FontWeight.w900, color: themeColor, fontSize: 12)),
                    ),
                    // 🔥 NÚT THÊM MỚI (To và rõ ràng)
                     // 🔥 NÚT THÊM: Truyền quadrantId vào để xử lý đúng ô
                    IconButton(
                      icon: Icon(Icons.add_circle, color: themeColor, size: 24),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _handleAddTask(context, id), // id ở đây là 'Q1', 'Q2'...
                    ),
                  ],
                ),
              ),

              // --- THÂN BOX: Bấm vào đây để hiện danh sách ---
              Expanded(
                child: ClipRRect( // 🔥 THÊM WIDGET NÀY
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)), // Khớp với bo góc dưới của box
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showPicker(context, ref, id, allEvents), // Hiện danh sách sự kiện
                  child: tasks.isEmpty 
                    ? Center(child: Icon(Icons.list_alt, color: themeColor.withValues(alpha: 0.2), size: 60)) // Hiện icon mờ nếu trống
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) => _buildTaskCard(context, ref, tasks[index]),
                      ),
                  
                ),
              ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

  Widget _buildTaskCard(BuildContext context, WidgetRef ref, EventModel task) {
    return LongPressDraggable<EventModel>(
      data: task,
      onDraggableCanceled: (velocity, offset) {
      _moveEventToQuadrant(ref, task, 'REMOVE');
    },
      feedback: Material(color: Colors.transparent, child: _cardUI(task, isFeedback: true)),
      childWhenDragging: Opacity(opacity: 0.2, child: _cardUI(task)),
      child: GestureDetector(
       onTap: () async {
    // 1. Chờ kết quả trả về từ trang Detail
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailPanel(
          event: task,
          isEditingExisting: true,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );

    // 2. Nếu nhận được tín hiệu đã xóa, hãy hiện SnackBar ngay tại trang Eisenhower
    if (result == "show_undo_snack" && context.mounted) {
      EventUiActions.showUndoSnackBar(
        context: context,
        ref: ref,
        event: task, // Dùng chính biến 'task' này để hoàn tác nếu cần
        l10n: AppLocalizations.of(context)!,
      );
    }
  }, child: _cardUI(task),
      ),
    );
  }

  Widget _cardUI(EventModel task, {bool isFeedback = false}) {
    return Container(
      width: isFeedback ? 160 : double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: task.color, // 🔥 TÔ MÀU TOÀN BỘ CARD
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: task.color.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.title.isEmpty ? "(Trống)" : task.title,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
           const SizedBox(height: 2),
        // 🔥 CẬP NHẬT DÒNG NÀY:
        Text(
          _formatFullTime(task.startTime, task.endTime),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85), 
            fontSize: 8.5, // Giảm nhẹ size để đủ chỗ cho chuỗi dài
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis, // Nếu quá dài vẫn hiện ...
        ),
        ],
      ),
    );
  }

  void _showPicker(BuildContext context, WidgetRef ref, String quadrantId, List<EventModel> allEvents) {
    final int currentQuadrantCount = allEvents.where((e) => _getQuadrant(e) == quadrantId).length;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text("Quản lý ô ${_getQuadrantName(quadrantId)} ($currentQuadrantCount)", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: allEvents.length,
                itemBuilder: (context, index) {
                  final e = allEvents[index];
                 

                  // 1. Lấy mã ID của Box hiện tại (Q1, Q2...) dựa trên Tag
  final String? currentBoxId = _getQuadrant(e); 
  
  // 2. Chuyển mã ID thành tên hiển thị (Làm ngay, Lên lịch...)
  final String? currentBoxName = currentBoxId != null ? _getQuadrantName(currentBoxId) : null;

                  return ListTile(
  leading: CircleAvatar(backgroundColor: e.color, radius: 10),
  title: Text(
    e.title.isEmpty ? "(Trống)" : e.title, 
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
  ),
  
  // 1. Phần hiển thị thông tin
  subtitle: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(_formatFullTime(e.startTime, e.endTime), style: const TextStyle(fontSize: 11)),
      if (currentBoxName != null) 
        Text(
          "📍 Sự kiện $currentBoxName", 
          style: TextStyle(
            fontSize: 11, 
            color: Colors.blue.shade700, 
            fontWeight: FontWeight.w600
          )
        ),
    ],
  ),

  // 2. Icon hiển thị (Bây giờ chỉ để nhìn, không bắt sự kiện riêng nữa để tránh lệch)
  trailing: Icon(
    currentBoxId == quadrantId ? Icons.remove_circle : Icons.add_circle_outline,
    color: currentBoxId == quadrantId ? Colors.orange : Colors.blue,
    size: 24,
  ),

  // 3. 🔥 LOGIC TỔNG CHO CẢ DÒNG: Bấm vào bất kỳ đâu cũng chạy
  onTap: () {
    if (currentBoxId == quadrantId) {
      // Nếu đang ở đúng ô này -> Thực hiện GỠ
      _moveEventToQuadrant(ref, e, 'REMOVE');
    } else {
      // Nếu chưa có hoặc đang ở ô khác -> Thực hiện THÊM/CHUYỂN vào ô này
      _moveEventToQuadrant(ref, e, quadrantId);
    }
    
    // Đóng danh sách sau khi chọn xong
    Navigator.pop(context);
  },
);
},
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _moveEventToQuadrant(WidgetRef ref, EventModel event, String targetQ) {
  // 1. Copy danh sách tag cũ
  List<String> newTags = List.from(event.tags);
  
  // 2. Xóa bỏ tất cả các nhãn ma trận cũ nếu có
  newTags.removeWhere((tag) => tag.startsWith('matrix_'));

  // 3. Nếu không phải là lệnh XÓA, thì thêm nhãn của ô mới vào
  if (targetQ != 'REMOVE') {
    newTags.add('matrix_$targetQ');
  }

  // 4. Cập nhật sự kiện (Giữ nguyên ngày giờ và danh mục gốc)
  ref.read(eventsProvider.notifier).updateEvent(event.copyWith(
    tags: newTags,
  ));
}

  String _getQuadrantName(String id) {
    if (id == 'Q1') return "Làm ngay";
    if (id == 'Q2') return "Lên lịch";
    if (id == 'Q3') return "Ủy quyền";
    return "Loại bỏ";
  }

  Widget _buildTopAxis(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.only(left: 40, top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _axisLabel("KHẨN CẤP"),
          _axisLabel("KHÔNG KHẨN CẤP"),
        ],
      ),
    );
  }

  Widget _buildLeftAxis(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        RotatedBox(quarterTurns: 3, child: _axisLabel("QUAN TRỌNG")),
        RotatedBox(quarterTurns: 3, child: _axisLabel("ÍT QUAN TRỌNG")),
      ],
    );
  }

  Widget _axisLabel(String text) {
  return ShaderMask(
    // 🔥 1. Chọn chế độ trộn màu: srcIn giúp Gradient chỉ hiển thị bên trong các nét chữ
    blendMode: BlendMode.srcIn,
    
    // 🔥 2. Định nghĩa dải màu Gradient
    shaderCallback: (bounds) => const LinearGradient(
      colors: [
        Color.fromARGB(255, 99, 206, 230), // Màu xanh nhạt
        Color.fromARGB(255, 42, 39, 210),  // Màu tím đậm
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
    
    // 3. Nội dung chữ
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'AppFont', // Đã sửa lỗi String ở bước trước
        fontSize: 15, 
        fontWeight: FontWeight.w900, 
        letterSpacing: 1.0, // Tăng khoảng cách chữ cho dễ nhìn
      ),
    ),
  );
}

 void _handleAddTask(BuildContext context, String quadrantId) async {
  DateTime targetDate = DateTime.now();
  if (quadrantId == 'Q2' || quadrantId == 'Q4') {
    targetDate = targetDate.add(const Duration(days: 2));
  }

  // 2. Tạo một đối tượng Event "mồi" có sẵn nhãn của ô này
  final newEventTemplate = EventModel(
    id: const Uuid().v4(),
    title: '',
    description: '',
    startTime: targetDate,
    endTime: targetDate.add(const Duration(hours: 1)),
    color: AppColors.primary,
    // 🔥 QUAN TRỌNG: Gán nhãn để nó thuộc về ô này ngay lập tức
    tags: ['matrix_$quadrantId'], 
  );

  // Chờ kết quả từ trang Detail
  final result = await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => EventDetailPanel(
        event: newEventTemplate,
        defaultDate: targetDate,
        onClose: () => Navigator.pop(context),
      ),
    ),
  );

  // 🔥 Nếu trong lúc tạo mới mà lỡ bấm xóa, vẫn hiện SnackBar hoàn tác
  if (result == "show_undo_snack" && context.mounted) {
     // Vì lúc này chưa có object event cũ, ta không truyền 'event' vào 
     // hoặc bạn có thể truyền kèm dữ liệu từ trang Detail về nếu muốn hoàn tác chuẩn 100%.
  }
}

}