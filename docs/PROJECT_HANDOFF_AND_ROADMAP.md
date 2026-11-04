# RELOOP CAMPUS — Project Handoff & Development Roadmap

> Tài liệu bàn giao cho thành viên/Agent tiếp tục phát triển dự án sau Milestone 5.
>
> Cập nhật: 04/11/2026  
> Repository: <https://github.com/DangNguyenHung22042005/reloop-campus>  
> Figma: <https://www.figma.com/design/mwkv9gbZDGJHDpMzI379Mc/Final-Project?node-id=0-1&p=f>

## 1. Tổng quan sản phẩm

RELOOP CAMPUS là ứng dụng mobile dành cho sinh viên, hỗ trợ mua, bán, tặng, đổi hoặc cho mượn đồ dùng cũ trong cộng đồng trường học. Mục tiêu là giảm rác thải, kéo dài vòng đời đồ dùng, giúp sinh viên tiết kiệm và tạo thêm thu nhập nhỏ từ đồ không còn sử dụng.

Ứng dụng được thiết kế trước trên Figma với khoảng 100 màn hình high-fidelity. Code được chia theo từng module/milestone để dễ kiểm soát, kiểm thử và trình bày đồ án, không triển khai đồng thời toàn bộ 100 màn hình.

## 2. Trạng thái Git tại thời điểm bàn giao

- `master` hiện đã chứa đầy đủ Milestone 1–5.
- Merge commit mới nhất: `886234c Merge pull request #2 from .../feature/milestone-5-messaging-safety`.
- Commit nội dung Milestone 5: `5b03b48 feat: complete milestone 5 messaging and safety`.
- Thành viên tiếp theo cần pull `master` mới nhất trước khi tạo nhánh cho Milestone 6.

Quy trình Git nên tiếp tục sử dụng:

1. Cập nhật `master` trước mỗi milestone.
2. Mỗi milestone tạo một nhánh riêng, ví dụ `feature/milestone-6-firebase-foundation`.
3. Không phát triển trực tiếp trên `master`.
4. Push nhánh, tạo PR, review/test rồi mới merge.

## 3. Công nghệ và cách chạy

- Flutter/Dart.
- Material UI tùy biến theo Figma.
- `ChangeNotifier` + Store cho state management đơn giản.
- Repository abstraction cho marketplace và messaging.
- `image_picker` cho chọn ảnh từ thiết bị.
- Chưa kết nối Firebase hoặc database thật.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Trước PR phải bảo đảm analyze và test pass, không có RenderFlex overflow/exception trên thiết bị, không commit secret, keystore, service-account JSON hoặc file build.

## 4. Kiến trúc code hiện tại

```text
lib/
├── app/                         # App root
├── core/
│   ├── theme/                   # Color và theme chung
│   └── widgets/                 # Logo, ảnh sản phẩm, UI helper
└── features/
    ├── auth/presentation/       # Splash, onboarding, login demo
    ├── home/presentation/       # Trang khám phá
    ├── listing/                 # Draft, tạo tin, tin đăng của tôi
    ├── marketplace/
    │   ├── application/         # MarketplaceStore
    │   ├── data/                # MockListingRepository
    │   ├── domain/              # Listing, Seller, repository contract
    │   └── presentation/        # Detail, gallery, saved, seller profile
    ├── messaging/
    │   ├── application/         # MessagingStore
    │   ├── data/                # MockMessagingRepository
    │   ├── domain/              # Conversation, ChatMessage
    │   └── presentation/        # List/detail/safety conversation
    ├── safety/                  # Report model, store và UI
    ├── profile/presentation/    # Hồ sơ hiện tại
    ├── search/presentation/     # Tìm kiếm và filter
    └── shell/                   # Bottom navigation, khởi tạo Store
```

Nguyên tắc đang dùng:

- `domain`: model và interface repository, không phụ thuộc UI.
- `data`: nguồn dữ liệu mock hoặc Firebase trong tương lai.
- `application`: store/use-case điều phối logic.
- `presentation`: widget/screen và trạng thái hiển thị.

Khi thêm Firebase, không gọi Firestore trực tiếp rải rác trong widget. Hãy tạo Firebase repository triển khai interface tương ứng rồi inject vào Store.

## 5. Những milestone đã hoàn thành

### Milestone 1 — UI Foundation & Main Navigation

- Theme, màu sắc, typography, widget dùng chung.
- Splash, onboarding và login demo.
- Main shell với 5 tab: Khám phá, Tìm kiếm, Tạo tin, Trò chuyện, Hồ sơ.
- Home/khám phá và dữ liệu sản phẩm mẫu.

Commit: `e36a66b feat: complete milestone 1 UI foundation and navigation`.

### Milestone 2 — Marketplace Discovery

- Tìm kiếm theo tên/category.
- Filter khoảng cách, giá, tình trạng và sort.
- Danh sách, chi tiết sản phẩm, gallery, chi tiết tình trạng.
- Lưu/bỏ lưu sản phẩm, hồ sơ người bán.

Logic đang lọc list trong Dart từ `MockListingRepository`, chưa query database.

Commit: `533265f feat: complete milestone 2 marketplace discovery`.

### Milestone 3 — Seller Listing Flow

- Luồng tạo tin nhiều bước.
- Chọn ảnh thật từ thiết bị.
- Nhập thông tin, preview và publish.
- Màn “Tin đăng của tôi”.

Tin mới chỉ được thêm vào RAM nên mất khi restart app.

Commit: `cfa7732 feat: complete milestone 3 seller listing flow`.

### Milestone 4 — Listing Management CRUD

- Xem, cập nhật và xóa tin của user hiện tại.
- Ẩn/hiện, đánh dấu đã bán/trao đổi.
- Filter theo trạng thái và xử lý responsive/overflow.

CRUD vẫn chạy trong RAM qua `MarketplaceStore`.

Commit: `d3229df feat: complete milestone 4 listing management`.

### Milestone 5 — Messaging & Safety

- Danh sách hội thoại, tìm kiếm, filter và unread.
- Hội thoại gắn listing, gửi tin và phản hồi demo tự động.
- Quick reply và đề xuất điểm gặp an toàn.
- Mute, block/unblock và xóa hội thoại.
- Báo cáo listing, user hoặc conversation.
- Mô tả, tối đa 3 ảnh đính kèm và màn báo cáo thành công.
- Mở/tái sử dụng conversation từ item detail.

Messaging/report vẫn lưu trong RAM; chat chưa realtime.

Commit: `5b03b48 feat: complete milestone 5 messaging and safety`.

## 6. Giới hạn quan trọng hiện tại

1. Login chỉ là UI demo; chưa có tài khoản/session thật.
2. User hiện tại hard-code bằng ID `seller-linh`.
3. Listing, favorites, search history, conversation, message và report nằm trong RAM.
4. Restart app làm mất dữ liệu mới tạo hoặc trạng thái vừa đổi.
5. Ảnh chọn từ thiết bị chỉ là local path, chưa upload cloud.
6. Search là lọc Dart list, chưa phải Firestore query.
7. Chat chưa realtime và chưa có hai tài khoản thật.
8. Chưa có transaction/payment backend hoặc push notification.
9. Chưa có Security Rules/App Check/phân quyền backend.

Không nên xóa mock data khi thêm Firebase. Giữ mock repository hoặc seed script để app có dữ liệu trình bày khi Firebase trống hoặc phát triển offline.

## 7. Chiến lược Firebase đề xuất

Mục tiêu đồ án là chứng minh app tương tác database thật ở một số module quan trọng, không cần backend production quá phức tạp:

- Firebase Authentication: email/password hoặc anonymous cho demo.
- Cloud Firestore: user, listing, favorite, report; chat ở mốc sau.
- Firebase Storage: ảnh listing và report.
- FCM là phần mở rộng, không bắt buộc ban đầu.

### Schema gợi ý

```text
users/{uid}
  displayName, email, university, avatarUrl, verified
  rating, transactionCount, createdAt

listings/{listingId}
  ownerId, title, description, imageUrls[], price, category
  condition, exchangeModes[], location, distanceKm
  status, featured, createdAt, updatedAt

users/{uid}/favorites/{listingId}
  listingId, createdAt

conversations/{conversationId}
  listingId, participantIds[], lastMessage, lastMessageAt
  unreadBy, mutedBy[], blockedBy[]

conversations/{conversationId}/messages/{messageId}
  senderId, text, kind, status, sentAt

reports/{reportId}
  reporterId, targetType, targetId, reason, details
  attachmentUrls[], status, createdAt

transactions/{transactionId}
  listingId, buyerId, sellerId, exchangeMode, agreedPrice
  paymentMethod, meetingLocation, status, createdAt, updatedAt
```

### Nguyên tắc Firebase

- Dùng server timestamp cho dữ liệu quan trọng.
- Lưu enum dạng string ổn định và có mapper rõ ràng.
- Không lưu local `File.path` vào Firestore; upload Storage rồi lưu URL.
- Không commit service-account credential, signing key hoặc secret.
- Viết Rules: user chỉ sửa profile mình, owner mới sửa listing, participant mới đọc chat, user đăng nhập mới tạo report.
- Repository trả `Future`/`Stream`; UI có loading, empty, error và retry.
- Ghi nhiều document liên quan thì cân nhắc batch/transaction.

## 8. Roadmap đề xuất

### Milestone 6 — Firebase Foundation & Database Proof

Mục tiêu: kết nối Firebase sớm và chứng minh một luồng đọc/ghi database hoàn chỉnh mà không làm vỡ UI.

Phạm vi:

- Tạo Firebase project Android; cấu hình iOS khi có macOS/Xcode.
- Thêm `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`.
- Khởi tạo Firebase trước `runApp`.
- Tạo `AuthRepository` và `FirebaseAuthRepository`.
- Login/register tối thiểu hoặc anonymous auth ổn định cho demo.
- Tạo/đọc `users/{uid}` sau lần đăng nhập đầu.
- Thay dần `seller-linh` bằng UID/session hiện tại.
- Tạo `FirebaseReportRepository`, lưu report vào Firestore.
- Upload ảnh report lên Storage rồi lưu URL.
- Thêm loading/error/retry và tài liệu cấu hình Firebase.
- Viết Security Rules cơ bản.

Luồng database tối thiểu:

```text
Login -> FirebaseAuth user
      -> tạo/đọc users/{uid}
      -> báo cáo listing/user
      -> tạo reports/{reportId}
      -> restart app vẫn giữ session
```

Không chuyển toàn bộ listing và chat trong cùng mốc. Mục tiêu là dựng nền tảng nhỏ, đúng và kiểm chứng được.

Tiêu chí hoàn thành:

- Đăng nhập/đăng xuất hoạt động.
- Có ít nhất một thao tác đọc và ghi Firestore thật.
- Report tồn tại sau restart; ảnh report có Storage URL hợp lệ.
- User chưa đăng nhập không được tạo report.
- Có error UI khi mất mạng.
- Test mapper/repository quan trọng và analyze sạch.

Nhánh: `feature/milestone-6-firebase-foundation`.

### Milestone 7 — Persistent Marketplace & Listing Media

Mục tiêu: chuyển listing CRUD từ RAM sang Firestore/Storage.

Phạm vi:

- Mapper `Listing <-> Firestore Map` và `FirebaseListingRepository`.
- Đọc listing active từ Firestore.
- Tạo, sửa, ẩn, sold và soft-delete listing.
- Upload nhiều ảnh listing lên Storage.
- Owner ID lấy từ FirebaseAuth.
- Lưu favorites tại `users/{uid}/favorites`.
- Giữ mock data làm seed/development fallback.
- Loading skeleton, empty/error/retry state.
- Pagination/limit đơn giản nếu cần.
- Search: query category/status rồi lọc title client-side trong phạm vi đồ án.

```text
Validate form
-> tạo listingId
-> upload ảnh listings/{uid}/{listingId}/...
-> lấy download URLs
-> ghi listing document
-> cập nhật Store/UI
```

Tiêu chí hoàn thành:

- Tin đăng tồn tại sau restart và trên thiết bị khác.
- Chỉ owner sửa/xóa/đổi trạng thái tin của mình.
- Favorite lưu theo user; ảnh cloud hiển thị ở home/search/detail.
- CRUD cũ tiếp tục hoạt động với repository mới.

Nhánh: `feature/milestone-7-cloud-marketplace`.

### Milestone 8 — Realtime Messaging & Safety Persistence

Mục tiêu: thay chat demo bằng Firestore realtime giữa hai tài khoản.

Phạm vi:

- `FirebaseMessagingRepository` trả conversation/message bằng stream.
- Tạo/tái sử dụng conversation theo listing + buyer + seller.
- Gửi message thật, preview và unread count.
- Mark read, mute và block lưu backend.
- Report user/conversation dùng repository Milestone 6.
- Server timestamp, loading và failed/resend state cơ bản.
- Bỏ auto-reply demo khi realtime hoạt động.

Rules bắt buộc: chỉ participant đọc chat; senderId phải là UID đăng nhập; user không tự thêm mình tùy ý vào conversation.

Tiêu chí hoàn thành:

- Hai tài khoản trên hai thiết bị/emulator chat realtime.
- Unread đúng, conversation gắn đúng listing.
- Restart không mất message; block/report được lưu.

Nhánh: `feature/milestone-8-realtime-messaging`.

### Milestone 9 — Transaction, Checkout & Payment UI

Mục tiêu: hoàn thiện luồng quan tâm món đồ đến xác nhận giao dịch. Nên là giao dịch/thanh toán mô phỏng cho đồ án, không tích hợp cổng thật nếu không bắt buộc.

Màn hình:

- Chọn mua/tặng/đổi/mượn.
- Đề nghị hoặc xác nhận giá.
- Chọn điểm và thời gian gặp.
- Chọn tiền mặt khi gặp, chuyển khoản thủ công hoặc ví mô phỏng.
- Review giao dịch.
- Trạng thái: chờ seller, đã chấp nhận, hẹn gặp, hoàn tất, hủy.
- Thành công/thất bại, lịch sử và chi tiết giao dịch.

```text
Buyer tạo transaction (pendingSeller)
-> Seller accept/reject
-> thống nhất meeting/payment
-> xác nhận bàn giao
-> completed
-> listing chuyển sold
```

Không lưu thông tin thẻ và không gọi UI mô phỏng là thanh toán thật. Khi hoàn tất, dùng Firestore transaction/batch để cập nhật transaction và listing.

Tiêu chí hoàn thành:

- Tạo transaction từ detail hoặc conversation.
- Buyer/seller nhìn thấy đúng trạng thái sau restart.
- Hoàn tất giao dịch cập nhật listing.
- Có validation và confirmation cho hành động quan trọng.

Nhánh: `feature/milestone-9-transaction-flow`.

### Milestone 10 — Profile, Settings & Reputation

Mục tiêu: biến tab Hồ sơ thành module hoàn chỉnh.

Màn hình/option:

- Xem/sửa hồ sơ và đổi avatar qua Storage.
- Thông tin trường/khoa/khóa học và xác minh sinh viên dạng demo.
- Tin đăng, sản phẩm đã lưu, lịch sử giao dịch.
- Đánh giá đã nhận/đã gửi.
- Cài đặt thông báo, quyền riêng tư, danh sách block.
- Trợ giúp, điều khoản, chính sách.
- Đăng xuất và xóa tài khoản ở mức phù hợp.

Reputation cơ bản: chỉ rating sau transaction completed; một user đánh giá một transaction một lần; lưu rating theo transaction.

Tiêu chí hoàn thành:

- Option chính mở màn hình thật, không còn nút chết.
- Profile/avatar lưu backend.
- Lịch sử và block list đọc backend.
- Logout trở về auth flow đúng.

Nhánh: `feature/milestone-10-profile-settings`.

### Milestone 11 — Notifications & UX Completion

- Notification center trong app.
- Thông báo message/giao dịch và deep link tương ứng.
- Empty/loading/error/offline state đồng nhất.
- Hoàn thiện màn chi tiết còn thiếu từ Figma.
- Keyboard, back navigation, confirmation dialog.
- Accessibility, text scale, contrast, semantics, tap target.
- Kiểm tra nhiều kích thước màn hình.

FCM là tùy chọn. Nếu thiếu thời gian, chỉ cần notification center Firestore và badge trong app.

Nhánh: `feature/milestone-11-notifications-ux`.

### Milestone 12 — Final Polish, Testing & Demo Release

- Rà soát UI với Figma, sửa spacing/typography/overflow.
- Unit, widget và integration test cho luồng chính.
- Test Android thật; iOS trên macOS/Xcode nếu có.
- App icon, splash, version, application ID.
- Seed dữ liệu demo an toàn.
- README hoàn chỉnh, screenshot và hướng dẫn demo.
- Tạo APK/AAB phục vụ chấm bài.

Tiêu chí: analyze/test sạch, không crash/overflow, không secret, có demo checklist và fallback khi mạng yếu.

## 9. Ưu tiên nếu thời gian hạn chế

1. Milestone 6: Firebase foundation + Auth + report thật.
2. Milestone 7: listing CRUD + ảnh trên Firebase.
3. Milestone 9: transaction/payment UI mô phỏng có persistence.
4. Milestone 10: profile/settings quan trọng.
5. Milestone 12: polish, test và tài liệu demo.

Chat realtime và FCM có giá trị cao nhưng phức tạp. Nếu deadline gần, giữ chat demo hiện tại và ưu tiên các module Firebase nhỏ chạy ổn định.

Phạm vi database tối thiểu đủ thuyết phục:

- FirebaseAuth cho user.
- Listing CRUD trong Firestore.
- Ảnh listing trong Storage.
- Report trong Firestore.
- Transaction mô phỏng trong Firestore.

## 10. Quy tắc cho Agent tiếp theo

1. Pull `master` mới nhất, đọc tài liệu này và kiểm tra `git status`.
2. Đọc screen, model, store, repository liên quan trước khi sửa.
3. Đối chiếu Figma cho màn hình cần làm.
4. Chốt đúng một milestone và tạo branch riêng.
5. Thêm domain/repository trước, store rồi mới UI.
6. Giữ luồng cũ hoạt động trong lúc đổi data source.
7. Chạy format, analyze, test và QA thiết bị.
8. Không commit/push tới khi được yêu cầu rõ.

Nguyên tắc:

- Không đặt business logic lớn trong widget.
- Không hard-code user ID sau khi có Auth.
- Không swallow exception hoặc báo success trước backend.
- Màn async phải có loading, empty, error.
- Xác nhận trước delete/block/cancel/complete.
- Giữ tiếng Việt nhất quán.
- Ưu tiên chất lượng luồng chính hơn số lượng màn hình.

## 11. Checklist mỗi PR

- [ ] PR chỉ chứa một milestone.
- [ ] Có mô tả và cách test thủ công.
- [ ] `dart format`, `flutter analyze`, `flutter test` pass.
- [ ] Đã test Android emulator/device.
- [ ] Không overflow/exception.
- [ ] Không có secret/file build.
- [ ] Rules cập nhật nếu schema thay đổi.
- [ ] Mapper có test khi thêm field backend.
- [ ] Luồng cũ vẫn hoạt động.
- [ ] Có screenshot/video nếu thay UI lớn.

## 12. Prompt khởi động cho Agent mới

```text
Bạn đang tiếp tục dự án Flutter RELOOP CAMPUS.

Hãy đọc đầy đủ docs/PROJECT_HANDOFF_AND_ROADMAP.md, README.md, pubspec.yaml,
các model/store/repository liên quan và kiểm tra git status trước khi làm việc.
Thiết kế gốc nằm trong Figma được dẫn link trong tài liệu handoff.

Triển khai đúng một milestone được chỉ định, giữ nguyên các luồng đã hoạt động,
không gọi Firebase trực tiếp trong presentation widget và không hard-code user ID
khi Auth đã có. Trước khi sửa, trình bày ngắn phạm vi, schema và file dự kiến.

Sau khi triển khai phải chạy dart format, flutter analyze, flutter test và QA trên
emulator/thiết bị. Không commit hoặc push tới khi được yêu cầu rõ ràng.
```

## 13. Ghi chú cuối

UI và tương tác từ Milestone 1–5 đã ổn định. Rủi ro lớn nhất tiếp theo là thay nguồn dữ liệu RAM bằng backend làm vỡ luồng cũ. Hãy di chuyển từng module nhỏ, giữ repository abstraction, test mapper/store và luôn có dữ liệu demo/fallback để buổi trình bày không phụ thuộc hoàn toàn vào mạng.
