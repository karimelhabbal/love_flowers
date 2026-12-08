import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// `double.infinity` is a valid box width (it means "fill the available
/// space") but it cannot be rounded into a decode cache size. Resolve it to
/// the real constraint instead, and ignore invalid/NaN values.
double? _resolvedDimension(double? size, bool hasBound, double bound) {
  if (size == null) return null;
  if (size.isFinite && size > 0) return size;
  if (!hasBound) return null;
  return bound.isFinite && bound > 0 ? bound : null;
}

int? _decodePixels(double? size, double pixelRatio) {
  if (size == null) return null;
  final scaled = size * pixelRatio;
  if (!scaled.isFinite || scaled <= 0) return null;
  return scaled.round();
}

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius = 0,
    this.fallbackAsset,
    this.placeholderAsset,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? fallbackAsset;

  /// Shown while the network image downloads. Hero surfaces pass the bundled
  /// copy here so a slow connection never flashes a spinner over the photo.
  final String? placeholderAsset;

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

  Widget _fallback({double? width, double? height}) {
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
    return LayoutBuilder(
      builder: (context, constraints) {
        // Callers often pass width: double.infinity to fill a card or column.
        // Resolve that to the actual available width before rounding, or the
        // decode-size calculation throws on Infinity/NaN.
        final resolvedWidth = _resolvedDimension(
          width,
          constraints.hasBoundedWidth,
          constraints.maxWidth,
        );
        final resolvedHeight = _resolvedDimension(
          height,
          constraints.hasBoundedHeight,
          constraints.maxHeight,
        );
        Widget fallback() => _fallback(
              width: resolvedWidth,
              height: resolvedHeight,
            );
        final child = url.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: url,
                fit: fit,
                width: resolvedWidth,
                height: resolvedHeight,
                memCacheWidth: _decodePixels(resolvedWidth, pixelRatio),
                memCacheHeight: _decodePixels(resolvedHeight, pixelRatio),
                placeholder: (_, _) {
                  final asset = placeholderAsset;
                  if (asset == null) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }
                  return Image.asset(
                    asset,
                    fit: fit,
                    width: resolvedWidth,
                    height: resolvedHeight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  );
                },
                errorWidget: (_, _, _) => fallback(),
              );

        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: SizedBox(
            width: resolvedWidth,
            height: resolvedHeight,
            child: child,
          ),
        );
      },
    );
  }
}
