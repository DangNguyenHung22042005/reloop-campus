import 'package:flutter/services.dart';

import '../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/app_colors.dart';
import '../features/auth/presentation/splash_screen.dart';

class ReLoopCampusApp extends StatelessWidget {
  const ReLoopCampusApp({super.key, this.home = const SplashScreen()});
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Appearance.current,
      child: home,
      builder: (context, mode, child) => MaterialApp(
        themeMode: mode,
        darkTheme: AppTheme.dark,
        themeAnimationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                    .copyWith(
                      statusBarColor: Colors.transparent,
                      systemNavigationBarColor: AppColors.forest,
                      systemNavigationBarIconBrightness: Brightness.light,
                    ),
            child: child!,
          );
        },
        debugShowCheckedModeBanner: false,
        title: 'ReLoop Campus',
        theme: AppTheme.light,
        home: child,
      ),
    );
  }
}
