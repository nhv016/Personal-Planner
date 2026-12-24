import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';

import '../../config/app_config.dart';
import '../providers/app_providers.dart';
import '../providers/auth_providers.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/login_dialog.dart';
import '../widgets/email_auth_dialog.dart';
import '../widgets/avatar_picker_dialog.dart';
import '../widgets/account_settings_dialog.dart';
import '../../data/services/notification_service.dart';
import 'trash_page.dart';
import 'help_and_feedback_page.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(languageProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final userEmail = ref.watch(userEmailProvider);
    final userName = ref.watch(userNameProvider);
    final userAvatarAsync = ref.watch(userAvatarWithFallbackProvider);
    final enableNotifications = ref.watch(enableNotificationsProvider);
    final notificationSound = ref.watch(enableNotificationSoundProvider);
    final enableChatBubble = ref.watch(enableChatBubbleProvider);
    final enableAutoSync = ref.watch(enableAutoSyncProvider);
    final weekStart = ref.watch(weekStartProvider);
    final timezone = ref.watch(timezoneProvider);
    final dateFormat = ref.watch(dateFormatProvider);
    final avatarMatrix = ref.watch(avatarMatrixProvider); // Thêm dòng này
    final avatarImgSize = ref.watch(avatarImageSizeProvider); // Thêm dòng này

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        flexibleSpace: AppColors.appBarGradient,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== PROFILE & LOGIN =====
            if (isAuthenticated)
              // Authenticated user layout
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar - clickable
                  GestureDetector(
                    onTap: () {
                      final userAvatar = userAvatarAsync.maybeWhen(
                        data: (avatar) => avatar,
                        orElse: () => null,
                      );
                      showAvatarPickerDialog(
                        context,
                        currentAvatarUrl: userAvatar,
                      );
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.1),
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                      child: userAvatarAsync.when(
                        data: (userAvatar) => userAvatar != null &&
                                userAvatar.isNotEmpty
                            ? Stack(
                                alignment: Alignment.center,
                                children: [
                                  ClipOval(
                                    child: SizedBox(
                                      width: 80,
                                      height: 80,
                                      // Trong SettingsPage, phần hiển thị Avatar
                                      child: Builder(builder: (context) {
  // 1. Kiểm tra loại ảnh (Giữ nguyên logic của bạn)
  final bool isCustomAvatar = userAvatar.startsWith('data:') || 
                              userAvatar.contains('custom_avatars');

  Widget imageWidget;

  // 2. Thay đổi cách load ảnh URL sang CachedNetworkImage để tránh lỗi 429
  if (userAvatar.startsWith('data:')) {
    imageWidget = Image.memory(
      base64Decode(userAvatar.replaceFirst(RegExp(r'data:image/[^;]+;base64,'), '')),
      fit: BoxFit.cover,
    );
  } else {
    // 🔥 DÙNG CACHE CHO ẢNH GOOGLE & FIREBASE URL
    imageWidget = CachedNetworkImage(
      imageUrl: userAvatar,
      fit: BoxFit.cover,
      placeholder: (context, url) => const Center(
        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
      ),
      errorWidget: (context, url, error) => 
          const Icon(Icons.person, size: 40, color: Colors.grey),
    );
  }

  // 3. LOGIC CĂN CHỈNH CHO ẢNH CUSTOM (Giữ nguyên 100% logic toán học của bạn)
  if (isCustomAvatar && avatarMatrix != null && avatarImgSize != null) {
    final editorBoxSize = MediaQuery.of(context).size.width * 0.85;
    final ratio = 80.0 / editorBoxSize;

    double displayW, displayH;
    double aspect = avatarImgSize.width / avatarImgSize.height;
    if (aspect > 1) {
      displayH = 80.0;
      displayW = 80.0 * aspect;
    } else {
      displayW = 80.0;
      displayH = 80.0 / aspect;
    }

    final previewMatrix = avatarMatrix.clone();
    previewMatrix.storage[12] *= ratio;
    previewMatrix.storage[13] *= ratio;

    return Transform(
      transform: previewMatrix,
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: displayW, maxWidth: displayW,
        minHeight: displayH, maxHeight: displayH,
        child: imageWidget,
      ),
    );
  }

  // 4. Nếu là ảnh Google: Trả về trực tiếp widget đã có cache
  return imageWidget;
}),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primary,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    Icons.person,
                                    size: 40,
                                    color: AppColors.primary,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primary,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                        error: (err, stack) => Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(
                              Icons.person,
                              size: 40,
                              color: AppColors.primary,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        loading: () => Stack(
                          alignment: Alignment.center,
                          children: [
                            const CircularProgressIndicator(),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),

                  // User info & buttons
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName ?? l10n.defaultUserName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userEmail ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Buttons horizontal
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            SizedBox(
                              width: (MediaQuery.of(context).size.width -
                                      AppSpacing.lg * 3 -
                                      80 -
                                      AppSpacing.lg) /
                                  2,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  // Show confirmation dialog
                                  final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title:
                                          Text(l10n.confirmLogout),
                                          content: Text(l10n.confirmLogoutMsg),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(false),
                                              child: Text(l10n.cancel),
                                            ),
                                            ElevatedButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(true),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red,
                                                foregroundColor: Colors.white,
                                              ),
                                              child: Text(l10n.logout),
                                            ),
                                          ],
                                        ),
                                      ) ??
                                      false;

                                  if (!confirmed || !context.mounted) return;

                                  // Use signOutProvider to ensure proper cache invalidation
                                  await ref
                                      .read(
                                        authServiceProvider,
                                      )
                                      .signOut();
                                  // Invalidate all auth and sign-in providers to force fresh state
                                  ref.invalidate(authStateProvider);
                                  ref.invalidate(currentUserProvider);
                                  ref.invalidate(userEmailProvider);
                                  ref.invalidate(userNameProvider);
                                  ref.invalidate(userAvatarProvider);
                                  ref.invalidate(
                                      userAvatarWithFallbackProvider);
                                  ref.invalidate(googleSignInProvider);
                                  ref.invalidate(emailSignInProvider);
                                  ref.invalidate(emailSignUpProvider);
                                  ref.invalidate(uploadAvatarProvider);
                                  ref.invalidate(clearAvatarProvider);
                                  ref.invalidate(firstLaunchCompleteProvider);

                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.loggedOut),
                                        backgroundColor: Colors.green,
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.logout, size: 18),
                                label: Text(l10n.logout),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: (MediaQuery.of(context).size.width -
                                      AppSpacing.lg * 3 -
                                      80 -
                                      AppSpacing.lg) /
                                  2,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  showAccountSettingsDialog(
                                    context,
                                    onChangePassword: () =>
                                        _showChangePasswordDialog(context, ref, l10n),
                                    onDeleteAccount: () =>
                                        _showDeleteAccountDialog(context, ref, l10n),
                                    onEditName: () =>
                                        _showEditNameDialog(context, ref, l10n),
                                  );
                                },
                                icon: const Icon(Icons.settings, size: 18),
                                label: Text(l10n.manageAccount),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ),
                  ),
                ],
              )
            else
              // Unauthenticated layout
              Row(
                children: [
                  // Avatar placeholder
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.1),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),

                  // Login & Sign up buttons
                  Expanded(
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              showLoginDialog(
                                context,
                                onSuccess: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.loginSuccess),
                                      backgroundColor: Colors.green,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                              );
                            },
                            icon: const Icon(Icons.login),
                            label: Text(l10n.login),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => EmailAuthDialog(
                                  isSignUp: true,
                                  onSuccess: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.signupSuccess),
                                        backgroundColor: Colors.green,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                            icon: const Icon(Icons.person_add),
                            label: Text(l10n.signUp),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),

            // ===== THEME =====
            Text(
              l10n.theme,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildThemeOption(
              context,
              ref,
              'light',
              l10n.themeLight,
              Icons.light_mode,
              themeMode == 'light',
            ),
            _buildThemeOption(
              context,
              ref,
              'dark',
              l10n.themeDark,
              Icons.dark_mode,
              themeMode == 'dark',
            ),
            _buildThemeOption(
              context,
              ref,
              'night_stars',
              l10n.themeNightStars,
              Icons.nights_stay,
              themeMode == 'night_stars',
            ),
            const SizedBox(height: AppSpacing.lg),

            // ===== LANGUAGE =====
            Text(
              l10n.language,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildLanguageOption(
                context, ref, 'vi', 'Tiếng Việt', language == 'vi'),
            _buildLanguageOption(
                context, ref, 'en', 'English', language == 'en'),
            const SizedBox(height: AppSpacing.lg),

            // ===== NOTIFICATIONS =====
            Text(
              l10n.notifications,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_none_outlined, color: AppColors.primary),
              title: Text(l10n.enableNotifications),
              value: enableNotifications,
              onChanged: (value) async {
                if (value == true) {
                  // 1. Chỉ thực hiện xin quyền khi người dùng gạt sang Bật
                  final granted =
                      await NotificationService().requestPermissions();

                  if (granted) {
                    // 2. Nếu được cho phép -> Cập nhật trạng thái Bật
                    await ref
                        .read(enableNotificationsProvider.notifier)
                        .setEnabled(true);
                  } else {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(l10n.notificationPermissionMsg)),
                    );
                  }
                } else {
                  // 4. Nếu người dùng chủ động gạt sang Tắt -> Cập nhật Tắt
                  await ref
                      .read(enableNotificationsProvider.notifier)
                      .setEnabled(false);
                }
              },
            ),
            if (enableNotifications)
              SwitchListTile(
                secondary: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                title: Text(l10n.notificationSound),
                value: notificationSound,
                onChanged: (value) {
                  ref
                      .read(enableNotificationSoundProvider.notifier)
                      .setSoundEnabled(value);
                },
              ),
            const SizedBox(height: AppSpacing.lg),

            // ===== FLOATING CHAT BUBBLE =====
            SwitchListTile(
              secondary: const Icon(Icons.chat_bubble_outline, color: AppColors.primary), 
              title: Text(l10n.chatBubble),
              subtitle: Text(l10n.showFloatingBubble),
              value: enableChatBubble,
              onChanged: (value) {
                ref.read(enableChatBubbleProvider.notifier).state = value;
              },
            ),
            const SizedBox(height: AppSpacing.lg),

            // ===== APP SETTINGS =====
            Text(
              l10n.appSettings,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(Icons.calendar_view_week_outlined, color: AppColors.primary),
              title: Text(l10n.weekStart),
              subtitle: Text(weekStart == 0 ? l10n.sunday : l10n.monday),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                _showWeekStartDialog(context, ref, l10n);
              },
            ),
            ListTile(
              leading: const Icon(Icons.public_outlined, color: AppColors.primary),
              title: Text(l10n.timezone),
              subtitle: Text(timezone),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                _showTimezoneDialog(context, ref, l10n);
              },
            ),
            ListTile(
              leading: const Icon(Icons.date_range_outlined, color: AppColors.primary),
              title: Text(l10n.dateFormat),
              subtitle: Text(dateFormat),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                _showDateFormatDialog(context, ref, l10n);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.primary),
              title: Text(l10n.trash),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TrashPage()),
                );
              },
            ),
            if (isAuthenticated)
              SwitchListTile(
                secondary: const Icon(Icons.cloud_outlined, color: AppColors.primary),
                title: Text(l10n.autoSync),
                subtitle: Text(l10n.backupToFirebase),
                value: enableAutoSync,
                onChanged: (value) {
                  ref.read(enableAutoSyncProvider.notifier).state = value;
                },
              ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.aboutApp,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              leading: const Icon(Icons.system_update_outlined, color: AppColors.primary),
              title: Text(l10n.checkUpdate),
              subtitle: Text('${l10n.version}: 1.0.0'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l10n.noUpdate),
                    content: Text(l10n.latestVersionMsg),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.close),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.help_center_outlined,
                  color: AppColors.primary),
              title: Text(l10n.helpAndFeedback),
              subtitle: Text(l10n.helpDesc),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const HelpAndFeedbackPage()),
                );
              },
            ),
            
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    WidgetRef ref,
    String value,
    String label,
    IconData icon,
    bool isSelected,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? AppColors.primary : null),
        title: Text(label),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: AppColors.primary)
            : null,
        onTap: () {
          ref.read(themeModeProvider.notifier).state = value;
        },
      ),
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    WidgetRef ref,
    String value,
    String label,
    bool isSelected,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ListTile(
        title: Text(label),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: AppColors.primary)
            : null,
        onTap: () {
          ref.read(languageProvider.notifier).setLanguage(value);
        },
      ),
    );
  }

  // ===== DIALOG FUNCTIONS =====
  void _showChangePasswordDialog(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    // Check if user is Google-signed in
    final authState = ref.watch(authStateProvider);

    authState.whenData((user) {
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.loginRequired)),
        );
        return;
      }

      // Check sign-in provider
      final isGoogleSignIn = user.providerData.any(
        (p) => p.providerId.contains('google'),
      );

      if (isGoogleSignIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.googleAccountNotice),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }

      // Show password change dialog for email/password users
      final newPasswordController = TextEditingController();
      final confirmPasswordController = TextEditingController();
      bool obscureNew = true;
      bool obscureConfirm = true;
      bool isLoading = false;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(l10n.changePassword),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.passwordPolicy,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: newPasswordController,
                    obscureText: obscureNew,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      labelText: l10n.newPassword,
                      hintText: l10n.enterNewPassword,
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(obscureNew
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => obscureNew = !obscureNew),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPasswordController,
                    obscureText: obscureConfirm,
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      labelText: l10n.confirmPassword,
                      hintText: l10n.reEnterNewPassword,
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => obscureConfirm = !obscureConfirm),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(context),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        // Validation
                        if (newPasswordController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(l10n.enterNewPasswordMsg)),
                          );
                          return;
                        }
                        if (newPasswordController.text.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(l10n.passwordPolicy)),
                          );
                          return;
                        }
                        if (newPasswordController.text !=
                            confirmPasswordController.text) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(l10n.passwordNotMatch)),
                          );
                          return;
                        }
                        if (newPasswordController.text == user.email) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text(l10n.passwordSameAsEmail)),
                          );
                          return;
                        }

                        setState(() => isLoading = true);
                        try {
                          await ref.read(
                              changePasswordProvider(newPasswordController.text)
                                  .future);
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.passwordChanged),
                                backgroundColor: Colors.green,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        } on FirebaseAuthException catch (e) {
                          if (context.mounted) {
                            String errorMsg = 'Lỗi: ${e.message}';
                            if (e.code == 'requires-recent-login') {
                              errorMsg =
                                  l10n.reloginToChangePassword;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(errorMsg),
                                  backgroundColor: Colors.red),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Lỗi: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        } finally {
                          if (context.mounted) {
                            setState(() => isLoading = false);
                          }
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.changePassword),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showEditNameDialog(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final currentName = ref.watch(userNameProvider) ?? '';
    final nameController = TextEditingController(text: currentName);
    bool isLoading = false;

    // Validation function
    String? validateUsername(String username) {
      final trimmed = username.trim();

      // Check if empty
      if (trimmed.isEmpty) {
        return l10n.usernameEmpty;
      }

      // Check length (3-30 characters)
      if (trimmed.length < 3) {
        return l10n.usernameTooShort;
      }
      if (trimmed.length > 30) {
        return l10n.usernameTooLong;
      }

      // Check for consecutive spaces
      if (RegExp(r' ').hasMatch(trimmed)) {
        return l10n.noConsecutiveSpaces;
      }

      return null;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.editUsername),
          constraints: const BoxConstraints(
            minHeight: 260,
            maxHeight: 260,
            minWidth: 300,
            maxWidth: 400,
          ),
          content: SizedBox(
            height: 190,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.enterNewName,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    hintText: l10n.editUsername,
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    counterText: '',
                    errorText: validateUsername(nameController.text),
                    errorMaxLines: 2,
                  ),
                  onChanged: (_) {
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: isLoading ||
                      validateUsername(nameController.text) != null ||
                      nameController.text.trim() == currentName
                  ? null
                  : () async {
                      final newName = nameController.text.trim();

                      // Show confirmation dialog
                      final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(l10n.confirmChange),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(l10n.changeFrom),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            currentName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(l10n.to),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.blue
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            newName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: Colors.blue,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: Text(l10n.cancel),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  child: Text(l10n.confirm),
                                ),
                              ],
                            ),
                          ) ??
                          false;

                      if (!confirmed || !context.mounted) return;

                      setState(() {
                        isLoading = true;
                      });

                      try {
                        await ref
                            .read(authServiceProvider)
                            .updateDisplayName(newName);

                        // Invalidate auth state to refresh the UI
                        ref.invalidate(authStateProvider);

                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.usernameUpdated),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Lỗi: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } finally {
                        setState(() {
                          isLoading = false;
                        });
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref,  AppLocalizations l10n) {
    bool confirmChecked = false;
    bool isDeleting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.deleteAccountTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red, width: 1),
                  ),
                  child: Text(
                    '⚠️ ${l10n.warning}!',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: confirmChecked,
                  onChanged: isDeleting
                      ? null
                      : (value) =>
                          setState(() => confirmChecked = value ?? false),
                  title: Text(l10n.understandDelete,
                    style: const TextStyle(fontSize: 13),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
                if (isDeleting)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                    Text(l10n.deleting,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: (!confirmChecked || isDeleting)
                  ? null
                  : () async {
                      setState(() => isDeleting = true);
                      try {
                        // Perform deletion
                        await ref.read(deleteAccountProvider.future);

                        if (context.mounted) {
                          // Invalidate all providers to clear authentication
                          ref.invalidate(authStateProvider);
                          ref.invalidate(currentUserProvider);
                          ref.invalidate(userEmailProvider);
                          ref.invalidate(userNameProvider);
                          ref.invalidate(userAvatarProvider);
                          ref.invalidate(userAvatarWithFallbackProvider);
                          ref.invalidate(googleSignInProvider);
                          ref.invalidate(emailSignInProvider);
                          ref.invalidate(firstLaunchCompleteProvider);

                          // Navigate to home and show success message
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.accountDeleted),
                              backgroundColor: Colors.green,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Lỗi: $e'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                          setState(() => isDeleting = false);
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: isDeleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(l10n.deletePermanent),
            ),
          ],
        ),
      ),
    );
  }

  void _showWeekStartDialog(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final weekStart = ref.watch(weekStartProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.selectWeekStart),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(l10n.sunday),
              trailing: weekStart == 0
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              selected: weekStart == 0,
              onTap: () {
                ref.read(weekStartProvider.notifier).state = 0;
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: Text(l10n.monday),
              trailing: weekStart == 1
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              selected: weekStart == 1,
              onTap: () {
                ref.read(weekStartProvider.notifier).state = 1;
                Navigator.pop(context);
              },
            ),
          ],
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

  void _showTimezoneDialog(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final timezones = [
      'UTC+7', // Vietnam
      'UTC+8',
      'UTC+9',
      'UTC+0',
      'UTC-5',
      'UTC+1',
    ];
    final currentTimezone = ref.watch(timezoneProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.selectTimezone),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: timezones.length,
            itemBuilder: (context, index) => ListTile(
              title: Text(timezones[index]),
              trailing: currentTimezone == timezones[index]
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              selected: currentTimezone == timezones[index],
              onTap: () {
                ref.read(timezoneProvider.notifier).state = timezones[index];
                Navigator.pop(context);
              },
            ),
          ),
        ),
      ),
    );
  }

  void _showDateFormatDialog(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final formats = ['dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd'];
    final currentFormat = ref.watch(dateFormatProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.selectDateFormat),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: formats.map((format) {
            final now = DateTime.now();
            final formatted = format
                .replaceAll('dd', now.day.toString().padLeft(2, '0'))
                .replaceAll('MM', now.month.toString().padLeft(2, '0'))
                .replaceAll('yyyy', now.year.toString());

            return ListTile(
              title: Text(format),
                subtitle: Text('${l10n.example}: $formatted',
                  style: const TextStyle(fontSize: 12)),
              trailing: currentFormat == format
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              selected: currentFormat == format,
              onTap: () {
                ref.read(dateFormatProvider.notifier).state = format;
                Navigator.pop(context);
              },
            );
          }).toList(),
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

}
