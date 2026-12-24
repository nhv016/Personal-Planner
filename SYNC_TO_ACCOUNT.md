# Sync to Account - Tính năng Đồng bộ lên Tài khoản

## 📋 Tổng quan

Tính năng **Sync to Account** cho phép người dùng đồng bộ toàn bộ dữ liệu (sự kiện, thói quen, hồ sơ người dùng) từ thiết bị muối lên Firebase Cloud Firestore. Điều này giúp:

- ☁️ Backup dữ liệu tự động trên cloud
- 📱 Đồng bộ giữa nhiều thiết bị
- 🔄 Khôi phục dữ liệu khi thay đổi thiết bị
- 🚀 Chuẩn bị cho tính năng real-time sync trong tương lai

## 🏗️ Kiến trúc

```
┌─────────────────────────────────────────────────────────┐
│                    App Layer                             │
│  ┌──────────────────────────────────────────────────┐  │
│  │  UI Widgets (sync_widgets.dart)                  │  │
│  │  - SyncButton, SyncStatusWidget, SyncSettingsDialog
│  └────────────┬─────────────────────────────────────┘  │
│               │                                         │
│  ┌────────────▼─────────────────────────────────────┐  │
│  │  State Management (sync_notifier.dart)           │  │
│  │  - SyncNotifier: Manages sync state & operations │  │
│  │  - SyncNotifierState: State data structure       │  │
│  └────────────┬─────────────────────────────────────┘  │
└───────────────┼─────────────────────────────────────────┘
                │
┌───────────────▼─────────────────────────────────────────┐
│              Business Logic Layer                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │  SyncService (sync_service.dart)                 │  │
│  │  - syncEventToCloud()                            │  │
│  │  - syncAllEventsToCloud()                        │  │
│  │  - syncHabitToCloud()                            │  │
│  │  - downloadEventsFromCloud()                     │  │
│  │  - fullSyncToCloud()                             │  │
│  │  - resolveConflicts()                            │  │
│  └────────────┬─────────────────────────────────────┘  │
└───────────────┼─────────────────────────────────────────┘
                │
┌───────────────▼─────────────────────────────────────────┐
│           Firebase / Cloud Layer                         │
│  ┌──────────────────────────────────────────────────┐  │
│  │  Firestore Database                              │  │
│  │  ┌─Users Subcollection                          │  │
│  │  │  ├─ user document                             │  │
│  │  │  ├─ events subcollection                      │  │
│  │  │  ├─ habits subcollection                      │  │
│  │  │  └─ day_info subcollection                    │  │
│  └──────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

## 📚 Thành phần chính

### 1. SyncService (`lib/data/services/sync_service.dart`)

**Trách nhiệm**: Quản lý tất cả các hoạt động đồng bộ với Firestore

**Các phương thức chính**:

#### Đồng bộ Upload
```dart
// Đồng bộ một sự kiện
await syncService.syncEventToCloud(userId, event);

// Đồng bộ tất cả sự kiện
await syncService.syncAllEventsToCloud(userId, events);

// Đồng bộ toàn bộ (user, events, habits, day_info)
await syncService.fullSyncToCloud(
  userId: userId,
  user: user,
  events: events,
  habits: habits,
);
```

#### Tải từ Cloud
```dart
// Tải sự kiện
List<EventModel> events = await syncService.downloadEventsFromCloud(userId);

// Tải thói quen
List<HabitModel> habits = await syncService.downloadHabitsFromCloud(userId);
```

#### Xử lý Xung đột
```dart
// Giải quyết xung đột giữa dữ liệu local và cloud
await syncService.resolveConflicts(
  userId: userId,
  localEvents: localEvents,
  cloudEvents: cloudEvents,
);
```

### 2. SyncNotifier (`lib/presentation/providers/sync_notifier.dart`)

**Trách nhiệm**: Quản lý state và UI logic cho sync operations

**Trạng thái (SyncState)**:
- `idle`: Không đang đồng bộ
- `syncing`: Đang đồng bộ (hiển thị loading)
- `success`: Đồng bộ thành công
- `error`: Lỗi đồng bộ
- `partial`: Đồng bộ một phần

**Các phương thức chính**:
```dart
// Đồng bộ người dùng
await notifier.syncUser(userId, user);

// Đồng bộ sự kiện
await notifier.syncEvent(userId, event);
await notifier.syncAllEvents(userId, events);

// Đồng bộ thói quen
await notifier.syncHabit(userId, habit);
await notifier.syncAllHabits(userId, habits);

// Đồng bộ toàn bộ
await notifier.fullSync(
  userId: userId,
  user: user,
  events: events,
  habits: habits,
);

// Tải từ cloud
List<EventModel> events = await notifier.downloadEvents(userId);
List<HabitModel> habits = await notifier.downloadHabits(userId);

// Kiểm tra status
Map<String, dynamic> status = await notifier.getSyncStatus(userId);

// Xóa lỗi
notifier.clearError();
```

### 3. UI Widgets (`lib/presentation/widgets/sync_widgets.dart`)

#### SyncStatusWidget
Hiển thị trạng thái đồng bộ hiện tại
```dart
SyncStatusWidget(
  width: double.infinity,
  height: 56,
)
```

#### SyncButton
Nút để kích hoạt đồng bộ
```dart
// Dạng phủ
SyncButton(isCompact: true)

// Dạng full
SyncButton(
  isCompact: false,
  size: 24,
)
```

#### SyncSettingsDialog
Dialog đầy đủ chức năng cho cài đặt đồng bộ
```dart
showDialog(
  context: context,
  builder: (context) => const SyncSettingsDialog(),
);
```

## 🗄️ Firestore Schema

```
users/
├── {userId}/
│   ├── id: String
│   ├── email: String
│   ├── name: String
│   ├── avatar: String?
│   ├── createdAt: String (ISO8601)
│   ├── isLoggedIn: Boolean
│   ├── themeMode: String
│   ├── language: String
│   ├── lastSyncedAt: String (ISO8601)
│   ├── lastFullSyncAt: String (ISO8601)
│   │
│   ├── events/ (subcollection)
│   │   └── {eventId}/
│   │       ├── id: String
│   │       ├── title: String
│   │       ├── description: String
│   │       ├── startTime: String (ISO8601)
│   │       ├── endTime: String (ISO8601)
│   │       ├── color: Integer
│   │       ├── tags: Array<String>
│   │       ├── isCompleted: Boolean
│   │       ├── category: String
│   │       └── createdAt: String (ISO8601)
│   │
│   ├── habits/ (subcollection)
│   │   └── {habitId}/
│   │       ├── id: String
│   │       ├── name: String
│   │       ├── description: String
│   │       ├── category: String
│   │       ├── frequency: Integer
│   │       ├── frequencyType: String
│   │       ├── completedDates: Array<String> (ISO8601)
│   │       ├── isActive: Boolean
│   │       ├── streakCount: Integer
│   │       └── createdAt: String (ISO8601)
│   │
│   └── day_info/ (subcollection)
│       └── {dateStr YYYY-MM-DD}/
│           ├── date: String (YYYY-MM-DD)
│           ├── dayName: String
│           ├── emotion: String (emoji)
│           └── lastUpdated: String (ISO8601)
```

## 🔒 Firestore Security Rules (Recommended)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Only authenticated users can access their own data
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
      
      match /events/{eventId} {
        allow read, write: if request.auth.uid == userId;
      }
      
      match /habits/{habitId} {
        allow read, write: if request.auth.uid == userId;
      }
      
      match /day_info/{dateId} {
        allow read, write: if request.auth.uid == userId;
      }
    }
  }
}
```

## 💻 Cách sử dụng

### 1. Thêm Sync Button vào UI

```dart
// Trong Settings Screen
SyncButton(
  isCompact: false,
  size: 24,
)

// Hoặc compact version trong app bar
AppBar(
  actions: [
    SyncButton(isCompact: true),
  ],
)
```

### 2. Thêm Sync Status Display

```dart
// Ở đầu màn hình
Column(
  children: [
    SyncStatusWidget(),
    SizedBox(height: 16),
    // ... rest of content
  ],
)
```

### 3. Thêm Settings Dialog

```dart
ElevatedButton(
  onPressed: () {
    showDialog(
      context: context,
      builder: (context) => const SyncSettingsDialog(),
    );
  },
  child: const Text('Cài đặt đồng bộ'),
)
```

### 4. Manual Sync trong Code

```dart
// Đồng bộ khi lưu event
final syncNotifier = ref.read(syncNotifierProvider.notifier);
await dataSource.saveEvent(event);
if (user != null) {
  await syncNotifier.syncEvent(user.id, event);
}

// Đồng bộ tất cả khi user đăng nhập
await syncNotifier.fullSync(
  userId: user.id,
  user: user,
  events: events,
  habits: habits,
);
```

## 🔄 Auto Sync (Tùy chọn)

Để bật auto sync, thêm periodic timer trong main app:

```dart
void setupAutoSync(WidgetRef ref) {
  Timer.periodic(Duration(minutes: 15), (timer) async {
    final enableAutoSync = ref.read(enableAutoSyncProvider);
    if (!enableAutoSync) return;

    final user = ref.read(userProvider).value;
    if (user == null) return;

    final events = ref.read(eventsProvider).value ?? [];
    final habits = ref.read(habitsProvider).value ?? [];

    await ref.read(syncNotifierProvider.notifier).fullSync(
      userId: user.id,
      user: user,
      events: events,
      habits: habits,
    );
  });
}
```

## ⚠️ Thiết kế / Cân nhắc

### Conflict Resolution
Hiện tại, chiến lược resolution là **"Cloud Wins"** - phiên bản cloud sẽ ghi đè lên local nếu có xung đột.

Để thay đổi:
1. Sửa `resolveConflicts()` trong `SyncService`
2. Implement custom conflict resolution logic

### Batching & Performance
- Sử dụng `batch.commit()` để ghi nhiều documents cùng lúc
- Index trên `start_time` giúp tối ưu query date range
- Limited batch writes (500 operations/batch) - tự động split khi cần

### Data Serialization
- Complex types (tags, completedDates) được lưu dưới dạng JSON string sau đó convert
- Colors được lưu dưới dạng Integer (ARGB format)
- DateTime được lưu dưới dạng ISO8601 string

## 🧪 Testing Sync Functionality

```dart
// Test sync service
test('Sync event to cloud', () async {
  final syncService = SyncService();
  final event = EventModel(
    id: '1',
    title: 'Test Event',
    // ... other fields
  );
  
  await syncService.syncEventToCloud('userId', event);
  // Verify in Firestore console
});

// Test notifier
test('Full sync updates state', () async {
  final container = ProviderContainer();
  await container.read(syncNotifierProvider.notifier).fullSync(
    userId: 'userId',
    user: user,
    events: events,
    habits: habits,
  );
  
  expect(
    container.read(syncNotifierProvider).state,
    SyncState.success,
  );
});
```

## 📝 Ghi chú

- Đồng bộ là **asynchronous** - không chặn UI
- Tất cả lỗi đều được pass tới SyncNotifier state
- Message hiển thị là tiếng Việt để phù hợp với app
- Last sync timestamp được tự động cập nhật
- Chưa hỗ trợ incremental sync - mỗi lần là full sync

## 🚀 Tương lai

- [ ] Incremental sync (chỉ sync thay đổi)
- [ ] Offline queue (sync khi có internet)
- [ ] Conflict resolution UI
- [ ] Selective sync (chọn loại dữ liệu)
- [ ] Sync scheduling
- [ ] Bandwidth optimization (compression)
