import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 18,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: imageUrl.startsWith('http')
          ? Image.network(
              imageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return _ImageFallback(
                  width: width,
                  height: height,
                  showSpinner: true,
                );
              },
              errorBuilder: (_, _, _) =>
                  _ImageFallback(width: width, height: height),
            )
          : Image.file(
              File(imageUrl),
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  _ImageFallback(width: width, height: height),
            ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({this.width, this.height, this.showSpinner = false});

  final double? width;
  final double? height;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.blueSoft,
      alignment: Alignment.center,
      child: showSpinner
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.blue,
              ),
            )
          : const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.blue,
              size: 34,
            ),
    );
  }
}
