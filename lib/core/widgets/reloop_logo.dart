import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ReLoopLogoMark extends StatelessWidget {
  const ReLoopLogoMark({
    super.key,
    this.size = 112,
    this.foregroundColor = Colors.white,
    this.backgroundColor,
  });

  final double size;
  final Color foregroundColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withValues(alpha: .16),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.eco_outlined, size: size * .5, color: foregroundColor),
    );
  }
}

class ReLoopWordmark extends StatelessWidget {
  const ReLoopWordmark({super.key, this.centered = true});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: const [
        Text(
          'ReLoop',
          style: TextStyle(
            fontSize: 38,
            height: 1.03,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          'Campus',
          style: TextStyle(
            fontSize: 38,
            height: 1.03,
            fontWeight: FontWeight.w800,
            color: Color(0xFFBBF7D0),
          ),
        ),
      ],
    );
  }
}

class LeafBadge extends StatelessWidget {
  const LeafBadge({super.key, this.size = 150});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.greenSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.eco_outlined, size: size * .52, color: AppColors.green),
    );
  }
}
