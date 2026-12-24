# Firebase & Google Sign-in Setup Guide

## 📋 Prerequisites
- Firebase project created at https://console.firebase.google.com
- Google Sign-in enabled in Firebase

## 🔧 Setup Steps

### 1. Install FlutterFire CLI
```bash
dart pub global activate flutterfire_cli
```

### 2. Generate Firebase Configuration
Run this command from your project root to auto-configure Firebase for all platforms:
```bash
flutterfire configure
```

This will:
- Prompt you to select your Firebase project
- Generate platform-specific configurations
- Update `lib/firebase_options.dart` with your credentials
- Update Android `google-services.json`
- Update iOS `GoogleService-Info.plist`

### 3. Android Configuration

#### Add Google Sign-in to Android
The FlutterFire CLI should handle this, but verify:
- `android/build.gradle.kts`: Contains Google Services Gradle plugin
- `android/app/build.gradle.kts`: Has correct minSdkVersion (19+)

#### Update AndroidManifest.xml (if using web_view)
```xml
<uses-permission android:name="android.permission.INTERNET" />
```

### 4. iOS Configuration

#### Update info.plist
Google Sign-in requires URL scheme configuration during FlutterFire setup.

#### Add Custom URL Schemes
If not auto-added, add to `ios/Runner/Info.plist`:
```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR_CLIENT_ID_REVERSED</string>
    </array>
  </dict>
</array>
```

### 5. Web Configuration (if deploying to web)
```bash
flutterfire configure --platforms=web
```

### 6. Enable Authentication Methods in Firebase Console
1. Go to https://console.firebase.google.com
2. Select your project
3. go to **Authentication** > **Sign-in method**
4. Enable:
   - ✅ Google (auto-enabled for Google Sign-in)
   - ✅ Email/Password (for email/password auth)

### 7. Configure OAuth Consent Screen
1. In Google Cloud Console: https://console.cloud.google.com
2. Go to **APIs & Services** > **OAuth consent screen**
3. Set up consent screen (required for Google Sign-in)

## 🎯 Implementation Status

### ✅ Completed
- `firebase_core` initialization in `main.dart`
- `FirebaseAuthService` class with methods:
  - `signInWithGoogle()` - Google Sign-in
  - `signInWithEmail()` - Email/password sign-in
  - `signUpWithEmail()` - Email/password sign-up
  - `signOut()` - Logout
  - Stream listeners for auth state

- Riverpod providers for auth:
  - `authStateProvider` - Firebase auth state stream
  - `isAuthenticatedProvider` - User logged in status
  - `googleSignInProvider` - Google Sign-in action
  - `emailSignInProvider` - Email sign-in action
  - `emailSignUpProvider` - Email sign-up action

- UI Components:
  - `LoginDialog` - Google Sign-in + email login option
  - `EmailAuthDialog` - Email/password authentication
  - Settings page integrated with auth state

### ⏳ TODO
1. Run `flutterfire configure` to generate platform-specific configs
2. Enable Google Sign-in and Email/Password auth in Firebase Console
3. Set up OAuth consent screen in Google Cloud Console
4. Test authentication flows

## 🚀 Testing Authentication

### Test Google Sign-in
1. Press "Đăng nhập" (Login) button
2. Select "Google Sign-in" option
3. Should redirect to Google login
4. Should return to settings page showinguser info

### Test Email/Password
1. Press "Đăng ký" (Sign up) to create account with email
2. Press "Đăng nhập" (Login) then "Email Login" to sign in

### Test Sign out
1. When logged in, press "Đăng xuất" (Logout) button
2. Should clear user data and show login prompt

## ⚠️ Common Issues

### "Firebase app has not been initialized"
- Solution: Ensure `Firebase.initializeApp()` is called in `main()` before running app

### Google Sign-in returns null
- Check OAuth consent screen is configured
- Verify Google Sign-in is enabled in Firebase Console

### Android build fails
- Run: `flutter clean && flutter pub get`
- Make sure minSdkVersion >= 19 in `android/app/build.gradle.kts`

### "PlatformException: sign_in_failed"
- Check Google Sign-in SHA-1 fingerprint matches Firebase Console config
- Run: `./gradlew signingReport` (Android) to get SHA-1

## 📚 References
- [Firebase for Flutter](https://firebase.flutter.dev/)
- [FlutterFire Documentation](https://firebase.flutter.dev/docs/overview)
- [Google Sign-in for Flutter](https://pub.dev/packages/google_sign_in)
