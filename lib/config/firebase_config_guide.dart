// Optional Firebase Configuration Guide
//
// Để sử dụng Firebase, làm theo các bước sau:
//
// 1. Tạo dự án Firebase tại https://firebase.google.com/
// 2. Chạy lệnh: flutter pub add firebase_core firebase_auth firebase_firestore
// 3. Chạy FlutterFire CLI:
//    - Cài đặt: npm install -g firebase-tools
//    - Chạy: flutterfire configure
// 4. Thêm init code vào main.dart
//
// Example main.dart with Firebase:
//
// import 'firebase_core/firebase_options.dart';
//
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   
//   await Firebase.initializeApp(
//     options: DefaultFirebaseOptions.currentPlatform,
//   );
//   
//   runApp(const ProviderScope(child: MyApp()));
// }
//
// Các tính năng Firebase có sẵn:
// - Authentication (Email, Google, Facebook)
// - Firestore Database (Cloud NoSQL)
// - Cloud Storage (File upload)
// - Cloud Messaging (Push notifications)
// - Analytics (User behavior tracking)
//
// Untuk chi tiết, xem: https://firebase.flutter.dev/

// Firebase Firestore Collections Structure:
// users/
//   ├── userId/
//   │   ├── name: String
//   │   ├── email: String
//   │   ├── createdAt: Timestamp
//   │   └── themeMode: String
//
// events/
//   ├── eventId/
//   │   ├── userId: String
//   │   ├── title: String
//   │   ├── startTime: Timestamp
//   │   ├── endTime: Timestamp
//   │   ├── color: int
//   │   ├── priority: int
//   │   ├── category: String
//   │  
//
// habits/
//   ├── habitId/
//   │   ├── userId: String
//   │   ├── name: String
//   │   ├── category: String
//   │   ├── frequency: int
//   │   ├── frequencyType: String
//   │   ├── streakCount: int
//   │   └── completedDates: List<Timestamp>
