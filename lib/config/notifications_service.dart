// Example: Notifications Setup
// 
// Để bật thông báo, làm theo các bước:
//
// 1. AndroidManifest.xml:
//    - Thêm <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
//
// 2. iOS Info.plist:
//    - Thêm notification permission request
//
// 3. Integration trong app:

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:timezone/timezone.dart' as tz; // Uncomment khi cần scheduled notifications

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const AndroidInitializationSettings android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings ios = DarwinInitializationSettings();
    
    const InitializationSettings settings = InitializationSettings(
      android: android,
      iOS: ios,
    );

    await _notifications.initialize(settings);
  }

  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'channel_id',
      'Personal Planner',
      channelDescription: 'Notifications for events and habits',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _notifications.show(
      DateTime.now().millisecond,
      title,
      body,
      details,
    );
  }

  static Future<void> scheduleNotification({
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    // NOTE: timezone package required for this feature
    // Add to pubspec.yaml: timezone: ^0.9.0
    // Then uncomment import above and use:
    // await _notifications.zonedSchedule(
    //   DateTime.now().millisecond,
    //   title,
    //   body,
    //   tz.TZDateTime.from(scheduledTime, tz.local),
    //   ...\n    // );
    
    // For now, just show immediate notification
    await showNotification(title: title, body: body);
  }
}

// Sử dụng:
// await NotificationService.init();
// await NotificationService.showNotification(
//   title: 'Event Reminder',
//   body: 'Your meeting is in 10 minutes',
// );
