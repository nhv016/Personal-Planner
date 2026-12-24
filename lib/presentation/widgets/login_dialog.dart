import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_planner/presentation/providers/auth_providers.dart';
import 'email_auth_dialog.dart';
import '../providers/app_providers.dart';

class GoogleSignInButton extends ConsumerStatefulWidget {
  final VoidCallback? onSuccess;
  final VoidCallback? onError;

  const GoogleSignInButton({
    Key? key,
    this.onSuccess,
    this.onError,
  }) : super(key: key);

  @override
  ConsumerState<GoogleSignInButton> createState() =>
      _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _isLoading = false;

  void _handleGoogleSignIn() async {
    setState(() { _isLoading = true; });

    try {
      final authService = ref.read(authServiceProvider);
      
      // 1. Kiểm tra trạng thái đăng nhập
      if (authService.isLoggedIn()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('⚠️ Bạn đã đăng nhập rồi!'), backgroundColor: Colors.orange),
          );
        }
        setState(() { _isLoading = false; });
        return;
      }

      // 2. Thực hiện đăng nhập Google
      ref.invalidate(googleSignInProvider);
      final result = await ref.read(googleSignInProvider(null).future);

      if (result != null && mounted) {
        // Đợi Firebase cập nhật user
        final user = authService.currentUser;
        
        if (user != null) {
          // --- BẮT ĐẦU ĐỒNG BỘ DỮ LIỆU ---
          // Hiện Dialog chờ (Thay cho LoadingWidget chưa định nghĩa)
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const AlertDialog(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("Đang đồng bộ dữ liệu cũ..."),
                ],
              ),
            ),
          );

          try {
            // Lấy syncService từ provider (Bạn cần đảm bảo đã định nghĩa syncServiceProvider)
            // Nếu bạn chưa có provider, bạn có thể khởi tạo tạm: final syncService = SyncService();
            // Nhưng tốt nhất nên dùng: final syncService = ref.read(syncServiceProvider);
            
            // Ở đây tôi dùng khởi tạo trực tiếp nếu bạn chưa làm Provider:
            final syncService = ref.read(syncServiceProvider); 
            
            await authService.extractGoogleAvatar();
            await ref.read(markFirstLaunchCompleteProvider.future);
            
            // Chạy migration dữ liệu từ Guest sang User
            await syncService.migrateDataAfterLogin(user.uid);

          } finally {
            // Tắt Dialog Loading
            if (mounted) Navigator.of(context, rootNavigator: true).pop();
          }

          // 3. Refresh giao diện
          ref.invalidate(authStateProvider);
          ref.invalidate(currentUserProvider);
          ref.invalidate(userAvatarWithFallbackProvider);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã đăng nhập thành công!'), backgroundColor: Colors.green),
            );
            widget.onSuccess?.call();
          }
        }
      }
      setState(() { _isLoading = false; });
    } catch (e) {
      if (mounted) {
        setState(() { _isLoading = false; });
        if (!e.toString().contains('popup_closed')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Lỗi: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Style chung cho cả 2 nút để đồng bộ
    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.white, // Nền trắng sạch sẽ
      foregroundColor: Colors.black87, // Chữ đen xám hiện đại
      elevation: 0.7, // Đổ bóng cực nhẹ
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300), // Viền xám mờ
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // --- NÚT ĐĂNG NHẬP GOOGLE ---
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isLoading ? null : _handleGoogleSignIn,
            icon: _isLoading
                ? _buildLoadingIndicator(theme)
                : Image.asset(
                    'assets/images/google_logo.png',
                    height: 22, // Tăng nhẹ kích thước cho rõ
                  ),
            label: Text(
              _isLoading ? 'Đang đăng nhập...' : 'Tiếp tục với Google',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: buttonStyle,
          ),
        ),

        const SizedBox(height: 12),

        // --- NÚT ĐĂNG NHẬP EMAIL (DÙNG ẢNH LOGO) ---
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              showDialog(
                context: context,
                builder: (context) => const EmailAuthDialog(),
              );
            },
            // ĐÃ SỬA: Thay Icon bằng Image.asset
            icon: Image.asset(
              'assets/images/email_logo.png', // Đảm bảo đường dẫn này đúng
              height: 22,
            ),
            label: const Text(
              'Tiếp tục với Email',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: buttonStyle,
          ),
        ),
      ],
    );
  }

  // Hàm phụ để vẽ vòng xoay loading cho gọn code
  Widget _buildLoadingIndicator(ThemeData theme) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
      ),
    );
  }
}

// Login Dialog
void showLoginDialog(BuildContext context, {VoidCallback? onSuccess}) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Đăng nhập'),
      content: GoogleSignInButton(
        onSuccess: () {
          onSuccess?.call();
          Navigator.of(context).pop();
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
      ],
    ),
  );
}

// Sign Up Dialog
void showSignUpDialog(BuildContext context, {VoidCallback? onSuccess}) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Đăng ký'),
      content: GoogleSignInButton(
        onSuccess: () {
          onSuccess?.call();
          Navigator.of(context).pop();
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
      ],
    ),
  );
}
