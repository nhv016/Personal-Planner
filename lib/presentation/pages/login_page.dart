import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/email_auth_dialog.dart';
import '../providers/auth_providers.dart';

class LoginPage extends ConsumerWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Stack(
        children: [
          Container(
    width: double.infinity,
    height: double.infinity,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topRight,    // Điểm bắt đầu
        end: Alignment.bottomCenter, // Điểm kết thúc
        tileMode: TileMode.clamp,
        colors: [
           Color.fromARGB(255, 244, 248, 164),Colors.white, Colors.white, Color.fromARGB(255, 229, 240, 214), Color.fromARGB(255, 120, 222, 210), Color.fromARGB(255, 157, 219, 244)   
        ],
      ),
    ),
          ),
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
       
            colors: [
              const Color.fromARGB(255, 207, 246, 255).withValues(alpha: 0.9),
              const Color.fromARGB(255, 189, 242, 227).withValues(alpha: 0.1),
              Colors.white,
              Colors.white.withValues(alpha: 0.6),  
              const Color.fromARGB(255, 214, 231, 245).withValues(alpha: 0.4),          
            ],
            stops: const [0.1, 0.25, 0.4, 0.9, 1.0],
          ),
        ),
      ),

    Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo/App Icon
            Image.asset(
                'assets/images/app_logo.png',
                width: 150,
                height: 150,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 20),

              // App Title
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [
                    Color(0xFF2196F3), // Màu bắt đầu (Xanh)
                    Color(0xFF9C27B0), // Màu kết thúc (Tím)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
                 child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  l10n.appName, // Hoặc ghi trực tiếp 'LẬP KẾ HOẠCH'
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white, // Bắt buộc phải để màu trắng để Gradient hiện lên
                    fontFamily: 'AppFont', // Tên font bạn sẽ thêm ở bước dưới
                  ),
                ),
              ),
              ),
              const SizedBox(height: 16),

              // Subtitle
              Text(
                'Planning & Time Management',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color.fromARGB(255, 35, 174, 243),
                  fontSize: 18,
                  fontFamily: 'AppFont',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 60),

              // Google Sign-In Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      // Invalidate to force refresh
                      ref.invalidate(googleSignInProvider);
                      ref.read(googleSignInProvider(null));
                      
                      // Invalidate auth providers to refresh UI with avatar
                      if (!context.mounted) return;
                      ref.invalidate(authStateProvider);
                      await Future.delayed(const Duration(milliseconds: 100)); // Brief delay to ensure photoURL is updated
                      
                      ref.invalidate(userAvatarProvider);
                      ref.invalidate(userAvatarWithFallbackProvider); // Also invalidate fallback to ensure avatar loads from all sources
                      ref.invalidate(userNameProvider);
                      ref.invalidate(userEmailProvider);
                    } catch (e) {
                      // Ignore "popup_closed_by_user" error - user cancelled sign-in
                      if (e.toString().contains('popup') || e.toString().contains('cancel')) {
                        return;
                      }
                      
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Lỗi đăng nhập: $e')),
                      );
                    }
                  },
                  icon: Image.asset(
                    'assets/images/google_logo.png', 
                    height: 24,
                  ),
                  label: const Text('Đăng nhập với Google'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Colors.grey),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Email Sign-In Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => EmailAuthDialog(
                        isSignUp: false,
                        onSuccess: () {
                          Navigator.of(context).pop();
                        },
                      ),
                    );
                  },
                  icon: Image.asset(
                    'assets/images/email_logo.png', 
                    height: 24, 
                  ),
                  label: const Text('Đăng nhập với Email'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Colors.grey)
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Sign Up Link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Chưa có tài khoản? ',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => EmailAuthDialog(
                          isSignUp: true,
                          onSuccess: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
                    child: Text(
                      'Đăng ký',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // Skip Button (Continue without login)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    // Mark first launch as complete
                    await ref.read(markFirstLaunchCompleteProvider.future);
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Tiếp tục mà không cần tài khoản',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
        ],
      ),
    );
  }
}
