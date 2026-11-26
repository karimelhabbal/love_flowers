import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../app/localization/app_strings.dart';
import '../../app/theme/app_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  AppImage(
                    url: product.coverImage ?? '',
                    width: double.infinity,
                    height: 166,
                    borderRadius: 18,
                    fallbackAsset: _fallbackAsset(),
                  ),
                  Positioned(
                    top: 8,
                    right: s.isArabic ? null : 8,
                    left: s.isArabic ? 8 : null,
                    child: _FavoriteButton(
                      isFavorite: isFavorite,
                      onTap: onFavorite,
                      tooltip: s.t(
                        isFavorite ? 'removeFromFavorites' : 'addToFavorites',
                      ),
                    ),
                  ),
                  if (product.hasDiscount)
                    Positioned(
                      top: 10,
                      left: s.isArabic ? null : 10,
                      right: s.isArabic ? 10 : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.roseInk,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${product.discountPercent}% ${s.t('off')}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name(s.isArabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (product.categoryName(s.isArabic).isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.categoryName(s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.money(product.effectivePrice),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                              if (product.hasDiscount)
                                Text(
                                  s.money(product.price),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        decoration:
                                            TextDecoration.lineThrough,
                                      ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: s.t(
                            product.inStock ? 'addToCart' : 'outOfStock',
                          ),
                          child: IconButton.filled(
                            onPressed: product.inStock ? onAdd : null,
                            icon: const Icon(
                              Icons.add_rounded,
                              color: AppColors.white,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.forestDark,
                              disabledBackgroundColor: AppColors.muted,
                              minimumSize: const Size(42, 42),
                              maximumSize: const Size(42, 42),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFavorite
              ? AppColors.roseInk
              : Theme.of(context).colorScheme.onSurface,
          size: 21,
        ),
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      ),
    );
  }
}
