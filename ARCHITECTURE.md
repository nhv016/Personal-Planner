# Lập Kế Hoạch - Personal Planner App

Ứng dụng di động Flutter cho lập kế hoạch cá nhân hóa với đầy đủ tính năng quản lý thời gian, thói quen, và thống kê.

## Tính năng chính

### 📅 Quản lý Lịch
- Xem lịch theo ngày, tuần, tháng
- Tạo sự kiện với màu sắc tùy chỉnh
- Kéo thả và thay đổi kích thước sự kiện
- Ưu tiên sự kiện (Cao, Trung bình, Thấp)
- Danh mục sự kiện (Công việc, Cá nhân, Sức khỏe, v.v.)
- Đánh dấu sự kiện hoàn thành

### ⏱️ Đồng hồ & Pomodoro
- Đồng hồ đếm ngược với giao diện đẹp
- Phương pháp Pomodoro (25-5-15 phút)
- Thống kê thời gian làm việc
- Nhạc chuông và thông báo

### 🎯 Quản lý Thói quen
- Tạo và theo dõi thói quen hàng ngày
- Hỗ trợ chu kỳ (hàng ngày, tuần, tháng)
- Tính toán streak (chuỗi ngày)
- Phân loại thói quen
- Thống kê hoàn thành

### 📊 Thống kê & Phân tích
- Tỉ lệ hoàn thành sự kiện
- Thống kê theo danh mục
- Biểu đồ tiến độ
- Thống kê streak và thành tích

### 💬 Chat Trợ lý
- Hỏi đáp về phương pháp lập kế hoạch
- Gợi ý Pomodoro, ưu tiên công việc
- Hướng dẫn xây dựng thói quen
- Cân bằng cuộc sống công việc

### ⚙️ Cài đặt
- Chủ đề: Sáng, Tối, Sao đêm
- Ngôn ngữ: Tiếng Việt, English
- Quản lý thông báo
- Email, Push Notification, Ringtone

### 🔐 Bảo mật & Lưu trữ
- Tạo lịch không cần đăng nhập
- Đăng nhập để lưu lên cloud
- Chia sẻ lịch với người khác
- Sao lưu tự động

## Cấu trúc Dự án

```
lib/
├── config/              # Cấu hình ứng dụng
│   └── app_config.dart
├── data/                # Tầng Data
│   ├── datasources/     # Lấy dữ liệu từ API, Database
│   ├── models/          # Model chuyển đổi dữ liệu
│   └── repositories/    # Triển khai Repository
├── domain/              # Tầng Domain (Business Logic)
│   ├── entities/        # Entities độc lập
│   └── repositories/    # Abstract repositories
├── l10n/                # Localization (i18n)
├── presentation/        # Tầng Presentation
│   ├── pages/           # Các màn hình chính
│   ├── providers/       # Riverpod providers
│   └── widgets/         # Widget tái sử dụng
├── utils/               # Tiện ích và helper
└── main.dart            # Entry point
```

## Kiến trúc sạch (Clean Architecture)

Ứng dụng tuân theo Clean Architecture với 3 tầng:
1. **Presentation Layer**: UI, Widgets, Pages
2. **Domain Layer**: Business logic, Entities
3. **Data Layer**: API, Database, Local Storage

## Technologies Used

- **Flutter**: UI Framework
- **Riverpod**: State Management
- **SQLite/SharedPreferences**: Local Database
- **Table Calendar**: Calendar Widget
- **Firebase** (optional): Cloud Storage
- **Flutter Local Notifications**: Push Notifications

## Getting Started

### Requirements
- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android SDK hoặc Xcode (iOS)

### Installation

1. Clone dự án:
```bash
git clone <repository-url>
cd appplanning
```

2. Cài đặt dependencies:
```bash
flutter pub get
```

3. Chạy trên thiết bị/emulator:
```bash
flutter run
```

## Hướng dẫn sử dụng

### Tạo Sự kiện
1. Nhấn nút "+" trên màn hình Lịch
2. Điền thông tin sự kiện (tiêu đề, thời gian, màu sắc)
3. Chọn ưu tiên và danh mục
4. Nhấn "Lưu"

### Sử dụng Pomodoro
1. Vào tab "Đồng hồ"
2. Chọn phương pháp (Làm việc 25p, Nghỉ 5p, Nghỉ dài 15p)
3. Nhấn "Bắt đầu"
4. Ứng dụng sẽ phát thông báo khi hết giờ

### Tạo Thói quen
1. Vào tab "Thói quen"
2. Nhấn nút "+" để tạo thói quen mới
3. Điền tên, mô tả, tần suất
4. Theo dõi tiến độ hàng ngày

### Xem Thống kê
1. Vào tab "Thống kê"
2. Xem tỉ lệ hoàn thành
3. Phân tích theo danh mục
4. Theo dõi chuỗi ngày liên tiếp

## Quy trình Phát triển

### Code Style
- Sử dụng Dart format để định dạng code
- Tuân theo Effective Dart Conventions
- Viết comments rõ ràng cho các hàm phức tạp

### Testing
- Unit tests cho business logic
- Widget tests cho UI components
- Integration tests cho user flows

```bash
# Chạy tests
flutter test

# Chạy coverage
flutter test --coverage
```

## Xây dựng & Phát hành

### Build APK (Android)
```bash
flutter build apk --release
```

### Build AppBundle (Google Play)
```bash
flutter build appbundle --release
```

### Build IPA (iOS)
```bash
flutter build ios --release
```

## Hành động trong Tương lai

- [ ] Thêm bộ lọc và tìm kiếm sự kiện
- [ ] Đồng bộ với Google Calendar
- [ ] Chế độ ngoại tuyến cấp nâng cao
- [ ] Chia sẻ lịch qua link
- [ ] Mini games (gamification)
- [ ] AI-powered suggestions
- [ ] Widget cho Home Screen

## Troubleshooting

### Vấn đề với dependencies
```bash
flutter clean
flutter pub get
```

### Build fails
```bash
flutter clean
flutter pub get
flutter pub upgrade
flutter run
```

## Đóng góp

Nếu bạn muốn đóng góp cho dự án, vui lòng:
1. Fork dự án
2. Tạo branch tính năng (`git checkout -b feature/amazing-feature`)
3. Commit thay đổi (`git commit -m 'Add amazing feature'`)
4. Push lên branch (`git push origin feature/amazing-feature`)
5. Mở Pull Request

## License

MIT License - xem file LICENSE để chi tiết

## Liên hệ

- Email: support@lapkehoach.app
- GitHub: [link-to-repo]
- Website: [link-to-website]

---

**Phiên bản**: 1.0.0  
**Cập nhật lần cuối**: Tháng 1, 2026
