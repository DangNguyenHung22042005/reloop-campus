import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/reloop_logo.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _openLogin(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.blueSoft, Color(0xFFF0FDF4)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const LeafBadge(size: 188),
                ),
              ),
              const SizedBox(height: 26),
              Text(
                'Biến đồ cũ thành',
                style: Theme.of(context).textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                'cơ hội mới',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(color: AppColors.green),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Text(
                'Mua, bán, tặng, đổi hoặc mượn đồ dùng\nngay trong cộng đồng sinh viên đã xác minh.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _dot(AppColors.line),
                  const SizedBox(width: 8),
                  _dot(AppColors.blue),
                  const SizedBox(width: 8),
                  _dot(AppColors.line),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _openLogin(context),
                  child: const Text('Bắt đầu'),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => _openLogin(context),
                child: const Text(
                  'Đã có tài khoản? Đăng nhập',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
