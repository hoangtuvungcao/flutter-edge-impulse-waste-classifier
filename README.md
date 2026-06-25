# Phân Loại Rác Thải AI - Edge Impulse và Flutter

Ứng dụng di động phân loại rác thải thông minh sử dụng trí tuệ nhân tạo (AI) chạy offline trực tiếp trên thiết bị (Edge AI), được xây dựng bằng Flutter kết hợp mô hình học máy được huấn luyện trên nền tảng Edge Impulse (TensorFlow Lite).

<p align="center">
  <img src="assets/icon/logo_demo.png" width="180" height="180" alt="App Logo" />
</p>

## Các Tính Năng Nổi Bật

* Giao diện hiện đại và cao cấp: Thiết kế theo phong cách tối giản, sử dụng các hiệu ứng bong bóng nổi (Floating bubble glassmorphism) mượt mà và trực quan.
* Phân loại thời gian thực (Realtime Live Detection): Sử dụng kỹ thuật xử lý ảnh bất đồng bộ thông qua Isolates (Background threads) giúp hình ảnh xem trước mượt mà, đạt FPS cao, không giật lag.
* Chụp ảnh trực tiếp và Tải lên từ thư viện: Linh hoạt phân tích ảnh tức thời từ Camera hoặc ảnh có sẵn.
* Phân loại 6 nhóm rác thải phổ biến:
  - Carton (Bìa giấy)
  - Glass (Thủy tinh)
  - Metal (Kim loại)
  - Paper (Giấy)
  - Plastic (Nhựa)
  - Trash (Rác thải thông thường khác)
* Hoạt động Offline 100%: Đảm bảo an toàn thông tin dữ liệu của người dùng, không cần kết nối mạng.

---

## Công Nghệ Sử Dụng

* Framework: Flutter (Dart)
* AI Platform: Edge Impulse
* ML Library: TFlite Flutter (Hỗ trợ chạy suy luận mô hình trên thiết bị di động)
* Camera API: camera và image_picker

---

## Demo Giao Diện

*(Hãy cập nhật các hình ảnh chụp màn hình thực tế của bạn tại đây để hiển thị trên Github)*

| Màn Hình Chính | Nhận Diện Live | Kết Quả Phân Loại |
| :-: | :-: | :-: |
| <img src="assets/icon/logo_demo.png" width="220" /> | <img src="assets/icon/logo_demo.png" width="220" /> | <img src="assets/icon/logo_demo.png" width="220" /> |

---

## Hướng Dẫn Cài Đặt Phát Triển

### Yêu cầu hệ thống
* Flutter SDK: >= 3.10.8
* Android SDK (hoặc Xcode cho thiết bị iOS)

### Các bước khởi chạy dự án

1. Clone project về máy cá nhân:
   ```bash
   git clone https://github.com/hoangtuvungcao/flutter-edge-impulse-waste-classifier.git
   cd flutter-edge-impulse-waste-classifier
   ```

2. Cài đặt các thư viện cần thiết:
   ```bash
   flutter pub get
   ```

3. Tạo lại icon launcher (nếu cần thiết):
   ```bash
   flutter pub run flutter_launcher_icons
   ```

4. Build APK chạy thử nghiệm (Debug):
   ```bash
   flutter run
   ```

5. Biên dịch bản phân phối chính thức (Release APK):
   ```bash
   flutter build apk --release
   ```
   *File cài đặt APK sẽ được tạo tại: build/app/outputs/flutter-apk/app-release.apk*

---

## Bản Quyền và Giấy Phép
Dự án được phát triển nhằm mục đích phi thương mại, hỗ trợ phân loại rác thải bảo vệ môi trường.
