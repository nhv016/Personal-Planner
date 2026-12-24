import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_planner/config/app_config.dart';
import 'package:personal_planner/presentation/providers/auth_providers.dart';

class AccountSettingsDialog extends ConsumerWidget {
  final VoidCallback? onChangePassword;
  final VoidCallback? onDeleteAccount;
  final VoidCallback? onEditName;

  const AccountSettingsDialog({
    Key? key,
    this.onChangePassword,
    this.onDeleteAccount,
    this.onEditName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with back button
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Quay lại'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
                const Spacer(),
                const Text(
                  'Cài đặt Tài khoản',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Edit name option
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Sửa tên tài khoản'),
              subtitle: const Text('Cập nhật tên hiển thị của bạn'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.of(context).pop();
                onEditName?.call();
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),

            // Change password option - only for email/password users
            Consumer(
              builder: (context, ref, child) {
                final authState = ref.watch(authStateProvider);
                
                return authState.when(
                  data: (user) {
                    // Check if user signed in with Google/OAuth
                    final isGoogleSignIn = user?.providerData.any(
                      (p) => p.providerId.contains('google'),
                    ) ?? false;
                    
                    // Completely hide change password for Google users
                    if (isGoogleSignIn) {
                      return const SizedBox.shrink();
                    }
                    
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.lock),
                          title: const Text('Đổi mật khẩu'),
                          subtitle: const Text('Cập nhật mật khẩu của bạn'),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.of(context).pop();
                            onChangePassword?.call();
                          },
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Divider(),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (err, stack) => const SizedBox.shrink(),
                );
              },
            ),

            // Delete account option
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'Xóa tài khoản',
                style: TextStyle(color: Colors.red),
              ),
              subtitle: const Text('Xóa tài khoản và tất cả dữ liệu'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.red),
              onTap: () {
                Navigator.of(context).pop();
                onDeleteAccount?.call();
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showAccountSettingsDialog(
  BuildContext context, {
  VoidCallback? onChangePassword,
  VoidCallback? onDeleteAccount,
  VoidCallback? onEditName,
}) {
  showDialog(
    context: context,
    builder: (context) => AccountSettingsDialog(
      onChangePassword: onChangePassword,
      onDeleteAccount: onDeleteAccount,
      onEditName: onEditName,
    ),
  );
}
