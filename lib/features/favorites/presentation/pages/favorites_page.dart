import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../cubit/favorites_cubit.dart';
import '../cubit/favorites_state.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  @override
  void initState() {
    super.initState();
    final cubit = di.sl<FavoritesCubit>();
    cubit.load();
    cubit.loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('favorites'))),
      body: BlocBuilder<FavoritesCubit, FavoritesState>(
        builder: (context, state) {
          if (state.status == FavoritesStatus.initial ||
              state.status == FavoritesStatus.loading) {
            return const LoadingView();
          }
          if (state.status == FavoritesStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => di.sl<FavoritesCubit>().loadProducts(),
            );
          }
          if (state.products.isEmpty) {
            return EmptyView(
              title: s.t('emptyFavorites'),
              subtitle: s.t('emptyFavoritesSubtitle'),
              icon: Icons.favorite_border_rounded,
              actionLabel: s.t('continueShopping'),
              onAction: () => context.go('/shop'),
            );
          }
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.forest,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.t('seasonGuarantee'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(color: AppColors.forest),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.t('seasonGuaranteeBody'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppColors.forest),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            '${s.t('listCount')} (${state.products.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          Text(
                            s.t('sortNewest'),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(10),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = state.products[index];
                      return ProductCard(
                        product: product,
                        isFavorite: true,
                        onTap: () => context.push('/product/${product.id}'),
                        onFavorite: () async {
                          await di.sl<FavoritesCubit>().toggle(product.id);
                          di.sl<FavoritesCubit>().loadProducts();
                        },
                        onAdd: () async {
                          if (!context.read<AuthCubit>().state.isAuthenticated) {
                            goToLogin(context);
                            return;
                          }
                          final ok = await di.sl<CartCubit>()
                              .add(productId: product.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                s.t(ok ? 'success' : 'errorGeneric'),
                              ),
                            ),
                          );
                        },
                      );
                    },
                    childCount: state.products.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 210,
                    mainAxisExtent: 296,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                ),
              ),
            ],
          );
          /* legacy grid
          return ResponsiveGridView(
            itemCount: state.products.length,
            itemBuilder: (context, index) {
              final product = state.products[index];
              return ProductCard(
                product: product,
                isFavorite: true,
                onTap: () => context.push('/product/${product.id}'),
                onFavorite: () async {
                  await di.sl<FavoritesCubit>().toggle(product.id);
                  di.sl<FavoritesCubit>().loadProducts();
                },
                onAdd: () async {
                  if (!context.read<AuthCubit>().state.isAuthenticated) {
                    goToLogin(context);
                    return;
                  }
                  final ok = await di.sl<CartCubit>().add(productId: product.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(s.t(ok ? 'success' : 'errorGeneric')),
                    ),
                  );
                },
              );
            },
          );
          // end legacy grid
          */
        },
      ),
    );
  }
}
