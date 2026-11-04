import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/splash_screen.dart';

class ReLoopCampusApp extends StatelessWidget {
  const ReLoopCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ReLoop Campus',
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}
