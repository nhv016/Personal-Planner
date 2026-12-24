import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:personal_planner/data/datasources/firebase_auth_service.dart';
import 'package:personal_planner/data/services/email_verification_service.dart';
// Firebase Auth Service provider
final authServiceProvider = Provider((ref) {
  return FirebaseAuthService();
});

// Auth state provider - listens to Firebase auth changes
final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

// Current user provider with async handling
final currentUserProvider = FutureProvider<User?>((ref) async {
  final authService = ref.watch(authServiceProvider);
  return authService.currentUser;
});

// Check if user is authenticated
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) => user != null,
    error: (err, stack) => false,
    loading: () => false,
  );
});

// 1. Provider gửi mã OTP
final sendOTPProvider = FutureProvider.family<bool, String>((ref, email) async {
  final service = EmailVerificationService();
  final otp = EmailVerificationService.generateOTP();
  return await service.sendOTP(email, otp);
});

// 2. Provider hoàn tất đăng ký (Sau khi đã verify OTP xong)
final signUpAfterVerifyProvider = FutureProvider.family<User?, Map<String, String>>(
        (ref, credentials) async {
      final authService = ref.watch(authServiceProvider);

      // Gọi lệnh tạo User của Firebase
      final user = await authService.signUpWithEmail(
        credentials['email']!,
        credentials['password']!,
      );

      return user;
    });

// Get current user email
final userEmailProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) => user?.email,
    error: (err, stack) => null,
    loading: () => null,
  );
});

// Get current user display name
final userNameProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) => user?.displayName,
    error: (err, stack) => null,
    loading: () => null,
  );
});

// Google Sign-in provider (async action)
final googleSignInProvider =
    FutureProvider.family<User?, void>((ref, _) async {
  final authService = ref.watch(authServiceProvider);
  final user = await authService.signInWithGoogle();

  // Invalidate avatar providers to force refetch
  ref.invalidate(userAvatarProvider);
  ref.invalidate(userAvatarWithFallbackProvider);

  // Invalidate auth state to ensure UI updates
  ref.invalidate(authStateProvider);

  return user;
});

// Email Sign-in provider
final emailSignInProvider = FutureProvider.family<User?, Map<String, String>>(
    (ref, credentials) async {
  final authService = ref.watch(authServiceProvider);
  final user = await authService.signInWithEmail(
    credentials['email']!,
    credentials['password']!,
  );

  // Invalidate avatar providers to force refetch
  ref.invalidate(userAvatarProvider);
  ref.invalidate(userAvatarWithFallbackProvider);
  ref.invalidate(authStateProvider);

  return user;
});

// Email Sign-up provider
final emailSignUpProvider = FutureProvider.family<User?, Map<String, String>>(
    (ref, credentials) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.signUpWithEmail(
    credentials['email']!,
    credentials['password']!,
  );
});

// Sign out provider
final signOutProvider = FutureProvider<void>((ref) async {
  final authService = ref.watch(authServiceProvider);
  await authService.signOut();
  // Invalidate auth state to force refresh
  ref.invalidate(authStateProvider);
  ref.invalidate(currentUserProvider);
  ref.invalidate(userEmailProvider);
  ref.invalidate(userNameProvider);
  ref.invalidate(userAvatarProvider);
  // Invalidate sign-in providers to force fresh authentication
  ref.invalidate(googleSignInProvider);
  ref.invalidate(emailSignInProvider);
  ref.invalidate(emailSignUpProvider);
  ref.invalidate(uploadAvatarProvider);
  // Reset first launch flag so login appears again if needed
  ref.invalidate(firstLaunchCompleteProvider);
});

// First launch (login screen shown) provider
final firstLaunchCompleteProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('firstLaunchComplete') ?? false;
});

// Mark first launch as complete
final markFirstLaunchCompleteProvider = FutureProvider<void>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('firstLaunchComplete', true);
  ref.invalidate(firstLaunchCompleteProvider);
});

// ===== ACCOUNT MANAGEMENT PROVIDERS =====
// Change password provider
final changePasswordProvider = FutureProvider.family<void, String>((ref, newPassword) async {
  final authService = ref.watch(authServiceProvider);
  await authService.changePassword(newPassword);
});

// Delete account provider
final deleteAccountProvider = FutureProvider<void>((ref) async {
  final authService = ref.watch(authServiceProvider);
  await authService.deleteAccount();
});

// ===== AVATAR MANAGEMENT =====
// Get user avatar
final userAvatarProvider = FutureProvider<String?>((ref) async {
  final authService = ref.watch(authServiceProvider);
  // ← Trực tiếp gọi service để lấy avatar (có fallback)
  return await authService.getAvatarUrlWithLocalFallback();
});

// Get user avatar with local storage fallback
// Checks local custom avatars first, then Firebase photoURL
final userAvatarWithFallbackProvider = FutureProvider<String?>((ref) async {
  final authService = ref.watch(authServiceProvider);
  final avatarUrl = await authService.getAvatarUrlWithLocalFallback();
  return avatarUrl;
});

// Update avatar provider
final updateAvatarProvider = FutureProvider.family<void, String>((ref, photoURL) async {
  final authService = ref.watch(authServiceProvider);
  await authService.updateUserAvatar(photoURL);
  ref.invalidate(userAvatarProvider);
  ref.invalidate(userAvatarWithFallbackProvider);
  ref.invalidate(authStateProvider);
});

// Upload avatar to Firebase Storage
final uploadAvatarProvider = FutureProvider.family<String, (List<int>, String)>((ref, params) async {
  final authService = ref.watch(authServiceProvider);
  final imageBytes = params.$1;
  final fileName = params.$2;

  final downloadUrl = await authService.uploadAvatarToStorage(imageBytes, fileName);
  ref.invalidate(userAvatarProvider);
  ref.invalidate(userAvatarWithFallbackProvider);
  ref.invalidate(authStateProvider);
  ref.invalidate(clearAvatarProvider); // Reset clear provider state after upload
  return downloadUrl;
});

// Clear avatar provider
final clearAvatarProvider = FutureProvider<void>((ref) async {
  final authService = ref.watch(authServiceProvider);
  await authService.clearUserAvatar();

  // ✅ Invalidate trong đúng thứ tự
  ref.invalidate(userAvatarWithFallbackProvider);
  ref.invalidate(userAvatarProvider);
  ref.invalidate(authStateProvider);
});


// 2. Dùng cái này để kiểm tra mã người dùng nhập
final verifyOTPProvider = Provider.family<bool, Map<String, String>>((ref, data) {
  final service = EmailVerificationService();
  final email = data['email'] ?? '';
  final code = data['code'] ?? '';
  return service.verifyOTP(email, code);
});


