import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/storage_urls.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/store_content.dart';
import '../../domain/services/store_copy.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: di.sl<HomeCubit>()..load(),
      child: const _CategoriesView(),
    );
  }
}

class _CategoriesView extends StatelessWidget {
  const _CategoriesView();

  String _fallbackAsset(CategoryEntity category) {
    final name = '${category.nameEn} ${category.nameAr}'.toLowerCase();
    if (name.contains('gift') || name.contains('ظ‡ط¯ط§ظٹط§')) {
      return AppConstants.redVelvetRosesAsset;
    }
    if (name.contains('occasion') || name.contains('ظ…ظ†ط§ط³ط¨')) {
      return AppConstants.pastelBouquetAsset;
    }
    if (name.contains('rose') || name.contains('ظˆط±ط¯')) {
      return AppConstants.redVelvetRosesAsset;
    }
    if (name.contains('orchid') || name.contains('ط£ظˆط±ظƒظٹط¯')) {
      return AppConstants.orchidArrangementAsset;
    }
    return AppConstants.whiteRoseBouquetAsset;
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
            final categories = state.categories;
            final featured = categories.isEmpty ? null : categories.first;
            final rest = categories.length > 1
                ? categories.sublist(1)
                : <CategoryEntity>[];
            return RefreshIndicator(
              onRefresh: () => context.read<HomeCubit>().load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  Text(
                    s.t('categories'),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.t('curatedBoutique'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.mutedText),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: () => context.go('/search'),
                            borderRadius: BorderRadius.circular(999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.t('searchHint'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: AppColors.muted),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                    color: AppColors.forestDark,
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
                        onPressed: () => context.go('/shop'),
                        icon: const Icon(Icons.tune_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SeasonalBanner(
                    onTap: () => context.go('/shop'),
                    content: state.content['categories_seasonal'],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    s.t('shopByOccasion'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  _OccasionPills(onTap: (_) => context.go('/shop')),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('mainCategories'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => context.go('/shop'),
                        icon: Icon(DirectionalIcons.forward(context), size: 15),
                        label: Text(s.t('viewAll')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (featured != null)
                    _FeaturedCategory(
                      category: featured,
                      fallbackAsset: _fallbackAsset(featured),
                    ),
                  if (rest.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _CategoryGrid(
                      categories: rest,
                      fallbackAsset: _fallbackAsset,
                    ),
                  ],
                  const SizedBox(height: 20),
                  _PairingCard(
                    onTap: () => context.push(AppRoutes.bespokeBuilder),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    s.t('categoryFootnote'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.mutedText),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SeasonalBanner extends StatelessWidget {
  const _SeasonalBanner({required this.onTap, this.content});

  final VoidCallback onTap;
  final StoreContentEntity? content;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      height: 180,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: AppColors.forestDark,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImage(
            url: content?.imagePath.trim().isNotEmpty == true
                ? StorageUrls.publicUrl(content!.imagePath) ?? ''
                : '',
            fallbackAsset: AppConstants.redVelvetRosesAsset,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x661B3024), Color(0xF21B3024)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  content?.title(s.isArabic).isNotEmpty == true
                      ? content!.title(s.isArabic)
                      : s.t('seasonalEdit'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 240,
                  child: Text(
                    content?.body(s.isArabic).isNotEmpty == true
                        ? content!.body(s.isArabic)
                        : s.t('seasonalEditBody'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.84),
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => context.go(
                    content?.ctaRoute.isNotEmpty == true
                        ? content!.ctaRoute
                        : '/shop',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.forestDark,
                    minimumSize: const Size(0, 40),
                  ),
                  icon: Icon(DirectionalIcons.forward(context), size: 16),
                  label: Text(
                    content?.ctaLabel(s.isArabic).isNotEmpty == true
                        ? content!.ctaLabel(s.isArabic)
                        : s.t('exploreTheEdit'),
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

class _OccasionPills extends StatelessWidget {
  const _OccasionPills({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final copy = di.sl.isRegistered<StoreCopy>() ? di.sl<StoreCopy>() : null;
    String label(String key, String fallback) =>
        copy?.text(key, fallback, isArabic: s.isArabic) ?? fallback;
    final occasions = [
      label('occasion_love_and_romance', s.t('loveAndRomance')),
      label('occasion_birthdays', s.t('birthdays')),
      label('occasion_new_baby', s.t('newBabyCongrats')),
      label('occasion_apology', s.t('apologyAndThanks')),
      label('occasion_weddings', s.t('weddings')),
      label('occasion_thank_you', s.t('thankYou')),
    ];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: occasions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) => ActionChip(
          label: Text(occasions[index]),
          onPressed: () => onTap(occasions[index]),
          side: BorderSide.none,
          backgroundColor: context.isDarkMode
              ? AppColors.darkSurface
              : AppColors.surfaceLow,
          labelStyle: TextStyle(
            fontSize: 12,
            color: context.isDarkMode ? AppColors.darkText : AppColors.ink,
          ),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}

class _FeaturedCategory extends StatelessWidget {
  const _FeaturedCategory({
    required this.category,
    required this.fallbackAsset,
  });

  final CategoryEntity category;
  final String fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return SizedBox(
      height: 176,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: AppColors.surfaceContainer,
          child: InkWell(
            onTap: () => context.go('/shop?category=${category.id}'),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(url: category.imageUrl, fallbackAsset: fallbackAsset),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.forestDark.withValues(alpha: 0.86),
                      ],
                      begin: AlignmentDirectional.topCenter,
                      end: AlignmentDirectional.bottomCenter,
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 18,
                  end: 18,
                  bottom: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name(s.isArabic),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              s.t('seasonalEdit'),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.white.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.cream,
                        child: Icon(
                          DirectionalIcons.forward(context),
                          size: 18,
                          color: AppColors.forestDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories, required this.fallbackAsset});

  final List<CategoryEntity> categories;
  final String Function(CategoryEntity) fallbackAsset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 620
            ? 3
            : 2;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: categories.map((category) {
            return SizedBox(
              width: width,
              height: 168,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Material(
                  color: AppColors.surfaceContainer,
                  child: InkWell(
                    onTap: () => context.go('/shop?category=${category.id}'),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(
                          url: category.imageUrl,
                          fallbackAsset: fallbackAsset(category),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                AppColors.forestDark.withValues(alpha: 0.82),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: 12,
                          end: 12,
                          bottom: 10,
                          child: Text(
                            category.name(AppStrings.of(context).isArabic),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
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

class _PairingCard extends StatelessWidget {
  const _PairingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Material(
      color: AppColors.surfaceLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.spa_outlined, color: AppColors.forest),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('perfectPairing'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.t('stylingWorkshopBody'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                DirectionalIcons.forward(context),
                size: 18,
                color: context.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
