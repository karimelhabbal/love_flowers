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
    // Without memCacheWidth/Height a 54x60 thumbnail decodes the full-size
    // upload into memory. Cap the decode at 2x device pixel ratio.
    final pixelRatio = MediaQuery.devicePixelRatioOf(context)
        .clamp(1.0, 2.0)
        .toDouble();
    final child = url.isEmpty
        ? _fallback()
        : CachedNetworkImage(
            imageUrl: url,
            fit: fit,
            width: width,
            height: height,
            memCacheWidth: width == null ? null : (width! * pixelRatio).round(),
            memCacheHeight: height == null
                ? null
                : (height! * pixelRatio).round(),
            placeholder: (_, _) =>
                const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            errorWidget: (_, _, _) => _fallback(),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}
