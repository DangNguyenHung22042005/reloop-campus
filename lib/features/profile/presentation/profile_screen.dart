import '../../../core/theme/appearance.dart';
import '../../../core/widgets/loading_surface.dart';
import '../../deals/community.dart';
import '../../safety/presentation/moderation_screen.dart';
import '../../messaging/application/cloud_messaging_store.dart';
import '../../account/presentation/settings_screens.dart';
import '../../account/application/account_store.dart';
import '../../account/presentation/account_screens.dart';
import '../../deals/deal_screens.dart';
import '../../deals/deal_repository.dart';
import '../../../core/firebase/firebase_session.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/presentation/email_account_screen.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/presentation/saved_listings_screen.dart';
import '../../listing/presentation/my_listings_screen.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';
import '../../../core/widgets/v2_components.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.messagingStore,
    required this.reportStore,
  });

  final MarketplaceStore store;
  final MessagingStore messagingStore;
  final ReportStore reportStore;

  Future<void> _retryProfile(BuildContext context) async {
    try {
      await AccountStore.instance.retryProfile();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa đồng bộ được hồ sơ. Hãy thử lại.'),
          ),
        );
      }
    }
  }

  Future<void> _logout(BuildContext context) async {
    if (AccountStore.instance.isGuest) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Đăng xuất tài khoản khách?'),
          content: const Text(
            'Hãy liên kết email trước nếu bạn muốn vào lại tài khoản khách này sau khi đăng xuất.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Ở lại'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Đăng xuất'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    await FirebaseSession().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = AccountStore.instance;
    return ColoredBox(
      color: context.panel(AppColors.lavenderPaper),
      child: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: Listenable.merge([account, store]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              V2Heading(
                title: 'Hồ sơ',
                eyebrow: 'RELOOP / GÓC CỦA BẠN',
                trailing: IconButton(
                  tooltip: 'Cài đặt giao diện',
                  onPressed: () => _openSettings(context),
                  icon: const Icon(Icons.contrast_rounded),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                margin: EdgeInsets.zero,
                color: context.panel(AppColors.cream),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      openAccountPage(context, const PersonalInfoScreen()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 20,
                    ),
                    child: Row(
                      children: [
                        V2Avatar(
                          label: account.name,
                          imageUrl: account.avatarPath,
                          size: 76,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                              if (account.university.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(account.university),
                              ],
                              if (account.dorm.isNotEmpty) Text(account.dorm),
                              const SizedBox(height: 8),
                              V2Pill(
                                label: account.isGuest
                                    ? 'Tài khoản khách'
                                    : 'Tài khoản email',
                                color: AppColors.mint,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (account.hasProfileSyncError)
                TextButton(
                  onPressed: () => _retryProfile(context),
                  child: const Text('Chưa đồng bộ hồ sơ · Thử lại'),
                ),
              const SizedBox(height: 14),
              if (account.isGuest)
                _ProfileRow(
                  icon: Icons.link_rounded,
                  title: 'Liên kết email',
                  color: AppColors.cream,
                  onTap: () => openAccountPage(
                    context,
                    const EmailAccountScreen(action: EmailAction.link),
                  ),
                ),
              if (messagingStore is CloudMessagingStore)
                ModeratorEntry(uid: messagingStore.currentUserId),
              if (store.syncFailed)
                TextButton(
                  onPressed: store.sync,
                  child: const Text('Thử đồng bộ tin đăng và đồ đã lưu'),
                ),
              if (messagingStore is CloudMessagingStore)
                _DealStats(uid: messagingStore.currentUserId),
              const SizedBox(height: 16),
              _ProfileRow(
                icon: Icons.favorite_border_rounded,
                title: 'Đồ đã lưu',
                color: AppColors.mint,
                onTap: () => openAccountPage(
                  context,
                  SavedListingsScreen(
                    store: store,
                    messagingStore: messagingStore,
                    reportStore: reportStore,
                  ),
                ),
              ),
              _ProfileRow(
                icon: Icons.sell_outlined,
                title: 'Tin đăng của tôi',
                color: AppColors.cream,
                onTap: () =>
                    openAccountPage(context, MyListingsScreen(store: store)),
              ),
              _ProfileRow(
                icon: Icons.swap_horiz_rounded,
                title: 'Lịch sử giao dịch',
                color: AppColors.lavender,
                onTap: () => openAccountPage(
                  context,
                  DealHistory(
                    repo: DealRepository(messagingStore.currentUserId),
                  ),
                ),
              ),
              _ProfileRow(
                icon: Icons.settings_outlined,
                title: 'Cài đặt',
                color: AppColors.peach,
                onTap: () => _openSettings(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    final entries = <(IconData, String, Widget)>[
      (Icons.person_outline, 'Thông tin cá nhân', const PersonalInfoScreen()),
      (Icons.shield_outlined, 'Xác minh & bảo mật', const VerificationScreen()),
      (Icons.star_border_rounded, 'Đánh giá của tôi', const ReviewsScreen()),
      (Icons.eco_outlined, 'Huy hiệu bền vững', const BadgesScreen()),
      (
        Icons.notifications_none_rounded,
        'Cài đặt thông báo',
        const NotificationSettingsScreen(),
      ),
      (Icons.lock_outline, 'Quyền riêng tư', const PrivacySettingsScreen()),
      (
        Icons.block_outlined,
        'Tài khoản đã chặn',
        BlockedUsersScreen(store: messagingStore),
      ),
      (Icons.help_outline, 'Trợ giúp & điều khoản', const HelpCenterScreen()),
    ];
    openAccountPage(
      context,
      Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.panel(AppColors.lavenderPaper),
          appBar: AppBar(title: const Text('Cài đặt')),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const AppearancePicker(),
                for (final (icon, title, page) in entries)
                  _ProfileRow(
                    icon: icon,
                    title: title,
                    color: AppColors.cream,
                    onTap: () => openAccountPage(context, page),
                  ),
                TextButton(
                  onPressed: () => _logout(context),
                  style: TextButton.styleFrom(
                    foregroundColor: context.alertTone,
                  ),
                  child: const Text('Đăng xuất'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImpactPanel extends StatelessWidget {
  const _ImpactPanel({required this.completed, required this.appointments});
  final int completed;
  final int appointments;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.forest,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'DẤU ẤN TÁI SỬ DỤNG',
                  style: TextStyle(
                    color: AppColors.lime,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              V2Spark(),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(value: completed, label: 'Món đồ được dùng lại'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _Stat(value: appointments, label: 'Lịch hẹn đã tạo'),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$value',
        style: V2Typography.display.copyWith(color: AppColors.cream),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: AppColors.cream, fontSize: 13)),
    ],
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.color,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    color: context.panel(color),
    margin: const EdgeInsets.only(bottom: 9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: ListTile(
      leading: Icon(icon, color: context.palette.primary),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: context.palette.primary,
      ),
      onTap: onTap,
    ),
  );
}

class _DealStats extends StatefulWidget {
  const _DealStats({required this.uid});
  final String uid;
  @override
  State<_DealStats> createState() => _DealStatsState();
}

class _DealStatsState extends State<_DealStats> {
  late var changes = DealRepository(widget.uid).inbox();
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: changes,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton.icon(
          onPressed: () =>
              setState(() => changes = DealRepository(widget.uid).inbox()),
          icon: const Icon(Icons.refresh),
          label: const Text('Chưa tải được tác động xanh · Thử lại'),
        );
      }
      if (!s.hasData) return const LoadingSurface();
      final items = s.data!;
      return Column(
        children: [
          _ImpactPanel(
            completed: Impact(items).items.length,
            appointments: items.where((d) => d.date('meeting') != null).length,
          ),
          TextButton.icon(
            icon: const Icon(Icons.eco_outlined),
            label: const Text('Góc sống xanh · Báo cáo tháng'),
            onPressed: () => openAccountPage(context, const BadgesScreen()),
          ),
          PublicRating(widget.uid),
        ],
      );
    },
  );
}
