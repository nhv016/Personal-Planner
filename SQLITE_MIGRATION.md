# SQLite Migration Guide

## 📋 Overview
Dự án đã được nâng cấp từ **SharedPreferences** sang **SQLite** để cải thiện hiệu suất và khả năng quản lý dữ liệu.

## 🆕 Các thay đổi chính

### 1. **Database Helper** (`lib/data/database/database_helper.dart`)
- Quản lý SQLite database connection
- Tạo automaticly 4 bảng:
  - `events` - lưu trữ event
  - `habits` - lưu trữ habits  
  - `users` - lưu trữ user info
  - `day_info` - lưu trữ tên ngày + emotion

### 2. **LocalDataSource** (`lib/data/datasources/local_data_source.dart`)
- Được refactor để sử dụng `DatabaseHelper` thay vì `SharedPreferences`
- Giữ nguyên interface, nên không cần thay đổi code nào khác
- Tự động chuyển đổi Object ↔ Map<String, dynamic>

### 3. **Providers** (`lib/presentation/providers/app_providers.dart`)
- Thêm `databaseHelperProvider` để tạo DatabaseHelper instance
- Update `localDataSourceProvider` để inject DatabaseHelper

## 🚀 Lợi ích

| Tính năng | SharedPreferences | SQLite |
|----------|------------------|--------|
| Dung lượng | Giới hạn | Không giới hạn |
| Tốc độ query | Chậm (full scan) | Nhanh (indexed) |
| Complex queries | Không hỗ trợ | Hỗ trợ đầy đủ |
| Backup/Restore | Khó | Dễ |
| Multi-thread | Không hỗ trợ | Hỗ trợ |

## 📊 Database Schema

### Events Table
```sql
CREATE TABLE events (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  color INTEGER NOT NULL,
  priority INTEGER DEFAULT 2,
  tags TEXT (JSON),
  is_completed INTEGER DEFAULT 0,
  notification_time TEXT,
  is_recurring INTEGER DEFAULT 0,
  recurrence_pattern TEXT,
  category TEXT DEFAULT 'other',
  created_at TEXT NOT NULL
);
-- Index on start_time for faster date queries
CREATE INDEX idx_event_start_time ON events(start_time);
```

### Habits Table
```sql
CREATE TABLE habits (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL,
  frequency INTEGER DEFAULT 1,
  frequency_type TEXT DEFAULT 'daily',
  created_at TEXT NOT NULL,
  completed_dates TEXT (JSON array),
  is_active INTEGER DEFAULT 1,
  streak_count INTEGER DEFAULT 0
);
```

### Users Table
```sql
CREATE TABLE users (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL,
  name TEXT NOT NULL,
  avatar TEXT,
  created_at TEXT NOT NULL,
  is_logged_in INTEGER DEFAULT 0,
  theme_mode TEXT DEFAULT 'light',
  language TEXT DEFAULT 'vi'
);
```

### DayInfo Table
```sql
CREATE TABLE day_info (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  date TEXT NOT NULL UNIQUE,
  day_name TEXT,
  emotion TEXT
);
```

## 💻 Cách sử dụng

### Khởi tạo database (tự động trong providers)
```dart
final dbHelper = await ref.read(databaseHelperProvider.future);
```

### Lấy LocalDataSource (không thay đổi)
```dart
final dataSource = await ref.read(localDataSourceProvider.future);
final events = await dataSource.getAllEvents();
```

### Thêm Event
```dart
final event = EventModel(...);
await dataSource.saveEvent(event);
```

### Query Events cho ngày cụ thể
```dart
final events = await dataSource.getEventsForDate(DateTime.now());
```

### Lấy Day Info
```dart
final dayInfo = await dataSource.getDayInfo(DateTime.now());
// Returns: {'dayName': 'Hôm nay', 'emotion': '😀'}
```

## 🔧 Maintenance

### Lấy Database Stats
```dart
final dbHelper = await ref.read(databaseHelperProvider.future);
final stats = await dbHelper.getDatabaseStats();
print('Events: ${stats['events']}');
print('Habits: ${stats['habits']}');
```

### Xóa toàn bộ dữ liệu (debug only)
```dart
final dbHelper = await ref.read(databaseHelperProvider.future);
await dbHelper.clearAllTables();
```

### Đóng database
```dart
final dbHelper = await ref.read(databaseHelperProvider.future);
await dbHelper.closeDatabase();
```

## 🔄 Data Migration (Backward Compatibility)

Nếu bạn có dữ liệu cũ từ SharedPreferences, hãy:

1. Tạo migration script để convert JSON → SQLite
2. Chạy migration trước khi app khởi chạy
3. Xóa SharedPreferences data cũ

```dart
// Migration helper (optional)
Future<void> migrateOldData() async {
  final prefs = await SharedPreferences.getInstance();
  final oldEventsJson = prefs.getString('events');
  
  if (oldEventsJson != null) {
    final dbHelper = DatabaseHelper();
    final list = jsonDecode(oldEventsJson) as List;
    
    for (var eventJson in list) {
      final event = EventModel.fromJson(eventJson);
      await dbHelper.insertEvent(_eventModelToMap(event));
    }
    
    // Clear old prefs
    await prefs.remove('events');
  }
}
```

## 📝 Notes

- Database file lưu ở: `{app_documents_directory}/appplanning.db`
- Mỗi platform (iOS/Android/Web) có directory riêng
- Database tự động được create nếu chưa tồn tại
- Version control không nên track `.db` files

## 🐛 Troubleshooting

**Vấn đề: "Database is locked"**
- Đảm bảo không có multiple connections cùng lúc
- Database singleton đã được implement

**Vấn đề: "Migrations failed"**
- Xóa app, reinstall, database sẽ được recreate

**Vấn đề: "Data không save"**
- Kiểm tra `logcat` (Android) hoặc console (iOS)
- Đảm bảo `await` tất cả async operations
