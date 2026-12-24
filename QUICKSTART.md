# ⚡ Quick Start Guide

## 🚀 Khởi Động Nhanh

### 1️⃣ Clone & Setup (5 phút)
```bash
cd appplanning
flutter pub get
```

### 2️⃣ Chạy App (2 phút)
```bash
flutter run
```

### 3️⃣ Thấy Splash Screen
- ✅ Màn hình trắng với animation
- ✅ Logo "Lập Kế Hoạch"
- ✅ Fade transition

### 4️⃣ Navigasi Tab

| Tab | Tính Năng |
|-----|----------|
| 📅 Lịch | Xem/Tạo sự kiện |
| ⏱️ Đồng hồ | Timer & Pomodoro |
| 🎯 Thói quen | Theo dõi habits |
| 📊 Thống kê | Analytics |
| 💬 Chat | AI Assistant |
| ⚙️ Cài đặt | Settings |

---

## 📱 Tính Năng Nhanh

### Tạo Event (1 phút)
```
1. Tab Lịch → Nút [+]
2. Điền: Tiêu đề (bắt buộc)
3. Chọn: Giờ, Màu, Ưu tiên
4. Bấm: Lưu
✅ Event tạo thành công!
```

### Bắt Đầu Pomodoro (30 giây)
```
1. Tab Đồng hồ
2. Chọn "Làm việc" (25 phút)
3. Bấm [Bắt đầu]
✅ Timer chạy!
```

### Tạo Thói Quen (1 phút)
```
1. Tab Thói quen → Nút [+]
2. Điền: Tên, Loại, Tần suất
3. Bấm [Tạo]
✅ Thói quen được tạo!
```

### Xem Thống Kê (30 giây)
```
1. Tab Thống kê
2. Xem % hoàn thành
3. Phân tích theo danh mục
✅ Data hiển thị real-time!
```

### Thay Đổi Theme (15 giây)
```
1. Tab Cài đặt
2. Chọn: Sáng / Tối / Sao đêm
3. Theme thay đổi ngay!
✅ Done!
```

---

## 🎨 3 Theme Options

### 🌞 Sáng (Light)
- White background
- Blue primary
- Clear contrast

### 🌙 Tối (Dark)
- Dark background
- Blue primary
- Eye-friendly

### ✨ Sao Đêm (Night Stars)
- Deep blue background
- Bright blue primary
- Premium look

---

## 💾 Local Storage

Dữ liệu lưu **tự động** trong:
- SharedPreferences (cài đặt)
- JSON files (events, habits)

Không cần đăng nhập để sử dụng! ✅

---

## 🔔 Thông Báo

### Cách Bật
```
Cài đặt → Thông báo → Bật
```

### Loại Thông Báo
- ✅ Push Notification
- ✅ Ringtone Alert
- ✅ Email Reminder

---

## 🌍 Ngôn Ngữ

### Hỗ Trợ Hiện Tại
- 🇻🇳 **Tiếng Việt** (Mặc định)
- 🇬🇧 **English**

### Cách Thay Đổi
```
Cài đặt → Ngôn ngữ → Chọn
```

---

## 📊 Data Structure

### Events (Sự Kiện)
```dart
Event {
  id: String,
  title: String,
  startTime: DateTime,
  endTime: DateTime,
  color: Color,
  category: String,
}
```

### Habits (Thói Quen)
```dart
Habit {
  id: String,
  name: String,
  category: String,
  frequency: int,
  streakCount: int,
  completedDates: List<DateTime>
}
```

---

## 🧪 Testing

### Chạy Tests
```bash
flutter test
```

### Build & Test
```bash
flutter build apk --release
```

---

## 🆘 Troubleshooting

### Ứng dụng không chạy?
```bash
flutter clean
flutter pub get
flutter run
```

### Lỗi Build?
```bash
flutter pub upgrade
flutter clean
flutter run
```

### Lỗi Splash Screen?
- Kiểm tra `lib/main.dart`
- Kiểm tra `lib/presentation/widgets/splash_screen.dart`

---

## 📁 File Quan Trọng

| File | Mục Đích |
|------|---------|
| `lib/main.dart` | Entry point |
| `pubspec.yaml` | Dependencies |
| `lib/config/app_config.dart` | Colors, Theme |
| `lib/presentation/pages/*` | Screens |
| `lib/data/datasources/local_data_source.dart` | Storage |

---

## ✅ Checklist Before Release

- [ ] Flutter version updated
- [ ] All tests passing
- [ ] No warnings/errors
- [ ] APK/IPA built successfully
- [ ] Tested on real device
- [ ] Notifications working
- [ ] Storage persisting
- [ ] All features working

---

## 🎯 Next Steps

1. ✅ Chạy app thành công
2. 📝 Tạo vài events thử
3. 🎯 Tạo thói quen
4. ⏱️ Thử Pomodoro
5. 📊 Xem thống kê
6. 💬 Chat với AI
7. 🎨 Đổi theme
8. 🚀 Build release

---

## 🎓 Resources

- 📚 [README.md](README.md)
- 👨‍💻 [DEVELOPMENT.md](DEVELOPMENT.md)
- 🏗️ [ARCHITECTURE.md](ARCHITECTURE.md)
- 📖 [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md)

---

## 💡 Pro Tips

1. **Auto-save** - Dữ liệu tự lưu ✅
2. **Drag & Drop** - Kéo sự kiện để sắp xếp
3. **Swipe Delete** - Vuốt trái để xóa
4. **Streak Tracking** - 🔥 emoji để motivate
5. **Quick Add** - Nút [+] ở mọi nơi
6. **Keyboard Shortcuts** - Nhập nhanh
7. **Dark Mode** - Bảo vệ mắt 👁️

---

## 🎉 Sẵn Sàng!

Bây giờ bạn đã sẵn sàng sử dụng **Lập Kế Hoạch**! 🚀

**Chúc bạn lập kế hoạch hiệu quả!** 📅✨

---

**Quick Start Version**: 1.0.0  
**Last Updated**: Tháng 1, 2026
