import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_planner/presentation/providers/auth_providers.dart';
import 'package:personal_planner/l10n/app_localizations.dart'; // Thêm l10n

class EmailVerificationDialog extends ConsumerStatefulWidget {
  final String email;
  final String password; // Đã bỏ biến otp ở đây
  final VoidCallback? onSuccess;

  const EmailVerificationDialog({
    Key? key,
    required this.email,
    required this.password,
    this.onSuccess,
  }) : super(key: key);

  @override
  ConsumerState<EmailVerificationDialog> createState() =>
      _EmailVerificationDialogState();
}

class _EmailVerificationDialogState
    extends ConsumerState<EmailVerificationDialog> {
  late TextEditingController _otpController;
  bool _isLoading = false;
  String? _errorMessage;
  int _remainingTime = 600; // 10 minutes

  @override
  void initState() {
    super.initState();
    _otpController = TextEditingController();
    _startTimer();
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
        _startTimer();
      }
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _handleVerify() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _errorMessage = null);

    if (_otpController.text.length != 6) {
      setState(() => _errorMessage = 'Mã phải có 6 chữ số');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Kiểm tra OTP (Gọi provider kiểm tra trong RAM)
      final isValid = ref.read(verifyOTPProvider({
        'email': widget.email,
        'code': _otpController.text.trim(),
      }));

      if (!isValid) {
        setState(() {
          _errorMessage = 'Mã xác thực không đúng hoặc hết hạn';
          _isLoading = false;
        });
        return;
      }

      // 2. Nếu OTP đúng -> Gọi provider Đăng ký Firebase
      final credentials = {
        'email': widget.email,
        'password': widget.password,
      };

      await ref.read(signUpAfterVerifyProvider(credentials).future);

      if (!mounted) return;

      // 3. Thành công
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.signupSuccess), backgroundColor: Colors.green),
      );

      widget.onSuccess?.call();
      Navigator.of(context).pop();

    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleResendOTP() async {
    setState(() => _isLoading = true);
    try {
      // Gọi sendOTPProvider (đã đổi tên từ generateOTPProvider)
      await ref.read(sendOTPProvider(widget.email).future);

      if (mounted) {
        setState(() {
          _remainingTime = 600;
          _isLoading = false;
          _errorMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mã mới đã được gửi!'), backgroundColor: Colors.blue),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Lỗi gửi lại mail';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isExpired = _remainingTime <= 0;

    return AlertDialog(
      title: const Text('✉️ Email Verification'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Mã xác thực đã gửi đến: ${widget.email}'),
            const SizedBox(height: 20),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              enabled: !_isLoading && !isExpired,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                errorText: _errorMessage,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Thời gian còn lại: ${_formatTime(_remainingTime)}',
              style: TextStyle(color: isExpired ? Colors.red : Colors.blue),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        if (isExpired)
          TextButton(onPressed: _handleResendOTP, child: const Text('Gửi lại mã')),
        ElevatedButton(
          onPressed: _isLoading || isExpired ? null : _handleVerify,
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}

// HÀM HELPER GỌI DIALOG (Đã bỏ tham số otp)
void showEmailVerificationDialog(
    BuildContext context, {
      required String email,
      required String password,
      VoidCallback? onSuccess,
    }) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => EmailVerificationDialog(
      email: email,
      password: password,
      onSuccess: onSuccess,
    ),
  );
}