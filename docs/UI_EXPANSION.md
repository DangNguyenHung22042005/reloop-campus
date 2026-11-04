# Mở rộng giao diện và tương tác cơ bản

## Các đường đi mới
- Hồ sơ → bút chỉnh sửa / Thông tin cá nhân → nhập tên, trường, khu vực, giới thiệu → lưu → cập nhật ngay Hồ sơ.
- Hồ sơ → Xác minh & bảo mật → xác nhận yêu cầu demo; không cấp huy hiệu xác minh thật.
- Hồ sơ → Đánh giá, Huy hiệu bền vững → trạng thái trống và mục tiêu, không tạo đánh giá giả.
- Hồ sơ → Cài đặt thông báo → lưu các công tắc; chưa triển khai push notification.
- Hồ sơ → Trợ giúp → FAQ mở rộng, Nguyên tắc cộng đồng, Quyền riêng tư.
- Trang chủ → chuông → Thông báo lịch hẹn trên thiết bị; nút cài đặt mở tùy chọn.
- Chi tiết món đồ đang hiển thị của người bán khác → Đặt lịch giao dịch → hình thức, điểm hẹn, ngày giờ, thanh toán trực tiếp dự kiến → xem lại → xác nhận → thành công → chi tiết.
- Hồ sơ → Lịch sử giao dịch → lọc trạng thái → chi tiết → xác nhận hủy/hoàn tất demo.

## Dữ liệu
SharedPreferences lưu theo UID Firebase: hồ sơ hiển thị cục bộ, tùy chọn, yêu cầu xác minh thử và lịch hẹn mô phỏng. Không đồng bộ các dữ liệu mới này lên cloud. Đăng nhập khách cũ khôi phục dữ liệu cùng UID trên cùng thiết bị. Đăng xuất rồi vào khách mới dùng UID khác.
Không gửi lịch hẹn cho người bán, không thu tiền, không thay đổi trạng thái tin đăng trên backend. Không tạo ước tính CO2/đánh giá giả. Tin đăng và chat vẫn dùng dữ liệu demo cũ.

## Thiết kế
Giữ palette xanh dương/xanh lá, thẻ bo tròn và typography của app hiện có. Link Figma yêu cầu đăng nhập nên chưa đối chiếu chính xác từng frame. Khi có quyền xem sẽ tiếp tục chỉnh theo thiết kế gốc.

## Kiểm tra
flutter analyze
flutter test
flutter build apk --debug

Có kiểm thử riêng về lưu/khôi phục theo tài khoản, validation, luồng xác nhận lịch hẹn và hoàn tất, bố cục màn hình nhỏ với chữ phóng to.

## Đối chiếu Figma 05/11/2026
Đã xem trực tiếp frame 93-edit-profile (18:8323) và 95-notification-settings. Chỉnh hồ sơ theo avatar giữa màn, nhãn nhỏ, trường nền trắng và nút Lưu trên thanh đầu; thông báo chia hai nhóm với 7 công tắc và lưu tùy chọn. Các màn khác chưa đối chiếu lại.

## Tiếp nối nhóm 96–100
Đối chiếu trực tiếp 96-privacy-settings và 99-help-center; tham khảo 98-blocked-users, 100-contact-support hiển thị cạnh frame. Đã thêm màn quyền riêng tư (tùy chọn demo lưu theo UID trên máy), xem/sao chép dữ liệu cục bộ, danh sách chặn lấy từ MessagingStore không phụ thuộc filter tìm kiếm chat, bỏ chặn có xác nhận, trung tâm trợ giúp tìm kiếm/lọc chủ đề/FAQ và form liên hệ hỗ trợ có validation lưu yêu cầu demo. Chưa gửi ticket thật, chưa có file đính kèm, chưa xóa tài khoản hoặc áp dụng quyền riêng tư lên backend. Chưa triển khai lại frame 97-password-security.
