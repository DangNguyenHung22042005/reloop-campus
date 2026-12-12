import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/v2_components.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: AppColors.forest,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
            children: [
              const Row(
                children: [
                  V2Spark(),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'RELOOP CAMPUS',
                      style: TextStyle(
                        color: AppColors.cream,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const Text(
                'CHỢ ĐỒ CŨ SINH VIÊN',
                style: TextStyle(
                  color: AppColors.lime,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Đồ cũ,\nchất mới.',
                style: V2Typography.display.copyWith(
                  fontSize: 42,
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: (constraints.maxHeight - 332).clamp(132.0, 324.0),
                child: const Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductPhoto(
                      imageUrl: 'assets/v2/welcome.webp',
                      borderRadius: 28,
                    ),
                    Positioned(top: 20, right: 20, child: V2ReuseSeal()),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Một món đồ cũ,\nmột khởi đầu mới.',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: AppColors.cream),
              ),
              const SizedBox(height: 5),
              Text(
                'Mua, bán, tặng, đổi và mượn ngay trong campus.',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.cream),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: V2ActionBar(
        child: V2Button(
          label: 'Bắt đầu',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
        ),
      ),
    ),
  );
}
