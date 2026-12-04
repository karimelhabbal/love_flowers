import 'package:flutter/material.dart';

import '../../app/localization/app_strings.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../features/catalog/domain/entities/product.dart';
import 'app_image.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    required this.onAdd,
    this.width,
  });

  final ProductEntity product;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onAdd;
  final double? width;

  bool get _isNew {
    final createdAt = product.createdAt;
    if (createdAt == null) return false;
    return DateTime.now().difference(createdAt).inDays <= 21;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final secondaryName = s.isArabic ? product.nameEn : product.nameAr;
    final badge = _badge(s);
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    url: product.coverImage ?? '',
                    width: double.infinity,
                    height: 178,
                    fallbackAsset: _fallbackAsset(),
                  ),
                  if (badge != null)
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: _Badge(label: badge.$1, tone: badge.$2),
                    ),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: _FavoriteButton(
                      isFavorite: isFavorite,
                      onTap: onFavorite,
                      tooltip: s.t(
                        isFavorite ? 'removeFromFavorites' : 'addToFavorites',
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name(s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (secondaryName.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          secondaryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.isDarkMode
                                    ? AppColors.darkMuted
                                    : AppColors.muted,
                                fontSize: 11,
                              ),
                        ),
                      ],
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: 6,
                              children: [
                                Text(
                                  s.money(product.effectivePrice),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                ),
                                if (product.hasDiscount)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text(
                                      s.money(product.price),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontSize: 11,
                                            color: context.isDarkMode
                                                ? AppColors.darkMuted
                                                : AppColors.muted,
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Tooltip(
                            message: s.t(
                              !product.inStock
                                  ? 'outOfStock'
                                  : product.allowCustomization
                                  ? 'customizeBouquet'
                                  : 'addToCart',
                            ),
                            child: IconButton.filled(
                              onPressed: product.inStock
                                  ? (product.allowCustomization ? onTap : onAdd)
                                  : null,
                              icon: Icon(
                                product.allowCustomization
                                    ? Icons.tune_rounded
                                    : Icons.add_rounded,
                                color: AppColors.white,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.forest,
                                disabledBackgroundColor: AppColors.muted,
                                minimumSize: const Size(36, 36),
                                maximumSize: const Size(36, 36),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, _BadgeTone)? _badge(AppStrings s) {
    if (!product.inStock) return (s.t('outOfStock'), _BadgeTone.neutral);
    if (product.isFeatured) return (s.t('bestSellerBadge'), _BadgeTone.dark);
    if (product.hasDiscount) {
      return ('${s.t('off')} ${product.discountPercent}%', _BadgeTone.blush);
    }
    if (_isNew) return (s.t('newBadge'), _BadgeTone.green);
    return (s.t('sameDayDelivery'), _BadgeTone.cream);
  }

  String _fallbackAsset() {
    final name = '${product.nameEn} ${product.nameAr}'.toLowerCase();
    if (name.contains('orchid') || name.contains('أوركيد')) {
      return AppConstants.orchidArrangementAsset;
    }
    if (name.contains('tulip') ||
        name.contains('peony') ||
        name.contains('توليب') ||
        name.contains('بيوني')) {
      return AppConstants.pastelBouquetAsset;
    }
    if (name.contains('velvet') ||
        name.contains('red rose') ||
        name.contains('أحمر') ||
        name.contains('مخمل')) {
      return AppConstants.redVelvetRosesAsset;
    }
    return AppConstants.whiteRoseBouquetAsset;
  }
}

enum _BadgeTone { dark, green, cream, blush, neutral }

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.tone});

  final String label;
  final _BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      _BadgeTone.dark => (AppColors.forest, AppColors.white),
      _BadgeTone.green => (AppColors.secondaryContainer, AppColors.forestDark),
      _BadgeTone.cream => (AppColors.cream, AppColors.forestDark),
      _BadgeTone.blush => (AppColors.blush, AppColors.roseInk),
      _BadgeTone.neutral => (
        context.isDarkMode ? AppColors.darkOutline : AppColors.surfaceContainer,
        context.isDarkMode ? AppColors.darkMuted : AppColors.muted,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background.withValues(
          alpha: tone == _BadgeTone.cream ? 0.94 : 1,
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.isFavorite,
    required this.onTap,
    required this.tooltip,
  });

  final bool isFavorite;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cream.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFavorite ? AppColors.danger : AppColors.forestDark,
          size: 18,
        ),
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
