import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../../utils/app_logger.dart';

// Module-level singleton GoogleSignIn - initialized once per app
GoogleSignIn? _googleSignInSingleton;

GoogleSignIn _getGoogleSignIn() {
  _googleSignInSingleton ??= GoogleSignIn(scopes: [
      'email',
      'https://www.googleapis.com/auth/calendar.events', 
    ],);
  return _googleSignInSingleton!;
}

class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  
  // Access module-level singleton GoogleSignIn (never create multiple instances)
  GoogleSignIn get _googleSignIn => _getGoogleSignIn();

  // Get current user
  User? get currentUser => _firebaseAuth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Sign in with Google
  Future<User?> signInWithGoogle() async {
  try {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;

    if (user != null) {
      String? googlePhotoUrl = googleUser.photoUrl;

      if (googlePhotoUrl != null) {
        // ✅ BƯỚC 1: LÀM SẠCH LINK (Quan trọng để tránh lỗi 403)
        // Link Google mặc định thường có đuôi =s96-c (size 96). 
        // Ta đổi thành =s400-c để lấy ảnh nét hơn và quyền truy cập ổn định hơn.
        final String cleanUrl = googlePhotoUrl.contains('=') 
            ? '${googlePhotoUrl.split('=')[0]}=s400-c' 
            : '$googlePhotoUrl=s400-c';

        // ✅ BƯỚC 2: Lưu bản backup link sạch vào máy
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('google_backup_url_${user.uid}', cleanUrl);
        AppLogger.info('Đã sao lưu link Google sạch: $cleanUrl');
        await prefs.setString('google_avatar_url_${user.uid}', cleanUrl);

        // ✅ BƯỚC 3: Cập nhật vào profile Firebase
        // Nếu user chưa có ảnh, hoặc đang dùng ảnh Google cũ, thì cập nhật link mới
        if (user.photoURL == null || user.photoURL!.isEmpty || user.photoURL!.contains('googleusercontent')) {
          await user.updatePhotoURL(cleanUrl);
          await user.reload();
        }
      }
    }
    return _firebaseAuth.currentUser;
  } catch (e) {
    AppLogger.error('Lỗi Login', e);
    rethrow;
  }
}
  // Sign in with Email & Password
  Future<User?> signInWithEmail(String email, String password) async {
    try {
      final UserCredential userCredential =
          await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Firebase Auth Error', e);
      rethrow;
    }
  }

  // Create account with Email & Password
  Future<User?> signUpWithEmail(String email, String password) async {
    try {
      final UserCredential userCredential =
          await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Firebase Auth Error', e);
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Clear cached Google avatar URL before signing out
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        final prefs = await SharedPreferences.getInstance();
        final googleUrlKey = 'google_avatar_url_${user.uid}';
        await prefs.remove(googleUrlKey);
        AppLogger.info('Cleared cached Google avatar URL on logout');
      }
      
      await _firebaseAuth.signOut();
      // Use disconnect() instead of signOut() to clear cached Google account
      // This forces account picker to appear on next sign-in
      await _googleSignIn.disconnect();
    } catch (e) {
      AppLogger.error('Sign out Error', e);
      rethrow;
    }
  }

  // Check if user is logged in
  bool isLoggedIn() {
    return _firebaseAuth.currentUser != null;
  }

  // Get user email
  String? getUserEmail() {
    return _firebaseAuth.currentUser?.email;
  }

  // Get user display name
  String? getUserName() {
    return _firebaseAuth.currentUser?.displayName;
  }

  // Change password
  Future<void> changePassword(String newPassword) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('User must be logged in to change password');
      }
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Change Password Error', e);
      rethrow;
    }
  }

  // Delete account
  // Delete account completely - removes all user data
  Future<void> deleteAccount() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('User must be logged in to delete account');
      }

      AppLogger.info('Starting account deletion for user: ${user.uid}');

      // Step 1: Delete all user data from local SQLite database
      try {
        final db = await DatabaseHelper().database;
        final userId = user.uid;

        // Delete events
       await db.delete(
          DatabaseHelper.eventsTable,
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        AppLogger.info('Events deleted from database');

        // Delete habits
        await db.delete(
          DatabaseHelper.habitsTable,
          where: '${DatabaseHelper.colHabitId} LIKE ?',
          whereArgs: ['%'],
        );
        AppLogger.info('Habits deleted from database');

        // Delete user record
        await db.delete(
          DatabaseHelper.usersTable,
          where: '${DatabaseHelper.colUserId} = ?',
          whereArgs: [userId],
        );
        AppLogger.info('User record deleted from database');

        // Delete day info
        await db.delete(DatabaseHelper.dayInfoTable);
        AppLogger.info('Day info deleted from database');
      } catch (dbError) {
        AppLogger.error('Database deletion error', dbError);
      }

      // Step 2: Delete avatars from Firebase Storage
      try {
        final userId = user.uid;
        
        // Delete custom avatars
        final customAvatarRef = FirebaseStorage.instance.ref().child('custom_avatars/$userId/');
        try {
          final customFiles = await customAvatarRef.listAll();
          for (var file in customFiles.items) {
            await file.delete();
          }
          AppLogger.info('Custom avatars deleted from Firebase Storage');
        } catch (e) {
          AppLogger.error('Failed to delete custom avatars', e);
        }

        // Delete Google avatars
        final googleAvatarRef = FirebaseStorage.instance.ref().child('google_avatars/$userId/');
        try {
          final googleFiles = await googleAvatarRef.listAll();
          for (var file in googleFiles.items) {
            await file.delete();
          }
          AppLogger.info('Google avatars deleted from Firebase Storage');
        } catch (e) {
          AppLogger.error('Failed to delete Google avatars', e);
        }
      } catch (storageError) {
        AppLogger.error('Storage deletion error', storageError);
      }

      // Step 3: Clear local SharedPreferences cache
      try {
        final prefs = await SharedPreferences.getInstance();
        const keysToDelete = [
          'avatar_',
          'google_avatar_url_',
          'theme_mode',
          'language',
          'enable_notifications',
          'enable_notification_sound',
          'enable_auto_sync',
          'week_start',
          'timezone',
          'date_format',
        ];
        
        for (var key in prefs.getKeys()) {
          if (keysToDelete.any((prefix) => key.contains(prefix))) {
            await prefs.remove(key);
          }
        }
        AppLogger.info('Local preferences cleared');
      } catch (prefsError) {
        AppLogger.error('SharedPreferences deletion error', prefsError);
      }

      // Step 4: Delete Firebase Auth user account
      AppLogger.info('Deleting Firebase Auth account...');
      await user.delete();
      AppLogger.info('Firebase Auth account deleted');

      // Step 5: Disconnect Google Sign-In
      try {
        await _googleSignIn.disconnect();
        AppLogger.info('Google Sign-In disconnected');
      } catch (googleError) {
        AppLogger.error('Google Sign-In disconnect error', googleError);
      }

      AppLogger.info('Account deletion completed successfully');
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Firebase Auth Error during account deletion', e);
      rethrow;
    } catch (e) {
      AppLogger.error('Account deletion error', e);
      rethrow;
    }
  }

  // Update user display name
  Future<void> updateDisplayName(String displayName) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('User must be logged in');
      }
      await user.updateDisplayName(displayName);
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Update Display Name Error', e);
      rethrow;
    }
  }

  // Get user avatar (photo URL)
  String? getUserAvatar() {
    return _firebaseAuth.currentUser?.photoURL;
  }

  // Get avatar URL with local storage fallback
  // Checks local storage first for custom avatars, then Firebase photoURL, then Google avatar
  Future<String?> getAvatarUrlWithLocalFallback() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;

    try {
      // Get SharedPreferences once to avoid multiple instantiations
      final prefs = await SharedPreferences.getInstance();
      
      // Priority 1: Check local storage for custom avatars
      final avatarKey = 'avatar_${user.uid}';
      final base64Avatar = prefs.getString(avatarKey);
      
      if (base64Avatar != null) {
        AppLogger.info('Avatar found in local storage');
        return 'data:image/png;base64,$base64Avatar';
      }

      // Priority 2: Firebase photoURL nhưng phải hợp lệ
      if (user.photoURL != null &&
          user.photoURL!.isNotEmpty &&
          !user.photoURL!.startsWith('data:')) {
        return user.photoURL;
      }

      // Priority 3: Try Google Sign-In avatar (from active session)
      final googleUser = _googleSignIn.currentUser;
      if (googleUser?.photoUrl != null && googleUser!.photoUrl!.isNotEmpty) {
        AppLogger.info('Avatar from Google Sign-In session: ${googleUser.photoUrl}');
        // Also update Firebase photoURL so it persists
        try {
          await user.updatePhotoURL(googleUser.photoUrl);
          await user.reload();
        } catch (e) {
          AppLogger.error('Failed to update photoURL with Google avatar', e);
        }
        return googleUser.photoUrl;
      }

      // Priority 4: Check locally cached Google avatar URL
      // Used when Google Sign-In session is disconnected but avatar was cached
      final googleUrlKey = 'google_avatar_url_${user.uid}';
      final cachedGoogleUrl = prefs.getString(googleUrlKey);
      if (cachedGoogleUrl != null && cachedGoogleUrl.isNotEmpty) {
        AppLogger.info('Avatar from cached Google URL: $cachedGoogleUrl');
        // Try to restore to Firebase photoURL for persistence
        try {
          await user.updatePhotoURL(cachedGoogleUrl);
          await user.reload();
        } catch (e) {
          AppLogger.error('Failed to restore cached Google URL to Firebase', e);
        }
        return cachedGoogleUrl;
      }

      AppLogger.error('No avatar found at all');
      return null;
    } catch (e) {
      AppLogger.error('Error getting avatar with fallback', e);
      return user.photoURL;
    }
  }

  // Update user avatar (photo URL)
  Future<void> updateUserAvatar(String photoURL) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('User must be logged in');
      }
      await user.updatePhotoURL(photoURL);
      // Reload user to ensure photoURL is updated in memory
      await user.reload();
    } on FirebaseAuthException catch (e) {
      AppLogger.error('Update Avatar Error', e);
      rethrow;
    }
  }

  // Clear user avatar - follows priority order
  // If clearing custom upload avatar → revert to Google avatar
  // If clearing Google avatar → revert to null (default)
  Future<void> clearUserAvatar() async {
  try {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw Exception('User must be logged in');
    
    AppLogger.info('Bắt đầu xóa ảnh custom và khôi phục ảnh Google...');
    
    final prefs = await SharedPreferences.getInstance();
    final avatarKey = 'avatar_${user.uid}';
    
    // 1. Chỉ xóa ảnh Custom, KHÔNG xóa cache Google URL ở đây
    await prefs.remove(avatarKey);
    AppLogger.info('Đã xóa ảnh custom trong máy');

    // 2. Lấy link Google từ bản backup vĩnh viễn mà mình đã tạo ở hàm Login
    final googleBackupUrl = prefs.getString('google_backup_url_${user.uid}');
    
    if (googleBackupUrl != null && googleBackupUrl.isNotEmpty) {
      AppLogger.info('🔄 Khôi phục về link Google backup: $googleBackupUrl');
      await user.updatePhotoURL(googleBackupUrl);
      await prefs.setString('google_avatar_url_${user.uid}', googleBackupUrl);
    } else {
      // Nếu là user đăng ký bằng Email (không có backup Google) thì mới để null
      AppLogger.info('İ Không có backup Google, đặt avatar về mẻ định (null)');
      await user.updatePhotoURL(null);
    }

    // 3. Cập nhật lại trạng thái Firebase
    await user.reload();
    await _firebaseAuth.currentUser?.reload();
    
    // 4. Vẫn chạy việc xóa file trên Storage ở background như cũ
    _deleteCustomAvatarFilesInBackground(user.uid).ignore();
    
    AppLogger.info('Hoàn tất quy trình xóa/khôi phục');
  } catch (e) {
    AppLogger.error('Clear Avatar Error', e);
    rethrow;
  }
}

  // Helper: Delete custom avatar files in background (non-blocking)
  Future<void> _deleteCustomAvatarFilesInBackground(String userId) async {
    try {
      // Skip on web due to CORS restrictions on listAll() operation
      if (kIsWeb) {
        AppLogger.error('Skipping file deletion on web (CORS restrictions)');
        return;
      }

      AppLogger.info('Starting background file deletion for user: $userId');
      
      // Delete custom avatars folder contents
      final customAvatarRef = FirebaseStorage.instance.ref().child('custom_avatars/$userId/');
      try {
        final customFiles = await customAvatarRef.listAll().timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            AppLogger.error('Timeout listing custom avatar files');
            throw Exception('Timeout');
          },
        );
        
        // Delete all files found
        int deleteCount = 0;
        for (var file in customFiles.items) {
          try {
            await file.delete().timeout(const Duration(seconds: 5));
            deleteCount++;
            AppLogger.info('Deleted: ${file.name}');
          } catch (e) {
            AppLogger.error('Failed to delete ${file.name}', e);
          }
        }
        
        if (deleteCount > 0) {
          AppLogger.info('Deleted $deleteCount custom avatar files');
        } else {
          AppLogger.error('No custom avatar files found to delete');
        }
      } catch (e) {
        AppLogger.error('Error listing/deleting custom avatars', e);
      }
    } catch (e) {
      AppLogger.error('Background file deletion error', e);
    }
  }

  // Upload avatar image to Firebase Storage
  // On localhost (dev): Use local storage (CORS-safe)
  // On production domain: Upload to Firebase Storage
  Future<String> uploadAvatarToStorage(List<int> imageBytes, String fileName) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('User must be logged in');
      }

      AppLogger.info('Đang xử lý lưu ảnh cục bộ cho UID: ${user.uid}');

      // 1. Chuyển đổi bytes ảnh sang chuỗi Base64
      final base64String = base64Encode(imageBytes);

      // 2. Lưu vào SharedPreferences (Đây là nơi lưu trữ cục bộ trên cả Android và Web)
      final prefs = await SharedPreferences.getInstance();
      final avatarKey = 'avatar_${user.uid}';
      await prefs.setString(avatarKey, base64String);
      AppLogger.info('Đã lưu ảnh vào bộ nhớ máy (SharedPreferences)');

      // 3. Tạo Data URL để hiển thị ngay lập tức trên UI
      final dataUrl = 'data:image/png;base64,$base64String';

      // 4. Cập nhật PhotoURL của Firebase Auth
      // Việc này giúp các Provider (userAvatarProvider) nhận diện được là user đã có ảnh.
      try {
        // Lưu ý: Firebase Auth cho phép lưu chuỗi dài, nhưng nếu quá dài nó sẽ lỗi.
        // Tuy nhiên chúng ta đã có fallback từ SharedPreferences nên không lo.
        await user.updatePhotoURL(dataUrl);
        await user.reload();
        AppLogger.info('Đã cập nhật trạng thái ảnh cho Firebase Auth');
      } catch (authError) {
        AppLogger.error('Cập nhật PhotoURL thất bại (có thể do chuỗi quá dài), nhưng ảnh đã được lưu cục bộ.');
      }

      return dataUrl;
    } catch (e) {
      AppLogger.error('Lỗi lưu trữ ảnh', e);
      rethrow;
    }
  }
  // Get sign-in provider (google.com, password, etc.)
  String? getSignInProvider() {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    
    if (user.providerData.isNotEmpty) {
      return user.providerData[0].providerId;
    }
    return null;
  }

  // Extract Google avatar - call after Google sign-in
  // Priority: custom_avatar > google_avatar > null
  // Handles rate-limiting (429) and network errors gracefully
  Future<String?> extractGoogleAvatar() async {
    try {
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser == null) return null;
      
      String? googlePhotoUrl;
      
      // Get Google photo URL from Firebase provider data or Google Sign-In
      if (firebaseUser.photoURL != null && !firebaseUser.photoURL!.contains('custom_avatars')) {
        googlePhotoUrl = firebaseUser.photoURL;
      } else {
        final googleUser = _googleSignIn.currentUser;
        googlePhotoUrl = googleUser?.photoUrl;
      }
      
      if (googlePhotoUrl == null) return null;
      
      // Always backup Google URL to local storage for reliability
      // This ensures avatar loads even if Google Sign-In session disconnects
      final prefs = await SharedPreferences.getInstance();
      final googleUrlKey = 'google_avatar_url_${firebaseUser.uid}';
      await prefs.setString(googleUrlKey, googlePhotoUrl);
      AppLogger.info('Cached Google avatar URL locally: $googlePhotoUrl');
      
      // On web, use Google photo URL directly (avoids CORS issues with downloads)
      if (kIsWeb) {
        // Set photoURL to Google URL directly with retry logic
        if (firebaseUser.photoURL == null) {
          int retryCount = 0;
          int maxRetries = 3;
          Duration delay = const Duration(milliseconds: 500);
          
          while (retryCount < maxRetries) {
            try {
              await firebaseUser.updatePhotoURL(googlePhotoUrl);
              await firebaseUser.reload();
              AppLogger.info('Firebase photoURL set to Google avatar: $googlePhotoUrl');
              return googlePhotoUrl;
            } catch (e) {
              retryCount++;
              if (retryCount >= maxRetries) {
                AppLogger.error('Failed to update Firebase photoURL after $maxRetries retries', e);
                AppLogger.info('Using cached Google avatar URL as fallback');
                return googlePhotoUrl; // Still return URL even if Firebase update fails
              }
              AppLogger.info('Retry $retryCount/$maxRetries to update photoURL...');
              await Future.delayed(delay);
              delay = Duration(milliseconds: delay.inMilliseconds * 2);
            }
          }
        }
        return googlePhotoUrl;
      }
      
      // On mobile/desktop, download and save to google_avatars folder in Firebase Storage
      // With retry logic for rate-limiting (429) errors
      int maxRetries = 3;
      int retryCount = 0;
      Duration delay = const Duration(milliseconds: 1000);
      List<int>? imageData;
      
      while (retryCount < maxRetries && imageData == null) {
        try {
          final dio = Dio();
          // Add user-agent to appear more like a browser
          dio.options.headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)';
          // Set timeouts
          dio.options.connectTimeout = const Duration(seconds: 10);
          dio.options.receiveTimeout = const Duration(seconds: 10);
          
          final response = await dio.get<List<int>>(
            googlePhotoUrl,
            options: Options(
              responseType: ResponseType.bytes,
            ),
          );
          
          if (response.statusCode == 200 && response.data != null) {
            imageData = response.data;
          }
        } on DioException catch (e) {
          retryCount++;
          // Check for rate-limiting (429) or other temporary errors
          if (e.response?.statusCode == 429) {
            if (retryCount < maxRetries) {
              AppLogger.info('Google avatar rate-limited (429). Retry $retryCount/$maxRetries in ${delay.inSeconds}s');
              await Future.delayed(delay);
              delay = Duration(milliseconds: delay.inMilliseconds * 2);
            } else {
              AppLogger.error('Google avatar rate-limited (429). Max retries reached. Using placeholder.');
              return googlePhotoUrl; // Return URL as fallback
            }
          } else if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
            if (retryCount < maxRetries) {
              AppLogger.error('Timeout downloading Google avatar. Retry $retryCount/$maxRetries');
              await Future.delayed(delay);
            } else {
              AppLogger.error('Timeout downloading Google avatar. Using placeholder.');
              return googlePhotoUrl; // Return URL as fallback
            }
          } else {
            AppLogger.error('Error downloading Google avatar', e);
            return googlePhotoUrl; // Return URL as fallback
          }
        }
      }
      
      if (imageData != null && imageData.isNotEmpty) {
        try {
          final fileName = 'google_avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final ref = FirebaseStorage.instance.ref().child('google_avatars/${firebaseUser.uid}/$fileName');
          final uint8Bytes = Uint8List.fromList(imageData);
          await ref.putData(uint8Bytes);
          final downloadUrl = await ref.getDownloadURL();
          
          // Only update if no custom avatar exists
          if (firebaseUser.photoURL == null || firebaseUser.photoURL!.contains('google_avatars')) {
            await firebaseUser.updatePhotoURL(downloadUrl);
            await firebaseUser.reload();
          }
          return downloadUrl;
        } catch (e) {
          AppLogger.error('Error storing Google avatar in Firebase', e);
          return null;
        }
      }
      
      // Fallback: if we couldn't download cached version, just use the URL directly
      return googlePhotoUrl;
    } catch (e) {
      AppLogger.error('Extract Google Avatar Error', e);
      return null;
    }
  }

  // Get all linked providers  
  List<String> getLinkedProviders() {
    final user = _firebaseAuth.currentUser;
    if (user == null) return [];
    
    return user.providerData.map((p) => p.providerId).toList();
  }
}
