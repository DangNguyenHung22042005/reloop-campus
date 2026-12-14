import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'product_photo.dart';

class V2Heading extends StatelessWidget {
  const V2Heading({
    super.key,
    required this.title,
    required this.eyebrow,
    this.trailing,
  });

  final String title;
  final String eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: V2Typography.eyebrow.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: V2Typography.display.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 10), trailing!],
    ],
  );
}

abstract final class V2Typography {
  static const display = TextStyle(
    fontSize: 38,
    height: 1.08,
    letterSpacing: -1.65,
    fontWeight: FontWeight.w900,
    color: AppColors.navy,
  );

  static const eyebrow = TextStyle(
    fontSize: 10,
    height: 1.3,
    fontWeight: FontWeight.w900,
    color: AppColors.forest,
  );
}

class V2ActionBar extends StatelessWidget {
  const V2ActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.forest,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: child,
    ),
  );
}

class V2Button extends StatelessWidget {
  const V2Button({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.lime,
    this.foreground = AppColors.forest,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: foreground,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

class V2Pill extends StatelessWidget {
  const V2Pill({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
    ),
  );
}

class V2Avatar extends StatelessWidget {
  const V2Avatar({
    super.key,
    required this.label,
    this.imageUrl = '',
    this.size = 54,
  });

  final String label;
  final String imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: imageUrl.isEmpty
        ? CircleAvatar(
            backgroundColor: AppColors.lavender,
            foregroundColor: AppColors.forest,
            child: Text(
              label.trim().isEmpty ? '?' : label.trim().characters.first,
              style: TextStyle(
                color: AppColors.forest,
                fontSize: size * .36,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        : ProductPhoto(
            imageUrl: imageUrl,
            fallback: V2Avatar(label: label, size: size),
            borderRadius: size / 2,
            backgroundColor: AppColors.lavender,
          ),
  );
}

class V2Spark extends StatelessWidget {
  const V2Spark({super.key, this.color = AppColors.lime, this.size = 22});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      '✳',
      style: TextStyle(color: color, fontSize: size, height: 1),
    ),
  );
}

class V2ReuseSeal extends StatelessWidget {
  const V2ReuseSeal({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: .15,
      child: const CircleAvatar(
        radius: 34,
        backgroundColor: AppColors.lime,
        foregroundColor: AppColors.forest,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            V2Spark(color: AppColors.forest, size: 15),
            Text(
              'SAVE\nREUSE',
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 11,
                height: 1.05,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
