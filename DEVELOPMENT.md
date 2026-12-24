# 📚 Hướng Dẫn Phát Triển

## Quy Tắc Phát Triển

### Cấu Trúc Thư Mục
Tuân theo Clean Architecture:
```
lib/
├── config/          # Cấu hình ứng dụng
├── data/            # Lớp dữ liệu
├── domain/          # Logic nghiệp vụ
├── l10n/            # Localization
├── presentation/    # UI & Widgets
├── utils/           # Tiện ích
└── main.dart
```

### Naming Conventions

#### Files
```dart
// Pages: [name]_page.dart
calendar_page.dart
event_detail_page.dart

// Widgets: [name]_widget.dart hoặc [name]_card.dart
event_card.dart
timer_widget.dart

// Models: [name]_model.dart
event_model.dart
user_model.dart

// Entities: [name].dart
event.dart
habit.dart

// Providers: app_providers.dart
app_providers.dart

// Utils: [type]_utils.dart
date_time_utils.dart
validation_utils.dart
```

#### Classes & Types
```dart
// Classes: PascalCase
class EventCard extends StatelessWidget {}
class EventProvider {}
class ApiService {}

// Variables: camelCase
final selectedDate = DateTime.now();
var eventList = <EventModel>[];

// Constants: camelCase
const defaultTimeout = Duration(seconds: 30);
final primaryColor = Color(0xFF2196F3);

// Enums: PascalCase (class + constant)
enum Priority { low, medium, high }
Priority priority = Priority.high;

// Functions: camelCase
void updateEvent() {}
String formatDateTime(DateTime dateTime) {}
```

### Import Orders
```dart
// 1. Dart imports
import 'dart:async';
import 'dart:convert';

// 2. Flutter imports
import 'package:flutter/material.dart';

// 3. Package imports
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 4. Local imports
import '../../config/app_config.dart';
import '../providers/app_providers.dart';
```

## State Management (Riverpod)

### Provider Types

#### StateProvider (đơn giản)
```dart
final selectedDateProvider = StateProvider((ref) => DateTime.now());

// Sử dụng
ref.watch(selectedDateProvider); // Đọc
ref.read(selectedDateProvider.notifier).state = newDate; // Cập nhật
```

#### StateNotifierProvider (phức tạp)
```dart
final eventsProvider = StateNotifierProvider<EventsNotifier, AsyncValue<List<EventModel>>>((ref) {
  return EventsNotifier(ref);
});

class EventsNotifier extends StateNotifier<AsyncValue<List<EventModel>>> {
  // Logic xử lý
}
```

#### FutureProvider (async)
```dart
final eventsForDateProvider = FutureProvider((ref) async {
  final events = await ref.watch(eventsProvider.future);
  // Process data
  return filtered;
});
```

## Code Patterns

### Widget Pattern
```dart
class MyWidget extends ConsumerStatefulWidget {
  const MyWidget({Key? key}) : super(key: key);

  @override
  ConsumerState<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends ConsumerState<MyWidget> {
  @override
  void initState() {
    super.initState();
    // Initialize
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    
    return Scaffold(
      appBar: AppBar(title: const Text('Title')),
      body: data.when(
        data: (value) => Text('$value'),
        loading: () => const CircularProgressIndicator(),
        error: (err, st) => Text('Error: $err'),
      ),
    );
  }
}
```

### Repository Pattern
```dart
abstract class EventRepository {
  Future<void> createEvent(Event event);
  Future<List<Event>> getAllEvents();
}

class EventRepositoryImpl implements EventRepository {
  final LocalDataSource localDataSource;
  
  EventRepositoryImpl(this.localDataSource);
  
  @override
  Future<void> createEvent(Event event) async {
    // Implementation
  }
}
```

### Model Conversion Pattern
```dart
class EventModel extends Event {
  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] as String,
      title: json['title'] as String,
      // ...
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    // ...
  };
}
```

## Best Practices

### UI/UX
- ✅ Sử dụng constants từ AppSpacing, AppRadii
- ✅ Luôn thêm loading state và error handling
- ✅ Responsive design cho tất cả screen sizes
- ✅ Consistent spacing và typography

### Performance
- ✅ Dùng `const` constructor khi có thể
- ✅ Lazy load large lists với ListView.builder
- ✅ Cache dữ liệu không thay đổi
- ✅ Optimize image sizes

### Error Handling
```dart
try {
  await ref.read(eventsProvider.notifier).addEvent(event);
} catch (e, st) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
  print('Error: $e\n$st');
}
```

### Validation
```dart
String? validateInput(String value) {
  if (value.isEmpty) {
    return 'Field cannot be empty';
  }
  if (value.length < 3) {
    return 'Min 3 characters';
  }
  return null;
}
```

## Testing

### Unit Testing
```dart
void main() {
  group('EventModel', () {
    test('should create event from JSON', () {
      final json = {'id': '1', 'title': 'Test'};
      final event = EventModel.fromJson(json);
      
      expect(event.id, '1');
      expect(event.title, 'Test');
    });
  });
}
```

### Widget Testing
```dart
void main() {
  testWidgets('EventCard renders correctly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventCard(
            title: 'Test Event',
            // ...
          ),
        ),
      ),
    );

    expect(find.text('Test Event'), findsOneWidget);
  });
}
```

## Debugging

### Flutter DevTools
```bash
flutter pub global activate devtools
dart devtools
```

### Logging
```dart
import 'package:flutter/foundation.dart';

if (kDebugMode) {
  print('Debug message');
}

debugPrint('Debug output');
```

### Performance Monitoring
```bash
flutter run --trace-startup
flutter analyze
flutter test --coverage
```

## Commit Messages

### Format
```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation
- `style`: Code style
- `refactor`: Code refactoring
- `test`: Testing
- `chore`: Build, dependencies

### Examples
```
feat(calendar): add drag-and-drop for events
fix(timer): fix countdown reset issue
docs(readme): update installation steps
refactor(event): improve model structure
```

## Version Management

### Semantic Versioning
```
MAJOR.MINOR.PATCH
1.0.0

- MAJOR: Breaking changes
- MINOR: New features (backward compatible)
- PATCH: Bug fixes
```

### Update pubspec.yaml
```yaml
version: 1.0.0+1  # +1 = build number
```

## Performance Optimization

### Image Optimization
```dart
Image.asset(
  'assets/images/logo.png',
  cacheHeight: 200,
  cacheWidth: 200,
)
```

### Build Optimization
```bash
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

## Documentation

### Function Documentation
```dart
/// Creates a new event and saves it to database
/// 
/// [event] The event model to save
/// 
/// Returns true if successful, false otherwise
/// 
/// Example:
/// ```dart
/// await saveEvent(myEvent);
/// ```
Future<bool> saveEvent(EventModel event) async {
  // Implementation
}
```

### README Updates
Cập nhật README khi:
- Thêm tính năng mới
- Thay đổi cấu trúc
- Cập nhật dependencies
- Thay đổi yêu cầu hệ thống

## Resources

- 📚 [Flutter Docs](https://flutter.dev/docs)
- 🎯 [Riverpod Docs](https://riverpod.dev)
- 🏗️ [Clean Architecture](https://resocoder.com/flutter-clean-architecture)
- 🧪 [Testing Guide](https://flutter.dev/docs/testing)

---

**Last Updated**: Tháng 1, 2026
