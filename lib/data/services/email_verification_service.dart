import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'dart:math';
import '../../utils/app_logger.dart';

class EmailVerificationService {
  // Biến static để lưu mã OTP tạm thời trong bộ nhớ app
  static String? _tempOtp;
  static String? _tempEmail;

  // 1. Tạo mã 6 số
  static String generateOTP() {
    return (100000 + Random().nextInt(900000)).toString();
  }

  // 2. Gửi mã qua Gmail (Không dùng Firebase)
  Future<bool> sendOTP(String recipientEmail, String otp) async {
    String username = 'your_gmail@gmail.com'; // Email gửi
    String password = 'your_app_password';    // Mật khẩu ứng dụng 16 số

    final smtpServer = gmail(username, password);

    final message = Message()
      ..from = Address(username, 'Personal Planner')
      ..recipients.add(recipientEmail)
      ..subject = 'Mã xác nhận đăng ký'
      ..html = "<h3>Mã OTP của bạn là: <b style='color:blue'>$otp</b></h3>";

    try {
      await send(message, smtpServer);
      _tempOtp = otp;
      _tempEmail = recipientEmail;
      return true;
    } catch (e) {
      AppLogger.error('Lỗi gửi mail', e);
      return false;
    }
  }

  // 3. Kiểm tra mã người dùng nhập
  bool verifyOTP(String email, String inputCode) {
    return email == _tempEmail && inputCode == _tempOtp;
  }
}