import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius = 0,
    this.fallbackAsset,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? fallbackAsset;

  Widget _placeholder() => const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: Icon(
            Icons.local_florist_outlined,
            color: AppColors.sage,
            size: 44,
          ),
        ),
      );

  Widget _fallback() {
    final asset = fallbackAsset;
    if (asset == null) return _placeholder();
    return Image.asset(
      asset,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = url.isEmpty
        ? _fallback()
        : CachedNetworkImage(
            imageUrl: url,
            fit: fit,
            width: width,
            height: height,
            placeholder: (_, _) => const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            errorWidget: (_, _, _) => _fallback(),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}
