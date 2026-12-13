# Đối chiếu Figma V2 với Flutter

Dùng số frame trong từng page khi chia ticket và nghiệm thu. Bảng bao phủ 130 frame trên 7 page theo danh mục Figma V2. Page 01–03 mô tả các luồng tổng thể. Khi cùng một luồng có nhiều phiên bản, page mở rộng 04–07 là chuẩn chức năng. Dùng page 04 cho bước **Đăng tin ngay** và page 06 cho **Lịch sử giao dịch**. Các màn Flutter trong bảng là điểm tích hợp hiện tại, gồm cả các lưu đồ chưa có màn riêng.

| Figma và frame | Flutter / điểm tích hợp | Dữ liệu hiện tại → mục tiêu | Tiêu chí nghiệm thu |
| --- | --- | --- | --- |
| [01 · 01–02](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=166-139) · Khởi động, vào app | `features/auth/presentation/` | Auth khách + hồ sơ Firestore → mở rộng Auth ở page 07 | Khách mới có UID và hồ sơ, khách cũ giữ UID qua lần mở lại. |
| 01 · 03–05 · Trang chủ, tìm và xem tin | `home_screen.dart`, `search_screen.dart`, `item_detail_screen.dart` | Tin mẫu/RAM → Firestore + Storage | Điều hướng từ trang chủ đến kết quả và đúng chi tiết; xem page 05. |
| 01 · 06–07 · Hộp thư và hội thoại | `conversation_list_screen.dart`, `conversation_screen.dart` | Chat mẫu/RAM → hội thoại và tin nhắn Firestore | Mở đúng cuộc trò chuyện từ sản phẩm và danh sách. |
| 01 · 08, 10 · Đăng và xem trước | `create_listing_screen.dart` | Draft RAM → tin Firestore + ảnh Cloudinary | Dữ liệu đã nhập đi đến preview và xuất bản theo page 04. |
| 01 · 09 · Cá nhân | `profile_screen.dart` | Hồ sơ Firestore + avatar Storage | Mở trang cá nhân thấy tên/ảnh đã lưu. |
| 01 · 11 · Hẹn gặp | `appointment_screens.dart` | Lịch hẹn cục bộ → giao dịch/lịch hẹn Firestore | Chọn thời gian, xác nhận và xem lại lịch. |
| [02 · 01–06](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=166-817) · Khám phá, lọc và chi tiết | `search_screen.dart`, `features/marketplace/presentation/` | Tin và yêu thích mẫu/RAM → tin, ảnh, mục đã lưu | Tìm theo từ khóa, áp/xóa lọc và giữ mục đã lưu sau khi mở lại. |
| 02 · 07–11 · Quản lý tin | `my_listings_screen.dart`, `create_listing_screen.dart` | Tin RAM → tin của chủ sở hữu | Sửa, ẩn/hiện và xóa cho chủ tin; danh sách phản ánh trạng thái. |
| 02 · 12–17 · Giao dịch | `appointment_screens.dart` | Dữ liệu cục bộ → giao dịch Firestore | Theo được bước đặt hẹn, xem lại và hoàn tất; xem page 06. |
| 02 · 18–21 · An toàn | `report_screen.dart`, `report_success_screen.dart`, `conversation_safety_screen.dart` | Báo cáo văn bản Firestore, trạng thái chat RAM → an toàn theo UID | Chỉ báo thành công sau khi ghi, liên kết đúng đối tượng bị báo cáo. |
| [03 · 01–04](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=166-842) · Hồ sơ, xác minh | `account_screens.dart` | Hồ sơ/ảnh Firebase; xác minh demo → Auth và trạng thái xác minh | Lưu tên và avatar, hiển thị trạng thái xác minh theo page 07. |
| 03 · 05–06 · Thông báo | `settings_screens.dart` | Tùy chọn cục bộ → lưu theo UID; trạng thái thông báo theo thiết kế | Đổi tùy chọn và đọc lại đúng cấu hình khi vào lại. |
| 03 · 07–11 · Riêng tư, trợ giúp | `settings_screens.dart`, `conversation_safety_screen.dart` | Nội dung app + tùy chọn cục bộ → dữ liệu riêng theo UID khi cần | Nút trên trang cá nhân mở đúng màn, chặn và bỏ chặn cập nhật đúng danh sách. |
| 03 · 12–14 · Tác động xanh | `settings_screens.dart` (rà route khi triển khai) | Nội dung demo → số liệu từ giao dịch hoàn tất | Tổng và chi tiết khớp cùng dữ liệu; xem page 07. |
| [04 · 01–06](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=232-2) · Form và danh mục | `create_listing_screen.dart`, `create_listing_draft.dart` | Draft RAM → tin Firestore | Validate từng kiểu tin và trường bắt buộc, back giữ nội dung đã nhập. |
| 04 · 07–11 · Chọn và quản lý ảnh | `create_listing_screen.dart` | Tệp chọn trên máy → Cloudinary, Firestore lưu URL theo thứ tự | Thêm, bỏ, sắp xếp ảnh; trạng thái upload/lỗi có thể thử lại. |
| 04 · 12–15 · Điểm gặp, preview, Đăng tin ngay, hiển thị | `create_listing_screen.dart`, `item_detail_screen.dart` | Draft RAM → Firestore + Cloudinary | Preview khớp dữ liệu, một lần xác nhận tạo một tin, mở lại ảnh vẫn tải. |
| 04 · 16–20 · Quản lý tin | `my_listings_screen.dart`, `create_listing_screen.dart` | Tin RAM → tin và trạng thái Firestore | Mỗi thao tác cập nhật danh sách và chi tiết, UID khác bị Rules từ chối ghi. |
| [05 · 01–06](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=232-1234) · Tìm, danh mục, sắp xếp | `search_screen.dart`, `marketplace_store.dart` | Lọc trong bộ nhớ → truy vấn tin Firestore, index theo truy vấn | Kết hợp tìm và lọc đúng, thứ tự ổn định, có trạng thái rỗng. |
| 05 · 07–10 · Chi tiết, gallery, chia sẻ | `item_detail_screen.dart`, `item_gallery_screen.dart` | Tin mẫu/tin RAM → tin và ảnh lưu trữ | Gallery đúng ảnh và thứ tự, chia sẻ nhắm đúng ID tin. |
| 05 · 11–12 · Người bán | `seller_profile_screen.dart` | Hồ sơ người bán mẫu → dữ liệu công khai của seller + tin được phép hiển thị | Mở đúng người bán, chỉ hiển thị trường công khai và tin đang hiển thị. |
| [06 · 01–07](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=232-2015) · Lịch sử và hẹn | `appointment_screens.dart` | Lịch hẹn cục bộ → giao dịch Firestore theo người tham gia | Lịch sử rỗng/đang hoạt động/hoàn tất đúng trạng thái, mở đúng chi tiết. |
| 06 · 08–10 · Menu chat và xóa | `conversation_screen.dart`, `conversation_safety_screen.dart` | Hội thoại demo/RAM → Firestore theo thành viên | Hành vi xác nhận/xóa khớp prototype và phụ thuộc quyền thành viên. |
| 06 · 11–16 · Đề nghị mua/đổi | `conversation_screen.dart` (cần bổ sung luồng) | Demo → đề nghị liên kết tin và hội thoại Firestore | Gửi, phản hồi và xem trạng thái; hành động sai vai trò bị từ chối. |
| 06 · 17–23 · QR, đánh giá, biên nhận, sự cố | `appointment_screens.dart`, `report_screen.dart` (cần bổ sung màn) | Lịch hẹn cục bộ + báo cáo văn bản → dữ liệu giao dịch liên kết | Chỉ hoàn tất/đánh giá khi hợp lệ, biên nhận và báo cáo gắn đúng giao dịch. |
| [07 · 01–10](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=232-3434) · Tùy chọn, chặn, đăng xuất | `profile_screen.dart`, `settings_screens.dart`, `conversation_safety_screen.dart` | Auth + tùy chọn cục bộ → tùy chọn riêng theo UID | Kiểm tra route, back, chặn/bỏ chặn và đăng xuất dọn dữ liệu phiên. |
| 07 · 11–14 · Trạng thái lưu hồ sơ | `account_screens.dart`, `account_store.dart` | Hồ sơ Firestore, avatar Storage | Lưu/đọc lại sau restart; lỗi quyền và lỗi kết nối có phản hồi. |
| 07 · 15–24 · Xác minh, Auth email | `login_screen.dart`, `account_screens.dart` (cần bổ sung luồng) | Auth khách → Firebase Auth email và trạng thái xác minh | Đăng nhập, gửi xác minh, xử lý hết hạn/lỗi và quay về đúng màn. |
| 07 · 25–29 · Tác động xanh | `settings_screens.dart` (rà route khi triển khai) | Demo → tổng hợp giao dịch hoàn tất | Tổng, lịch sử và điểm phân loại dùng cùng tập giao dịch; xử lý trạng thái rỗng. |

Các đường dẫn Flutter dạng rút gọn là tên file dưới `lib/features/`. Dữ liệu mục tiêu sau mũi tên là phạm vi triển khai của các mốc sau. Ở V2.0, dùng các bước nghiệm thu Auth, hồ sơ, avatar và báo cáo trong [hướng dẫn Firebase](FIREBASE_SETUP.md).
