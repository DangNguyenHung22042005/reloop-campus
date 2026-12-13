import '../../../core/theme/appearance.dart';
import '../../deals/community.dart';
import '../../deals/deal_screens.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../messaging/application/messaging_store.dart';
import '../application/account_store.dart';
import 'account_screens.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});
  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  final s = AccountStore.instance;
  bool _busy = false;
  Future<void> _toggle(String key, bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await s.setPublicVisibility(key, value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa cập nhật được quyền hiển thị. Hãy thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _group(String title) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 10,
        color: context.palette.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  Widget _row(String key, IconData icon, String title, String subtitle) =>
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        secondary: CircleAvatar(
          backgroundColor: key == 'impact'
              ? context.panel(AppColors.greenSoft)
              : context.panel(AppColors.blueSoft),
          child: Icon(
            icon,
            color: key == 'impact' ? context.positive : context.palette.primary,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 10,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        value: switch (key) {
          'name' => s.showName,
          'school' => s.showSchool,
          'avatar' => s.showAvatar,
          _ => s.privacy[key] ?? true,
        },
        activeTrackColor: context.night ? AppColors.green : AppColors.blue,
        onChanged: _busy ? null : (v) => _toggle(key, v),
      );
  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Quyền riêng tư',
    children: [
      _group('KHẢ NĂNG HIỂN THỊ'),
      _row(
        'name',
        Icons.person_outline,
        'Hiển thị họ tên',
        'Cho phép sinh viên khác xem họ tên',
      ),
      _row(
        'school',
        Icons.school_outlined,
        'Hiển thị trường',
        'Hiển thị tên trường trên hồ sơ',
      ),
      _row(
        'avatar',
        Icons.image_outlined,
        'Hiển thị ảnh đại diện',
        'Cho phép người khác xem ảnh của bạn trên trang người bán',
      ),
      _group('DỮ LIỆU & HOẠT ĐỘNG'),
      const Text(
        'Điểm sao hiển thị trên hồ sơ người bán. Chỉ hai bên đọc được nhận xét. Báo cáo tháng và huy hiệu chỉ hiển thị trong tài khoản của bạn.',
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          Icons.description_outlined,
          color: context.palette.primary,
        ),
        title: const Text('Tải dữ liệu của tôi'),
        subtitle: const Text('Xem và sao chép dữ liệu lưu trên thiết bị'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openAccountPage(context, const LocalDataScreen()),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.delete_outline, color: context.alertTone),
        title: Text(
          'Xóa tài khoản',
          style: TextStyle(color: context.alertTone),
        ),
        trailing: Icon(Icons.chevron_right, color: context.alertTone),
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Quản lý tài khoản'),
            content: const Text(
              'Bản thử nghiệm chưa hỗ trợ xóa tài khoản trong ứng dụng. Bạn có thể đăng xuất từ Hồ sơ. Không có dữ liệu nào bị xóa khi đóng thông báo này.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Đã hiểu'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.panel(AppColors.blueSoft),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'ReLoop không bán dữ liệu cá nhân của bạn.',
          style: TextStyle(fontSize: 12),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Khi bạn ẩn thông tin, người khác sẽ thấy hồ sơ đã cập nhật khi tải lại. Ảnh đã tải về hoặc đường dẫn đã chia sẻ có thể vẫn còn.',
        style: TextStyle(fontSize: 11, color: context.palette.onSurfaceVariant),
      ),
    ],
  );
}

class LocalDataScreen extends StatelessWidget {
  const LocalDataScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AccountStore.instance;
    final text = const JsonEncoder.withIndent('  ').convert({
      'name': s.name,
      'university': s.university,
      'dorm': s.dorm,
      'bio': s.bio,
      'privacy': s.privacy,
      'appointments': s.appointments.map((a) => a.toJson()).toList(),
      'supportRequests': s.supportRequests,
    });
    return AccountPage(
      title: 'Dữ liệu trên thiết bị',
      children: [
        const Text(
          'Bản sao này chỉ gồm dữ liệu cục bộ, không gồm tài khoản hoặc báo cáo trên cloud.',
        ),
        const SizedBox(height: 20),
        SelectableText(text),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã sao chép dữ liệu.')),
              );
            }
          },
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Sao chép dữ liệu'),
        ),
      ],
    );
  }
}

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key, required this.store});
  final MessagingStore store;
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  String query = '';
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final items = widget.store.blockedConversations
          .where(
            (c) => c.participant.displayName.toLowerCase().contains(
              query.trim().toLowerCase(),
            ),
          )
          .toList();
      return AccountPage(
        title: 'Tài khoản đã chặn',
        children: [
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Tìm trong danh sách đã chặn',
            ),
          ),
          const SizedBox(height: 24),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Không có tài khoản bị chặn phù hợp.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final c in items)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(c.participant.initials)),
                title: Text(c.participant.displayName),
                subtitle: const Text('Đã chặn liên hệ'),
                trailing: OutlinedButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text('Bỏ chặn tài khoản?'),
                        content: Text(
                          'Bạn có thể tiếp tục nhắn tin với ${c.participant.displayName}.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(d, false),
                            child: const Text('Quay lại'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: const Text('Bỏ chặn'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true &&
                        !await widget.store.block(c.id) &&
                        context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Không thể bỏ chặn. Thử lại nhé.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Bỏ chặn'),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const InfoCard(
            icon: Icons.shield_outlined,
            title: 'Bạn kiểm soát cuộc trò chuyện',
            text: 'Chặn ngăn nhắn tin và đề nghị mới giữa hai bên. Giao dịch đang giữ món vẫn cần được hoàn tất hoặc hủy.',
          ),
        ],
      );
    },
  );
}

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});
  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  String query = '';
  String category = '';
  final questions = const [
    (
      'Mua, bán và trao đổi',
      'Làm sao để đăng món đồ?',
      'Chọn tab Tạo tin, thêm ảnh và thông tin, xem trước rồi đăng. Tin sẽ hiển thị sau khi tải ảnh và lưu thành công.',
    ),
    (
      'An toàn và xác minh',
      'Làm sao xác minh tài khoản sinh viên?',
      'Mở Hồ sơ → Xác minh & bảo mật. Bản demo chỉ ghi nhận yêu cầu, chưa kiểm tra giấy tờ.',
    ),
    (
      'Cuộc hẹn và giao nhận',
      'Tôi có thể hủy cuộc hẹn không?',
      'Mở Lịch sử giao dịch → chọn lịch hẹn → Hủy lịch trước khi giao. Hai bên sẽ thấy cùng trạng thái.',
    ),
    (
      'An toàn và xác minh',
      'Cách báo cáo một giao dịch có vấn đề?',
      'Mở Lịch sử giao dịch → chọn giao dịch → Báo sự cố giao dịch. Chọn Theo dõi xử lý để xem kết quả.',
    ),
    (
      'Tác động và huy hiệu',
      'Khi nào tôi nhận được huy hiệu?',
      'Vào Hồ sơ → Góc sống xanh. Lượt đầu tiên hoàn tất mở khóa Khởi đầu xanh. Món mượn cần được trả và xác nhận.',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final visible = questions
        .where(
          (q) =>
              (category.isEmpty || q.$1 == category) &&
              ('${q.$2} ${q.$3}').toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    return AccountPage(
      title: 'Trung tâm trợ giúp',
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.blue, AppColors.green],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bạn cần hỗ trợ gì?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tìm câu trả lời hoặc liên hệ ReLoop',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Tìm kiếm vấn đề',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'CHỦ ĐỀ PHỔ BIẾN',
          style: TextStyle(
            fontSize: 10,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        for (final c in [
          (
            Icons.sell_outlined,
            'Mua, bán và trao đổi',
            context.palette.primary,
          ),
          (
            Icons.verified_user_outlined,
            'An toàn và xác minh',
            context.positive,
          ),
          (
            Icons.calendar_month_outlined,
            'Cuộc hẹn và giao nhận',
            AppColors.amber,
          ),
          (
            Icons.eco_outlined,
            'Tác động và huy hiệu',
            (context.night ? AppColors.lavender : AppColors.purple),
          ),
        ])
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: c.$3.withValues(alpha: .1),
                child: Icon(c.$1, color: c.$3),
              ),
              title: Text(
                c.$2,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: Icon(
                category == c.$2 ? Icons.expand_less : Icons.chevron_right,
              ),
              onTap: () =>
                  setState(() => category = category == c.$2 ? '' : c.$2),
            ),
          ),
        const SizedBox(height: 20),
        Text(
          'CÂU HỎI THƯỜNG GẶP',
          style: TextStyle(
            fontSize: 10,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Không tìm thấy câu trả lời. Bạn có thể liên hệ hỗ trợ bên dưới.',
            ),
          ),
        for (final q in visible)
          ExpansionTile(
            key: ValueKey(q.$2),
            tilePadding: EdgeInsets.zero,
            title: Text(
              q.$2,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(q.$3),
              ),
            ],
          ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () =>
              openAccountPage(context, const ContactSupportScreen()),
          icon: const Icon(Icons.chat_bubble_outline),
          label: const Text('Liên hệ hỗ trợ'),
        ),
        if (AccountStore.instance.cloudUid case final String uid)
          TextButton(
            onPressed: () =>
                openAccountPage(context, TicketHistory(Community(uid))),
            child: const Text('Theo dõi yêu cầu và sự cố'),
          ),
        TextButton(
          onPressed: () =>
              openAccountPage(context, const PolicyScreen(privacy: false)),
          child: const Text('Nguyên tắc cộng đồng'),
        ),
      ],
    );
  }
}

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key});
  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final form = GlobalKey<FormState>();
  final text = TextEditingController();
  String? topic;
  bool busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  String? ticket;
  Future<void> _submit() async {
    final uid = AccountStore.instance.cloudUid;
    if (uid == null || busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    final api = Community(uid);
    try {
      ticket ??= api.ticketId();
      await api.submit(ticket!, '$topic · ${text.text.trim()}');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => TicketHistory(api)),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa xác nhận được yêu cầu. Kiểm tra mục Theo dõi trước khi gửi lại.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AccountPage(
    title: 'Liên hệ hỗ trợ',
    children: [
      const InfoCard(
        icon: Icons.chat_bubble_outline,
        title: 'Đội ngũ ReLoop sẵn sàng hỗ trợ',
        text: 'Chỉ bạn và người kiểm duyệt có thể đọc yêu cầu này.',
      ),
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Chủ đề'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: topic,
              isExpanded: true,
              hint: const Text('Chọn vấn đề cần hỗ trợ'),
              items: [
                for (final t in [
                  'Tài khoản',
                  'Tin đăng',
                  'Cuộc hẹn và giao nhận',
                  'Báo cáo nội dung',
                  'Khác',
                ])
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) => setState(() => topic = v),
              validator: (v) => v == null ? 'Hãy chọn chủ đề' : null,
            ),
            const SizedBox(height: 24),
            const Text('Nội dung'),
            const SizedBox(height: 10),
            TextFormField(
              controller: text,
              maxLines: 6,
              maxLength: 450,
              decoration: const InputDecoration(
                hintText: 'Mô tả vấn đề bạn đang gặp. Vui lòng không nhập mật khẩu hoặc thông tin nhạy cảm.',
              ),
              validator: (v) => v == null || v.trim().length < 10
                  ? 'Nhập ít nhất 10 ký tự'
                  : null,
            ),
            const SizedBox(height: 20),
            InfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Thông tin được bảo mật',
              text: 'Không cung cấp OTP hoặc mật khẩu. Bản này chưa hỗ trợ tệp đính kèm.',
              color: context.positive,
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: context.positive,
                foregroundColor: context.night
                    ? AppColors.forest
                    : AppColors.cream,
              ),
              onPressed: busy || AccountStore.instance.cloudUid == null
                  ? null
                  : _submit,
              icon: const Icon(Icons.send_outlined),
              label: Text(busy ? 'Đang gửi…' : 'Gửi yêu cầu hỗ trợ'),
            ),
          ],
        ),
      ),
    ],
  );
}
