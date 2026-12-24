import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/sync_notifier.dart';
import '../providers/app_providers.dart';

/// Sync Status Widget - Shows current sync status
class SyncStatusWidget extends ConsumerWidget {
  final double? width;
  final double? height;

  const SyncStatusWidget({
    Key? key,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncNotifierProvider);

    // Don't show if idle and no error
    if (syncState.state == SyncState.idle && syncState.error == null) {
      return const SizedBox.shrink();
    }

    Color backgroundColor;
    Color textColor;
    IconData icon;
    String message = syncState.message ?? '';

    switch (syncState.state) {
      case SyncState.syncing:
        backgroundColor = Colors.blue.shade50;
        textColor = Colors.blue.shade900;
        icon = Icons.cloud_sync;
        message = syncState.message ?? 'Đang đồng bộ...';
        break;
      case SyncState.success:
        backgroundColor = Colors.green.shade50;
        textColor = Colors.green.shade900;
        icon = Icons.cloud_done;
        message = syncState.message ?? 'Đồng bộ thành công';
        break;
      case SyncState.error:
        backgroundColor = Colors.red.shade50;
        textColor = Colors.red.shade900;
        icon = Icons.cloud_off;
        message = syncState.error ?? 'Lỗi đồng bộ';
        break;
      case SyncState.partial:
        backgroundColor = Colors.orange.shade50;
        textColor = Colors.orange.shade900;
        icon = Icons.cloud_queue;
        message = syncState.message ?? 'Phần đồng bộ thành công';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      width: width ?? double.infinity,
      height: height ?? 56,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: textColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: syncState.state == SyncState.syncing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(textColor),
                    ),
                  )
                : Icon(icon, color: textColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (syncState.itemsSynced != null)
                  Text(
                    '${syncState.itemsSynced} mục',
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (syncState.state == SyncState.error)
            IconButton(
              icon: Icon(Icons.close, color: textColor, size: 20),
              onPressed: () {
                ref.read(syncNotifierProvider.notifier).clearError();
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}

/// Sync Button - Trigger full sync
class SyncButton extends ConsumerWidget {
  final double? size;
  final bool isCompact;

  const SyncButton({
    Key? key,
    this.size,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncNotifierProvider);
    final isLoading = syncState.state == SyncState.syncing;

    if (isCompact) {
      return IconButton(
        icon: isLoading
            ? SizedBox(
                width: size ?? 24,
                height: size ?? 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(
                    Theme.of(context).primaryColor,
                  ),
                ),
              )
            : Icon(
                Icons.cloud_upload,
                size: size ?? 24,
                color: syncState.state == SyncState.error
                    ? Colors.red
                    : syncState.state == SyncState.success
                        ? Colors.green
                        : null,
              ),
        onPressed: isLoading ? null : () => _handleSync(context, ref),
        tooltip: 'Đồng bộ lên tài khoản',
      );
    }

    return ElevatedButton.icon(
      icon: isLoading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(
                  Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
            )
          : const Icon(Icons.cloud_upload),
      label: Text(
        isLoading ? 'Đang đồng bộ...' : 'Xác nhận lên tài khoản',
      ),
      onPressed: isLoading ? null : () => _handleSync(context, ref),
    );
  }

  Future<void> _handleSync(BuildContext context, WidgetRef ref) async {
    try {
      final user = ref.read(userProvider).value;
      final events = ref.read(eventsProvider).value ?? [];
      final habits = ref.read(habitsProvider).value ?? [];

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng đăng nhập để sử dụng tính năng này'),
          ),
        );
        return;
      }

      await ref.read(syncNotifierProvider.notifier).fullSync(
        userId: user.id,
        user: user,
        events: events,
        habits: habits,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đồng bộ ${events.length + habits.length} mục thành công!',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

/// Sync Settings Dialog
class SyncSettingsDialog extends ConsumerWidget {
  const SyncSettingsDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncNotifierProvider);
    final enableAutoSync = ref.watch(enableAutoSyncProvider);

    return AlertDialog(
      title: const Text('Đồng bộ dữ liệu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sync Status Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.blue.shade200,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info,
                    color: Colors.blue.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      syncState.lastSyncedAt != null
                          ? 'Lần đồng bộ cuối cùng: ${_formatTime(syncState.lastSyncedAt!)}'
                          : 'Chưa đồng bộ',
                      style: TextStyle(
                        color: Colors.blue.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Auto Sync Setting
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Đồng bộ tự động',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                Switch(
                  value: enableAutoSync,
                  onChanged: (value) {
                    ref.read(enableAutoSyncProvider.notifier).state = value;
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Manual Sync Button
            if (syncState.state != SyncState.syncing)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Đồng bộ ngay'),
                  onPressed: () => _handleFullSync(context, ref),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(
                            Theme.of(context).primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text('Đang đồng bộ...'),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Download Options
            const Text(
              'Tùy chọn khác',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.cloud_download),
                label: const Text('Tải sự kiện từ đám mây'),
                onPressed: syncState.state == SyncState.syncing
                    ? null
                    : () => _downloadEvents(context, ref),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.cloud_download),
                label: const Text('Tải thói quen từ đám mây'),
                onPressed: syncState.state == SyncState.syncing
                    ? null
                    : () => _downloadHabits(context, ref),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
      ],
    );
  }

  Future<void> _handleFullSync(BuildContext context, WidgetRef ref) async {
    try {
      final user = ref.read(userProvider).value;
      final events = ref.read(eventsProvider).value ?? [];
      final habits = ref.read(habitsProvider).value ?? [];

      if (user == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vui lòng đăng nhập')),
          );
        }
        return;
      }

      await ref.read(syncNotifierProvider.notifier).fullSync(
        userId: user.id,
        user: user,
        events: events,
        habits: habits,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  Future<void> _downloadEvents(BuildContext context, WidgetRef ref) async {
    try {
      final user = ref.read(userProvider).value;
      if (user == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vui lòng đăng nhập')),
          );
        }
        return;
      }

      final events = await ref.read(syncNotifierProvider.notifier).downloadEvents(user.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã tải ${events.length} sự kiện')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  Future<void> _downloadHabits(BuildContext context, WidgetRef ref) async {
    try {
      final user = ref.read(userProvider).value;
      if (user == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vui lòng đăng nhập')),
          );
        }
        return;
      }

      final habits = await ref.read(syncNotifierProvider.notifier).downloadHabits(user.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã tải ${habits.length} thói quen')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
}
