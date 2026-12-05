import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/store_copy_text.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_customization.dart';
import '../cubit/product_details_cubit.dart';
import '../cubit/product_details_state.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  late final ProductDetailsCubit _cubit = di.sl<ProductDetailsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.productId);
    di.sl<FavoritesCubit>().load();
  }

  @override
  void didUpdateWidget(covariant ProductDetailsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      _cubit.load(widget.productId);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _cubit),
        BlocProvider.value(value: di.sl<FavoritesCubit>()),
      ],
      child: _ProductDetailsView(productId: widget.productId),
    );
  }
}

class _ProductDetailsView extends StatefulWidget {
  const _ProductDetailsView({required this.productId});

  final String productId;

  @override
  State<_ProductDetailsView> createState() => _ProductDetailsViewState();
}

class _ProductDetailsViewState extends State<_ProductDetailsView> {
  int _quantity = 1;
  bool _giftWrap = false;
  bool _prefilled = false;
  final Set<String> _selectedOptionIds = <String>{};
  final Map<String, int> _flowerQuantities = <String, int>{};
  final Map<String, int> _addonQuantities = <String, int>{};
  final _giftMessage = TextEditingController();
  final _pageController = PageController();
  int _imageIndex = 0;

  @override
  void dispose() {
    _giftMessage.dispose();
    _pageController.dispose();
    super.dispose();
  }

  double _liveTotal(ProductCustomizationEntity customization, double base) {
    var delta = 0.0;
    for (final group in customization.groups) {
      for (final option in group.options) {
        if (_selectedOptionIds.contains(option.id)) {
          delta += option.priceDeltaEgp;
        }
      }
    }
    for (final flower in customization.flowers) {
      delta +=
          flower.unitPriceEgp * (_flowerQuantities[flower.flowerTypeId] ?? 0);
    }
    for (final addon in customization.addons) {
      delta += addon.priceEgp * (_addonQuantities[addon.addonVariantId] ?? 0);
    }
    return (base + delta) * (_quantity < 1 ? 1 : _quantity);
  }

  String _fallbackImage(ProductEntity product) {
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

  bool _validateChoices(
    BuildContext context,
    ProductCustomizationEntity customization,
    int available,
  ) {
    final s = AppStrings.read(context);
    if (available > 0 && _quantity > available) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${s.t('outOfStock')} ($available)')),
      );
      return false;
    }
    for (final group in customization.groups) {
      final needed = group.minSelections > 0
          ? group.minSelections
          : (group.isRequired ? 1 : 0);
      final selected = group.options
          .where((option) => _selectedOptionIds.contains(option.id))
          .length;
      if (selected < needed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${s.t('validationError')}: ${group.name(s.isArabic)}',
            ),
          ),
        );
        return false;
      }
    }
    for (final flower in customization.flowers) {
      final quantity = _flowerQuantities[flower.flowerTypeId] ?? 0;
      if (quantity < flower.minQuantity ||
          (flower.maxQuantity > 0 && quantity > flower.maxQuantity)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${flower.name(s.isArabic)}: ${s.t('validationError')}',
            ),
          ),
        );
        return false;
      }
    }
    return true;
  }

  void _applyDefaultCustomization(ProductCustomizationEntity customization) {
    for (final flower in customization.flowers) {
      final current = _flowerQuantities[flower.flowerTypeId] ?? 0;
      if (current < flower.minQuantity) {
        _flowerQuantities[flower.flowerTypeId] = flower.minQuantity;
      }
    }
    for (final group in customization.groups) {
      final needed = group.minSelections > 0
          ? group.minSelections
          : (group.isRequired ? 1 : 0);
      if (needed == 0) continue;
      final selected = group.options
          .where((option) => _selectedOptionIds.contains(option.id))
          .length;
      if (selected >= needed) continue;
      final target = group.maxSelections > 0
          ? needed.clamp(0, group.maxSelections)
          : needed;
      var added = selected;
      for (final option in group.options) {
        if (added >= target) break;
        if (_selectedOptionIds.add(option.id)) added++;
      }
    }
  }

  Future<void> _addToCart({bool goToCart = false}) async {
    final state = context.read<ProductDetailsCubit>().state;
    final product = state.product;
    if (product == null) return;
    final s = AppStrings.read(context);
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      goToLogin(context);
      return;
    }
    if (!_validateChoices(context, state.customization, product.stock)) return;
    final ok = await context.read<CartCubit>().add(
      productId: product.id,
      quantity: _quantity,
      giftMessage: _giftMessage.text.trim(),
      giftWrap: _giftWrap,
      variantId: product.variantId.isEmpty ? null : product.variantId,
      optionIds: _selectedOptionIds.isEmpty
          ? null
          : _selectedOptionIds.toList(),
      flowers: _flowerQuantities.isEmpty ? null : _flowerQuantities,
      addons: _addonQuantities.isEmpty ? null : _addonQuantities,
    );
    if (!mounted) return;
    if (ok) {
      if (goToCart) {
        context.go('/cart');
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.t('success'))));
      }
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('errorGeneric'))));
    }
  }

  Future<void> _toggleFavorite(String productId) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      goToLogin(context);
      return;
    }
    await context.read<FavoritesCubit>().toggle(productId);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<ProductDetailsCubit, ProductDetailsState>(
      builder: (context, state) {
        if (state.status == DetailsStatus.initial ||
            state.status == DetailsStatus.loading) {
          return const Scaffold(body: LoadingView());
        }
        if (state.status == DetailsStatus.failure || state.product == null) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () =>
                  context.read<ProductDetailsCubit>().load(widget.productId),
            ),
          );
        }
        final product = state.product!;
        if (!_prefilled) {
          _prefilled = true;
          _applyDefaultCustomization(state.customization);
        }
        final secondaryName = s.isArabic ? product.nameEn : product.nameAr;
        return Scaffold(
          appBar: AppBar(
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            leadingWidth: 60,
            leading: Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: IconButton(
                tooltip: s.t('back'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceLow,
                  minimumSize: const Size(40, 40),
                ),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
                icon: Icon(DirectionalIcons.back(context), size: 20),
              ),
            ),
            title: Text(
              s.t('productDetails'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          bottomNavigationBar: _BottomBar(
            onAdd: () => _addToCart(),
            enabled: product.inStock,
            total: _liveTotal(state.customization, product.effectivePrice),
            quantity: _quantity,
            maxQuantity: product.stock > 0 ? product.stock : null,
            onQuantityChanged: (value) => setState(() => _quantity = value),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
                child: BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favorites) => _Gallery(
                    product: product,
                    controller: _pageController,
                    imageIndex: _imageIndex,
                    fallbackAsset: _fallbackImage(product),
                    isFavorite: favorites.isFavorite(product.id),
                    onFavorite: () => _toggleFavorite(product.id),
                    onPageChanged: (value) =>
                        setState(() => _imageIndex = value),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (product.hasDiscount)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.blush,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${s.t('off')} ${product.discountPercent}%',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.roseInk,
                              ),
                            ),
                          ),
                        if (product.hasDiscount) const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            secondaryName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  letterSpacing: 0.6,
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.name(s.isArabic),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    _PriceRow(product: product),
                    const SizedBox(height: 14),
                    _AvailabilityPill(inStock: product.inStock),
                    const SizedBox(height: 20),
                    _InfoCard(
                      icon: Icons.eco_outlined,
                      title: s.t('productDescription'),
                      body: Text(
                        product.description(s.isArabic).isEmpty
                            ? s.t('flowerCare')
                            : product.description(s.isArabic),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _GiftOptions(
                      giftWrap: _giftWrap,
                      controller: _giftMessage,
                      onChanged: (value) => setState(() => _giftWrap = value),
                    ),
                    if (state.customization.isEmpty)
                      const SizedBox.shrink()
                    else ...[
                      const SizedBox(height: 14),
                      _CustomizationSection(
                        customization: state.customization,
                        isArabic: s.isArabic,
                        selectedOptionIds: _selectedOptionIds,
                        flowerQuantities: _flowerQuantities,
                        addonQuantities: _addonQuantities,
                        enabled: product.allowCustomization,
                        onOptionChanged: (optionId, selected) => setState(() {
                          if (selected) {
                            _selectedOptionIds.add(optionId);
                          } else {
                            _selectedOptionIds.remove(optionId);
                          }
                        }),
                        onFlowerChanged: (flowerTypeId, quantity) =>
                            setState(() {
                              if (quantity < 1) {
                                _flowerQuantities.remove(flowerTypeId);
                              } else {
                                _flowerQuantities[flowerTypeId] = quantity;
                              }
                            }),
                        onAddonChanged: (addonVariantId, quantity) =>
                            setState(() {
                              if (quantity < 1) {
                                _addonQuantities.remove(addonVariantId);
                              } else {
                                _addonQuantities[addonVariantId] = quantity;
                              }
                            }),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const _DeliveryCard(),
                    if (product.allowCustomization) ...[
                      const SizedBox(height: 14),
                      _CustomizeBanner(
                        onTap: () => context.push(AppRoutes.bespokeBuilder),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const _CareCard(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          product.inStock
                              ? Icons.check_circle_outline
                              : Icons.remove_shopping_cart_outlined,
                          color: product.inStock
                              ? AppColors.success
                              : AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s.t(product.inStock ? 'inStock' : 'outOfStock'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.product,
    required this.controller,
    required this.imageIndex,
    required this.fallbackAsset,
    required this.isFavorite,
    required this.onFavorite,
    required this.onPageChanged,
  });

  final ProductEntity product;
  final PageController controller;
  final int imageIndex;
  final String fallbackAsset;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final images = product.imageUrls.isEmpty ? [''] : product.imageUrls;
    final height = MediaQuery.sizeOf(context).width >= 700 ? 380.0 : 320.0;
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            PageView.builder(
              controller: controller,
              itemCount: images.length,
              onPageChanged: onPageChanged,
              itemBuilder: (context, index) => AppImage(
                url: images[index],
                width: double.infinity,
                height: height,
                fallbackAsset: fallbackAsset,
              ),
            ),
            PositionedDirectional(
              top: 12,
              start: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cream.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 13,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      s.t('exclusiveCollection'),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: 10,
              end: 10,
              child: Material(
                color: AppColors.cream.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: s.t(
                    isFavorite ? 'removeFromFavorites' : 'addToFavorites',
                  ),
                  onPressed: onFavorite,
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 19,
                    color: isFavorite ? AppColors.danger : AppColors.forestDark,
                  ),
                  constraints: const BoxConstraints.tightFor(
                    width: 38,
                    height: 38,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: index == imageIndex ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: index == imageIndex
                          ? AppColors.forest
                          : AppColors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.product});

  final ProductEntity product;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 10,
      children: [
        if (product.hasDiscount)
          Text(
            s.money(product.price),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              decoration: TextDecoration.lineThrough,
              color: context.mutedText,
            ),
          ),
        Text(
          s.money(product.effectivePrice),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill({required this.inStock});

  final bool inStock;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: inStock
            ? AppColors.secondaryContainer.withValues(alpha: 0.5)
            : AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            inStock ? Icons.check_circle_rounded : Icons.cancel_outlined,
            size: 18,
            color: inStock ? AppColors.success : AppColors.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t(inStock ? 'availableNow' : 'outOfStock'),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (inStock)
                  CopyText(
                    'delivery_within_two_hours',
                    s.t('deliveryWithinTwoHours'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkMuted
                              : AppColors.muted,
                        ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.accentText),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.8,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkText
                            : AppColors.ink.withValues(alpha: 0.82),
                      ) ??
                  const TextStyle(),
              child: body,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return _InfoCard(
      icon: Icons.schedule_rounded,
      title: s.t('deliverySchedule'),
      body: CopyText('delivery_schedule_body', s.t('deliveryScheduleBody')),
    );
  }
}

class _CareCard extends StatelessWidget {
  const _CareCard();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.water_drop_outlined,
            size: 20,
            color: AppColors.forest,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('careInstructions'),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                CopyText(
                  'care_instructions_body',
                  s.t('careInstructionsBody'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomizeBanner extends StatelessWidget {
  const _CustomizeBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Material(
      color: AppColors.secondaryContainer.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                color: AppColors.forest,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('customizePrompt'),
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.t('customizePromptBody'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  s.t('fullyCustomizable'),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forestDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.value,
    required this.onChange,
    this.min = 1,
    this.max,
    this.compact = false,
  });

  final int value;
  final ValueChanged<int> onChange;
  final int min;
  final int? max;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final size = compact ? 32.0 : 40.0;
    final iconSize = compact ? 15.0 : 18.0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.sand),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.t('decrease'),
            onPressed: () => onChange(value > min ? value - 1 : min),
            constraints: BoxConstraints.tightFor(width: size, height: size),
            padding: EdgeInsets.zero,
            icon: Icon(Icons.remove_rounded, size: iconSize),
          ),
          Text(
            '$value',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          IconButton(
            tooltip: s.t('increase'),
            onPressed: max == null || value < max!
                ? () => onChange(value + 1)
                : null,
            constraints: BoxConstraints.tightFor(width: size, height: size),
            padding: EdgeInsets.zero,
            icon: Icon(Icons.add_rounded, size: iconSize),
          ),
        ],
      ),
    );
  }
}

class _GiftOptions extends StatelessWidget {
  const _GiftOptions({
    required this.giftWrap,
    required this.controller,
    required this.onChanged,
  });

  final bool giftWrap;
  final TextEditingController controller;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.mail_outline_rounded,
                  color: AppColors.forest,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('giftCardFree'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.t('free'),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: giftWrap,
              onChanged: onChanged,
              title: Text(s.t('giftWrap')),
            ),
            const SizedBox(height: 6),
            AppTextField(
              label: s.t('writeMessage'),
              hint: s.t('giftMessageHint'),
              controller: controller,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.priceDelta,
    required this.selected,
    required this.onTap,
    required this.includedLabel,
  });

  final String label;
  final double priceDelta;
  final bool selected;
  final VoidCallback onTap;
  final String includedLabel;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final detail = priceDelta > 0 ? '+${s.money(priceDelta)}' : includedLabel;
    return Material(
      color: selected
          ? AppColors.secondaryContainer.withValues(alpha: 0.45)
          : AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.forest : AppColors.sand,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                size: 17,
                color: selected ? AppColors.forest : context.mutedText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: priceDelta > 0
                            ? AppColors.forest
                            : context.mutedText,
                        fontSize: 10,
                      ),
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
}

class _CustomizationSection extends StatelessWidget {
  const _CustomizationSection({
    required this.customization,
    required this.isArabic,
    required this.selectedOptionIds,
    required this.flowerQuantities,
    required this.addonQuantities,
    required this.onOptionChanged,
    required this.onFlowerChanged,
    required this.onAddonChanged,
    this.enabled = true,
  });

  final ProductCustomizationEntity customization;
  final bool isArabic;
  final Set<String> selectedOptionIds;
  final Map<String, int> flowerQuantities;
  final Map<String, int> addonQuantities;
  final void Function(String optionId, bool selected) onOptionChanged;
  final void Function(String flowerTypeId, int quantity) onFlowerChanged;
  final void Function(String addonVariantId, int quantity) onAddonChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (!enabled || customization.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final group in customization.groups)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          size: 18,
                          color: context.accentText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            group.name(isArabic),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (group.isRequired)
                          Text('*', style: TextStyle(color: AppColors.danger)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth >= 520
                            ? (constraints.maxWidth - 10) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: group.options.map((option) {
                            final selected = selectedOptionIds.contains(
                              option.id,
                            );
                            return SizedBox(
                              width: width,
                              child: _OptionTile(
                                label: option.name(isArabic),
                                priceDelta: option.priceDeltaEgp,
                                selected: selected,
                                includedLabel: s.t('included'),
                                onTap: () {
                                  final selectedCount = group.options
                                      .where(
                                        (item) =>
                                            selectedOptionIds.contains(item.id),
                                      )
                                      .length;
                                  if (!selected &&
                                      group.maxSelections > 0 &&
                                      selectedCount >= group.maxSelections) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${s.t('maxSelections')}: ${group.maxSelections}',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  onOptionChanged(option.id, !selected);
                                },
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (customization.flowers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.eco_outlined,
                          size: 18,
                          color: context.accentText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.t('composition'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    for (final flower in customization.flowers) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              flower.name(isArabic).isEmpty
                                  ? s.t('flowers')
                                  : flower.name(isArabic),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          _QuantityStepper(
                            min: flower.minQuantity,
                            max: flower.maxQuantity > 0
                                ? flower.maxQuantity
                                : null,
                            value: flowerQuantities[flower.flowerTypeId] ?? 0,
                            onChange: (value) =>
                                onFlowerChanged(flower.flowerTypeId, value),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (customization.addons.isNotEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.card_giftcard_outlined,
                        size: 18,
                        color: context.accentText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t('addOnsTitle'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.t('addOnsSubtitle'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  for (final addon in customization.addons) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                addon.name(isArabic).isEmpty
                                    ? s.t('addons')
                                    : addon.name(isArabic),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (addon.priceEgp > 0)
                                Text(
                                  '+${s.money(addon.priceEgp)}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: context.accentText),
                                ),
                            ],
                          ),
                        ),
                        _QuantityStepper(
                          min: 0,
                          max: addon.maxQuantity,
                          value: addonQuantities[addon.addonVariantId] ?? 0,
                          onChange: (value) {
                            if (value > addon.maxQuantity) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${s.t('maxQuantity')}: ${addon.maxQuantity}',
                                  ),
                                ),
                              );
                              return;
                            }
                            onAddonChanged(addon.addonVariantId, value);
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.onAdd,
    required this.enabled,
    required this.total,
    required this.quantity,
    required this.onQuantityChanged,
    this.maxQuantity,
  });

  final VoidCallback onAdd;
  final bool enabled;
  final double total;
  final int quantity;
  final int? maxQuantity;
  final ValueChanged<int> onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: context.elevatedSurface,
        boxShadow: [
          BoxShadow(
            color: context.chromeShadow,
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          _QuantityStepper(
            value: quantity,
            max: maxQuantity,
            onChange: onQuantityChanged,
            compact: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    s.money(total),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  s.t('includesTax'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 10, color: context.mutedText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: enabled ? onAdd : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.white,
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.shopping_bag_outlined, size: 18),
            label: Text(s.t('addToCart'), style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
