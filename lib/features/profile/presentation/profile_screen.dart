import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../auth/presentation/login_screen.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/presentation/saved_listings_screen.dart';
import '../../listing/presentation/my_listings_screen.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';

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

  void _logout(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        children: [
          Row(
            children: [
              Text('Hồ sơ', style: Theme.of(context).textTheme.headlineMedium),
              const Spacer(),
              IconButton(
                onPressed: () => DemoNotice.show(context),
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
              child: const Text(
                'LN',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Linh Nguyễn',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'Sinh viên đã xác minh',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Đại học ABC · KTX khu A',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 28),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat(value: '18', label: 'Giao dịch'),
              _Stat(value: '4,9', label: 'Đánh giá'),
              _Stat(value: '42 kg', label: 'CO₂ giảm'),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const _ProfileRow(
            icon: Icons.person_outline_rounded,
            title: 'Thông tin cá nhân',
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
          const _ProfileRow(
            icon: Icons.shield_outlined,
            title: 'Xác minh & bảo mật',
            color: AppColors.blue,
          ),
          const _ProfileRow(
            icon: Icons.star_border_rounded,
            title: 'Đánh giá của tôi',
            color: AppColors.blue,
          ),
          const _ProfileRow(
            icon: Icons.eco_outlined,
            title: 'Huy hiệu bền vững',
            color: AppColors.green,
          ),
          const _ProfileRow(
            icon: Icons.notifications_none_rounded,
            title: 'Cài đặt thông báo',
            color: AppColors.blue,
          ),
          const _ProfileRow(
            icon: Icons.more_horiz_rounded,
            title: 'Trợ giúp & điều khoản',
            color: AppColors.blue,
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
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => DemoNotice.show(context),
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
