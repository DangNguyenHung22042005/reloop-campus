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
    if (const {'name', 'school', 'avatar'}.contains(key)) {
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
      return;
    }
    final previous = s.privacy[key];
    setState(() => s.privacy[key] = value);
    try {
      await s.save();
    } catch (_) {
      if (mounted) {
        setState(() {
          if (previous == null) {
            s.privacy.remove(key);
          } else {
            s.privacy[key] = previous;
          }
        });
      }
    }
  }

  Widget _group(String title) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 10,
        color: AppColors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  Widget _row(String key, IconData icon, String title, String subtitle) =>
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        secondary: CircleAvatar(
          backgroundColor: key == 'impact'
              ? AppColors.greenSoft
              : AppColors.blueSoft,
          child: Icon(
            icon,
            color: key == 'impact' ? AppColors.green : AppColors.blue,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
        value: switch (key) {
          'name' => s.showName,
          'school' => s.showSchool,
          'avatar' => s.showAvatar,
          _ => s.privacy[key] ?? true,
        },
        activeTrackColor: AppColors.blue,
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
      _row(
        'personalize',
        Icons.favorite_outline,
        'Cá nhân hóa đề xuất',
        'Dùng lịch sử xem và lưu món đồ',
      ),
      _row(
        'location',
        Icons.location_on_outlined,
        'Vị trí gần đúng',
        'Chỉ dùng để tìm món đồ quanh trường',
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.description_outlined, color: AppColors.blue),
        title: const Text('Tải dữ liệu của tôi'),
        subtitle: const Text('Xem và sao chép dữ liệu lưu trên thiết bị'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openAccountPage(context, const LocalDataScreen()),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.delete_outline, color: AppColors.red),
        title: const Text(
          'Xóa tài khoản',
          style: TextStyle(color: AppColors.red),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.red),
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Quản lý tài khoản khách'),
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
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'ReLoop không bán dữ liệu cá nhân của bạn.',
          style: TextStyle(fontSize: 12),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Các lựa chọn trong bản demo chỉ lưu trên thiết bị, chưa áp dụng cho hồ sơ công khai hoặc đề xuất.',
        style: TextStyle(fontSize: 11, color: AppColors.muted),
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
              query.toLowerCase(),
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
                subtitle: const Text('Đã chặn trong cuộc trò chuyện'),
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
            text: 'Chặn áp dụng cho mọi cuộc trò chuyện giữa hai tài khoản. Lịch sử cũ vẫn được giữ lại.',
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
      'Chọn tab Tạo tin, thêm ảnh và thông tin, xem trước rồi đăng. Tin đăng hiện vẫn là dữ liệu thử nghiệm.',
    ),
    (
      'An toàn và xác minh',
      'Làm sao xác minh tài khoản sinh viên?',
      'Mở Hồ sơ → Xác minh & bảo mật. Bản demo chỉ ghi nhận yêu cầu, chưa kiểm tra giấy tờ.',
    ),
    (
      'Cuộc hẹn và giao nhận',
      'Tôi có thể hủy cuộc hẹn không?',
      'Mở Lịch sử giao dịch → chọn lịch hẹn → Hủy lịch hẹn. Người bán nhận cập nhật với lịch được tạo từ V2.5.',
    ),
    (
      'An toàn và xác minh',
      'Cách báo cáo một giao dịch có vấn đề?',
      'Mở món đồ hoặc cuộc trò chuyện và chọn Báo cáo. Báo cáo văn bản sẽ được lưu khi gửi thành công.',
    ),
    (
      'Tác động và huy hiệu',
      'Khi nào tôi nhận được huy hiệu?',
      'Huy hiệu hiện là mục tiêu tham khảo. Giao dịch mô phỏng chưa cấp huy hiệu thật.',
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
                'Bro cần hỗ trợ gì?',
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
        const Text(
          'CHỦ ĐỀ PHỔ BIẾN',
          style: TextStyle(fontSize: 10, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        for (final c in [
          (Icons.sell_outlined, 'Mua, bán và trao đổi', AppColors.blue),
          (
            Icons.verified_user_outlined,
            'An toàn và xác minh',
            AppColors.green,
          ),
          (
            Icons.calendar_month_outlined,
            'Cuộc hẹn và giao nhận',
            AppColors.amber,
          ),
          (Icons.eco_outlined, 'Tác động và huy hiệu', AppColors.purple),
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
        const Text(
          'CÂU HỎI THƯỜNG GẶP',
          style: TextStyle(fontSize: 10, color: AppColors.muted),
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

  Future<void> _submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    final s = AccountStore.instance;
    final item = {
      'topic': topic!,
      'details': text.text.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };
    s.supportRequests.insert(0, item);
    try {
      await s.save();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Đã lưu yêu cầu demo'),
          content: const Text(
            'Yêu cầu được lưu trên thiết bị, chưa gửi tới đội hỗ trợ. Bạn có thể xem trong Dữ liệu trên thiết bị.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      s.supportRequests.remove(item);
      if (mounted) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không lưu được, hãy thử lại.')),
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
        text: 'Mô tả vấn đề để chuẩn bị yêu cầu. Bản thử nghiệm chỉ lưu trên thiết bị.',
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
              maxLength: 1000,
              decoration: const InputDecoration(
                hintText: 'Mô tả vấn đề bạn đang gặp. Vui lòng không nhập mật khẩu hoặc thông tin nhạy cảm.',
              ),
              validator: (v) => v == null || v.trim().length < 10
                  ? 'Nhập ít nhất 10 ký tự'
                  : null,
            ),
            const SizedBox(height: 20),
            const InfoCard(
              icon: Icons.verified_user_outlined,
              title: 'Thông tin được bảo mật',
              text: 'Không cung cấp OTP hoặc mật khẩu. Bản này chưa hỗ trợ tệp đính kèm.',
              color: AppColors.green,
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.green),
              onPressed: busy ? null : _submit,
              icon: const Icon(Icons.send_outlined),
              label: Text(busy ? 'Đang lưu...' : 'Lưu yêu cầu hỗ trợ demo'),
            ),
          ],
        ),
      ),
    ],
  );
}
