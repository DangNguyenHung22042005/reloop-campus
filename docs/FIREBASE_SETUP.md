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
- Tin tự đăng, đồ đã lưu và lịch hẹn được lưu tại `users/{uid}/ownedListings`, `savedListings` và `appointments`. Phiên email trên máy khác đọc lại dữ liệu của cùng UID. Ảnh tin được tải lên Cloudinary (`reloop_campus/listings`) trong chế độ cloud. Tin V2.3 đã xuất bản hiển thị cho mọi tài khoản đăng nhập. Từ V2.5, hội thoại sử dụng Firestore.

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
- [firestore.indexes.json](../firestore.indexes.json) khai báo index cho bảng tin qua collection group. Thêm index cùng tính năng tạo truy vấn mới.
- [firebase.json](../firebase.json) trỏ vào ba tệp trên. Emulator dùng phiên bản tệp local lúc chạy. Project thật dùng Rules đã được publish trong Console.

## Khi nhóm chuyển sang chạy cloud

1. Trong Firebase Console chọn đúng project `reloop-campus-23it042`, bật **Anonymous** và **Email/Password** trong **Authentication → Sign-in method**. Khi nhóm đồng ý áp dụng bộ Rules/index từ nhánh đã review, dùng `npx --yes firebase-tools@15.35.0 deploy --project reloop-campus-23it042 --only firestore:rules,firestore:indexes` hoặc publish Firestore Rules trên Console.
2. Cấu hình mặc định dùng cloud `wcczxccd`, preset unsigned `reloop_avatar` và `reloop_listing`. Có thể đổi bằng `--dart-define=CLOUDINARY_CLOUD_NAME=...`, `CLOUDINARY_AVATAR_PRESET`, `CLOUDINARY_LISTING_PRESET`. Không đưa API Secret vào app. Chỉ dùng preset unsigned cho demo có giám sát hạn mức vì người biết preset có thể tải ảnh ngoài app.
3. Chạy `flutter run -d <serial>`. Đổi avatar và đăng hai ảnh. Đối chiếu Media Library (avatars, listings) với `users/{uid}.avatarUrl` và `users/{uid}/ownedListings/{id}.imageUrls`. Mở lại app bằng cùng UID, sửa tiêu đề và kiểm tra URL giữ nguyên.
4. App nén JPEG trước khi gửi, cạnh dài mục tiêu 600 px cho avatar và 1080 px cho ảnh tin, giới hạn lần lượt 1 và 2 MiB. URL HTTPS cũ vẫn đọc được nếu nguồn còn hoạt động. Ẩn avatar, đổi ảnh hoặc xóa tin không thu hồi URL công khai. Dọn ảnh không còn tham chiếu trong Media Library. Khi mở rộng cần backend ký upload và kiểm tra quyền xóa.
5. Storage Emulator qua REST chỉ dùng khi chạy cục bộ. Không cần Blaze hoặc deploy Storage Rules cho luồng Cloudinary.

[Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure) · [Cloudinary Upload Presets](https://cloudinary.com/documentation/upload_presets)
## V2.3 · Tin đăng và ảnh

- Mỗi bản nháp giữ một ID ngẫu nhiên và thời điểm tạo qua các lần thử lại trong cùng phiên. Đóng hẳn ứng dụng sẽ mất bản nháp chưa gửi. Dữ liệu chính nằm tại `users/{uid}/ownedListings/{listingId}`. Tải xong 1–5 ảnh mới ghi cả tin. Ảnh đầu của `imageUrls` là `coverUrl`, còn `imagePaths` lưu đường dẫn theo cùng thứ tự. Thẻ nhỏ yêu cầu bản Cloudinary tối đa 480 px. Các tệp ảnh demo dùng đường dẫn asset có sẵn trên mỗi máy.
- Bảng tin dùng collection group `ownedListings`, lọc `published == true`, cần single-field index ASCENDING, scope COLLECTION_GROUP trong firestore.indexes.json. Người đã đăng nhập chỉ đọc tin công khai và tin của mình. Chỉ chủ tin được ghi. Tên và avatar lấy từ publicProfiles. Các tin cũ chưa có published vẫn riêng tư cho đến khi chủ tin chỉnh sửa và lưu ở trạng thái đang hiển thị. Tin Đổi/Mượn cũ cần bổ sung trường mới trước khi đăng lại.
- Khi xóa mềm, giữ mã, chủ, thời điểm, tên và giá. Lịch hẹn có thông tin riêng. Gỡ tin không vô hiệu hóa URL Cloudinary đã chia sẻ. Rules kiểm tra cấu trúc và nguồn URL, không thể kiểm chứng file tồn tại hoặc bản quyền ảnh. Preset unsigned dành cho demo. Khi thay cloud name cần cập nhật cả Rules.
- Dùng hai tài khoản khác nhau, A đăng hai ảnh, B kiểm tra Khám phá và Tìm kiếm. Đổi bìa, ẩn, hiện lại, kết thúc và xóa. Kiểm tra B thấy đúng trạng thái. Tắt mạng trong lúc tải ảnh thứ hai, bật lại và thử lại, kiểm tra chỉ một document. Nếu mất mạng khi đã gửi ghi Firestore, thao tác có thể hoàn thành sau khi kết nối lại.
- Kiểm thử với emulator bằng lệnh ở trên. Dùng `flutter test test/listing_flow_test.dart` và `node tool/verify-cleanup.cjs` để kiểm tra form, thử lại và bộ lọc ảnh.

### Dọn ảnh thay thế và upload bị bỏ dở

Chạy trên máy quản trị Node 24, cài `npm install --no-save --package-lock=false firebase-admin` trong thư mục tool hoặc môi trường quản trị riêng. Dùng Application Default Credentials có quyền đọc Firestore, đặt CLOUDINARY_API_KEY và CLOUDINARY_API_SECRET trong môi trường quản trị riêng, tuyệt đối không đưa vào app hoặc Git.

1. `node tool/cleanup-listing-images.cjs` chỉ liệt kê ảnh hơn 7 ngày trong reloop_campus/listings mà tin, lịch hẹn, hồ sơ riêng và công khai không còn tham chiếu. Chi phí đọc tăng theo số document. Bộ lọc dựa trên thời gian tạo ảnh.
2. Rà lại danh sách, tránh chạy khi đang sửa tin. Chỉ khi đã xác nhận một ID cụ thể, chạy `node tool/cleanup-listing-images.cjs --delete <public_id>`. Công cụ đọc lại các tham chiếu trước khi xóa. Cần lên lịch riêng nếu muốn tự động hóa. Không dùng chung thư mục ảnh này cho dự án khác.

## V2.4 · Khám phá và tìm kiếm

- Bảng tin chỉ dùng tin công khai. Query collection group `ownedListings` với `published == true`, sắp `createdAt` giảm dần. Index tương ứng nằm trong `firestore.indexes.json`. Sau khi deploy cần đợi index sẵn sàng và chạy truy vấn thật. Không cần thay Rules V2.3.
- Mỗi lượt hiển thị 12 tin. Truy vấn realtime dùng limit tăng dần và lấy dư một tin để biết còn trang. Khi cần tìm, lọc, sắp xếp toàn bộ, xem tin đã lưu hoặc theo người bán, app mở rộng truy vấn cho tới khi đủ danh sách. Cách này có thể đọc lại các trang trước, phù hợp dữ liệu nhỏ của đồ án. Chưa có giới hạn cứng tổng số document đọc. Cần chuyển sang chỉ mục tìm kiếm riêng nếu quy mô lớn.
- Tìm trong tên, danh mục và mô tả. Quy về chữ thường, bỏ dấu tiếng Việt kể cả dấu tách rời, đổi đ thành d và thay dấu câu bằng khoảng trắng. Tất cả các từ phải xuất hiện, cho phép khớp một phần và khác thứ tự. Ví dụ `LED ban den` tìm được Đèn bàn LED. Kết hợp các bộ lọc bằng AND. Dưới 200K loại giá đúng 200.000đ, tính đồ tặng là 0đ và bỏ món không ghi giá. Sắp xếp theo giá luôn đặt món không ghi giá cuối danh sách.
- Đồ đã lưu đọc từ `users/{uid}/savedListings` theo savedAt mới nhất. Khi tin không còn công khai, người mua chỉ thấy thông báo chung và có thể bỏ lưu. Không đọc dữ liệu riêng để suy đoán lý do. Nếu chủ tin hiện lại, mục còn lưu sẽ xuất hiện lại. Bản V2.2 chưa có published chỉ hiển thị trong quản lý tin của chủ sở hữu.
- Nghiệm thu với hai tài khoản. A đăng tin, B tìm bằng tên không dấu và lọc đúng hình thức, danh mục. B lưu và đăng nhập lại. Kiểm tra ảnh lớn, tình trạng và hồ sơ người bán. A ẩn, hiện lại, kết thúc tin. B kiểm tra các thay đổi ở bảng tin và đồ đã lưu.

### V2.4.1 · Màu thẻ theo ảnh bìa

- Deploy `firestore.rules` trước khi chạy bản mới. Trường `cardColor` là mã hex thuộc sáu màu của `CoverTone`. Tin cũ có thể thiếu trường này. Khi thay đổi bảng màu, cập nhật cả Rules và kiểm thử.
- App lấy trung vị RGB từ viền ảnh bìa thu nhỏ 32 × 32. Ảnh tối, trung tính hoặc không đọc được dùng màu danh mục. Đổi ảnh đầu tiên sẽ tính lại màu khi lưu. Chỉnh chữ giữ màu cũ.
- Với tin chưa có màu, các thẻ dùng thumbnail và bộ nhớ đệm trong phiên. Người xem không ghi vào tin người khác. Chủ tin lưu lại bằng bản mới để đồng bộ màu. Bản cũ ghi đè toàn bộ tin có thể làm mất trường này.
- Kiểm thử bằng hai tài khoản. Đăng ảnh đèn nền mint rồi đổi bìa sang ghế nền lavender. Kiểm tra Khám phá, Tìm kiếm, Đồ đã lưu và Hồ sơ người bán từ tài khoản thứ hai.

### V2.5 · Trò chuyện, thông báo và kiểm duyệt

- Người mua mở chi tiết tin rồi gửi tin nhắn đầu tiên. Mã phòng ghép listingId, UID người mua và UID người bán. Mỗi lần gửi ghi đồng thời chats/{id} và messages/{mid} bên dưới. Tin tối đa 1.500 ký tự. Thử lại dùng cùng mid. Firestore có thể gửi tiếp sau khi app báo quá thời gian. Hàng chờ hiển thị lỗi chỉ tồn tại trong phiên.
- Hai thành viên xem được lịch sử kể cả khi tin bị ẩn. Tải 30 tin mới nhất, mỗi lần tải thêm tăng giới hạn 30. Thao tác này đọc lại phần lịch sử đã tải. chatPrefs lưu số tin đến mà tài khoản hiện tại đã đọc (seen), muted và tổng số tin lúc ẩn (hidden). Tin mới làm hiện lại phòng. blocks trong users/{uid} chặn gửi hai chiều trên mọi tin giữa hai UID.
- Thông báo trong app dùng listener Firestore. Lịch mới có sellerUid và listing. Người bán nhận meetingAlerts với trạng thái, thời gian, địa điểm và mã liên quan, không có thông tin thanh toán. Lịch cũ thiếu liên kết vẫn riêng tư. Chưa dùng FCM.
- Từ V3.9 cần cấp từng quyền cụ thể trong moderators/{UID} như hướng dẫn cuối tài liệu.
- Hồ sơ → Quản trị ReLoop → Báo cáo. Lọc theo loại, chọn Chờ xử lý → Đang xem → Đã xử lý hoặc Bác bỏ. Lưu reviewedBy và reviewedAt. Không cấp quyền đọc chat riêng cho người kiểm duyệt. Xử lý ở đây là cập nhật kết quả xem xét, không tự khóa tài khoản. Báo cáo chỉ gồm văn bản và định danh, không tự gửi lịch sử.
- Kiểm thử bằng lệnh emulators:exec ở trên. Trên 2 máy đăng nhập UID khác nhau, thử nhắn qua lại, tắt thông báo, ẩn, nhắn lại, chặn, bỏ chặn, thay đổi lịch hẹn. Dùng UID thứ ba kiểm tra quyền riêng tư. Bộ test chỉ tạo vai trò tạm trên Emulator.

### V2.6 · Đề nghị và giao nhận trực tiếp

- Vào Chi tiết món → Đề nghị hoặc Trò chuyện → Gửi đề nghị. Mở lại từ Hồ sơ → Lịch sử giao dịch. Lịch trước V2.6 nằm ở mục riêng vì chưa có xác nhận song phương.
- Mỗi tài liệu deals/{id} có members theo thứ tự người nhận món, chủ tin. Truy vấn theo arrayContains UID. Mỗi lần chuyển bước ghi cùng lúc bản hiện tại và bản sao bất biến events/{event} với rev tăng một đơn vị, actor và thời gian máy chủ. Sau khi mất mạng, kiểm tra lại lịch sử trước khi gửi lại vì thao tác có thể đang chờ đồng bộ.
- Chỉ người nhận đề nghị gần nhất mới được chấp nhận. Lúc đó cùng lô ghi đặt hold bằng mã giao dịch và ẩn tin. Nếu tin đã thay đổi phiên bản, đề nghị cũ chỉ có thể rút hoặc từ chối. Hủy trước khi giao sẽ mở lại tin. Khi đổi lịch, bên kia cần chốt lại.
- Chủ tin xác nhận giao trước, người nhận xác nhận sau. Bán dùng tiền mặt khi gặp. Tặng luôn miễn phí. Đổi lưu điều kiện. Mượn cần hạn trả sau giờ hẹn, người mượn xác nhận trả rồi chủ tin xác nhận nhận lại để mở lại tin. Chưa bật QR hay thanh toán trực tuyến.
- Chạy tool/verify-firebase.cjs bằng Emulator như trên và flutter test test/deals_test.dart. Trên máy A đăng tin, B gửi đề nghị, C cùng đề nghị. Thử chấp nhận đồng thời, kiểm tra chỉ một giao dịch giữ món. Đổi lịch, đóng rồi mở lại ứng dụng, kiểm tra lịch sử từ hai UID, thử hủy. Tạo đề nghị mới và hoàn thành giao nhận, thử bấm xác nhận hai lần. Tài khoản thứ ba không được đọc lịch sử của cặp kia.

### V2.7 · Đánh giá và tác động cá nhân

- Mở Hồ sơ → Lịch sử giao dịch → chọn một giao dịch hoàn tất, hoặc Cài đặt → Đánh giá của tôi. Mỗi bên gửi một lần sau completed hoặc returned. Cả các giao dịch thật từ V2.6 đều đủ điều kiện khi đạt trạng thái này.
- Lô ghi tạo reviews/{dealId}_buyer hoặc _seller và publicProfiles/{targetUid}/scores/{dealId}. Rules kiểm tra vai trò, trạng thái, điểm nguyên 1–5 và yêu cầu cả hai tài liệu mới. Không cho sửa hay xóa. Chỉ hai bên đọc nhận xét. Tài khoản đăng nhập khác đọc được từng điểm sao và mã giao dịch, không được cấp quyền xem nội dung giao dịch. Điểm trung bình tính trên các điểm đã ghi.
- Góc sống xanh đếm một lượt cho mỗi mã giao dịch thành công của tài khoản. Một món cho mượn nhiều lần có thể tạo nhiều lượt. Không cộng lịch cá nhân cũ, số liệu mẫu hoặc giao dịch hủy. Dùng thời gian máy chủ ở lần xác nhận cuối, quy đổi theo giờ thiết bị. Các tuần tính từ ngày 1, 8, 15, 22, 29. Huy hiệu ở 1, 5, 6 và 10 lượt. Chưa tổng hợp toàn trường.
- Sự cố giao dịch và hỗ trợ vào reports với targetType deal hoặc support. Người gửi theo dõi từ Trợ giúp & điều khoản. Chỉ kiểm duyệt viên đổi trạng thái. Chặn ngăn nhắn tin và đề nghị mới, giao dịch đã giữ vẫn có thể kết thúc. Xác minh sinh viên chưa tự động, không thu thập ảnh giấy tờ.
- Kiểm thử bằng Emulator như trên. Thử hai UID đánh giá qua lại, mở lại app và kiểm tra cùng một giao dịch chỉ đóng góp một lượt. UID thứ ba chỉ xem được điểm. Kiểm tra yêu cầu hỗ trợ và sự cố trong hàng đợi kiểm duyệt.

## V3.1 · Cá nhân hóa

- Mở Khám phá → biểu tượng tùy chỉnh cạnh Dành cho bạn. Tắt sẽ xóa cả lịch sử sau xác nhận. Xóa riêng lịch sử vẫn giữ cá nhân hóa. Cả hai giữ nguyên yêu thích và giao dịch.
- Firestore lưu lịch sử riêng trong `users/{uid}/discovery/home`. Chỉ UID sở hữu được đọc và ghi. Tài khoản mới bật mặc định. App chờ trạng thái từ server trước khi thu thập. Ghi bằng transaction, đối chiếu mốc `since` mỗi lần để chặn ghi muộn sau khi tắt hoặc xóa. Khi mất mạng, các tương tác chưa ghi thành công không được xếp hàng phát lại.
- Tối đa 80 tín hiệu. Xem, tìm, lưu, gửi đề nghị và hoàn tất phía nhận có điểm 1, 2, 3, 5, 8. Cùng loại và cùng món hoặc từ khóa chỉ tính một lần trong 24 giờ, giữ tối đa 3 lần. Mỗi bước đề nghị và hoàn tất tính một lần theo mã giao dịch. Điểm giảm một nửa sau 14 ngày và ngừng tính ở 90 ngày. Không tự xóa theo TTL. Các tín hiệu cũ được loại khi ghi hoạt động mới.
- Xếp hạng trên thiết bị theo danh mục và từ khóa không dấu, ưu tiên mới khi bằng điểm. Dùng bảng tin công khai quy mô đồ án, bỏ tin ẩn, bị giữ, đã giao hoặc xóa. Không thêm thời hạn tin tự động. Món tương tự dựa trên tên và danh mục, hoạt động ngay cả khi tắt gợi ý.
- `interest/{listingId}` lưu tổng lượt xem tích lũy, UID người bán và giờ cập nhật. Không chứa UID người xem. Bỏ lượt tự xem của chủ tin. Tổng không giảm khi xóa lịch sử. Rules yêu cầu tăng từng đơn vị cùng một lượt ghi lịch sử. Giới hạn lượt lặp do app thực hiện, chưa chống được client sửa đổi. Chỉ dùng để sắp xếp tham khảo.
- Không cần composite index mới. Chạy lệnh Emulator ở trên để thử quyền và `flutter test test/personalization_test.dart` để kiểm tra xếp hạng. Trên hai UID, thử tìm và lưu ở hai danh mục khác nhau, kiểm tra Vừa xem, sau đó ẩn tin, xóa lịch sử và tắt cá nhân hóa. Mở lại kiểm tra trạng thái.

## V3.2.1 · Bản đồ VKU

Vào Tìm kiếm → Bản đồ. Ghim hiển thị mã điểm và số tin phù hợp. Chạm ghim xếp lớp để chọn một trong các điểm sát nhau. Có thể chọn điểm bằng danh sách khi không tải được bản đồ. Khoảng cách lọc và sắp xếp lấy tòa C khu K làm mốc cố định. Tin cũ chỉ có chữ nằm trong nhóm Chưa có ghim và không tham gia lọc bán kính. Chủ tin có thể sửa tin để bổ sung điểm.

| Mã | Mốc công cộng | Vĩ độ | Kinh độ |
|---|---|---:|---:|
| vku-ka | [Khu K · Tòa A](https://www.openstreetmap.org/way/1044449887) | 15.974591 | 108.252280 |
| vku-kb | [Khu K · Tòa B](https://www.openstreetmap.org/way/1044449888) | 15.974569 | 108.253023 |
| vku-c | [Khu K · Tòa C](https://mapcarta.com/vi/W998387237) | 15.97423 | 108.25304 |
| vku-kd | [Khu K · Tòa D](https://www.openstreetmap.org/way/1044449881) | 15.975568 | 108.253015 |
| vku-e | [Khu K · Tòa E](https://mapcarta.com/W998387215) | 15.97557 | 108.25227 |
| vku-v-gate | [Cổng khu V](https://www.openstreetmap.org/node/13004051280) · điểm hẹn cho tòa A | 15.972914 | 108.249943 |
| vku-dorm-north | [Lối phía bắc](https://www.openstreetmap.org/way/656752164) [KTX VKU](https://www.openstreetmap.org/way/1044449889) | 15.973931 | 108.251904 |
| vku-bus | [Bến xe buýt Việt Hàn](https://mapcarta.com/N11368001454) | 15.97393 | 108.25421 |

Tọa độ tham chiếu từ [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) và Mapcarta. Ghim KA–KE đại diện cho các tòa nhà. Khu V dùng cổng làm điểm hẹn vì chưa xác nhận được vị trí cửa tòa A. Ghim KTX đặt ở đường đi ngoài nhà ở. Tên cũ Khu C · VKU và Khu E · VKU vẫn được nhận diện. Cần kiểm tra vị trí gặp thực tế với nhóm trước khi dùng, nhất là lối vào các tòa nhà. Tin, lịch và sự kiện giao dịch giữ tên chữ cùng trường tùy chọn `campusPoint` chứa `id`, `latE6`, `lngE6` theo đơn vị một phần triệu độ. Giữ mã cũ khi bổ sung điểm mới và cập nhật đồng thời CampusPoint, firestore.rules cùng các ca kiểm thử. Không cần index mới.

- [Chính sách tile OpenStreetMap](https://operations.osmfoundation.org/policies/tiles/) áp dụng cho bản đồ tương tác. Giữ ghi nguồn, định danh ứng dụng và [cache flutter_map trên thiết bị](https://docs.fleaflet.dev/layers/raster-tile-layer/caching). Không tải trước hàng loạt. Dịch vụ không bảo đảm tính sẵn sàng. Đánh giá lại nhà cung cấp nếu lưu lượng tăng.
- Khi mở bản đồ, nhà cung cấp tile nhận yêu cầu mạng cho vùng đang xem. Tìm điểm gần tôi mới yêu cầu định vị một lần, so sánh trên máy và đưa bản đồ đến mốc công cộng. ReLoop không ghi mẫu GPS vào Firestore. [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started) chỉ nhận điểm đến và chế độ đi bộ. Ứng dụng bản đồ ngoài xử lý điểm xuất phát theo quyền riêng của nó.
- Kiểm tra hai máy bằng cách đăng một tin ở tòa E khu K, lọc trên máy B, đổi chế độ, mở tin từ ghim rồi đề xuất gặp ở bến xe. Kiểm tra hai bên thấy cùng lịch và nút chỉ đường, thử từ chối quyền vị trí và mở lại lịch cũ.

## V3.5 · Điểm xanh và cộng đồng

- Ứng dụng đối chiếu lịch sử khi nhận danh sách giao dịch của UID. Nếu thiết bị đang offline, mở lại khi có mạng hoặc chọn Đồng bộ lại điểm trong Bảng xếp hạng. Điểm công khai của tài khoản chưa mở ứng dụng có thể cập nhật muộn.
- Firestore Rules kiểm tra mỗi lần tăng tổng ở green/{uid} với một giao dịch và biên nhận mới ở green/{uid}/receipts/{dealId}. Mua bán mỗi bên 10, đổi mỗi bên 15, tặng chỉ người tặng 25 khi completed. Mượn chỉ chủ món 15 khi returned. Mỗi bên vẫn có một lượt dùng lại. Thử thách 30 điểm và 3 lượt mỗi tháng theo giờ thiết bị không cộng thưởng.
- Mặc định không xuất hiện trên bảng. greenBoard/{randomId} chỉ lưu điểm và biệt danh, để trống khi ẩn danh. Tài khoản đăng nhập đọc được bảng. Đổi chế độ thay mã công khai, rút tham gia xóa dòng trong cùng transaction. Không dùng email hoặc tên thật làm biệt danh nếu muốn riêng tư. Tổng điểm trùng khớp vẫn có thể là dấu hiệu nhận biết.
- Thử A tham gia ẩn danh, B xem trên máy khác, hoàn tất giao dịch, mở lại để kiểm tra không cộng trùng. Thử đổi biệt danh và rút. Chia sẻ PNG qua bảng chia sẻ của hệ điều hành. Không cần index ghép hoặc Cloud Functions.

## V3.6 · Chat nâng cao

- Ảnh chat lưu dưới dạng Blob ở chats/{id}/photos/{mid}, nén JPEG bỏ EXIF tối đa 300 KiB. Không dùng URL công khai. Chỉ hai thành viên không chặn nhau được đọc trực tiếp theo mã tin. Phân quyền Firestore không phải mã hóa đầu cuối. Thu hồi xóa ảnh trên máy chủ, không xóa được bản sao đã lưu trên thiết bị.
- Ghi phòng, tin và ảnh cùng batch. Thử lại dùng cùng mid. Thu hồi bằng transaction giữ mốc thời gian và mã, cập nhật dòng xem trước nếu tin cuối. Tin trả lời tham chiếu mã gốc, không sao chép nội dung. Chặn ngăn gửi, tương tác, đọc ảnh và trạng thái mới. Lịch sử chữ cũ vẫn thuộc hai thành viên.
- Gõ và đã xem nằm ở presence/{uid} trong phòng. Tín hiệu gõ hết hiệu lực sau 6 giây trên giao diện. Tin ghim dùng truy vấn pinned. Lịch sử hiển thị từng 30 tin. Khi tìm kiếm, ứng dụng đọc toàn bộ tin của phòng rồi lọc trên máy, phù hợp quy mô đồ án. Ảnh tách riêng nên truy vấn chữ không tải toàn bộ dữ liệu ảnh.
- Dùng nút + để gửi ảnh, gợi ý điểm VKU hoặc gửi thẻ đề nghị chung. Chỉ cập nhật trạng thái từ màn giao dịch. Thử hai máy với tin mới, ngắt mạng, gửi lại, thu hồi ảnh cũ, trả lời và chặn. Tài khoản C không được đọc phòng, tin, trạng thái hoặc ảnh.

## V3.8 · Tin cần tìm

- wanted/{id} lưu nhu cầu công khai cho tài khoản đã đăng nhập. Chỉ chủ tin được sửa, gia hạn tin hết hạn, đánh dấu đã tìm được hoặc đóng. Hạn là đầu ngày kế tiếp theo giờ máy tạo tin, lưu Timestamp. Ngân sách 0 nghĩa là thỏa thuận khi mua. Các hình thức khác luôn ghi 0.
- wantedSuggestions/{want}_{seller}_{listing} chỉ hai bên được đọc. Rules kiểm tra chủ món, chặn, danh mục, hình thức, ngân sách, trạng thái và hạn trên máy chủ. Mỗi lần sửa tăng rev, đề xuất cũ không còn hiện và có thể gửi lại. Dùng truy vấn đơn trường theo owner, status, recipient hoặc seller.
- Ứng dụng khớp danh sách món đang hoạt động với tên nhu cầu tiếng Việt không dấu sau khi bỏ từ phổ biến. Cần trùng hai từ nếu tên còn ít nhất hai từ, hoặc một từ khi chỉ còn một. Giới thiệu trực tiếp không cần trùng tên. Thông báo tính từ dữ liệu hiện tại, theo tùy chọn gợi ý, chưa có push hay hộp thư lưu thông báo cũ.
- Thử hai máy. A vào Khám phá → Tin cần tìm, tạo nhu cầu mua đèn. B mở nhu cầu và giới thiệu đèn đang bán trong ngân sách. A vào Thông báo hoặc Của tôi, chọn món, gửi đề nghị V2.6. Đánh dấu đã tìm được là thao tác riêng, không tự hoàn tất giao dịch. Kiểm tra B không gửi thêm khi A đóng tin.

## V3.9 · Quản trị ReLoop

Dùng tài khoản email đã đăng nhập app. Tại Authentication → Users, sao chép UID. Trong Firestore → Data, quản trị dự án tạo hoặc cập nhật tài liệu `moderators/{UID}`. Chỉ thêm các trường **Boolean** cần thiết với giá trị true. Không cấp quyền cho UID khách. Tài liệu cũ chỉ có ghi chú không cấp quyền.

| Trường | Quyền |
|---|---|
| stats | Đọc bản tổng hợp |
| reports | Xem báo cáo |
| review | Xử lý báo cáo khi có cả reports |
| listings | Xem danh sách tin, ẩn tin công khai và khôi phục tin do quản trị ẩn |
| accounts | Xem hồ sơ công khai và trạng thái khóa, khóa hoặc mở khóa UID thường |
| audit | Xem nhật ký toàn hệ thống |

Xóa trường để thu hồi từng quyền. Xóa tài liệu để thu hồi toàn bộ. Không cho phép tự cấp vai trò, tự khóa hoặc khóa UID có tài liệu moderators. Các thay đổi vai trò trên Console thuộc quản trị hạ tầng, nằm ngoài nhật ký thao tác ứng dụng.

- Android mở Hồ sơ → Quản trị ReLoop. Trên máy tính chạy `flutter run -d chrome -t lib/admin_main.dart`. Đóng gói bằng `flutter build web -t lib/admin_main.dart`. Web có lối đăng nhập riêng, dùng chung Auth và Rules. Không tự triển khai Hosting.
- Tài khoản thường không có nút quản trị. Đăng nhập trực tiếp trên web cũng không đọc được bảng điều khiển. Để thử phân quyền, cấp stats trước rồi thêm từng quyền. Chỉ thử khóa và ẩn trên dữ liệu được phép. Tài khoản bị khóa sẽ bị từ chối truy cập Firestore trừ việc đọc trạng thái khóa của chính mình. Ứng dụng đăng xuất khi nhận trạng thái từ máy chủ. Khóa này không vô hiệu hóa Firebase Auth, không xóa dữ liệu lưu cục bộ, không tự gỡ các tin công khai. Danh sách quản lý tài khoản lấy từ publicProfiles, không đọc email hoặc hồ sơ riêng.
- Ghi đích và adminLog trong cùng một transaction. Nhật ký lưu UID, thời gian máy chủ, hành động, đối tượng và lý do. Không ghi thông tin cá nhân trong lý do. Xử lý báo cáo không tự ẩn tin hoặc khóa người dùng. Tin đang giữ cho giao dịch không thể bị ẩn thủ công.
- Bản tổng hợp adminStats/overview đọc theo một thời điểm nhất quán. Tài khoản là số tài liệu users, gồm khách. Tin gồm các ownedListings chưa xóa. Danh mục tính trên tập này. Giao dịch tính theo ID deals, gồm cả đề nghị chưa hoàn thành. Mỗi ID completed hoặc returned tính một lượt tái sử dụng theo tháng UTC+7 khi hoàn tất. Biểu đồ hiển thị sáu tháng tính đến bản tổng hợp. Không cộng hai biên nhận hay điểm của hai bên.
- Để cập nhật số liệu sau khi phát sinh dữ liệu mới, chạy dưới tài khoản Firebase CLI có quyền trên dự án. Dùng Node 24 và firebase-tools cài toàn cục. Các lệnh sau chạy trong PowerShell tại thư mục dự án. Nút tải lại trong dashboard chỉ đọc lại bản đã công bố. Không có lịch chạy tự động.

```powershell
$env:NODE_PATH = npm root -g
node tool/admin-stats.cjs --preview
node tool/admin-stats.cjs --publish
```

Không có tham số, chương trình chỉ kiểm tra số liệu mẫu cục bộ. Preview và publish dùng Firestore thật, có lượt đọc. Chương trình chỉ lấy các trường dùng tính tổng và chỉ ghi adminStats/overview khi publish. Các danh sách quản trị tải theo từng tab cho quy mô đồ án.
