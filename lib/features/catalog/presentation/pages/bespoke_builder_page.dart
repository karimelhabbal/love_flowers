import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/responsive_grid.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/product.dart';
import '../cubit/product_listing_cubit.dart';
import '../cubit/product_listing_state.dart';

class BespokeBuilderPage extends StatelessWidget {
  const BespokeBuilderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<ProductListingCubit>()..load(),
      child: const _BespokeBuilderView(),
    );
  }
}

class _BespokeBuilderView extends StatelessWidget {
  const _BespokeBuilderView();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('bespokeBuilder'))),
      body: BlocBuilder<ProductListingCubit, ProductListingState>(
        builder: (context, state) {
          if (state.status == ListingStatus.initial ||
              state.status == ListingStatus.loading) {
            return const LoadingView();
          }
          if (state.status == ListingStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => context.read<ProductListingCubit>().refresh(),
            );
          }

          final products = state.products
              .where((product) => product.allowCustomization)
              .toList();
          if (products.isEmpty) {
            return EmptyView(
              title: s.t('noCustomizableProducts'),
              subtitle: s.t('noProducts'),
              icon: Icons.local_florist_outlined,
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Text(
                  s.t('bespokeBuilderSubtitle'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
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
                    onTap: () => context.push('/product/${products[index].id}'),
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

class _BaseBouquetCard extends StatelessWidget {
  const _BaseBouquetCard({
    required this.product,
    required this.onTap,
  });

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
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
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
