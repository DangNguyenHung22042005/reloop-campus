# V3.7 · Trợ lý đăng tin trên thiết bị

## Nguồn và chi phí

- [MediaPipe Image Classifier](https://ai.google.dev/edge/mediapipe/solutions/vision/image_classifier) của Google. [EfficientNet-Lite0 INT8 bản 1](https://storage.googleapis.com/mediapipe-models/image_classifier/efficientnet_lite0/int8/1/efficientnet_lite0.tflite) có 1.000 nhãn, kích thước 5.434.517 byte, SHA-256 BC2FFE19C1118DE0C0C2A9088992DA5589722656E0FBA81421385300A4A34B16. Giữ model, nhãn trích từ labels_without_background.txt và giấy phép Apache 2.0 trong assets/ai.
- Flutter gọi LiteRT qua tflite_flutter. Mỗi lượt phân tích chạy trên CPU của máy, phí API bằng 0, không có khóa, hạn mức mạng hay billing. Đổi lại, ứng dụng chứa thêm mô hình và thư viện native. Không có dịch vụ AI dự phòng gửi ảnh ra ngoài.
- Phương án API đa phương thức qua backend có thể tạo văn bản linh hoạt hơn nhưng phụ thuộc mạng, khóa phía máy chủ, hạn mức và [bảng giá nhà cung cấp](https://ai.google.dev/gemini-api/docs/pricing). Trước khi bổ sung cần có sự đồng ý gửi ảnh, chính sách xử lý dữ liệu và giới hạn chi phí. V3.7 không tích hợp API đó.
- Đăng thật vẫn dùng Cloudinary và Firestore theo cấu hình hiện tại. Bước phân tích chỉ đọc ảnh thiết bị hoặc ảnh mẫu. Chọn ảnh khi sửa tin có bìa từ xa sẽ thêm ảnh ở cuối khi áp dụng. Màu nền chỉ gắn với ảnh bìa.

## Kiểm thử và giới hạn

Mở Tạo tin → Nhập thông tin → Gợi ý bằng AI. Chọn ảnh, kiểm tra nhãn, sửa, sau đó áp dụng vào nháp. Thử hủy, thử lại với nháp đã có nội dung và tắt mạng khi phân tích. Kiểm tra giá và tình trạng trước khi đăng. Chỉ bấm đăng khi muốn công khai ảnh và thông tin.

Mô hình chỉ phân loại vật thể. App cắt vùng giữa ảnh, gom các nhãn phù hợp sang nhóm sản phẩm tiếng Việt, dùng mẫu mô tả và từ khóa theo nhóm. Khi điểm cao nhất dưới 0,30 hoặc hai nhóm cách nhau dưới 0,10 thì cần người dùng chọn. Đây là ngưỡng thử nghiệm. Màu thẻ lấy từ thuật toán V2.4.1. Từ khóa được thêm vào cuối mô tả công khai để dùng tìm kiếm V2.4. Không thay schema hay Rules.

Chạy flutter run -t tool/check_listing_ai.dart trên máy thử để phân loại bốn ảnh mẫu độc lập. Trên Android Emulator, đèn, ghế và xe đạp được gợi ý đúng. Sách có thể bị nhầm với ví, cần chọn lại. Đây là kiểm thử chức năng, không phải phép đo độ chính xác. Build lại ứng dụng chính bằng flutter build apk --debug -t lib/main.dart sau khi thử.
