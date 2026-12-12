# Firebase V2.0

## Cấu hình dùng chung

- Cài Flutter **3.47.5** (stable, kèm Dart **3.13.4**), Node.js 24 và Java 21. Giữ `pubspec.lock` khi cài dependency. Chạy `flutter --version`, `flutter doctor -v` và `flutter pub get` tại thư mục dự án.
- Dùng Firebase CLI **15.35.0** qua `npx`. Lần chạy đầu có thể cần Internet để tải CLI và emulator.
- Môi trường V2.0 hỗ trợ Android. Dùng các lệnh trong tài liệu từ thư mục gốc của repo.

| Chế độ | Firebase project | Dữ liệu và ảnh |
| --- | --- | --- |
| `FIREBASE_ENV=emulator` | `demo-reloop-campus` | Auth và Firestore cục bộ, ảnh đại diện trong Storage Emulator tại `gs://demo-reloop-campus.appspot.com/users/{uid}/avatar/{fileName}`. Chỉ dùng với bản debug. |
| `FIREBASE_ENV=cloud` (mặc định) | `reloop-campus-23it042` | Auth và Firestore project thật. Bucket cấu hình trong app là `gs://reloop-campus-23it042.firebasestorage.app`. Nhóm cần xác nhận bucket đã được provision và có Blaze trước khi thử ảnh cloud. |

Trong cả hai chế độ, đăng nhập khách dùng Firebase Anonymous Auth. App giữ UID giữa các lần mở nếu dữ liệu ứng dụng còn nguyên và người dùng chưa đăng xuất. `users/{uid}` lưu tên, trường, ký túc xá, giới thiệu và URL ảnh, còn `reports/{id}` lưu báo cáo văn bản. Tin đăng, ảnh tin đăng, chat và lịch hẹn chưa ghi lên Firebase ở V2.0. Xem lộ trình theo màn hình trong [bảng đối chiếu](V2_SCREEN_MATRIX.md).

## Chạy và giữ dữ liệu emulator

Mở terminal thứ nhất và chạy lệnh dưới đây ở lần đầu. Tắt bằng Ctrl+C và chờ thông báo export thành công trước khi đóng terminal.

```powershell
npx --yes firebase-tools@15.35.0 emulators:start --project demo-reloop-campus --only auth,firestore,storage --export-on-exit ./.firebase-emulator-data
```

Từ lần sau, dùng cả `--import` và `--export-on-exit` để dữ liệu Auth, hồ sơ, báo cáo và ảnh tồn tại qua các lần khởi động Emulator Suite. Thư mục export nằm trong `.gitignore` và là dữ liệu cục bộ riêng của từng máy.

```powershell
npx --yes firebase-tools@15.35.0 emulators:start --project demo-reloop-campus --only auth,firestore,storage --import ./.firebase-emulator-data --export-on-exit ./.firebase-emulator-data
```

Mở Android AVD và terminal thứ hai. Lấy mã thiết bị bằng `flutter devices`. Thay `emulator-5554` trong ví dụ nếu cần.

```powershell
flutter run -d emulator-5554 --dart-define=FIREBASE_ENV=emulator
```

Android AVD truy cập máy tính qua `10.0.2.2`. Với điện thoại Android kết nối USB và đã bật USB debugging, dùng `adb reverse` trên đúng thiết bị, rồi chạy app với host loopback. Chạy lại ba lệnh reverse sau khi kết nối lại nếu cổng mất.

```powershell
adb -s <serial> reverse tcp:9099 tcp:9099
adb -s <serial> reverse tcp:8080 tcp:8080
adb -s <serial> reverse tcp:9199 tcp:9199
flutter run -d <serial> --dart-define=FIREBASE_ENV=emulator --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1
```

Mở [Emulator UI](http://127.0.0.1:4000) để xem Auth, Firestore và Storage. Mỗi máy tính dùng cùng cấu hình nhưng có bộ dữ liệu riêng. Hai Android AVD hoặc hai điện thoại USB nối vào cùng một máy có thể dùng chung bộ emulator qua cấu hình tương ứng.

### Nghiệm thu cục bộ

1. Khi chưa có Emulator Suite nào đang chạy, chạy smoke test dưới đây. CLI dựng một bộ dữ liệu tạm và script in hai UID thử nghiệm cùng kết quả kiểm tra quyền.
2. Chạy app với Emulator Suite ở chế độ lưu dữ liệu. Chọn **Tiếp tục với tài khoản khách**, vào **Hồ sơ → Thông tin cá nhân**, đổi tên và chọn ảnh PNG/JPEG dưới 5 MiB. Bấm lưu. Đối chiếu `users/{uid}` và object trong Emulator UI. Đóng rồi mở lại app để kiểm tra tên và ảnh.
3. Tắt Emulator Suite bằng Ctrl+C rồi chạy lại với `--import`. Kiểm tra UID, hồ sơ và ảnh vẫn tồn tại. Khi đổi host kết nối Android, chọn lại ảnh để app cập nhật URL tải ảnh theo host mới. Dùng cùng một host cho phiên kiểm thử dữ liệu đã lưu; URL từ Storage Emulator gắn với host đã tạo URL.

```powershell
npx --yes firebase-tools@15.35.0 emulators:exec --project demo-reloop-campus --only auth,firestore,storage "node tool/verify-firebase.cjs"
```

### Rules và index

- [firestore.rules](../firestore.rules) chỉ cho phép chủ UID đọc và ghi hồ sơ, tạo và đọc báo cáo của mình. Hồ sơ cũ thiếu `createdAt` hoặc có giá trị `null` được bổ sung dấu thời gian server khi lưu.
- [storage.rules](../storage.rules) cho phép UID đăng nhập đọc ảnh đại diện qua Firebase SDK, chỉ chủ UID được tải ảnh lên. Giới hạn ảnh dưới 5 MiB. URL do Firebase cấp có token để app hiển thị ảnh.
- [firestore.indexes.json](../firestore.indexes.json) hiện chưa khai báo index tổng hợp. Thêm index cùng tính năng tạo truy vấn mới.
- [firebase.json](../firebase.json) trỏ vào ba tệp trên. Emulator dùng phiên bản tệp local lúc chạy. Project thật dùng Rules đã được publish trong Console.

## Khi nhóm chuyển sang chạy cloud

1. Trong Firebase Console chọn đúng project `reloop-campus-23it042`, xác nhận Anonymous Auth bật và kiểm tra Rules/index đang publish có khớp với Git. Khi nhóm đồng ý áp dụng bộ Rules/index từ nhánh đã review, dùng `npx --yes firebase-tools@15.35.0 deploy --project reloop-campus-23it042 --only firestore:rules,firestore:indexes` hoặc publish Firestore Rules trên Console.
2. Khi nhóm đồng ý bật Blaze, xác nhận bucket trên trang **Storage** khớp cấu hình Flutter rồi publish `storage.rules` bằng Console hoặc dùng `npx --yes firebase-tools@15.35.0 deploy --project reloop-campus-23it042 --only storage`.
3. Chạy `flutter run -d <serial> --dart-define=FIREBASE_ENV=cloud`, đăng nhập bằng UID thử nghiệm và đối chiếu hồ sơ trong Firestore Console. Với Storage đã sẵn sàng, đổi avatar nhỏ rồi kiểm tra upload, URL và ảnh sau khi mở lại app.

[Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure) · [Yêu cầu Blaze của Cloud Storage](https://firebase.google.com/docs/storage/faq-and-troubleshooting)
