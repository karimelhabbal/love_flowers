import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/localization/locale_cubit.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/responsive_grid.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_state.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/cubit/notifications_state.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: di.sl<HomeCubit>()..load()),
        BlocProvider.value(value: di.sl<FavoritesCubit>()..load()),
        BlocProvider.value(value: di.sl<CartCubit>()..load()),
        BlocProvider.value(value: di.sl<NotificationsCubit>()..load()),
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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.t('addresses'),
          onPressed: () => context.go('/addresses'),
          icon: const Icon(Icons.location_on_outlined),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.t('appName'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              s.t('deliveryEstimate'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.sageFoliage,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.read<LocaleCubit>().toggleLanguage(),
            child: Text(s.isArabic ? 'EN' : 'عربي'),
          ),
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, notifications) => IconButton(
              tooltip: s.t('notifications'),
              onPressed: () => context.go('/notifications'),
              icon: Badge(
                isLabelVisible: notifications.unreadCount > 0,
                label: Text('${notifications.unreadCount}'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ),
          IconButton(
            tooltip: s.t('myAccount'),
            onPressed: () => context.go('/profile'),
            icon: CircleAvatar(
              radius: 15,
              backgroundColor: AppColors.forest,
              child: const Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: 2),
        ],
      ),
      body: BlocBuilder<HomeCubit, HomeState>(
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
          return RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
              children: [
                _SearchBar(
                  onTap: () => context.go('/search'),
                  onFilter: () => context.go('/shop'),
                ),
                const SizedBox(height: 16),
                _HeroCard(products: state.featured),
                const SizedBox(height: 20),
                _CategoryStrip(categories: state.categories),
                const SizedBox(height: 20),
                _BespokeBuilderBanner(
                  onTap: () => context.push(AppRoutes.bespokeBuilder),
                ),
                const SizedBox(height: 24),
                SectionHeader(
                  title: s.t('bestSellers'),
                  onSeeAll: () => context.go('/shop'),
                ),
                const SizedBox(height: 14),
                state.featured.isEmpty
                    ? Center(child: Text(s.t('noProducts')))
                    : BlocBuilder<FavoritesCubit, FavoritesState>(
                    builder: (context, favorites) => ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: (state.featured.length / 2).ceil(),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, row) {
                        final firstIndex = row * 2;
                        final secondIndex = firstIndex + 1;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ProductCard(
                                product: state.featured[firstIndex],
                                isFavorite: favorites.isFavorite(
                                  state.featured[firstIndex].id,
                                ),
                                onTap: () => context.push(
                                  '/product/${state.featured[firstIndex].id}',
                                ),
                                onFavorite: () => _toggleFavorite(
                                  context,
                                  state.featured[firstIndex].id,
                                ),
                                onAdd: () => _addToCart(
                                  context,
                                  state.featured[firstIndex].id,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: secondIndex < state.featured.length
                                  ? ProductCard(
                                      product: state.featured[secondIndex],
                                      isFavorite: favorites.isFavorite(
                                        state.featured[secondIndex].id,
                                      ),
                                      onTap: () => context.push(
                                        '/product/${state.featured[secondIndex].id}',
                                      ),
                                      onFavorite: () => _toggleFavorite(
                                        context,
                                        state.featured[secondIndex].id,
                                      ),
                                      onAdd: () => _addToCart(
                                        context,
                                        state.featured[secondIndex].id,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 28),
                SectionHeader(
                  title: s.t('newArrivals'),
                  onSeeAll: () => context.go('/shop'),
                ),
                const SizedBox(height: 14),
                state.newArrivals.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text(s.t('noProducts'))),
                      )
                    : BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favorites) => ResponsiveGridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: state.newArrivals.length,
                    itemBuilder: (context, index) {
                      final product = state.newArrivals[index];
                      return ProductCard(
                        product: product,
                        isFavorite: favorites.isFavorite(product.id),
                        onTap: () => context.push('/product/${product.id}'),
                        onFavorite: () => _toggleFavorite(context, product.id),
                        onAdd: () => _addToCart(context, product.id),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap, required this.onFilter});

  final VoidCallback onTap;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: s.t('filters'),
          onPressed: onFilter,
          icon: const Icon(Icons.tune_rounded),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.sand.withValues(alpha: 0.6),
            foregroundColor: AppColors.forestDark,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(28),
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
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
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
      ],
    );
  }
}

class _HeroCard extends StatefulWidget {
  const _HeroCard({required this.products});

  final List<ProductEntity> products;

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final slides = <_HeroSlide>[
      _HeroSlide(
        title: s.t('hero1Title'),
        subtitle: s.t('hero1Subtitle'),
        image: widget.products.isNotEmpty
            ? widget.products.first.coverImage ?? ''
            : '',
        fallbackAsset: AppConstants.whiteRoseBouquetAsset,
      ),
      _HeroSlide(
        title: s.t('onboarding2Title'),
        subtitle: s.t('onboarding2Body'),
        image: widget.products.length > 1
            ? widget.products[1].coverImage ?? ''
            : '',
        fallbackAsset: AppConstants.orchidArrangementAsset,
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 270,
          child: PageView.builder(
            controller: _controller,
            itemCount: slides.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (context, index) {
              final slide = slides[index];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: AppColors.blush,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AppImage(
                        url: slide.image,
                        fit: BoxFit.cover,
                        fallbackAsset: slide.fallbackAsset,
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.forestDeep.withValues(alpha: 0.08),
                              AppColors.forestDeep.withValues(alpha: 0.82),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Chip(
                            avatar: const Icon(
                              Icons.auto_awesome_outlined,
                              size: 16,
                            ),
                            label: Text(s.t('newCollection')),
                            backgroundColor:
                                AppColors.cream.withValues(alpha: 0.94),
                            side: BorderSide.none,
                          ),
                          const Spacer(),
                          Text(
                            slide.title,
                            maxLines: 2,
                            style:
                                Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      color: AppColors.white,
                                    ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            slide.subtitle,
                            maxLines: 2,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.white.withValues(alpha: 0.9),
                                ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: () => context.go('/shop'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(142, 42),
                              backgroundColor: AppColors.white,
                              foregroundColor: AppColors.forestDark,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(s.t('shopNow')),
                                const SizedBox(width: 8),
                                Icon(
                                  DirectionalIcons.forward(context),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(2, (index) => Semantics(
            button: true,
            selected: index == _index,
            label: '${s.t('shopNow')} ${index + 1}',
            child: InkWell(
              onTap: () => _controller.animateToPage(
                index,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: index == _index ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: index == _index
                      ? Theme.of(context).colorScheme.primary
                      : AppColors.sand,
                ),
              ),
            ),
          )),
        ),
      ],
    );
  }
}

class _HeroSlide {
  const _HeroSlide({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.fallbackAsset,
  });
  final String title;
  final String subtitle;
  final String image;
  final String fallbackAsset;
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.categories});

  final List<CategoryEntity> categories;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ActionChip(
            avatar: const Icon(Icons.grid_view_rounded, size: 16),
            label: Text(s.t('all')),
            onPressed: () => context.go('/shop'),
          ),
          const SizedBox(width: 8),
          ...categories.map(
            (category) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ActionChip(
                avatar: const Icon(Icons.local_florist_outlined, size: 16),
                label: Text(category.name(s.isArabic)),
                onPressed: () => context.go('/shop?category=${category.id}'),
              ),
            ),
          ),
          ActionChip(
            avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
            label: Text(s.t('bespokeBuilder')),
            backgroundColor: AppColors.secondaryContainer,
            onPressed: () => context.push(AppRoutes.bespokeBuilder),
          ),
        ],
      ),
    );
  }
}

class _BespokeBuilderBanner extends StatelessWidget {
  const _BespokeBuilderBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  color: AppColors.forestDark,
                  size: 38,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('bespokeBuilder'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t('bespokeBuilderSubtitle'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: onTap,
                        icon: Icon(
                          DirectionalIcons.forward(context),
                          size: 18,
                        ),
                        label: Text(s.t('customizeBouquet')),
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
