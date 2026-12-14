import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.backgroundColor = AppColors.mint,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final Color backgroundColor;
  final BoxFit fit;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(imageUrl);
    final ImageProvider provider = switch (uri?.scheme) {
      'http' || 'https' => CachedNetworkImageProvider(imageUrl),
      _ when imageUrl.startsWith('assets/') => AssetImage(imageUrl),
      _ => FileImage(File(imageUrl)),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(
        color: backgroundColor,
        child: Image(
          image: provider,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) =>
              fallback ??
              SizedBox(
                width: width,
                height: height,
                child: const Center(
                  child: Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.forest,
                  ),
                ),
              ),
        ),
      ),
    );
  }
}
