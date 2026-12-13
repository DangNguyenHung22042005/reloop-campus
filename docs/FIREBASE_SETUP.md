# Firebase cho ReLoop Campus

## Cấu hình dùng chung

- Cài Flutter **3.47.5** (stable, kèm Dart **3.13.4**), Node.js 24 và Java 21. Giữ `pubspec.lock` khi cài dependency. Chạy `flutter --version`, `flutter doctor -v` và `flutter pub get` tại thư mục dự án.
- Dùng Firebase CLI **15.35.0** qua `npx`. Lần chạy đầu có thể cần Internet để tải CLI và emulator.
- Môi trường Firebase của app hỗ trợ Android. Dùng các lệnh trong tài liệu từ thư mục gốc của repo.

| Chế độ | Firebase project | Dữ liệu và ảnh |
| --- | --- | --- |
| `FIREBASE_ENV=emulator` | `demo-reloop-campus` | Auth và Firestore cục bộ, ảnh đại diện trong Storage Emulator tại `gs://demo-reloop-campus.appspot.com/users/{uid}/avatar/{fileName}`. Chỉ dùng với bản debug. |
| `FIREBASE_ENV=cloud` (mặc định) | `reloop-campus-23it042` | Auth và Firestore project thật. Ảnh mới dùng Cloudinary qua HTTPS. |

## Tài khoản và quyền sở hữu V2.2

- Màn **Vào tài khoản** hỗ trợ khách, đăng ký và đăng nhập Email/Password. **Quên mật khẩu** gửi link đặt lại qua Firebase Auth. Emulator in link kiểm thử ra terminal.
- Khách dùng **Hồ sơ → Liên kết email** với email mới để giữ nguyên UID. Email đã thuộc tài khoản khác sẽ bị từ chối. Nếu muốn chuyển sang tài khoản đã có, hãy lưu ý dữ liệu giữ ở UID khách cũ. Khách đã đăng xuất chỉ có thể vào lại UID đó nếu đã liên kết email.
- `users/{uid}` là hồ sơ riêng. `publicProfiles/{uid}` là hồ sơ người bán cho người đã đăng nhập, đọc theo UID. Tên và ảnh bật mặc định, trường mặc định ẩn và ký túc xá, email, giới thiệu luôn nằm ngoài hồ sơ công khai. Chủ UID có thể thay đổi quyền hiển thị trong **Cài đặt → Quyền riêng tư**.
- Quản trị viên kiểm tra hồ sơ hoặc xác nhận từ trường rồi ghi `studentVerified: true` vào `publicProfiles/{uid}` từ Firebase Console hoặc môi trường dùng Admin SDK. Tài khoản có email và tài khoản đã xác minh sinh viên là hai trạng thái độc lập. Chủ tài khoản chỉ sửa được ba trường hiển thị theo Rules.
- Tin tự đăng, đồ đã lưu và lịch hẹn mô phỏng được lưu tại `users/{uid}/ownedListings`, `savedListings` và `appointments`. Phiên email trên máy khác đọc lại dữ liệu của cùng UID. Ảnh tin được tải lên Cloudinary (`reloop_campus/listings`) trong chế độ cloud. Tin tự đăng hiện xuất hiện trong phiên của chủ tin. Danh sách tin chung và chat xuyên thiết bị thuộc các mốc sau. Chat demo dùng UID thật trong phiên hiện tại.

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
4. Liên kết email với tài khoản khách, ghi lại UID trong Auth và đăng xuất. Đăng nhập bằng email trên thiết bị thứ hai trỏ cùng Emulator Suite. Mở **Hồ sơ**, **Tin đăng của tôi**, **Đồ đã lưu** và **Lịch sử giao dịch** để đối chiếu. Tạo thêm tài khoản B để kiểm tra quyền qua smoke test.

```powershell
npx --yes firebase-tools@15.35.0 emulators:exec --project demo-reloop-campus --only auth,firestore,storage "node tool/verify-firebase.cjs"
```

### Rules và index

- [firestore.rules](../firestore.rules) giới hạn dữ liệu riêng theo UID. Hồ sơ công khai phải khớp thiết lập hiển thị của hồ sơ riêng. Hồ sơ cũ thiếu `createdAt` hoặc có giá trị `null` được bổ sung dấu thời gian server khi lưu.
- [storage.rules](../storage.rules) dùng trong Storage Emulator, giới hạn đọc qua API và tải ảnh lên theo chủ UID. Giới hạn ảnh dưới 5 MiB. URL có token dùng để hiển thị ảnh. Tắt hiển thị avatar gỡ URL khỏi hồ sơ công khai. URL đã được chia sẻ vẫn hoạt động cho đến khi token bị thu hồi hoặc object bị xóa.
- [firestore.indexes.json](../firestore.indexes.json) hiện chưa khai báo index tổng hợp. Thêm index cùng tính năng tạo truy vấn mới.
- [firebase.json](../firebase.json) trỏ vào ba tệp trên. Emulator dùng phiên bản tệp local lúc chạy. Project thật dùng Rules đã được publish trong Console.

## Khi nhóm chuyển sang chạy cloud

1. Trong Firebase Console chọn đúng project `reloop-campus-23it042`, bật **Anonymous** và **Email/Password** trong **Authentication → Sign-in method**. Khi nhóm đồng ý áp dụng bộ Rules/index từ nhánh đã review, dùng `npx --yes firebase-tools@15.35.0 deploy --project reloop-campus-23it042 --only firestore:rules,firestore:indexes` hoặc publish Firestore Rules trên Console.
2. Cấu hình mặc định dùng cloud `wcczxccd`, preset unsigned `reloop_avatar` và `reloop_listing`. Có thể đổi bằng `--dart-define=CLOUDINARY_CLOUD_NAME=...`, `CLOUDINARY_AVATAR_PRESET`, `CLOUDINARY_LISTING_PRESET`. Không đưa API Secret vào app. Chỉ dùng preset unsigned cho demo có giám sát hạn mức vì người biết preset có thể tải ảnh ngoài app.
3. Chạy `flutter run -d <serial>`. Đổi avatar và đăng hai ảnh. Đối chiếu Media Library (avatars, listings) với `users/{uid}.avatarUrl` và `users/{uid}/ownedListings/{id}.imageUrls`. Mở lại app bằng cùng UID, sửa tiêu đề và kiểm tra URL giữ nguyên.
4. App nén JPEG trước khi gửi, cạnh dài mục tiêu 600 px cho avatar và 1080 px cho ảnh tin, giới hạn lần lượt 1 và 2 MiB. URL HTTPS cũ vẫn đọc được nếu nguồn còn hoạt động. Ẩn avatar, đổi ảnh hoặc xóa tin không thu hồi URL công khai. Dọn ảnh không còn tham chiếu trong Media Library. Khi mở rộng cần backend ký upload và kiểm tra quyền xóa.
5. Storage Emulator qua REST chỉ dùng khi chạy cục bộ. Không cần Blaze hoặc deploy Storage Rules cho luồng Cloudinary.

[Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure) · [Cloudinary Upload Presets](https://cloudinary.com/documentation/upload_presets)
