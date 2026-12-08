import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/localization/locale_cubit.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/storage_urls.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/cubit/notifications_state.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_content.dart';
import '../../domain/services/store_copy.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../cubit/store_location_cubit.dart';
import '../cubit/store_location_state.dart';
import '../widgets/store_location_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // These Cubits are page-scoped factories. Resolve them once for this page's
  // lifetime: resolving them from build() created a fresh Cubit on every
  // rebuild and re-fired all of its network requests.
  late final HomeCubit _home = di.sl<HomeCubit>();
  late final StoreLocationCubit _storeLocation = di.sl<StoreLocationCubit>();

  @override
  void initState() {
    super.initState();
    _home.load();
    _storeLocation.load();
    di.sl<FavoritesCubit>().load();
    di.sl<CartCubit>().load();
    di.sl<NotificationsCubit>().subscribe();
  }

  @override
  void dispose() {
    _home.close();
    _storeLocation.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _home),
        BlocProvider.value(value: di.sl<FavoritesCubit>()),
        BlocProvider.value(value: di.sl<CartCubit>()),
        BlocProvider.value(value: di.sl<NotificationsCubit>()),
        BlocProvider.value(value: _storeLocation),
      ],
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  Future<void> _addToCart(BuildContext context, String productId) async {
    final auth = context.read<AuthCubit>().state;
    final s = AppStrings.read(context);
    if (!auth.isAuthenticated) {
      goToLogin(context);
      return;
    }
    final ok = await context.read<CartCubit>().add(productId: productId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.t(ok ? 'success' : 'errorGeneric')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleFavorite(BuildContext context, String productId) async {
    final auth = context.read<AuthCubit>().state;
    if (!auth.isAuthenticated) {
      goToLogin(context);
      return;
    }
    await context.read<FavoritesCubit>().toggle(productId);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return ColoredBox(
      // Matches the active theme: cream in light, canvas in dark.
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state.status == HomeStatus.loading ||
                state.status == HomeStatus.initial) {
              return const LoadingView();
            }
            if (state.status == HomeStatus.failure) {
              return ErrorView(
                message: state.message ?? s.t('errorGeneric'),
                onRetry: () => context.read<HomeCubit>().load(),
              );
            }
            final products = _topSellerProducts(state);
            final content = state.content;
            return RefreshIndicator(
              onRefresh: () => context.read<HomeCubit>().load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 28),
                children: [
                  const _HomeHeader(),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
                    child: _SearchRow(
                      onTap: () => context.go('/search'),
                      onFilter: () => context.go('/shop'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _HeroSection(
                      products: state.featured,
                      content: content['home_hero'],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _CategoryPills(
                    categories: state.categories,
                    onAll: () => context.go('/shop'),
                    onBespoke: () => context.push(AppRoutes.bespokeBuilder),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _BespokeBanner(
                      onTap: () => context.push(AppRoutes.bespokeBuilder),
                      content: content['home_bespoke'],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SectionHeader(
                      title: s.t('topSellersTitle'),
                      onSeeAll: () => context.go('/shop'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (products.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(s.t('noProducts')),
                    )
                  else
                    BlocBuilder<FavoritesCubit, FavoritesState>(
                      builder: (context, favorites) => _ProductGrid(
                        products: products,
                        content: content['gift_card'],
                        isFavorite: favorites.isFavorite,
                        onTap: (product) =>
                            context.push('/product/${product.id}'),
                        onFavorite: (product) =>
                            _toggleFavorite(context, product.id),
                        onAdd: (product) => _addToCart(context, product.id),
                      ),
                    ),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_outlined,
                          size: 18,
                          color: AppColors.forest,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.t('specialOccasions'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _OccasionsGrid(
                      onTap: (label) =>
                          context.go(_occasionPath(label, state.categories)),
                    ),
                  ),
                  _CustomContentSection(
                    items: content.values
                        .where((item) => item.key.startsWith('custom_'))
                        .toList()
                      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
                  ),
                  const _StoreLocationEntry(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<ProductEntity> _topSellerProducts(HomeState state) {
    final seen = <String>{};
    final products = <ProductEntity>[];
    for (final product in [...state.featured, ...state.newArrivals]) {
      if (seen.add(product.id)) products.add(product);
      if (products.length == 3) break;
    }
    return products;
  }

  String _occasionPath(String label, List<CategoryEntity> categories) {
    for (final category in categories) {
      final name = '${category.nameAr} ${category.nameEn}'.toLowerCase();
      if (name.contains('occasion') || name.contains('مناسبات')) {
        return '/shop?category=${category.id}';
      }
    }
    return '/shop';
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.push('/addresses'),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 8, 4),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.t('deliverToPrefix'),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted, fontSize: 11),
                      ),
                      Text(
                        s.t('defaultDeliveryArea'),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => context.read<LocaleCubit>().toggleLanguage(),
            child: Text(
              s.isArabic ? 'EN' : 'العربية',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, notifications) => IconButton(
              tooltip: s.t('notifications'),
              onPressed: () => context.push('/notifications'),
              icon: Badge(
                isLabelVisible: notifications.unreadCount > 0,
                label: Text('${notifications.unreadCount}'),
                backgroundColor: AppColors.danger,
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ),
          IconButton(
            tooltip: s.t('myAccount'),
            onPressed: () => context.go('/profile'),
            icon: const CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.forest,
              child: Icon(
                Icons.person_outline_rounded,
                size: 19,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.onTap, required this.onFilter});

  final VoidCallback onTap;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: Material(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('searchHint'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: context.mutedText),
                      ),
                    ),
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.forestDark,
                      size: 21,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: s.t('filters'),
          onPressed: onFilter,
          icon: const Icon(Icons.tune_rounded),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceLow,
            foregroundColor: AppColors.forestDark,
            minimumSize: const Size(48, 48),
          ),
        ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.products, this.content});

  final List<ProductEntity> products;
  final StoreContentEntity? content;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final image = (content?.imagePath.trim().isNotEmpty ?? false)
        ? content!.imagePath
        : (products.isNotEmpty ? products.first.coverImage ?? '' : '');
    final title = content?.title(s.isArabic) ?? '';
    final body = content?.body(s.isArabic) ?? '';
    final cta = content?.ctaLabel(s.isArabic) ?? '';
    final route = content?.ctaRoute.isNotEmpty == true
        ? content!.ctaRoute
        : '/shop';
    return Container(
      height: 288,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: AppColors.forestDark,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          image.isEmpty
              ? AppImage(
                  url: '',
                  fallbackAsset: AppConstants.whiteRoseBouquetAsset,
                )
              : AppImage(
                  url: StorageUrls.publicUrl(image) ?? image,
                  fallbackAsset: AppConstants.whiteRoseBouquetAsset,
                ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x331B3024), Color(0xE61B3024)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.15, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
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
                        s.t('seasonalCollectionBadge'),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forestDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  title.isEmpty ? s.t('springGardenTitle') : title,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body.isEmpty ? s.t('springGardenBody') : body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.86),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 168,
                  child: FilledButton.icon(
                    onPressed: () => context.go(route),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.forestDark,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    icon: Icon(DirectionalIcons.forward(context), size: 17),
                    label: Text(cta.isEmpty ? s.t('shopCollection') : cta),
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

class _CategoryPills extends StatelessWidget {
  const _CategoryPills({
    required this.categories,
    required this.onAll,
    required this.onBespoke,
  });

  final List<CategoryEntity> categories;
  final VoidCallback onAll;
  final VoidCallback onBespoke;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pills = <(String, IconData?, VoidCallback, bool)>[
      (s.t('all'), Icons.grid_view_rounded, onAll, true),
      (
        s.t('luxuryBouquets'),
        Icons.local_florist_outlined,
        () => context.go('/shop'),
        false,
      ),
      (s.t('bespokeArrangement'), Icons.spa_outlined, onBespoke, false),
      (s.t('newArrivalsShort'), null, () => context.go('/shop'), false),
      (
        s.t('singleFlowers'),
        Icons.filter_vintage_outlined,
        () => context.go('/shop'),
        false,
      ),
      (
        s.t('vasesAndPlants'),
        Icons.yard_outlined,
        () => context.go('/shop'),
        false,
      ),
      (
        s.t('giftsAndOccasions'),
        Icons.card_giftcard_outlined,
        () => context.go('/shop'),
        false,
      ),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: pills.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final pill = pills[index];
          return ActionChip(
            onPressed: pill.$3,
            avatar: pill.$2 == null ? null : Icon(pill.$2, size: 15),
            label: Text(pill.$1),
            backgroundColor: pill.$4 ? AppColors.forest : AppColors.surfaceLow,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: pill.$4 ? AppColors.white : AppColors.ink,
            ),
            iconTheme: IconThemeData(
              color: pill.$4 ? AppColors.white : AppColors.forest,
            ),
            side: BorderSide.none,
            shape: const StadiumBorder(),
          );
        },
      ),
    );
  }
}

class _BespokeBanner extends StatelessWidget {
  const _BespokeBanner({required this.onTap, this.content});

  final VoidCallback onTap;
  final StoreContentEntity? content;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F1E5), Color(0xFFD1E9D5)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  width: 74,
                  height: 74,
                  child: (content?.imagePath.trim().isNotEmpty ?? false)
                      ? AppImage(
                          url: StorageUrls.publicUrl(content!.imagePath) ?? '',
                          width: 74,
                          height: 74,
                        )
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.spa_outlined,
                              color: AppColors.forestDark,
                              size: 34,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content?.title(s.isArabic).isNotEmpty == true
                          ? content!.title(s.isArabic)
                          : s.t('stylingWorkshop'),
                      // The banner keeps its approved light-green gradient in
                      // both themes, so the copy must stay dark to remain
                      // readable in dark mode.
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      content?.body(s.isArabic).isNotEmpty == true
                          ? content!.body(s.isArabic)
                          : s.t('stylingWorkshopBody'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.forestDark.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: onTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.white,
                        minimumSize: const Size(0, 38),
                      ),
                      icon: Icon(DirectionalIcons.forward(context), size: 16),
                      label: Text(
                        content?.ctaLabel(s.isArabic).isNotEmpty == true
                            ? content!.ctaLabel(s.isArabic)
                            : s.t('startCustomizing'),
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

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({
    required this.products,
    this.content,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
    required this.onAdd,
  });

  final List<ProductEntity> products;
  final StoreContentEntity? content;
  final bool Function(String) isFavorite;
  final ValueChanged<ProductEntity> onTap;
  final ValueChanged<ProductEntity> onFavorite;
  final ValueChanged<ProductEntity> onAdd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 40;
        final columns = width >= 1000
            ? 4
            : width >= 680
            ? 3
            : 2;
        final gap = 12.0;
        final cardWidth = (width - gap * (columns - 1)) / columns;
        final items = <Widget>[
          ...products.map(
            (product) => SizedBox(
              width: cardWidth,
              height: 300,
              child: ProductCard(
                product: product,
                isFavorite: isFavorite(product.id),
                onTap: () => onTap(product),
                onFavorite: () => onFavorite(product),
                onAdd: () => onAdd(product),
              ),
            ),
          ),
          SizedBox(
            width: cardWidth,
            height: 300,
            child: _GiftCardTile(content: content),
          ),
        ];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(spacing: gap, runSpacing: gap, children: items),
        );
      },
    );
  }
}

class _GiftCardTile extends StatelessWidget {
  const _GiftCardTile({this.content});

  final StoreContentEntity? content;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.forestDark,
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1F3427), Color(0xFF354B3D)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            color: AppColors.secondaryContainer,
            size: 26,
          ),
          const Spacer(),
          Text(
            content?.title(s.isArabic).isNotEmpty == true
                ? content!.title(s.isArabic)
                : s.t('complimentaryGiftCard'),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            content?.body(s.isArabic).isNotEmpty == true
                ? content!.body(s.isArabic)
                : s.t('complimentaryGiftCardBody'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.white.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }
}

class _OccasionsGrid extends StatelessWidget {
  const _OccasionsGrid({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final copy = di.sl.isRegistered<StoreCopy>() ? di.sl<StoreCopy>() : null;
    String label(String key, String fallback) =>
        copy?.text(key, fallback, isArabic: s.isArabic) ?? fallback;
    final items = <(String, IconData, Color)>[
      (
        label('occasion_birthdays', s.t('birthdays')),
        Icons.cake_outlined,
        AppColors.rose
      ),
      (
        label('occasion_love_and_romance', s.t('loveAndRomance')),
        Icons.favorite_border_rounded,
        AppColors.blush
      ),
      (
        label('occasion_new_baby', s.t('newBabyCongrats')),
        Icons.child_care_outlined,
        AppColors.secondaryContainer,
      ),
      (
        label('occasion_apology', s.t('apologyAndThanks')),
        Icons.sentiment_satisfied_alt_outlined,
        AppColors.surfaceContainer,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: Material(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => onTap(item.$1),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.$3,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.$2,
                            size: 18,
                            color: AppColors.forestDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: AppColors.ink),
                          ),
                        ),
                        Icon(
                          DirectionalIcons.forward(context),
                          size: 14,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

/// Elements the owner adds from the Content Studio. They use the same block
/// shape as every other editable section, so nothing is hard-coded here and
/// inactive blocks are already filtered out by the repository.
class _CustomContentSection extends StatelessWidget {
  const _CustomContentSection({required this.items});

  final List<StoreContentEntity> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final s = AppStrings.read(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 26),
          ...items.map((item) {
            final title = item.title(s.isArabic);
            final body = item.body(s.isArabic);
            final cta = item.ctaLabel(s.isArabic);
            final route = item.ctaRoute;
            final image = StorageUrls.publicUrl(item.imagePath);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (image != null)
                        LayoutBuilder(
                          builder: (context, constraints) => ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: AppImage(
                              url: image,
                              width: constraints.maxWidth,
                              height: 170,
                            ),
                          ),
                        ),
                      if (image != null && (title.isNotEmpty || body.isNotEmpty))
                        const SizedBox(height: 14),
                      if (title.isNotEmpty)
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(body, style: theme.textTheme.bodyMedium),
                      ],
                      if (cta.isNotEmpty && route.startsWith('/')) ...[
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () {
                            try {
                              context.go(route);
                            } catch (_) {
                              // An owner can mistype a route; never crash the
                              // storefront because of one bad CTA.
                            }
                          },
                          icon: Icon(DirectionalIcons.forward(context), size: 17),
                          label: Text(cta),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Compact "visit us" entry at the end of the feed. It stays hidden until the
/// branch row actually has a location, so the home page never shows an empty
/// promise.
class _StoreLocationEntry extends StatelessWidget {
  const _StoreLocationEntry();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StoreLocationCubit, StoreLocationState>(
      builder: (context, state) {
        final location = state.location;
        if (state.status != StoreLocationStatus.ready || location == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          child: StoreLocationBanner(
            location: location,
            onTap: () => context.push(AppRoutes.storeLocation),
          ),
        );
      },
    );
  }
}
