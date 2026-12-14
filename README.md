# ReLoop Campus

**Sắm vừa đủ. Dùng lâu hơn.** Ứng dụng để sinh viên VKU mua, tặng, đổi hoặc mượn đồ dùng ngay trong khuôn viên trường.

[Thiết kế Figma](https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=166-139) · [Demo hai máy](#demo) · [Cài đặt](#setup) · [Kiến trúc](#architecture) · [Kiểm thử](#tests) · [Quản trị](#admin)

| Đồ án | Nền tảng đã kiểm thử | Mốc chức năng |
| --- | --- | --- |
| Thiết kế UI/UX và Lập trình di động đa nền tảng | Ứng dụng Android và dashboard Flutter Web | V3.9 |

## Một chiếc đèn bàn, hai cách tìm thấy nhau

Cuối học kỳ, một sinh viên chuyển trọ và muốn bán chiếc đèn bàn còn dùng tốt. Một bạn khác vừa vào ký túc xá, cần đèn trước tối thứ Sáu và có ngân sách 150.000 đồng. Hai bạn có thể bắt đầu từ hai phía.

- **Người có món** chụp ảnh, kiểm tra gợi ý của AI, đặt giá và chọn điểm gặp. Người cần tìm “den ban” vẫn thấy tin “Đèn bàn LED”.
- **Người cần món** đăng nhu cầu với ngân sách và hạn cần. Chủ đèn có thể giới thiệu tin sẵn có. Người nhận chạm vào ảnh để xem tình trạng và hồ sơ người bán trước khi gửi đề nghị.

Từ đó, cả hai dùng chung một quy trình thương lượng, hẹn gặp, xác nhận giao nhận và đánh giá. Một lần giao nhận hoàn tất tạo **một lượt tái sử dụng** trên dashboard dù cả hai người đều có lịch sử giao dịch.

| <img src="assets/v2/lamp.webp" width="176" alt="Đèn bàn LED trên nền xanh nhạt"> | <img src="assets/v2/chair.webp" width="176" alt="Ghế gấp trên nền tím"> | <img src="assets/v2/books.webp" width="176" alt="Chồng sách"> | <img src="assets/v2/bike.webp" width="176" alt="Xe đạp trên nền san hô"> |
| :---: | :---: | :---: | :---: |
| Đèn bàn | Ghế gấp | Sách | Xe đạp |

*Bộ ảnh mẫu đi kèm dự án, dùng để thử nhận diện và phối màu thẻ. Bảng tin khi chạy ứng dụng lấy dữ liệu từ Firestore.*

<a id="demo"></a>
## Demo trên hai thiết bị

Chuẩn bị hai tài khoản có UID khác nhau, cùng kết nối một môi trường Firebase. Dùng một ảnh đèn bàn và chọn điểm gặp công cộng tại VKU. Với dữ liệu thử, nên dùng [Firebase Emulator Suite](#setup).

| Bước | Thiết bị A · Chủ món | Thiết bị B · Người cần | Dấu hiệu để kiểm chứng |
| --- | --- | --- | --- |
| 1. Đăng tin | Vào **Tạo tin**, chọn Bán, danh mục Nội thất, giá 100.000đ, chọn ảnh và xuất bản | Mở **Khám phá** | Hai máy thấy cùng ảnh bìa và giá |
| 2. Tìm kiếm | Giữ tin ở trạng thái công khai | Tìm `den ban`, lọc Bán và Nội thất, nhấn tim | Tên có dấu vẫn khớp. Tim chuyển đỏ. Đăng nhập lại bằng email vẫn thấy món trong **Đồ đã lưu** |
| 3. Thử chiều ngược lại | Sau khi B đăng nhu cầu, mở **Tin cần tìm** và giới thiệu chiếc đèn | Đăng nhu cầu mua đèn, ngân sách 150.000đ, hạn ngày mai | B nhấn ảnh đề xuất để mở đúng tin, sau đó quay lại và nhấn **Chọn và gửi đề nghị** |
| 4. Thương lượng | Xem đề nghị, trả giá hoặc chấp nhận | Nhắn tin và phản hồi, thống nhất điểm gặp | Hội thoại gắn với món. Hai bên nhìn thấy cùng trạng thái và lịch hẹn |
| 5. Giao nhận | Chọn **Tôi đã giao** rồi **Tạo QR giao nhận** | Kiểm tra món, quét QR và xác nhận | Cả hai xem được biên nhận. Mã đã dùng không thể hoàn tất lần hai |
| 6. Sau giao dịch | Mở lịch sử và Góc sống xanh | Đánh giá A, đánh dấu nhu cầu đã tìm được | Mỗi bên mua bán nhận 10 điểm. Mỗi bên chỉ đánh giá được một lần |

**Thử thêm một tình huống lỗi.** Trước khi A chấp nhận, dùng tài khoản C gửi đề nghị cho cùng món. Sau khi A giữ món cho B, thử chấp nhận tiếp đề nghị của C. Chỉ một giao dịch được giữ món. Có thể kiểm tra độc lập tình huống này bằng [bộ kiểm thử Firebase](tool/verify-firebase.cjs).

> QR có hiệu lực tối đa 120 giây và chỉ dùng để xác nhận giao nhận. Với tin bán, hai bên thanh toán tiền mặt khi gặp. Nếu camera không dùng được, hai bên có thể xác nhận thủ công.

## Thiết kế trải nghiệm

[Bảng đối chiếu Figma và Flutter](docs/V2_SCREEN_MATRIX.md) lập danh mục 130 frame trên 7 trang thiết kế V2. Một số frame mô tả các trạng thái của cùng một màn hình. Bảng này giúp truy ngược quyết định thiết kế, còn các chức năng dưới đây mô tả ứng dụng ở V3.9.

| Nhu cầu của sinh viên | Cách thể hiện trong ứng dụng |
| --- | --- |
| Nhận ra món phù hợp khi lướt nhanh | Thẻ dùng ảnh thu nhỏ, tên và giá hoặc hình thức trao đổi. Nền thẻ chọn theo ảnh bìa, có màu dự phòng theo danh mục |
| Dùng được trên điện thoại nhỏ | Năm tab chính, biểu mẫu cuộn khi mở bàn phím, thông tin dài có thể xuống dòng. Dashboard chuyển từ thanh ngang sang điều hướng bên khi đủ rộng |
| Không bị ép dùng hiệu ứng | Banner cho phép vuốt tay, tự chuyển tối đa 5 món mỗi 5 giây và dừng tự chuyển khi bật giảm chuyển động |
| Xem trước khi quyết định | Xem ảnh lớn, tình trạng, hồ sơ công khai và tin khác của người bán. Có thể mở hồ sơ từ tên hoặc avatar trong chat |
| Hẹn gặp mà không công khai vị trí cá nhân | Chọn điểm công cộng tại khu K, khu V, gần ký túc xá hoặc bến xe. Từ chối GPS vẫn chọn được điểm và xem bản đồ |

Giao diện dùng **Inter**, xanh rừng `#12382B`, lime `#D9F45B`, nền kem, mint, lavender và san hô. Người dùng có thể chọn sáng, tối hoặc theo hệ thống. Tùy chọn được giữ qua lần mở ứng dụng tiếp theo.

Xem [bảng màu](lib/core/theme/app_colors.dart), [theme](lib/core/theme/app_theme.dart), [thành phần dùng chung](lib/core/widgets/v2_components.dart) và [danh sách điểm VKU](lib/features/campus/campus_point.dart).

## Những quyết định kỹ thuật đáng chú ý

### 1. Bốn hình thức trao đổi dùng chung một quy trình

| Hình thức | Điều kiện riêng | Khi nào ghi nhận kết quả? |
| --- | --- | --- |
| Bán | Giá dương, có thể trả giá, trả tiền khi gặp | Giao nhận hoàn tất, mỗi bên +10 điểm |
| Tặng | Miễn phí xuyên suốt | Người tặng +25 điểm, người nhận +0 |
| Đổi | Mô tả món muốn đổi | Giao nhận hoàn tất, mỗi bên +15 điểm |
| Mượn | Có thời hạn và điều kiện trả | Người mượn xác nhận trả, chủ món xác nhận nhận lại và được +15 điểm |

Người nhận đồ tặng và người mượn vẫn được ghi nhận lượt tái sử dụng. Điểm, lượt tái sử dụng và số đánh giá là các chỉ số riêng. Bảng xếp hạng cho phép tham gia tự nguyện, ẩn danh và rút tên.

```mermaid
flowchart LR
    A[Đề nghị] --> B{Phản hồi}
    B -->|Trả giá| A
    B -->|Từ chối| X[Kết thúc]
    B -->|Chấp nhận| C[Giữ món]
    C --> D[Chốt lịch và điểm gặp]
    D -->|Đổi lịch| D
    D -->|Hủy| Y[Giải phóng món]
    D --> E[Chủ món xác nhận giao]
    E --> F[Người nhận xác nhận bằng QR hoặc thủ công]
    F -->|Bán, tặng, đổi| G[Hoàn tất]
    F -->|Mượn| H[Đang mượn]
    H --> I[Người mượn xác nhận trả]
    I --> J[Chủ món nhận lại]
```

Khi chấp nhận đề nghị, ứng dụng ghi trạng thái giao dịch, lịch sử và trạng thái giữ món trong cùng một lần ghi nguyên tử. Firestore Rules kiểm tra vai trò, phiên bản và bước chuyển. Người gửi không thể tự chấp nhận thay đối phương. Với QR, máy chủ kiểm tra mã hiện hành, thời hạn và trạng thái giao dịch trước khi cho phép xác nhận.

Đọc [xử lý giao dịch](lib/features/deals/deal_repository.dart), [giao nhận QR](lib/features/deals/handoff_screens.dart), [điểm xanh](lib/features/deals/green.dart) và [quy tắc phía máy chủ](firestore.rules).

### 2. AI hỗ trợ đăng tin ngay trên điện thoại

Tại **Tạo tin → Nhập thông tin → Gợi ý bằng AI**, người dùng chọn ảnh và xem lại gợi ý trước khi áp dụng vào bản nháp.

1. Mô hình **EfficientNet-Lite0 INT8** chạy cục bộ qua `tflite_flutter` để phân loại vật thể.
2. Ứng dụng ánh xạ nhãn sang nhóm sản phẩm tiếng Việt, tạo tên, mô tả và từ khóa từ mẫu. Màu thẻ được tính riêng từ ảnh bìa.
3. Nếu điểm cao nhất dưới 0,30 hoặc hai nhóm dẫn đầu cách nhau dưới 0,10, ứng dụng yêu cầu người dùng chọn lại.
4. Người đăng tự xác nhận tình trạng, giá và quyết định xuất bản. Nếu gợi ý sai, có thể chỉnh sửa hoặc nhập thủ công.

Bước nhận diện chạy khi mất mạng và không phát sinh phí gọi API AI. Bước đăng tin vẫn cần mạng để lưu ảnh và nội dung. Trong bộ ảnh mẫu, mô hình từng nhầm sách với ví. Đây là lý do giao diện có bước duyệt kết quả. [Nguồn mô hình, giấy phép và cách kiểm tra](docs/AI_LISTING.md).

### 3. Tìm kiếm và cách xếp hạng gợi ý

Tìm kiếm chuẩn hóa chữ hoa, dấu tiếng Việt và ký tự phân tách. Bộ lọc kết hợp danh mục, hình thức và thứ tự giá hoặc thời gian. Khi chuyển giữa danh sách và bản đồ, người dùng giữ được phạm vi đang tìm.

| Tín hiệu | Xem | Tìm kiếm | Lưu | Gửi đề nghị | Hoàn tất |
| --- | ---: | ---: | ---: | ---: | ---: |
| Trọng số ban đầu | 1 | 2 | 3 | 5 | 8 |

Mỗi tín hiệu giảm một nửa trọng số sau 14 ngày. Ví dụ, một lần lưu cách đây 14 ngày còn trọng số 1,5. Ứng dụng giới hạn tương tác lặp, tách lịch sử theo UID và cho phép xóa lịch sử hoặc tắt cá nhân hóa. Tài khoản mới có thể bắt đầu từ tin mới nhất.

Xem [thuật toán gợi ý](lib/features/marketplace/domain/discovery.dart), [chuẩn hóa từ khóa](lib/features/marketplace/domain/listing_search.dart) và [điều kiện khớp tin cần tìm](lib/features/wanted/wanted.dart).

### 4. Ảnh công khai và ảnh riêng đi theo hai đường khác nhau

| Dữ liệu | Cách lưu | Lý do |
| --- | --- | --- |
| Avatar và ảnh tin | Nén trên thiết bị, tải lên Cloudinary, lưu URL trong Firestore | Dùng thumbnail khi lướt, ảnh lớn khi mở thư viện. Mỗi tin tối đa 5 ảnh |
| Ảnh trong chat | JPEG tối đa 300 KiB trong tài liệu Firestore riêng | Tránh URL công khai. Chỉ hai thành viên đủ điều kiện được đọc khi không bị chặn |
| Ảnh dùng để nhận diện | Phân tích trên máy | Người dùng có thể xem gợi ý trước khi quyết định đăng ảnh |

Hội thoại hỗ trợ trả lời, reaction, đang nhập, đã xem, ghim, thu hồi, tìm kiếm và phân trang. Ẩn hội thoại chỉ tác động đến phía người thực hiện. Quyền truy cập ảnh chat do Firestore kiểm soát. Ứng dụng chưa triển khai mã hóa đầu cuối.

<a id="architecture"></a>
## Kiến trúc và dữ liệu

```mermaid
flowchart TB
    A[Flutter Android] --> UI[Màn hình và widget]
    UI --> S[Store và nghiệp vụ]
    S --> R[Repository và dịch vụ]
    S --> ML[LiteRT trên thiết bị]
    R --> AUTH[Firebase Authentication]
    R --> IMG[Cloudinary]
    R --> RULES[Firestore Security Rules]
    R --> MAP[Bản đồ OpenStreetMap]
    W[Flutter Web quản trị] --> AUTH
    W --> RULES
    RULES --> DB[(Cloud Firestore)]
    CLI[Công cụ tổng hợp có quyền quản trị] --> DB
```

Mã nguồn được tổ chức theo tính năng. Trong các module như marketplace và messaging, lớp giao diện theo dõi store để cập nhật khi dữ liệu thay đổi. Repository phụ trách đọc ghi và chuyển dữ liệu Firestore thành đối tượng Dart. Một số màn hình quản trị sử dụng trực tiếp stream và transaction của Firestore.

| Điểm vào mã nguồn | Trách nhiệm |
| --- | --- |
| [lib/main.dart](lib/main.dart) · [lib/admin_main.dart](lib/admin_main.dart) | Khởi động app người dùng và web quản trị |
| [core](lib/core) · [shell](lib/features/shell) | Firebase, theme, tải ảnh, thanh điều hướng và thông báo trong app |
| [auth](lib/features/auth) · [account](lib/features/account) · [profile](lib/features/profile) | Khách, email, khôi phục mật khẩu, liên kết UID và quyền riêng tư |
| [home](lib/features/home) · [search](lib/features/search) · [marketplace](lib/features/marketplace) | Khám phá, lọc, lưu yêu thích, chi tiết món và hồ sơ người bán |
| [listing](lib/features/listing) · [wanted](lib/features/wanted) | Đăng món, quản lý ảnh, nhu cầu và đề xuất |
| [campus](lib/features/campus) · [messaging](lib/features/messaging) | Bản đồ, điểm hẹn và hội thoại theo tin |
| [deals](lib/features/deals) · [safety](lib/features/safety) | Giao nhận, đánh giá, tác động xanh, báo cáo và quản trị |

<details>
<summary><strong>Các đường dẫn Firestore chính và phạm vi truy cập</strong></summary>

| Đường dẫn | Mục đích |
| --- | --- |
| `users/{uid}` · `publicProfiles/{uid}` | Tách hồ sơ riêng khỏi tên, ảnh và trường được phép hiển thị |
| `users/{uid}/ownedListings/{id}` | Nội dung, giá, ảnh bìa, thứ tự ảnh, điểm gặp và trạng thái món |
| `users/{uid}/savedListings/{id}` · `users/{uid}/discovery/home` | Yêu thích và lịch sử gợi ý theo tài khoản |
| `wanted/{id}` · `wantedSuggestions/{id}` | Nhu cầu và đề xuất gắn với phiên bản nhu cầu. Tin hết hạn hoặc đã đóng ngừng nhận đề xuất |
| `chats/{id}/messages/{mid}` · `chats/{id}/photos/{mid}` | Tin nhắn và ảnh tách riêng để đọc lịch sử chữ không cần tải mọi ảnh |
| `deals/{id}` · `deals/{id}/events/{event}` | Trạng thái chung của hai bên và lịch sử thao tác |
| `reviews/{key}` · `publicProfiles/{uid}/scores/{id}` | Nội dung đánh giá và dữ liệu điểm công khai |
| `green/{uid}/receipts/{deal}` · `greenBoard/{key}` | Biên nhận chống cộng trùng và bảng xếp hạng tự nguyện |
| `reports/{id}` · `moderators/{uid}` · `suspensions/{uid}` | Báo cáo, quyền quản trị và trạng thái khóa |
| `adminLog/{key}` · `adminStats/overview` | Nhật ký thao tác và bản tổng hợp dành cho dashboard |

Chi tiết điều kiện đọc ghi nằm trong [firestore.rules](firestore.rules). Các chỉ mục triển khai được lưu tại [firestore.indexes.json](firestore.indexes.json).

</details>

<a id="setup"></a>
## Cài đặt và chạy thử

### Chuẩn bị

Cấu hình nhóm đã dùng gồm Flutter 3.47.5, Dart 3.13.4, Android SDK và Java 21. Dùng Chrome để chạy web quản trị. Cài thêm Node.js 24 nếu chạy Firebase Emulator hoặc công cụ tổng hợp. Xem [pubspec.yaml](pubspec.yaml) và giữ [pubspec.lock](pubspec.lock) để cài đúng bộ thư viện.

```bash
git clone https://github.com/DangNguyenHung22042005/reloop-campus.git
cd reloop-campus
flutter doctor -v
flutter pub get
flutter devices
```

### Android với dữ liệu kiểm thử cục bộ

**Terminal 1** — Khởi động Auth, Firestore và Storage Emulator.

```bash
npx --yes firebase-tools@15.35.0 emulators:start --project demo-reloop-campus --only auth,firestore,storage
```

**Terminal 2** — Mở máy ảo Android rồi chạy ứng dụng. Thay `emulator-5554` bằng mã thiết bị từ `flutter devices` nếu khác.

```bash
flutter run -d emulator-5554 --dart-define=FIREBASE_ENV=emulator
```

Truy cập [Emulator UI](http://127.0.0.1:4000) để đối chiếu dữ liệu. Nếu dùng điện thoại qua USB, xem [cách chuyển tiếp cổng và giữ dữ liệu giữa các lần chạy](docs/FIREBASE_SETUP.md). Chế độ này dùng cho bản debug Android.

### Android kết nối dịch vụ thật

> Cấu hình mặc định dùng Firebase và Cloudinary của nhóm. Mọi tin đăng, ảnh và tin nhắn được gửi khi chạy chế độ này đều có thể tạo dữ liệu thật. Chỉ dùng tài khoản và hình ảnh được phép chia sẻ.

Kết nối điện thoại, bật USB debugging và chấp nhận kết nối trên máy. Khi có nhiều thiết bị, thêm `-d` cùng mã thiết bị vào lệnh chạy.

```bash
flutter run -t lib/main.dart
flutter build apk --release -t lib/main.dart
```

APK nằm ở `build/app/outputs/flutter-apk/app-release.apk`. Cấu hình ký hiện tại dành cho thử nghiệm nội bộ. Cần cấu hình khóa phát hành riêng trước khi đưa lên cửa hàng.

**Lưu ý về tài khoản khách.** Để giữ dữ liệu khi đổi máy, vào **Hồ sơ → Liên kết email** trước khi đăng xuất. Liên kết thành công giữ nguyên UID. Đăng ký tài khoản khác sẽ tạo một UID mới.

<a id="admin"></a>
## Dashboard quản trị

Trên Android, tài khoản đủ quyền mở **Hồ sơ → Quản trị ReLoop**. Trên web, chạy điểm vào riêng sau đây.

```bash
flutter run -d chrome -t lib/admin_main.dart
flutter build web -t lib/admin_main.dart
```

Bản web dùng Firebase thật và có màn đăng nhập email riêng. Đầu ra nằm trong `build/web`. Tài khoản đăng nhập thành công vẫn cần được cấp từng quyền trong `moderators/{uid}`.

| Quyền | Phạm vi |
| --- | --- |
| `stats` | Xem tổng tài khoản có hồ sơ, tin, giao dịch, danh mục và biểu đồ tái sử dụng sáu tháng |
| `reports` · `review` | Xem báo cáo. Muốn ra quyết định xử lý cần cả hai quyền |
| `listings` | Lọc theo trạng thái, danh mục, hình thức. Phân biệt chủ tin tự ẩn, quản trị ẩn và món đang được giữ |
| `accounts` | Xem hồ sơ công khai, lọc tài khoản đang hoạt động hoặc đã khóa, khóa và mở khóa tài khoản thường |
| `audit` | Tra cứu người thao tác, thời gian, đối tượng và lý do |

Khi quản trị viên ẩn tin, khóa tài khoản hoặc xử lý báo cáo, thay đổi và nhật ký phải được ghi cùng nhau. Khóa tài khoản ngăn truy cập dữ liệu ứng dụng qua Firestore và khiến app đăng xuất khi nhận trạng thái khóa. Tài khoản Firebase Auth vẫn tồn tại.

**Cách đọc số liệu.** Dashboard lấy bản tổng hợp tại thời điểm hiển thị trên màn hình. Công cụ [admin-stats.cjs](tool/admin-stats.cjs) đếm theo ID giao dịch, chỉ ghi nhận `completed` hoặc `returned` vào lượt tái sử dụng và chia tháng theo UTC+7. Nút tải lại đọc bản đã công bố. Người có quyền vận hành chạy công cụ để cập nhật số liệu sau buổi demo. [Hướng dẫn cấp quyền và công bố bản tổng hợp](docs/FIREBASE_SETUP.md).

<a id="tests"></a>
## Kiểm thử và tiêu chí nghiệm thu

Ở mốc V3.9, nhóm đã chạy **104 kiểm thử Flutter** và bộ kiểm thử tích hợp Firebase Emulator riêng. Các bài kiểm thử dashboard bao gồm ba kích thước 320 × 640, 800 × 1000 và 1440 × 900. Có thể chạy lại từ thư mục gốc của dự án.

```bash
flutter analyze
flutter test
node tool/admin-stats.cjs
```

Lệnh Node không có tham số chỉ kiểm tra cách tính tổng trên dữ liệu mẫu cục bộ. Để chạy bộ kiểm thử quyền, dừng phiên Emulator đang chạy trên cùng cổng trước khi dùng lệnh sau.

```bash
npx --yes firebase-tools@15.35.0 emulators:exec --project demo-reloop-campus --only auth,firestore,storage "node tool/verify-firebase.cjs"
```

| Câu hỏi cần kiểm chứng | Mã kiểm thử |
| --- | --- |
| Form có giữ đúng dữ liệu, ảnh và trạng thái xuất bản không? | [Đăng tin](test/listing_flow_test.dart) · [Tin đã đăng](test/published_listing_test.dart) |
| Hai tài khoản có nhận gợi ý khác nhau? Người dùng có thể tắt cá nhân hóa? | [Cá nhân hóa](test/personalization_test.dart) · [Khám phá](test/discovery_test.dart) |
| Khi thiếu GPS, ảnh khó nhận diện hoặc đề xuất đã cũ, ứng dụng xử lý thế nào? | [Bản đồ](test/campus_map_test.dart) · [AI](test/listing_ai_test.dart) · [Tin cần tìm](test/wanted_test.dart) |
| Trạng thái giao nhận, chat và thao tác trên màn hình nhỏ có đúng không? | [Giao dịch](test/deals_test.dart) · [Chat](test/chat_ui_test.dart) · [Giao diện](test/ui_polish_test.dart) |
| Tài khoản C có đọc được chat, giả mạo quyền hoặc ghi điểm trùng không? | [Firebase Emulator](tool/verify-firebase.cjs) |
| Các quyền, bộ lọc và bố cục quản trị hoạt động ra sao? | [Dashboard](test/admin_test.dart) |

## Phạm vi hiện tại và hướng phát triển

- **Nền tảng** — Đã kiểm thử ứng dụng người dùng trên Android và dashboard trên Flutter Web. Thư mục iOS có trong dự án nhưng chưa có kết quả nghiệm thu tương đương trên thiết bị iOS.
- **Giao nhận** — Ưu tiên gặp trực tiếp trong trường. Chưa tích hợp cổng thanh toán trực tuyến.
- **Thông báo** — Tin nhắn, lịch hẹn và gợi ý được hiển thị trong ứng dụng. Push notification khi ứng dụng đóng là phần mở rộng.
- **Quy mô dữ liệu** — Một số bộ lọc và phép khớp chạy trên thiết bị, phù hợp với quy mô đồ án. Khi tăng số người dùng, cần đánh giá chi phí đọc Firestore, phân trang và lịch cập nhật thống kê.
- **Tác động xanh** — Chỉ số đo số lần giao nhận đủ điều kiện. Để quy đổi sang lượng rác hoặc phát thải tránh được cần thêm dữ liệu về khối lượng, vật liệu và vòng đời từng món.

## Tài liệu tham khảo trong dự án

- [Cấu hình Firebase, Cloudinary, Emulator và phân quyền](docs/FIREBASE_SETUP.md)
- [Thiết kế Figma V2 và bảng đối chiếu màn hình](docs/V2_SCREEN_MATRIX.md)
- [Mô hình AI, giới hạn và hướng dẫn thử ảnh mẫu](docs/AI_LISTING.md)
- [Giấy phép mô hình](assets/ai/LICENSE.txt) · [Giấy phép phông chữ](assets/fonts/OFL.txt)
