import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../config/app_config.dart';
import '../providers/app_providers.dart';
import '../../l10n/app_localizations.dart';
import '../pages/event_detail_panel.dart'; // Đảm bảo đúng đường dẫn tới EventDetailPanel

class TrashPage extends ConsumerWidget {
  const TrashPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final allEventsAsync = ref.watch(eventsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.trash),
        flexibleSpace: AppColors.appBarGradient,
        centerTitle: true,
      ),
      body: allEventsAsync.when(
        data: (allEvents) {
          // 1. Lọc lấy các sự kiện đã xóa tạm thời
          final deletedEvents = allEvents.where((e) => e.isDeleted).toList();

          // 🔥 2. SẮP XẾP: Mới nhất (vừa xóa xong) lên đầu
          deletedEvents.sort((a, b) {
            final dateA = a.deletedAt ?? DateTime(2000);
            final dateB = b.deletedAt ?? DateTime(2000);
            return dateB
                .compareTo(dateA); // B so với A để đảo ngược (mới -> cũ)
          });

          // THƯỜNG TRƯỜNG HỢP THÙNG RÁC TRỐNG
          if (deletedEvents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.delete_outline,
                        size: 80, color: Colors.grey.withValues(alpha: 0.5)),
                    const SizedBox(height: 16),
                    Text(l10n.emptyTrash,
                        style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      l10n.trashNote,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // TRƯỜNG HỢP THÙNG RÁC CÓ DỮ LIỆU
          return Column(
            children: [
              // 1. Header: Ghi chú + Nút xóa tất cả
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.orange.withValues(alpha: 0.1),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.trashNote,
                        style: const TextStyle(
                            fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _confirmClearAll(context, ref, l10n),
                      icon: const Icon(Icons.delete_forever,
                          color: Colors.red, size: 18),
                      // 🔥 CẬP NHẬT DÒNG NÀY:
                      label: Text(
                        // 🔥 Gọi hàm l10n và truyền length vào
                        l10n.clearAllWithCount(deletedEvents.length.toString()), 
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Danh sách sự kiện
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: deletedEvents.length,
                  itemBuilder: (context, index) {
                    final event = deletedEvents[index];

                    // Tính số ngày còn lại (30 ngày)
                    final daysInTrash = DateTime.now()
                        .difference(event.deletedAt ?? DateTime.now())
                        .inDays;
                    final daysLeft = (30 - daysInTrash).clamp(0, 30);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        onTap: () {
                          // 🔥 MỞ TRANG CHI TIẾT CHẾ ĐỘ CHỈ XEM
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventDetailPanel(
                                event: event,
                                isReadOnly: true, // 👈 Chỉ xem, không sửa
                                onClose: () => Navigator.pop(context),
                              ),
                            ),
                          );
                        },
                        leading: CircleAvatar(
                            backgroundColor: event.color.withValues(alpha: 0.2),
                            child: Icon(Icons.event, color: event.color)),
                        title: Text(
                            event.title.isEmpty ? l10n.noTitle : event.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('dd/MM/yyyy HH:mm')
                                .format(event.startTime)),
                            Text(
                              l10n.daysRemaining(daysLeft.toString()),
                              style: TextStyle(
                                  color:
                                      daysLeft < 5 ? Colors.red : Colors.orange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Trong ListView của TrashPage
                            IconButton(
                              icon: const Icon(Icons.restore,
                                  color: Colors.green),
                              onPressed: () {
                                // 1. Thực hiện khôi phục
                                ref
                                    .read(eventsProvider.notifier)
                                    .restoreEvent(event.id);

                                // 2. Hiển thị thông báo có nút Hoàn tác
                                EventUiActions.showRestoreSnackBar(
                                  context: context,
                                  ref: ref,
                                  event: event, // Truyền event hiện tại vào
                                  l10n: l10n,
                                );
                              },
                              tooltip: l10n.restore,
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_forever,
                                  color: Colors.red),
                              onPressed: () => _confirmPermanentDelete(
                                  context, ref, event.id, l10n),
                              tooltip: l10n.permanentDelete,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        }, // Kết thúc data
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ), // Kết thúc body (when)
    );
  }

  // HÀM XÁC NHẬN XÓA TẤT CẢ
  void _confirmClearAll(
      BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xóa sạch thùng rác?"),
        content: const Text(
            "Tất cả sự kiện trong thùng rác sẽ bị xóa vĩnh viễn và không thể khôi phục."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Xóa sạch", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      ref.read(eventsProvider.notifier).clearTrash();
    }
  }

  // HÀM XÁC NHẬN XÓA VĨNH VIỄN TỪNG CÁI
  void _confirmPermanentDelete(BuildContext context, WidgetRef ref, String id,
      AppLocalizations l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.permanentDelete),
        content: Text(l10n.confirmPermanentDelete),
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

    if (confirm == true) {
      ref.read(eventsProvider.notifier).deleteEvent(id);
    }
  }
}
