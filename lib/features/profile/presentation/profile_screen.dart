import '../../account/presentation/settings_screens.dart';
import '../../account/application/account_store.dart';
import '../../account/presentation/account_screens.dart';
import '../../account/presentation/appointment_screens.dart';
import '../../../core/firebase/firebase_session.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/login_screen.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/presentation/saved_listings_screen.dart';
import '../../listing/presentation/my_listings_screen.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';
import '../../../core/widgets/product_photo.dart';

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

  Future<void> _logout(BuildContext context) async {
    await FirebaseSession().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AccountStore.instance,
      builder: (context, _) => SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          children: [
            Row(
              children: [
                Text(
                  'Hồ sơ',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () =>
                      openAccountPage(context, const PersonalInfoScreen()),
                  icon: const Icon(Icons.edit_outlined, color: AppColors.navy),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.blue, AppColors.green],
                  ),
                ),
                alignment: Alignment.center,
                child: AccountStore.instance.avatarPath.isEmpty
                    ? Text(
                        AccountStore.instance.name.trim().isEmpty
                            ? 'R'
                            : AccountStore.instance.name
                                  .trim()
                                  .characters
                                  .first
                                  .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      )
                    : ClipOval(
                        child: ProductPhoto(
                          imageUrl: AccountStore.instance.avatarPath,
                          width: 92,
                          height: 92,
                          borderRadius: 46,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AccountStore.instance.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  'Tài khoản khách',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
              ),
            ),
            if (AccountStore.instance.hasProfileSyncError) ...[
              const SizedBox(height: 10),
              const Text(
                'Đang dùng hồ sơ trên thiết bị · sẽ thử đồng bộ lại khi bạn lưu',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: AppColors.amber),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              [
                    AccountStore.instance.university,
                    AccountStore.instance.dorm,
                  ].where((v) => v.isNotEmpty).join(' · ').isEmpty
                  ? 'Cùng trao đổi, cùng sống xanh'
                  : [
                      AccountStore.instance.university,
                      AccountStore.instance.dorm,
                    ].where((v) => v.isNotEmpty).join(' · '),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Stat(
                  value: '${AccountStore.instance.appointments.length}',
                  label: 'Lịch hẹn demo',
                ),
                const _Stat(value: '—', label: 'Đánh giá'),
                const _Stat(value: '—', label: 'CO₂ giảm'),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            _ProfileRow(
              icon: Icons.person_outline_rounded,
              title: 'Thông tin cá nhân',
              onTap: () => openAccountPage(context, const PersonalInfoScreen()),
              color: AppColors.blue,
            ),
            _ProfileRow(
              icon: Icons.favorite_border_rounded,
              title: 'Đồ đã lưu',
              color: AppColors.red,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SavedListingsScreen(
                    store: store,
                    messagingStore: messagingStore,
                    reportStore: reportStore,
                  ),
                ),
              ),
            ),
            _ProfileRow(
              icon: Icons.inventory_2_outlined,
              title: 'Tin đăng của tôi',
              color: AppColors.green,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MyListingsScreen(store: store),
                ),
              ),
            ),
            _ProfileRow(
              icon: Icons.shield_outlined,
              title: 'Xác minh & bảo mật',
              onTap: () => openAccountPage(context, const VerificationScreen()),
              color: AppColors.blue,
            ),
            _ProfileRow(
              icon: Icons.star_border_rounded,
              title: 'Đánh giá của tôi',
              onTap: () => openAccountPage(context, const ReviewsScreen()),
              color: AppColors.blue,
            ),
            _ProfileRow(
              icon: Icons.eco_outlined,
              title: 'Huy hiệu bền vững',
              onTap: () => openAccountPage(context, const BadgesScreen()),
              color: AppColors.green,
            ),
            _ProfileRow(
              icon: Icons.notifications_none_rounded,
              title: 'Cài đặt thông báo',
              onTap: () =>
                  openAccountPage(context, const NotificationSettingsScreen()),
              color: AppColors.blue,
            ),
            _ProfileRow(
              icon: Icons.lock_outline,
              title: 'Quyền riêng tư',
              color: AppColors.blue,
              onTap: () =>
                  openAccountPage(context, const PrivacySettingsScreen()),
            ),
            _ProfileRow(
              icon: Icons.block_outlined,
              title: 'Tài khoản đã chặn',
              color: AppColors.red,
              onTap: () => openAccountPage(
                context,
                BlockedUsersScreen(store: messagingStore),
              ),
            ),
            _ProfileRow(
              icon: Icons.more_horiz_rounded,
              title: 'Trợ giúp & điều khoản',
              onTap: () => openAccountPage(context, const HelpCenterScreen()),
              color: AppColors.blue,
            ),
            _ProfileRow(
              icon: Icons.receipt_long_outlined,
              title: 'Lịch sử giao dịch',
              color: AppColors.blue,
              onTap: () =>
                  openAccountPage(context, const AppointmentHistoryScreen()),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _logout(context),
              style: TextButton.styleFrom(foregroundColor: AppColors.red),
              child: const Text(
                'Đăng xuất',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 55,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
