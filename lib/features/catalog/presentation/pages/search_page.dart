import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../cubit/product_listing_cubit.dart';
import '../cubit/product_listing_state.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  // Keep the exact instance we load. Previously initState loaded one factory
  // instance and build() provided a different, unloaded one.
  late final ProductListingCubit _cubit = di.sl<ProductListingCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(clearCategory: true, query: '', sort: ProductSort.featured);
    di.sl<FavoritesCubit>().load();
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
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();
  Timer? _queryDebounce;
  _SearchFilters _filters = const _SearchFilters();
  bool _initializedQuery = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedQuery) return;
    _controller.text = context.read<ProductListingCubit>().state.query;
    _initializedQuery = true;
  }

  @override
  void dispose() {
    _queryDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _search(String value) {
    _queryDebounce?.cancel();
    context.read<ProductListingCubit>().setQuery(value);
  }

  void _scheduleSearch(String value) {
    _queryDebounce?.cancel();
    _queryDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _search(value);
    });
  }

  Future<void> _addToCart(BuildContext context, String id) async {
    final s = AppStrings.read(context);
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      goToLogin(context);
      return;
    }
    final ok = await context.read<CartCubit>().add(productId: id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t(ok ? 'success' : 'errorGeneric'))),
    );
  }

  Future<void> _toggleFavorite(BuildContext context, String id) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      goToLogin(context);
      return;
    }
    await context.read<FavoritesCubit>().toggle(id);
  }

  Future<void> _showFilters(
    BuildContext context,
    List<ProductEntity> products,
  ) async {
    final filters = await showModalBottomSheet<_SearchFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) =>
          _SearchFilterSheet(products: products, initialFilters: _filters),
    );
    if (filters != null && mounted) {
      setState(() => _filters = filters);
    }
  }

  void _clearFilters() {
    setState(() => _filters = const _SearchFilters());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 72,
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
        title: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _scheduleSearch,
            onSubmitted: _search,
            decoration: InputDecoration(
              hintText: s.t('searchHint'),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.t('clear'),
                      onPressed: () {
                        _controller.clear();
                        _search('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Badge(
              isLabelVisible: _filters.activeCount > 0,
              label: Text('${_filters.activeCount}'),
              backgroundColor: AppColors.forest,
              child: IconButton.filled(
                tooltip: s.t('filters'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () {
                  final products = context
                      .read<ProductListingCubit>()
                      .state
                      .products;
                  _showFilters(context, products);
                },
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<ProductListingCubit, ProductListingState>(
        builder: (context, state) {
          if (state.status == ListingStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => context.read<ProductListingCubit>().refresh(),
            );
          }
          if ((state.status == ListingStatus.initial ||
                  state.status == ListingStatus.loading) &&
              state.products.isEmpty) {
            return const LoadingView();
          }

          final products = _filterProducts(state.products, _filters);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.status == ListingStatus.loading)
                const LinearProgressIndicator(minHeight: 2),
              if (_filters.isActive)
                _ActiveSearchFilters(
                  filters: _filters,
                  products: state.products,
                  onClear: _clearFilters,
                ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 10),
                child: Row(
                  children: [
                    Text(
                      s.t('searchResults'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      '${s.t('showResults')} ${products.length} ${s.t('searchResultsCount')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: products.isEmpty
                    ? EmptyView(
                        title: s.t('emptySearch'),
                        subtitle: s.t('emptySearchSubtitle'),
                        icon: Icons.search_off_rounded,
                        actionLabel: _filters.isActive
                            ? s.t('clearFilters')
                            : s.t('clear'),
                        onAction: () {
                          if (_filters.isActive) {
                            _clearFilters();
                          } else {
                            _controller.clear();
                            _search('');
                          }
                        },
                      )
                    : BlocBuilder<FavoritesCubit, FavoritesState>(
                        builder: (context, favorites) => GridView.builder(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            20,
                            4,
                            20,
                            24,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 230,
                                mainAxisExtent: 300,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final product = products[index];
                            return ProductCard(
                              product: product,
                              isFavorite: favorites.isFavorite(product.id),
                              onTap: () =>
                                  context.push('/product/${product.id}'),
                              onFavorite: () =>
                                  _toggleFavorite(context, product.id),
                              onAdd: () => _addToCart(context, product.id),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ActiveSearchFilters extends StatelessWidget {
  const _ActiveSearchFilters({
    required this.filters,
    required this.products,
    required this.onClear,
  });

  final _SearchFilters filters;
  final List<ProductEntity> products;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final category = products
        .where((product) => product.categoryId == filters.categoryId)
        .map((product) => product.categoryName(s.isArabic))
        .firstWhere((name) => name.isNotEmpty, orElse: () => '');

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 0),
      child: Row(
        children: [
          if (category.isNotEmpty)
            _FilterTag(label: category, onDeleted: onClear),
          if (filters.hasPriceRange)
            _FilterTag(
              label:
                  '${s.money(filters.minPrice!)} – ${s.money(filters.maxPrice!)}',
              onDeleted: onClear,
            ),
          if (filters.inStockOnly)
            _FilterTag(label: s.t('inStockOnly'), onDeleted: onClear),
          if (filters.customizableOnly)
            _FilterTag(label: s.t('customizableOnly'), onDeleted: onClear),
          if (filters.sort != ProductSort.featured)
            _FilterTag(
              label: s.t(_sortLabel(filters.sort)),
              onDeleted: onClear,
            ),
          TextButton(onPressed: onClear, child: Text(s.t('clearFilters'))),
        ],
      ),
    );
  }
}

class _FilterTag extends StatelessWidget {
  const _FilterTag({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InputChip(
        label: Text(label),
        onDeleted: onDeleted,
        deleteIcon: const Icon(Icons.close_rounded, size: 16),
      ),
    );
  }
}

class _SearchFilterSheet extends StatefulWidget {
  const _SearchFilterSheet({
    required this.products,
    required this.initialFilters,
  });

  final List<ProductEntity> products;
  final _SearchFilters initialFilters;

  @override
  State<_SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<_SearchFilterSheet> {
  late _SearchFilters _filters;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final prices = widget.products
        .map((product) => product.effectivePrice)
        .where((price) => price.isFinite)
        .toList();
    final minPrice = prices.isEmpty ? 0.0 : prices.reduce(math.min);
    final rawMaxPrice = prices.isEmpty ? 1.0 : prices.reduce(math.max);
    final maxPrice = rawMaxPrice > minPrice ? rawMaxPrice : minPrice + 1;
    final rangeStart = (_filters.minPrice ?? minPrice)
        .clamp(minPrice, maxPrice)
        .toDouble();
    final rangeEnd = (_filters.maxPrice ?? maxPrice)
        .clamp(minPrice, maxPrice)
        .toDouble();
    final rangeValues = rangeStart <= rangeEnd
        ? RangeValues(rangeStart, rangeEnd)
        : RangeValues(minPrice, maxPrice);
    final categories = <String, String>{};
    for (final product in widget.products) {
      final name = product.categoryName(s.isArabic);
      if (product.categoryId.isNotEmpty && name.isNotEmpty) {
        categories[product.categoryId] = name;
      }
    }
    final matchingCount = _filterProducts(widget.products, _filters).length;
    final presets = <(String, double, double)>[
      ('${s.t('under')} ${s.money(500)}', minPrice, math.min(500, maxPrice)),
      (
        '${s.money(500)} – ${s.money(1000)}',
        math.max(minPrice, 500),
        math.min(1000, maxPrice),
      ),
      (
        '${s.money(1000)} – ${s.money(2000)}',
        math.max(minPrice, 1000),
        math.min(2000, maxPrice),
      ),
      ('${s.t('over')} ${s.money(2000)}', math.max(minPrice, 2000), maxPrice),
    ].where((preset) => preset.$2 <= preset.$3).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('filterResults'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _filters = const _SearchFilters()),
                    child: Text(s.t('clear')),
                  ),
                  IconButton(
                    tooltip: s.t('cancel'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 20),
                children: [
                  _FilterSectionTitle(
                    icon: Icons.category_outlined,
                    title: s.t('chooseCategory'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(s.t('all')),
                        selected: _filters.categoryId == null,
                        onSelected: (_) => setState(
                          () =>
                              _filters = _filters.copyWith(clearCategory: true),
                        ),
                      ),
                      ...categories.entries.map(
                        (entry) => ChoiceChip(
                          label: Text(entry.value),
                          selected: _filters.categoryId == entry.key,
                          onSelected: (_) => setState(
                            () => _filters = _filters.copyWith(
                              categoryId: entry.key,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _FilterSectionTitle(
                    icon: Icons.payments_outlined,
                    title: s.t('priceRange'),
                    trailing:
                        '${s.money(rangeValues.start)} – ${s.money(rangeValues.end)}',
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        8,
                        12,
                        8,
                      ),
                      child: Column(
                        children: [
                          RangeSlider(
                            values: rangeValues,
                            min: minPrice,
                            max: maxPrice,
                            divisions: 20,
                            labels: RangeLabels(
                              s.money(rangeValues.start),
                              s.money(rangeValues.end),
                            ),
                            onChanged: prices.isEmpty
                                ? null
                                : (values) => setState(
                                    () => _filters = _filters.copyWith(
                                      minPrice: values.start,
                                      maxPrice: values.end,
                                    ),
                                  ),
                          ),
                          Row(
                            children: [
                              Text(s.money(minPrice)),
                              const Spacer(),
                              Text(s.money(rawMaxPrice)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (presets.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: presets.map((preset) {
                        final selected =
                            _filters.minPrice == preset.$2 &&
                            _filters.maxPrice == preset.$3;
                        return ChoiceChip(
                          label: Text(preset.$1),
                          selected: selected,
                          onSelected: (_) => setState(
                            () => _filters = _filters.copyWith(
                              minPrice: preset.$2,
                              maxPrice: preset.$3,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 22),
                  _FilterSectionTitle(
                    icon: Icons.local_shipping_outlined,
                    title: s.t('availability'),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _filters.inStockOnly,
                          onChanged: (value) => setState(
                            () => _filters = _filters.copyWith(
                              inStockOnly: value,
                            ),
                          ),
                          title: Text(s.t('inStockOnly')),
                          secondary: const Icon(Icons.inventory_2_outlined),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        SwitchListTile(
                          value: _filters.customizableOnly,
                          onChanged: (value) => setState(
                            () => _filters = _filters.copyWith(
                              customizableOnly: value,
                            ),
                          ),
                          title: Text(s.t('customizableOnly')),
                          secondary: const Icon(Icons.auto_awesome_outlined),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _FilterSectionTitle(
                    icon: Icons.sort_rounded,
                    title: s.t('sort'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ProductSort.values.map((sort) {
                      return ChoiceChip(
                        label: Text(s.t(_sortLabel(sort))),
                        selected: _filters.sort == sort,
                        onSelected: (_) => setState(
                          () => _filters = _filters.copyWith(sort: sort),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          setState(() => _filters = const _SearchFilters()),
                      child: Text(s.t('clearFilters')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(context, _filters),
                      icon: const Icon(Icons.done_rounded),
                      label: Text('${s.t('apply')} ($matchingCount)'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  const _FilterSectionTitle({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.accentText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (trailing != null)
          Text(trailing!, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _SearchFilters {
  const _SearchFilters({
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.inStockOnly = false,
    this.customizableOnly = false,
    this.sort = ProductSort.featured,
  });

  final String? categoryId;
  final double? minPrice;
  final double? maxPrice;
  final bool inStockOnly;
  final bool customizableOnly;
  final ProductSort sort;

  bool get hasPriceRange => minPrice != null && maxPrice != null;
  bool get isActive =>
      categoryId != null ||
      hasPriceRange ||
      inStockOnly ||
      customizableOnly ||
      sort != ProductSort.featured;
  int get activeCount =>
      (categoryId != null ? 1 : 0) +
      (hasPriceRange ? 1 : 0) +
      (inStockOnly ? 1 : 0) +
      (customizableOnly ? 1 : 0) +
      (sort != ProductSort.featured ? 1 : 0);

  _SearchFilters copyWith({
    String? categoryId,
    bool clearCategory = false,
    double? minPrice,
    double? maxPrice,
    bool clearPrice = false,
    bool? inStockOnly,
    bool? customizableOnly,
    ProductSort? sort,
  }) {
    return _SearchFilters(
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
      inStockOnly: inStockOnly ?? this.inStockOnly,
      customizableOnly: customizableOnly ?? this.customizableOnly,
      sort: sort ?? this.sort,
    );
  }
}

List<ProductEntity> _filterProducts(
  List<ProductEntity> products,
  _SearchFilters filters,
) {
  final result = products.where((product) {
    if (filters.categoryId != null &&
        product.categoryId != filters.categoryId) {
      return false;
    }
    if (filters.hasPriceRange &&
        (product.effectivePrice < filters.minPrice! ||
            product.effectivePrice > filters.maxPrice!)) {
      return false;
    }
    if (filters.inStockOnly && !product.inStock) return false;
    if (filters.customizableOnly && !product.allowCustomization) return false;
    return true;
  }).toList();

  switch (filters.sort) {
    case ProductSort.featured:
      result.sort((a, b) {
        final featured = (b.isFeatured ? 1 : 0) - (a.isFeatured ? 1 : 0);
        return featured != 0 ? featured : a.sortOrder.compareTo(b.sortOrder);
      });
    case ProductSort.newest:
      result.sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    case ProductSort.priceAsc:
      result.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
    case ProductSort.priceDesc:
      result.sort((a, b) => b.effectivePrice.compareTo(a.effectivePrice));
    case ProductSort.rating:
      result.sort((a, b) => b.rating.compareTo(a.rating));
  }

  return result;
}

String _sortLabel(ProductSort sort) => switch (sort) {
  ProductSort.featured => 'bestSellers',
  ProductSort.newest => 'newest',
  ProductSort.priceAsc => 'priceLowHigh',
  ProductSort.priceDesc => 'priceHighLow',
  ProductSort.rating => 'ratingHigh',
};
