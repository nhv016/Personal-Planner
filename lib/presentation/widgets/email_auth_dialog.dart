import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_planner/presentation/providers/auth_providers.dart';
import 'email_verification_dialog.dart';
import 'package:personal_planner/l10n/app_localizations.dart';

class EmailAuthDialog extends ConsumerStatefulWidget {
  final bool isSignUp;
  final VoidCallback? onSuccess;

  const EmailAuthDialog({
    Key? key,
    this.isSignUp = false,
    this.onSuccess,
  }) : super(key: key);

  @override
  ConsumerState<EmailAuthDialog> createState() => _EmailAuthDialogState();
}

class _EmailAuthDialogState extends ConsumerState<EmailAuthDialog> {
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  late TextEditingController _confirmPasswordController;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
  void _handleEmailAuth() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _errorMessage = null;
    });

    // 1. Validation (Phần này không có await nên không sao)
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng điền đầy đủ thông tin');
      return;
    }

    if (widget.isSignUp && _passwordController.text != _confirmPasswordController.text) {
      setState(() => _errorMessage = 'Mật khẩu không khớp');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (widget.isSignUp) {
        // --- LOGIC ĐĂNG KÝ ---
        final success = await ref.read(sendOTPProvider(email).future);

        // KIỂM TRA SAU KHI ĐỢI GỬI OTP
        if (!mounted) return;

        if (success) {
          Navigator.of(context).pop(); // An toàn vì đã check mounted
          showEmailVerificationDialog(
            context,
            email: email,
            password: password,
            onSuccess: widget.onSuccess,
          );
        } else {
          setState(() {
            _errorMessage = 'Không thể gửi mã xác nhận. Vui lòng kiểm tra lại email.';
          });
        }
      } else {
        // --- LOGIC ĐĂNG NHẬP ---
        final credentials = {'email': email, 'password': password};

        await ref.read(emailSignInProvider(credentials).future);

        // KIỂM TRA SAU KHI ĐỢI ĐĂNG NHẬP
        if (!mounted) return;

        // Lưu trạng thái đã mở app lần đầu
        await ref.read(markFirstLaunchCompleteProvider.future);

        // KIỂM TRA SAU KHI ĐỢI LƯU PREFS
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.loginSuccess),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 1),
          ),
        );

        widget.onSuccess?.call();
        Navigator.of(context).pop(); // Đóng dialog
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _parseErrorMessage(e.toString());
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _parseErrorMessage(String error) {
    if (error.contains('user-not-found')) {
      return 'Email không tồn tại';
    } else if (error.contains('wrong-password')) {
      return 'Mật khẩu không đúng';
    } else if (error.contains('email-already-in-use')) {
      return 'Email đã được sử dụng';
    } else if (error.contains('invalid-email')) {
      return 'Email không hợp lệ';
    } else if (error.contains('weak-password')) {
      return 'Mật khẩu quá yếu';
    }
    return 'Có lỗi xảy ra: $error';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isSignUp ? 'Đăng ký' : 'Đăng nhập'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Email field
            TextField(
              controller: _emailController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'your.email@example.com',
                prefixIcon: const Icon(Icons.email),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),

            // Password field
            TextField(
              controller: _passwordController,
              enabled: !_isLoading,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Mật khẩu',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Confirm password field (only for sign up)
            if (widget.isSignUp) ...[
              TextField(
                controller: _confirmPasswordController,
                enabled: !_isLoading,
                obscureText: _obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: 'Xác nhận mật khẩu',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Error message
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

            // Sign in/up button
            ElevatedButton(
              onPressed: _isLoading ? null : _handleEmailAuth,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.isSignUp ? 'Đăng ký' : 'Đăng nhập',
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
      ],
    );
  }
}
