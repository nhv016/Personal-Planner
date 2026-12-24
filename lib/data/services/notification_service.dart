import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'dart:io';
import '../../utils/app_logger.dart';
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    
   try {
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    } catch (e) {
      // Nếu máy không tìm thấy location, dùng UTC làm fallback
      AppLogger.error('Không tìm thấy mứi giờ VN, dùng UTC', e);
    }

    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  // Hàm yêu cầu quyền thông báo (Dùng cho Settings Page)
Future<bool> requestPermissions() async {
  // Kiểm tra nếu là Android
  if (Platform.isAndroid) {
    final androidImplementation = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      // 1. Xin quyền hiện thông báo (Popup)
      final bool? grantedNotification = await androidImplementation.requestNotificationsPermission();

      // 2. Xin quyền Báo thức chính xác 
      // Chúng ta gọi thẳng hàm này thay vì kiểm tra canScheduleExactAlarms
      // Nếu máy đã cấp rồi, nó sẽ không hiện gì. Nếu chưa, nó sẽ mở Cài đặt.
      await androidImplementation.requestExactAlarmsPermission();

      return grantedNotification ?? false;
    }
  }
  
  return true; // Trả về true cho các nền tảng khác hoặc khi xử lý xong
}
  
  // Hàm lập lịch thông báo dựa trên danh sách reminders
  Future<void> scheduleEventNotifications({
    required String eventId,
    required String title,
    required DateTime startTime,
    required List<Map<String, dynamic>> reminders,
    required bool enableSound,
  }) async {
    // 1. Hủy các thông báo cũ của sự kiện này
    await flutterLocalNotificationsPlugin.cancel(eventId.hashCode);

    final String displayTitle = (title.trim().isEmpty) ? '(Không có tiêu đề)' : title;

    for (var r in reminders) {
      int value = r['value'];
      int unitIndex = r['unit']; 

      DateTime scheduledTime = startTime;
      if (unitIndex == 1) scheduledTime = startTime.subtract(Duration(minutes: value));
      if (unitIndex == 2) scheduledTime = startTime.subtract(Duration(hours: value));
      if (unitIndex == 3) scheduledTime = startTime.subtract(Duration(days: value));
      if (unitIndex == 4) scheduledTime = startTime.subtract(Duration(days: value * 7));

      // 1. Chuyển đổi thời gian hẹn sang TZDateTime (Múi giờ local)
      final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);
      
      // 2. Lấy thời gian hiện tại theo đúng múi giờ local
      final now = tz.TZDateTime.now(tz.local);
      const customSound = RawResourceAndroidNotificationSound('nofi'); // Tên file âm thanh trong res/raw (không có phần mở rộng)
      const channelId = 'event_channel_v3'; // Nên dùng ID mới nhất bạn đã đổi

      // ✅ 3. KIỂM TRA AN TOÀN: Chỉ đặt lịch nếu thời gian hẹn cách hiện tại ít nhất 5 giây
      if (tzScheduledTime.isAfter(now.add(const Duration(seconds: 5)))) {
        try {
          await flutterLocalNotificationsPlugin.zonedSchedule(
            eventId.hashCode + unitIndex,
            displayTitle,
            'Sự kiện diễn ra lúc ${_formatTime(startTime)}',
            tzScheduledTime, // Sử dụng biến đã chuyển đổi
            NotificationDetails(
              android: AndroidNotificationDetails(
                channelId, 
                'Sự kiện', 
                importance: Importance.max, 
                priority: Priority.high,
                playSound: enableSound, 
                sound: enableSound ? customSound : null,
                enableVibration: enableSound, 
              ),
            ),
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, 
          );
        }  catch (e) {
          // Fallback nếu máy chặn Exact Alarm (Vẫn dùng cùng thông tin nội dung)
          await flutterLocalNotificationsPlugin.zonedSchedule(
            eventId.hashCode + unitIndex,
            displayTitle,
            'Sự kiện diễn ra lúc ${_formatTime(startTime)}', // 👈 Sửa lại cho giống phần try
            tzScheduledTime, 
            NotificationDetails(
              android: AndroidNotificationDetails(
                channelId, 
                'Sự kiện', 
                importance: Importance.max, // Thêm cho đồng bộ
                priority: Priority.high,   // Thêm cho đồng bộ
                playSound: enableSound, 
                sound: enableSound ? customSound : null, 
                enableVibration: enableSound,
              ),
            ),
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, 
          );
        }
      } else {
        AppLogger.info('Bỏ qua thông báo này vì thời gian hẹn nằm trong quá khứ hoặc quá gần hiện tại.');
      }
    }
  }

  // Hàm phụ để format thời gian 00:00
  String _formatTime(DateTime t) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }
}