# Firebase cơ bản

Project: `reloop-campus-23it042` (Spark), Android `com.example.reloop_campus`.
Firestore: `(default)`, Singapore `asia-southeast1`.

## Phạm vi
- Tài khoản khách Firebase Anonymous Auth, phiên lưu trên thiết bị.
- Đăng nhập tạo hoặc đọc `users/{uid}` với displayName, university, createdAt.
- Gửi báo cáo văn bản vào `reports/{id}`, kèm reporterId là UID thật.
- Thông báo thành công chỉ sau khi Firestore xác nhận ghi; lỗi có thể thử lại.
- Không ghi đường dẫn ảnh cục bộ lên cloud. Chưa triển khai Storage.
- Listing, hồ sơ người bán, favorites, chat và lịch sử báo cáo hiển thị trong app vẫn là dữ liệu demo/RAM. Không coi hồ sơ người bán mẫu là tài khoản Firebase.
- Anonymous không phải đăng nhập email hay Google. Đăng xuất sẽ rời tài khoản khách; đăng nhập lại tạo tài khoản khách mới.

## Chạy
1. Firebase Console → Authentication → Sign-in method → Anonymous → Enable.
2. `flutter pub get`
3. `flutter run -d emulator-5554`

## Kiểm tra thật
Đăng nhập khách → Console có user trong Authentication và document users/{uid}.
Mở chi tiết sản phẩm → Báo cáo → chọn lý do → gửi → document mới trong reports.
Khởi động lại app và tiếp tục khách: UID cũ được giữ nếu chưa đăng xuất/xóa dữ liệu.
Báo cáo tồn tại trên Firestore sau khi restart; chưa có trang lịch sử báo cáo cloud.

## Quy tắc
`firestore.rules` giới hạn đọc theo UID; hồ sơ chỉ tạo bởi chính user;
report chỉ tạo ở trạng thái pending, thời gian server. Client không sửa/xóa report.
Mọi collection khác mặc định bị từ chối. Deploy: `firebase deploy --only firestore:rules`.
Không có service-account key trong dự án. Firebase client config là định danh app công khai.
Chỉ cấu hình Android; chưa hỗ trợ Firebase trên iOS/web.
