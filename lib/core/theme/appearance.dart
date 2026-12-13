import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

class Appearance extends ValueNotifier<ThemeMode> {
  Appearance() : super(ThemeMode.system);
  static final current = Appearance();
  static const _key = 'appearance.mode';
  static const labels = {
    ThemeMode.system: 'Theo hệ thống',
    ThemeMode.light: 'Sáng',
    ThemeMode.dark: 'Tối',
  };
  bool _saving = false;
  Future<void> restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      value =
          ThemeMode.values.where((mode) => mode.name == raw).firstOrNull ??
          ThemeMode.system;
    } catch (e) {
      debugPrint('Theme restore: $e');
    }
  }

  Future<bool> select(ThemeMode mode) async {
    if (_saving) return false;
    _saving = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_key, mode.name)) return false;
      value = mode;
      return true;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
    }
  }
}

extension CampusColors on BuildContext {
  bool get night => Theme.of(this).brightness == Brightness.dark;
  Color get positive => night ? const Color(0xFF9FE7BA) : AppColors.green;
  Color get borderTone => Theme.of(this).dividerColor;
  Color get alertTone => night ? const Color(0xFFFFAEA2) : AppColors.red;
  Color get backdrop => Theme.of(this).scaffoldBackgroundColor;
  ColorScheme get palette => Theme.of(this).colorScheme;
  Color panel(Color light) => palette.brightness == Brightness.dark
      ? Color.alphaBlend(light.withValues(alpha: .12), palette.surface)
      : light;
}

class AppearancePicker extends StatelessWidget {
  const AppearancePicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: Appearance.current,
    builder: (context, mode, _) => Card(
      color: context.panel(AppColors.mint),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Giao diện', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text('Áp dụng cho toàn bộ ứng dụng trên thiết bị này.'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final item in Appearance.labels.entries)
                  ChoiceChip(
                    avatar: Icon(
                      switch (item.key) {
                        ThemeMode.system => Icons.brightness_auto_outlined,
                        ThemeMode.light => Icons.light_mode_outlined,
                        ThemeMode.dark => Icons.dark_mode_outlined,
                      },
                      size: 18,
                      color: mode == item.key
                          ? AppColors.forest
                          : context.palette.onSurface,
                    ),
                    label: Text(item.value),
                    showCheckmark: false,
                    selected: mode == item.key,
                    selectedColor: AppColors.lime,
                    labelStyle: TextStyle(
                      color: mode == item.key
                          ? AppColors.forest
                          : context.palette.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (selected) async {
                      if (selected &&
                          !await Appearance.current.select(item.key) &&
                          context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Chưa lưu được giao diện. Hãy thử lại.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
