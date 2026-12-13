import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/reloop_logo.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _progress.forward().then((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (_, animation, _) => FadeTransition(
            opacity: animation,
            child: const OnboardingScreen(),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: AppColors.forest,
      body: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ReLoopLogoMark(size: 104),
                const SizedBox(height: 16),
                const ReLoopWordmark(),
                const SizedBox(height: 18),
                const Text(
                  'Đồ cũ · Vòng đời mới · Khuôn viên xanh',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.cream),
                ),
                const SizedBox(height: 34),
                SizedBox(
                  width: 130,
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (_, _) => LinearProgressIndicator(
                      value: _progress.value,
                      semanticsLabel: 'Đang mở ReLoop Campus',
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: Colors.white24,
                      color: AppColors.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
