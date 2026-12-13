import '../../deals/deal_screens.dart';
import '../../deals/deal_repository.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../messaging/application/messaging_store.dart';
import '../../messaging/application/cloud_messaging_store.dart';
import '../../messaging/presentation/conversation_screen.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../safety/application/report_store.dart';

import 'dart:async';

import 'package:image_picker/image_picker.dart';

import '../../../core/photo_uploader.dart';
import '../../../core/widgets/product_photo.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../application/account_store.dart';
import 'appointment_screens.dart';

void openAccountPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.title,
    required this.children,
    this.action,
  });
  final String title;
  final List<Widget> children;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: action == null ? null : [action!],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
      children: children,
    ),
  );
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.color = AppColors.blue,
  });
  final IconData icon;
  final String title, text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 18),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(text),
      ],
    ),
  );
}

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});
  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _form = GlobalKey<FormState>();
  final _store = AccountStore.instance;
  late final _name = TextEditingController(text: _store.name);
  late final _school = TextEditingController(text: _store.university);
  late final _dorm = TextEditingController(text: _store.dorm);
  late final _bio = TextEditingController(text: _store.bio);
  bool _busy = false;
  String? _saveError;
  late String _avatarPath = _store.avatarPath;
  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    _dorm.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      await _store.saveProfile(
        name: _name.text.trim(),
        university: _school.text.trim(),
        dorm: _dorm.text.trim(),
        bio: _bio.text.trim(),
        avatarPath: _avatarPath,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'Profile sync failed: ${error.plugin}/${error.code}: ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _busy = false;
          _saveError = _firebaseErrorMessage(error);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_firebaseErrorMessage(error))));
      }
    } on TimeoutException catch (error, stackTrace) {
      debugPrint('Profile sync timed out: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _busy = false;
          _saveError = 'Firebase phản hồi quá lâu. Hãy thử lại.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Firebase phản hồi quá lâu. Kiểm tra mạng và thử lại.',
            ),
          ),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Profile save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _busy = false;
          _saveError = error is PhotoUploadException
              ? error.message
              : error is StateError
              ? error.message.toString()
              : 'Chưa lưu được. Hãy thử lại.';
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_saveError!)));
      }
    }
  }

  String _firebaseErrorMessage(FirebaseException error) {
    final code = error.code.toLowerCase();
    if (code == 'permission-denied' || code == 'unauthorized') {
      return 'Firestore chưa cho phép cập nhật hồ sơ. Hãy deploy firestore.rules mới.';
    }
    if (code == 'unauthenticated') {
      return 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.';
    }
    if (code == 'network-request-failed' ||
        code == 'unavailable' ||
        code == 'retry-limit-exceeded') {
      return 'Không kết nối được Firebase. Kiểm tra mạng và thử lại.';
    }
    return 'Firebase chưa lưu được hồ sơ (${error.code}). Hãy thử lại.';
  }

  Future<void> _pickAvatar() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (image != null && mounted && !_busy) {
        setState(() {
          _avatarPath = image.path;
          _saveError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa mở được thư viện ảnh. Hãy thử lại.'),
          ),
        );
      }
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    int max = 100,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLength: max,
          decoration: InputDecoration(
            counterText: '',
            prefixIcon: Icon(icon, size: 20),
          ),
          validator: (v) => required && (v == null || v.trim().isEmpty)
              ? 'Nhập tên của bạn'
              : null,
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: const Text(
        'Chỉnh sửa hồ sơ',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : _save, child: const Text('Lưu')),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
      children: [
        Center(
          child: Stack(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.blue, AppColors.green],
                  ),
                ),
                alignment: Alignment.center,
                child: _avatarPath.isEmpty
                    ? Text(
                        _store.name.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : ClipOval(
                        child: ProductPhoto(
                          imageUrl: _avatarPath,
                          width: 96,
                          height: 96,
                          borderRadius: 48,
                        ),
                      ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton.filled(
                  onPressed: _busy ? null : _pickAvatar,
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
        Center(
          child: TextButton(
            onPressed: _busy ? null : _pickAvatar,
            child: const Text(
              'Thay đổi ảnh đại diện',
              style: TextStyle(fontSize: 11),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                'HỌ VÀ TÊN',
                _name,
                Icons.person_outline,
                max: 50,
                required: true,
              ),
              const Text(
                'EMAIL TÀI KHOẢN',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              Text(_store.email ?? 'Tài khoản khách · chưa liên kết email'),
              const SizedBox(height: 18),
              _field('TRƯỜNG ĐẠI HỌC', _school, Icons.school_outlined),
              _field('KHU VỰC TRONG TRƯỜNG', _dorm, Icons.location_on_outlined),
              const SizedBox(height: 8),
              const Text(
                'Giới thiệu ngắn',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _bio,
                maxLines: 3,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: 'Chia sẻ một chút về bạn và lối sống xanh',
                ),
              ),
              const SizedBox(height: 24),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _saveError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(
                  _busy
                      ? 'Đang lưu...'
                      : _saveError != null
                      ? 'Thử lưu lại'
                      : 'Lưu thay đổi',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final s = AccountStore.instance;
  late final Map<String, bool> values = {
    'messages': s.messages,
    'offers': s.extraNotifications['offers'] ?? true,
    'reminders': s.reminders,
    'completed': s.extraNotifications['completed'] ?? true,
    'suggestions': s.extraNotifications['suggestions'] ?? true,
    'impact': s.extraNotifications['impact'] ?? true,
    'news': s.news,
  };
  bool busy = false;
  Future<void> _save() async {
    setState(() => busy = true);
    s
      ..messages = values['messages']!
      ..reminders = values['reminders']!
      ..news = values['news']!;
    s.extraNotifications.addAll(values);
    try {
      await s.save();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu tùy chọn thông báo trên thiết bị.'),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Chưa lưu được. Hãy thử lại.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _group(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        color: AppColors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  Widget _row(
    String key,
    IconData icon,
    String title,
    String subtitle, {
    bool green = false,
  }) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      secondary: CircleAvatar(
        radius: 18,
        backgroundColor: green ? AppColors.greenSoft : AppColors.blueSoft,
        child: Icon(
          icon,
          size: 20,
          color: green ? AppColors.green : AppColors.blue,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text(
          subtitle,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ),
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.blue,
      inactiveTrackColor: AppColors.line,
      value: values[key]!,
      onChanged: busy ? null : (v) => setState(() => values[key] = v),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: const Text(
        'Thông báo',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : _save,
          child: Text(busy ? 'Đang lưu...' : 'Lưu'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
      children: [
        _group('GIAO DỊCH'),
        _row(
          'messages',
          Icons.chat_bubble_outline,
          'Tin nhắn mới',
          'Thông báo khi có người nhắn tin',
        ),
        _row(
          'offers',
          Icons.sell_outlined,
          'Đề nghị và trả giá',
          'Các cuộc trao đổi và đề nghị mới',
        ),
        _row(
          'reminders',
          Icons.calendar_month_outlined,
          'Cuộc hẹn',
          'Nhắc trước cuộc hẹn 30 phút',
        ),
        _row(
          'completed',
          Icons.check_rounded,
          'Hoàn tất giao dịch',
          'QR, đánh giá và biên nhận',
        ),
        _group('CỘNG ĐỒNG & TÁC ĐỘNG'),
        _row(
          'suggestions',
          Icons.favorite_outline,
          'Gợi ý dành cho bạn',
          'Món đồ mới phù hợp sở thích',
        ),
        _row(
          'impact',
          Icons.eco_outlined,
          'Báo cáo tác động',
          'Tổng kết hàng tuần và hàng tháng',
          green: true,
        ),
        _row(
          'news',
          Icons.notifications_none,
          'Tin tức trong trường',
          'Chiến dịch và sự kiện tái sử dụng',
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.amberSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.notifications_none, color: AppColors.amber, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Thông báo an toàn và bảo mật luôn được bật để bảo vệ tài khoản của bạn.',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Bản thử nghiệm chỉ lưu tùy chọn, chưa gửi thông báo đẩy.',
          style: TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AccountStore.instance,
    builder: (context, _) {
      final s = AccountStore.instance;
      return AccountPage(
        title: 'Xác minh & bảo mật',
        children: [
          const InfoCard(
            icon: Icons.verified_user_outlined,
            title: 'Cộng đồng đáng tin cậy',
            text: 'Giữ an toàn cho tài khoản và kiểm tra món đồ trước khi giao dịch.',
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.school_outlined, color: AppColors.blue),
              title: const Text('Xác minh sinh viên'),
              subtitle: Text(
                s.studentVerified
                    ? 'Sinh viên đã xác minh'
                    : s.verificationRequested
                    ? 'Đã ghi nhận yêu cầu demo trên thiết bị'
                    : 'Chưa xác minh',
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Quản trị viên xác minh bằng hồ sơ hoặc nguồn xác nhận từ trường.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: s.verificationRequested || s.studentVerified
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Gửi yêu cầu demo?'),
                        content: const Text(
                          'Không cần tải giấy tờ. Đây là bước trải nghiệm giao diện xác minh.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Để sau'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Xác nhận'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      s.verificationRequested = true;
                      await s.save();
                    }
                  },
            child: Text(
              s.studentVerified
                  ? 'Đã xác minh'
                  : s.verificationRequested
                  ? 'Đã gửi yêu cầu demo'
                  : 'Thử gửi yêu cầu xác minh',
            ),
          ),
        ],
      );
    },
  );
}

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});
  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Đánh giá của tôi',
    children: [
      const InfoCard(
        icon: Icons.star_outline_rounded,
        title: 'Uy tín từ những trao đổi nhỏ',
        text: 'Đánh giá sẽ xuất hiện sau khi bạn hoàn tất giao dịch thật. Chưa có đánh giá cho tài khoản khách này.',
        color: AppColors.amber,
      ),
      const SizedBox(height: 32),
      const Icon(Icons.rate_review_outlined, size: 64, color: AppColors.muted),
      const SizedBox(height: 16),
      const Center(child: Text('Chưa có đánh giá')),
      const SizedBox(height: 24),
      OutlinedButton(
        onPressed: switch (AccountStore.instance.uid) {
          String uid => () => openAccountPage(
            context,
            DealHistory(repo: DealRepository(uid)),
          ),
          null => null,
        },
        child: const Text('Xem lịch sử giao dịch'),
      ),
    ],
  );
}

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});
  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Huy hiệu bền vững',
    children: [
      const InfoCard(
        icon: Icons.eco_outlined,
        title: 'Mỗi món đồ, một vòng đời mới',
        text: 'Khám phá các cột mốc sống xanh. Huy hiệu bên dưới là mục tiêu tham khảo, chưa được cấp từ giao dịch demo.',
        color: AppColors.green,
      ),
      for (final b in [
        (
          Icons.handshake_outlined,
          'Vòng lặp đầu tiên',
          'Hoàn tất giao dịch đầu tiên',
        ),
        (
          Icons.volunteer_activism_outlined,
          'Trao đi yêu thương',
          'Tặng món đồ đầu tiên',
        ),
        (Icons.recycling_outlined, 'Người bạn xanh', 'Tái sử dụng 5 món đồ'),
      ])
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: AppColors.greenSoft,
              child: Icon(b.$1, color: AppColors.green),
            ),
            title: Text(b.$2),
            subtitle: Text(b.$3),
            trailing: const Icon(Icons.lock_outline, color: AppColors.muted),
          ),
        ),
    ],
  );
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Trợ giúp & điều khoản',
    children: [
      const InfoCard(
        icon: Icons.support_agent_outlined,
        title: 'ReLoop luôn đồng hành',
        text: 'Tìm câu trả lời và những nguyên tắc giúp bạn trao đổi an toàn.',
      ),
      for (final q in [
        (
          'Làm sao để đăng một món đồ?',
          'Chọn tab Tạo tin, thêm ảnh và thông tin, xem trước rồi đăng tin. Bạn có thể xem lại tin trong hồ sơ của mình.',
        ),
        (
          'Tôi nên gặp người bán ở đâu?',
          'Chọn nơi công cộng, đủ ánh sáng như thư viện hoặc sảnh ký túc xá. Kiểm tra món đồ trước khi thanh toán.',
        ),
        (
          'Làm sao báo cáo nội dung không phù hợp?',
          'Mở chi tiết sản phẩm hoặc cuộc trò chuyện, chọn Báo cáo, chọn lý do và gửi.',
        ),
        (
          'Dữ liệu của tôi được lưu ở đâu?',
          'Hồ sơ, tin đăng của bạn, đồ đã lưu, lịch hẹn và báo cáo dùng Firebase. Một số tùy chọn vẫn lưu trên thiết bị.',
        ),
      ])
        Card(
          child: ExpansionTile(
            title: Text(q.$1),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [Text(q.$2)],
          ),
        ),
      ListTile(
        title: const Text('Nguyên tắc cộng đồng'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            openAccountPage(context, const PolicyScreen(privacy: false)),
      ),
      ListTile(
        title: const Text('Quyền riêng tư'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            openAccountPage(context, const PolicyScreen(privacy: true)),
      ),
      const SizedBox(height: 24),
      const Center(
        child: Text(
          'RELOOP CAMPUS · Phiên bản đồ án',
          style: TextStyle(color: AppColors.muted),
        ),
      ),
    ],
  );
}

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.privacy});
  final bool privacy;
  @override
  Widget build(BuildContext context) => AccountPage(
    title: privacy ? 'Quyền riêng tư' : 'Nguyên tắc cộng đồng',
    children: [
      InfoCard(
        icon: privacy ? Icons.lock_outline : Icons.diversity_1_outlined,
        title: privacy
            ? 'Bạn kiểm soát thông tin của mình'
            : 'Cùng xây dựng một khuôn viên xanh',
        text: privacy
            ? 'Thông tin dành cho bản thử nghiệm đồ án.'
            : 'Một vài nguyên tắc trước khi bắt đầu.',
      ),
      Text(
        privacy
            ? 'Bạn có thể dùng tài khoản khách hoặc email. Người đã đăng nhập có thể xem thông tin bạn chia sẻ trên trang người bán. Bạn kiểm soát tên, ảnh và trường hiển thị trong Quyền riêng tư.'
            : 'Đăng thông tin trung thực, mô tả rõ tình trạng món đồ. Tôn trọng người khác, giữ đúng lịch hẹn và không đăng hàng cấm. Gặp tại nơi công cộng, kiểm tra món đồ trước khi trả tiền. Báo cáo hành vi đáng ngờ qua chức năng Báo cáo.',
        style: const TextStyle(height: 1.8),
      ),
    ],
  );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.chat,
    required this.market,
    required this.reports,
  });
  final MessagingStore chat;
  final MarketplaceStore market;
  final ReportStore reports;
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final repo = DealRepository(widget.chat.currentUserId);
  late final updates = repo.inbox();
  late final _user = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.chat.currentUserId);
  late final _incoming = _user
      .collection('meetingAlerts')
      .orderBy('at', descending: true)
      .snapshots();
  late final _mine = _user.collection('appointments').snapshots();
  bool enabled(String status) => status == 'completed'
      ? (AccountStore.instance.extraNotifications['completed'] ?? true)
      : AccountStore.instance.reminders;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.chat,
      AccountStore.instance,
      widget.market,
    ]),
    builder: (context, _) {
      final chat = widget.chat;
      return AccountPage(
        title: 'Thông báo',
        action: IconButton(
          tooltip: 'Cài đặt thông báo',
          onPressed: () =>
              openAccountPage(context, const NotificationSettingsScreen()),
          icon: const Icon(Icons.settings_outlined),
        ),
        children: [
          if (chat is CloudMessagingStore)
            ListTile(
              tileColor: AppColors.lavender,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: const Icon(Icons.handshake_outlined),
              title: const Text('Đề nghị và lịch giao nhận'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openAccountPage(
                context,
                DealHistory(repo: DealRepository(chat.currentUserId)),
              ),
            ),
          const SizedBox(height: 12),
          const Text('Tin nhắn chưa đọc'),
          if (!AccountStore.instance.messages)
            const Text('Đã tắt thông báo tin nhắn.')
          else if (chat.alerts.isEmpty)
            const Text('Không có tin nhắn mới.')
          else
            for (final c in chat.alerts)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.chat_outlined),
                  title: Text(c.participant.displayName),
                  subtitle: Text(
                    c.lastMessage,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Badge.count(count: c.unreadCount),
                  onTap: () => openAccountPage(
                    context,
                    ConversationScreen(
                      conversationId: c.id,
                      messagingStore: chat,
                      marketplaceStore: widget.market,
                      reportStore: widget.reports,
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 20),
          const Text('Lịch cũ từ người mua'),
          if (chat is CloudMessagingStore)
            StreamBuilder(
              stream: _incoming,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Chưa tải được lịch hẹn.');
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final docs = snapshot.data!.docs.where(
                  (d) => enabled(d['status']),
                );
                if (docs.isEmpty) return const Text('Chưa có cập nhật.');
                return Column(
                  children: [
                    for (final doc in docs)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.event_available_outlined),
                          title: Text(
                            widget.market.listingById(doc['listing'])?.title ??
                                'Lịch hẹn nhận đồ',
                          ),
                          subtitle: Text(
                            '${switch (doc['status']) {
                              'cancelled' => 'Đã hủy',
                              'completed' => 'Đã hoàn tất',
                              _ => 'Đề xuất mới',
                            }} · ${doc['when']}\n${doc['location']}',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 20),
          const Text('Lịch cũ bạn đã đặt'),
          if (chat is! CloudMessagingStore)
            for (final a in AccountStore.instance.appointments)
              ListTile(title: Text(a.title))
          else
            StreamBuilder(
              stream: _mine,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Chưa tải được lịch hẹn.');
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final items = snapshot.data!.docs.reversed
                    .map((d) => DemoAppointment.fromJson(d.data()))
                    .where((a) => enabled(a.status));
                if (items.isEmpty) return const Text('Chưa có cập nhật.');
                return Column(
                  children: [
                    for (final a in items)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.event_outlined),
                          title: Text(a.title),
                          subtitle: Text('${a.statusLabel} · ${a.when}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openAccountPage(
                            context,
                            AppointmentDetailScreen(appointment: a),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      );
    },
  );
}
