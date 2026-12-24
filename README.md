# Lập Kế Hoạch · Personal Planner

Ứng dụng Flutter giúp người dùng sắp xếp lịch cá nhân, duy trì thói quen và theo dõi thời gian tập trung. Người dùng có thể quản lý lịch khi ngoại tuyến và đăng nhập để đồng bộ dữ liệu qua Firebase.

**Niên luận ngành Công nghệ thông tin · Đại học Cần Thơ · 01/2026 – 04/2026**  
Tác giả [Nguyễn Hoàng Vinh](https://github.com/nhv016)

## Giao diện ứng dụng

| Lịch trong ngày | Đồng hồ Pomodoro | Báo cáo thống kê |
| :---: | :---: | :---: |
| ![Lịch trong ngày](screenshots/calendar.png) | ![Đồng hồ Pomodoro](screenshots/pomodoro.png) | ![Báo cáo thống kê](screenshots/statistics.png) |

<details>
<summary>Xem thêm 9 màn hình</summary>

| Đăng nhập | Lịch tháng | Chọn chế độ xem |
| :---: | :---: | :---: |
| ![Đăng nhập](screenshots/welcome.png) | ![Lịch tháng](screenshots/month.png) | ![Chọn chế độ xem](screenshots/views.png) |

| Tạo sự kiện | Đặt nhắc nhở | Chọn cảm xúc |
| :---: | :---: | :---: |
| ![Tạo sự kiện](screenshots/event.png) | ![Đặt nhắc nhở](screenshots/reminders.png) | ![Chọn cảm xúc](screenshots/mood.png) |

| Ma trận ưu tiên | Theo dõi thói quen | Trợ lý thử nghiệm |
| :---: | :---: | :---: |
| ![Ma trận ưu tiên](screenshots/priorities.png) | ![Theo dõi thói quen](screenshots/habits.png) | ![Trợ lý thử nghiệm](screenshots/assistant.png) |

</details>

## Tính năng chính

| Chức năng | Thao tác |
| --- | --- |
| Lịch cá nhân | Xem lịch theo ngày, tuần hoặc tháng. Kéo thả để đổi giờ và điều chỉnh thời lượng sự kiện. |
| Quản lý công việc | Phân loại theo danh mục, đặt mức ưu tiên, hẹn nhắc nhở và đánh dấu hoàn thành. |
| Pomodoro | Tập trung trong 25 phút, nghỉ ngắn 5 phút hoặc nghỉ dài 15 phút. |
| Thói quen | Đặt tần suất lặp lại và theo dõi chuỗi ngày duy trì thói quen. |
| Thống kê | Xem tỷ lệ hoàn thành công việc và phân bổ thời gian theo danh mục. |

## Trải nghiệm nhanh

1. Trong **Lịch**, tạo sự kiện “Ôn tập” từ 19 giờ đến 20 giờ và đặt nhắc nhở.
2. Kéo sự kiện sang khung giờ khác để thử thay đổi lịch.
3. Mở **Đồng hồ**, chọn Pomodoro và bắt đầu một phiên tập trung.
4. Sau khi học xong, đánh dấu sự kiện đã hoàn thành rồi mở **Thống kê** để xem kết quả trong ngày.

## Công nghệ và kiến trúc

Ứng dụng được viết bằng **Dart** với **Flutter**. Mã nguồn được tổ chức theo Clean Architecture, kết hợp MVVM và Riverpod để quản lý trạng thái giao diện.

| Thư mục | Vai trò |
| --- | --- |
| `lib/presentation/` | Chứa màn hình, widget và các provider quản lý trạng thái. |
| `lib/domain/` | Định nghĩa các đối tượng nghiệp vụ như sự kiện, thói quen và các giao diện repository. |
| `lib/data/` | Chuyển đổi dữ liệu, triển khai repository và kết nối các nguồn lưu trữ. |

**SQLite** lưu dữ liệu trên thiết bị để người dùng có thể làm việc ngoại tuyến. **Firebase Authentication** xác thực tài khoản và **Cloud Firestore** hỗ trợ đồng bộ dữ liệu khi có kết nối mạng.

## Chạy ứng dụng trên Android

Chuẩn bị Flutter SDK tương thích với `pubspec.yaml`, Android SDK và một thiết bị Android hoặc máy ảo.

### 1. Tải mã nguồn và cài thư viện

```bash
git clone https://github.com/nhv016/Personal-Planner.git
cd Personal-Planner
flutter pub get
```

### 2. Cấu hình Firebase

Nếu bản sao mã nguồn thiếu cấu hình Firebase, hãy tạo dự án Firebase riêng, đăng ký ứng dụng Android với đúng `applicationId` và làm theo [hướng dẫn thiết lập Firebase cho Flutter](https://firebase.google.com/docs/flutter/setup).

Nếu mã nguồn sử dụng `lib/firebase_options.dart`, hãy cài FlutterFire CLI theo hướng dẫn trên rồi chạy lệnh sau tại thư mục gốc và chọn Android.

```bash
flutterfire configure
```

Để thử đăng nhập và đồng bộ, bật phương thức đăng nhập tương ứng trong Firebase Authentication và tạo cơ sở dữ liệu Cloud Firestore với quyền truy cập giới hạn theo tài khoản.

### 3. Khởi chạy

Mở máy ảo hoặc kết nối điện thoại, sau đó chạy trong thư mục chứa `pubspec.yaml`.

```bash
flutter devices
flutter run
```
