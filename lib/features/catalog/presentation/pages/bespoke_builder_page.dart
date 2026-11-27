import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/responsive_grid.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_customization.dart';
import '../cubit/product_details_cubit.dart';
import '../cubit/product_details_state.dart';
import '../cubit/product_listing_cubit.dart';
import '../cubit/product_listing_state.dart';

class BespokeBuilderPage extends StatelessWidget {
  const BespokeBuilderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => di.sl<ProductListingCubit>()..load()),
        BlocProvider(create: (_) => di.sl<ProductDetailsCubit>()),
      ],
      child: const _BespokeBuilderView(),
    );
  }
}

class _BespokeBuilderView extends StatefulWidget {
  const _BespokeBuilderView();

  @override
  State<_BespokeBuilderView> createState() => _BespokeBuilderViewState();
}

class _BespokeBuilderViewState extends State<_BespokeBuilderView> {
  String? _selectedProductId;
  final Set<String> _selectedOptions = {};
  final Map<String, int> _flowerQuantities = {};
  final Map<String, int> _addonQuantities = {};
  final _giftMessage = TextEditingController();
  bool _giftWrap = false;
  bool _saving = false;

  @override
  void dispose() {
    _giftMessage.dispose();
    super.dispose();
  }

  void _selectBase(ProductEntity product) {
    setState(() {
      _selectedProductId = product.id;
      _selectedOptions.clear();
      _flowerQuantities.clear();
      _addonQuantities.clear();
      _giftMessage.clear();
      _giftWrap = false;
    });
    context.read<ProductDetailsCubit>().load(product.id);
  }

  void _changeBase() {
    setState(() {
      _selectedProductId = null;
      _selectedOptions.clear();
      _flowerQuantities.clear();
      _addonQuantities.clear();
      _giftMessage.clear();
      _giftWrap = false;
    });
  }

  int _flowerQuantity(FlowerOptionEntity flower) =>
      _flowerQuantities[flower.flowerTypeId] ?? flower.minQuantity;

  double _total(ProductEntity product, ProductCustomizationEntity options) {
    var total = product.effectivePrice;
    for (final group in options.groups) {
      for (final option in group.options) {
        if (_selectedOptions.contains(option.id)) {
          total += option.priceDeltaEgp;
        }
      }
    }
    for (final flower in options.flowers) {
      total += flower.unitPriceEgp * _flowerQuantity(flower);
    }
    for (final addon in options.addons) {
      total += addon.priceEgp * (_addonQuantities[addon.addonVariantId] ?? 0);
    }
    return total;
  }

  bool _validate(ProductCustomizationEntity options) {
    final strings = AppStrings.read(context);
    for (final group in options.groups) {
      final requiredCount = group.minSelections > 0
          ? group.minSelections
          : (group.isRequired ? 1 : 0);
      final count = group.options
          .where((option) => _selectedOptions.contains(option.id))
          .length;
      if (count < requiredCount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${strings.t('validationError')}: ${group.name(strings.isArabic)}',
            ),
          ),
        );
        return false;
      }
    }
    for (final flower in options.flowers) {
      final quantity = _flowerQuantity(flower);
      if (quantity < flower.minQuantity ||
          (flower.maxQuantity > 0 && quantity > flower.maxQuantity)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${flower.name(strings.isArabic)}: ${strings.t('validationError')}',
            ),
          ),
        );
        return false;
      }
    }
    return true;
  }

  Future<void> _addToCart(
    ProductEntity product,
    ProductCustomizationEntity options,
  ) async {
    final strings = AppStrings.read(context);
    if (!di.sl<AuthCubit>().state.isAuthenticated) {
      goToLogin(context);
      return;
    }
    if (!product.inStock) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.t('outOfStock'))));
      return;
    }
    if (!_validate(options)) return;

    setState(() => _saving = true);
    final success = await di.sl<CartCubit>().add(
      productId: product.id,
      variantId: product.variantId.isEmpty ? null : product.variantId,
      optionIds: _selectedOptions.isEmpty ? null : _selectedOptions.toList(),
      flowers: {
        for (final flower in options.flowers)
          if (_flowerQuantity(flower) > 0)
            flower.flowerTypeId: _flowerQuantity(flower),
      },
      addons: {
        for (final addon in options.addons)
          if ((_addonQuantities[addon.addonVariantId] ?? 0) > 0)
            addon.addonVariantId: _addonQuantities[addon.addonVariantId]!,
      },
      giftWrap: _giftWrap,
      giftMessage: _giftMessage.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      context.go('/cart');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            di.sl<CartCubit>().state.message ?? strings.t('errorGeneric'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<ProductListingCubit, ProductListingState>(
      builder: (context, listing) {
        if (listing.status == ListingStatus.initial ||
            listing.status == ListingStatus.loading) {
          return Scaffold(
            appBar: AppBar(title: Text(s.t('bespokeBuilder'))),
            body: const LoadingView(),
          );
        }
        if (listing.status == ListingStatus.failure) {
          return Scaffold(
            appBar: AppBar(title: Text(s.t('bespokeBuilder'))),
            body: ErrorView(
              message: listing.message ?? s.t('errorGeneric'),
              onRetry: () => context.read<ProductListingCubit>().refresh(),
            ),
          );
        }

        final products = listing.products
            .where((product) => product.allowCustomization)
            .toList();
        final product = products
            .where((item) => item.id == _selectedProductId)
            .firstOrNull;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.t('bespokeBuilder')),
            actions: [
              if (product != null)
                TextButton.icon(
                  onPressed: _changeBase,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(s.t('changeBouquet')),
                ),
            ],
          ),
          body: product == null
              ? _baseSelection(context, products)
              : BlocBuilder<ProductDetailsCubit, ProductDetailsState>(
                  builder: (context, details) {
                    if (details.status == DetailsStatus.initial ||
                        details.status == DetailsStatus.loading) {
                      return const LoadingView();
                    }
                    if (details.status == DetailsStatus.failure ||
                        details.product == null) {
                      return ErrorView(
                        message: details.message ?? s.t('errorGeneric'),
                        onRetry: () => context.read<ProductDetailsCubit>().load(
                          product.id,
                        ),
                      );
                    }
                    return _customizationBuilder(
                      details.product!,
                      details.customization,
                      s,
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _baseSelection(BuildContext context, List<ProductEntity> products) {
    final strings = AppStrings.of(context);
    if (products.isEmpty) {
      return EmptyView(
        title: strings.t('noCustomizableProducts'),
        subtitle: strings.t('noProducts'),
        icon: Icons.local_florist_outlined,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Text(
            strings.t('bespokeBuilderSubtitle'),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.muted),
          ),
        ),
        Expanded(
          child: ResponsiveGridView(
            itemCount: products.length,
            maxCardWidth: 360,
            itemHeight: 310,
            spacing: 14,
            itemBuilder: (context, index) => _BaseBouquetCard(
              product: products[index],
              onTap: () => _selectBase(products[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _customizationBuilder(
    ProductEntity product,
    ProductCustomizationEntity options,
    AppStrings strings,
  ) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 20),
            children: [
              _BuilderProgress(
                title: strings.t('bespokeBuilderSubtitle'),
                steps: [
                  strings.t('chooseBouquet'),
                  strings.t('customization'),
                  strings.t('flowers'),
                  strings.t('giftWrap'),
                  strings.t('addons'),
                ],
                currentStep: 1,
              ),
              const SizedBox(height: 14),
              _BuilderSection(
                number: 1,
                title: strings.t('chooseBouquet'),
                subtitle: strings.t('productInformation'),
                child: _SelectedBouquetCard(product: product),
              ),
              const SizedBox(height: 14),
              if (options.groups.isNotEmpty)
                _BuilderSection(
                  number: 2,
                  title: strings.t('customization'),
                  subtitle: strings.t('chooseProductOptions'),
                  child: Column(
                    children: options.groups.map((group) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _OptionGroupSelector(
                          group: group,
                          isArabic: strings.isArabic,
                          selectedOptions: _selectedOptions,
                          onChanged: (optionId, selected) {
                            final exclusive =
                                group.selectionType.toLowerCase() == 'single' ||
                                group.maxSelections == 1;
                            if (selected &&
                                !exclusive &&
                                group.maxSelections > 0 &&
                                group.options
                                        .where(
                                          (option) => _selectedOptions.contains(
                                            option.id,
                                          ),
                                        )
                                        .length >=
                                    group.maxSelections) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${strings.t('maximum')}: ${group.maxSelections}',
                                  ),
                                ),
                              );
                              return;
                            }
                            setState(() {
                              if (!selected) {
                                _selectedOptions.remove(optionId);
                                return;
                              }
                              if (exclusive) {
                                for (final option in group.options) {
                                  _selectedOptions.remove(option.id);
                                }
                              }
                              _selectedOptions.add(optionId);
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              if (options.flowers.isNotEmpty) ...[
                const SizedBox(height: 12),
                _BuilderSection(
                  number: 3,
                  title: strings.t('flowers'),
                  subtitle: strings.t('selectFlowerQuantities'),
                  child: Column(
                    children: options.flowers.map((flower) {
                      return _BuilderQuantityRow(
                        imageUrl: flower.imageUrl,
                        title: flower.name(strings.isArabic).isEmpty
                            ? strings.t('flowers')
                            : flower.name(strings.isArabic),
                        subtitle:
                            '${strings.money(flower.unitPriceEgp)} · ${strings.t('each')}',
                        value: _flowerQuantity(flower),
                        min: flower.minQuantity,
                        max: flower.maxQuantity > 0 ? flower.maxQuantity : null,
                        onChanged: (quantity) {
                          setState(() {
                            if (quantity == flower.minQuantity) {
                              _flowerQuantities.remove(flower.flowerTypeId);
                            } else {
                              _flowerQuantities[flower.flowerTypeId] = quantity;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _BuilderSection(
                number: 4,
                title: strings.t('giftWrap'),
                subtitle: strings.t('giftMessage'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(strings.t('giftWrap')),
                      value: _giftWrap,
                      onChanged: (value) => setState(() => _giftWrap = value),
                    ),
                    TextField(
                      controller: _giftMessage,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: strings.t('giftMessage'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              if (options.addons.isNotEmpty) ...[
                const SizedBox(height: 12),
                _BuilderSection(
                  number: 5,
                  title: strings.t('addons'),
                  subtitle: strings.t('optionalAddons'),
                  child: Column(
                    children: options.addons.map((addon) {
                      return _BuilderQuantityRow(
                        title: addon.name(strings.isArabic).isEmpty
                            ? strings.t('addons')
                            : addon.name(strings.isArabic),
                        subtitle: strings.money(addon.priceEgp),
                        value: _addonQuantities[addon.addonVariantId] ?? 0,
                        min: 0,
                        max: addon.maxQuantity,
                        onChanged: (quantity) {
                          setState(() {
                            if (quantity == 0) {
                              _addonQuantities.remove(addon.addonVariantId);
                            } else {
                              _addonQuantities[addon.addonVariantId] = quantity;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
        _BuilderBottomBar(
          total: _total(product, options),
          isSaving: _saving,
          onAdd: () => _addToCart(product, options),
        ),
      ],
    );
  }
}

class _BaseBouquetCard extends StatelessWidget {
  const _BaseBouquetCard({required this.product, required this.onTap});

  final ProductEntity product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppImage(
              url: product.coverImage ?? '',
              width: double.infinity,
              height: 170,
              borderRadius: 18,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name(s.isArabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description(s.isArabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.money(product.effectivePrice),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: AppColors.sage),
                          ),
                        ),
                        Text(
                          s.t('customizeBouquet'),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.tune_rounded, size: 18),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuilderProgress extends StatelessWidget {
  const _BuilderProgress({
    required this.title,
    required this.steps,
    required this.currentStep,
  });

  final String title;
  final List<String> steps;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (currentStep + 1) / steps.length,
              minHeight: 5,
              borderRadius: BorderRadius.circular(8),
              color: AppColors.forest,
              backgroundColor: AppColors.sage.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < steps.length; index++)
                  Chip(
                    avatar: CircleAvatar(
                      backgroundColor: index <= currentStep
                          ? AppColors.forest
                          : AppColors.sage.withValues(alpha: 0.25),
                      foregroundColor: index <= currentStep
                          ? Colors.white
                          : AppColors.forest,
                      child: Text('${index + 1}'),
                    ),
                    label: Text(steps[index]),
                    backgroundColor: index == currentStep
                        ? AppColors.secondaryContainer
                        : null,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedBouquetCard extends StatelessWidget {
  const _SelectedBouquetCard({required this.product});

  final ProductEntity product;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            AppImage(
              url: product.coverImage ?? '',
              width: 76,
              height: 76,
              borderRadius: 12,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name(strings.isArabic),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.money(product.effectivePrice),
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: AppColors.forest),
                  ),
                ],
              ),
            ),
            const Icon(Icons.check_circle, color: AppColors.forest),
          ],
        ),
      ),
    );
  }
}

class _BuilderSection extends StatelessWidget {
  const _BuilderSection({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final int number;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  child: Text('$number'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _OptionGroupSelector extends StatelessWidget {
  const _OptionGroupSelector({
    required this.group,
    required this.isArabic,
    required this.selectedOptions,
    required this.onChanged,
  });

  final ProductOptionGroupEntity group;
  final bool isArabic;
  final Set<String> selectedOptions;
  final void Function(String optionId, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${group.name(isArabic)}${group.isRequired ? ' *' : ''}',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (group.minSelections > 0 || group.maxSelections > 0) ...[
          const SizedBox(height: 3),
          Text(
            [
              if (group.minSelections > 0)
                '${strings.t('minimum')}: ${group.minSelections}',
              if (group.maxSelections > 0)
                '${strings.t('maximum')}: ${group.maxSelections}',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: group.options.map((option) {
            return FilterChip(
              selected: selectedOptions.contains(option.id),
              label: Text(
                option.priceDeltaEgp > 0
                    ? '${option.name(isArabic)} (+${strings.money(option.priceDeltaEgp)})'
                    : option.name(isArabic),
              ),
              onSelected: (value) => onChanged(option.id, value),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BuilderQuantityRow extends StatelessWidget {
  const _BuilderQuantityRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.imageUrl,
  });

  final String title;
  final String subtitle;
  final int value;
  final int min;
  final int? max;
  final ValueChanged<int> onChanged;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty) ...[
            AppImage(url: imageUrl!, width: 48, height: 48, borderRadius: 10),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value <= min ? null : () => onChanged(value - 1),
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: AppStrings.of(context).t('decrease'),
          ),
          Text('$value', style: theme.textTheme.titleSmall),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: max != null && value >= max!
                ? null
                : () => onChanged(value + 1),
            icon: const Icon(Icons.add_circle_outline),
            tooltip: AppStrings.of(context).t('increase'),
          ),
        ],
      ),
    );
  }
}

class _BuilderBottomBar extends StatelessWidget {
  const _BuilderBottomBar({
    required this.total,
    required this.isSaving,
    required this.onAdd,
  });

  final double total;
  final bool isSaving;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return SafeArea(
      top: false,
      child: Material(
        elevation: 8,
        color: Theme.of(context).colorScheme.surface,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.t('total'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      strings.money(total),
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: AppColors.forest),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: isSaving ? null : onAdd,
                icon: isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.shopping_bag_outlined),
                label: Text(strings.t('addToCart')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
