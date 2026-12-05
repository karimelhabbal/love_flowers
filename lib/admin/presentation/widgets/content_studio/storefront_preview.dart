import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../features/catalog/domain/entities/store_content.dart';
import 'studio_inline.dart';

/// A live, editable replica of the customer storefront. Every text and image
/// that comes from `content_blocks` is tappable; the surrounding layout,
/// gradients and spacing match the real customer screens.
class StorefrontPreview extends StatelessWidget {
  const StorefrontPreview({
    super.key,
    required this.blocks,
    required this.isArabic,
    required this.selectedKey,
    required this.onSelect,
    required this.onText,
    required this.onImage,
  });

  final Map<String, StoreContentEntity> blocks;
  final bool isArabic;
  final String? selectedKey;
  final ValueChanged<String> onSelect;
  final void Function(String key, String field, String value) onText;
  final void Function(String key, String path) onImage;

  StoreContentEntity block(String key) =>
      blocks[key] ?? StoreContentEntity(key: key);

  String _value(StoreContentEntity item, String field) => switch (field) {
    'title' => isArabic ? item.titleAr : item.titleEn,
    'cta' => isArabic ? item.ctaLabelAr : item.ctaLabelEn,
    _ => isArabic ? item.bodyAr : item.bodyEn,
  };

  Widget _text(
    BuildContext context,
    String key,
    String field, {
    TextStyle? style,
    int maxLines = 1,
    bool onDark = false,
    String placeholder = '',
    TextAlign? textAlign,
  }) {
    final item = block(key);
    return StudioInlineText(
      value: _value(item, field),
      placeholder: placeholder,
      style: style ?? Theme.of(context).textTheme.bodyMedium,
      maxLines: maxLines,
      onDark: onDark,
      textAlign: textAlign,
      selected: selectedKey == key,
      onTap: () => onSelect(key),
      onSave: (value) => onText(key, field, value),
    );
  }

  Widget _image(
    String key, {
    double? width,
    double? height,
    double borderRadius = 0,
    String? fallbackAsset,
  }) {
    final item = block(key);
    return StudioInlineImage(
      path: item.imagePath,
      width: width,
      height: height,
      borderRadius: borderRadius,
      fallbackAsset: fallbackAsset,
      onTap: () => onSelect(key),
      onUploaded: (path) => onImage(key, path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final customKeys = blocks.keys.where((key) => key.startsWith('custom_')).toList()
      ..sort((a, b) => block(a).sortOrder.compareTo(block(b).sortOrder));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            Icon(
              Icons.visibility_outlined,
              size: 17,
              color: context.accentText,
            ),
            const SizedBox(width: 8),
            Text(s.t('livePreview'), style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return _HeroCard(
              width: width,
              text: _text,
              image: (key) => _image(
                key,
                width: width,
                height: width < 420 ? 224 : 260,
                fallbackAsset: AppConstants.whiteRoseBouquetAsset,
              ),
              height: width < 420 ? 224 : 260,
            );
          },
        ),
        const SizedBox(height: 14),
        _BespokeCard(
          text: _text,
          image: (key) => _image(key, width: 64, height: 64, borderRadius: 999),
        ),
        const SizedBox(height: 14),
        _SeasonalCard(
          text: _text,
          image: (key) => _image(key),
        ),
        const SizedBox(height: 14),
        _GiftCard(
          text: _text,
        ),
        const SizedBox(height: 20),
        Text(s.t('specialOccasions'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - 10) / 2;
            const occasionKeys = [
              'occasion_birthdays',
              'occasion_love_and_romance',
              'occasion_new_baby',
              'occasion_apology',
            ];
            const icons = [
              Icons.cake_outlined,
              Icons.favorite_border_rounded,
              Icons.child_care_outlined,
              Icons.sentiment_satisfied_alt_outlined,
            ];
            const tints = [
              AppColors.rose,
              AppColors.blush,
              AppColors.secondaryContainer,
              AppColors.surfaceContainer,
            ];
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < occasionKeys.length; i++)
                  SizedBox(
                    width: itemWidth,
                    child: Material(
                      color: context.subtleSurface,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: tints[i],
                              child: Icon(
                                icons[i],
                                size: 17,
                                color: AppColors.forestDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _text(
                                context,
                                occasionKeys[i],
                                'body',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: context.primaryText,
                                ),
                              ),
                            ),
                            Icon(
                              DirectionalIcons.forward(context),
                              size: 14,
                              color: context.mutedText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        _CopyGroup(
          title: s.t('onboardingCopy'),
          keys: const [
            'onboarding_1_title',
            'onboarding_1_body',
            'onboarding_2_title',
            'onboarding_2_body',
            'onboarding_3_title',
            'onboarding_3_body',
          ],
          text: _text,
          block: block,
        ),
        _CopyGroup(
          title: s.t('textBlocks'),
          keys: const [
            'about_body',
            'privacy_body',
            'contact_body',
            'care_instructions_body',
            'delivery_schedule_body',
            'delivery_within_two_hours',
            'care_guarantee_body',
            'freshness_guarantee',
            'help_support_body',
            'occasion_weddings',
            'occasion_thank_you',
          ],
          text: _text,
          block: block,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(Icons.auto_awesome_outlined, size: 17, color: context.accentText),
            const SizedBox(width: 8),
            Text(s.t('customBlocks'), style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 10),
        if (customKeys.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              s.t('noCustomBlocks'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.mutedText,
              ),
            ),
          )
        else
          for (final key in customKeys) ...[
            _CustomCard(
              item: block(key),
              text: _text,
              image: (key) => _image(
                key,
                width: double.infinity,
                height: 150,
                borderRadius: 16,
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

typedef _TextBuilder =
    Widget Function(
      BuildContext context,
      String key,
      String field, {
      TextStyle? style,
      int maxLines,
      bool onDark,
      TextAlign? textAlign,
    });

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.width,
    required this.height,
    required this.text,
    required this.image,
  });

  final double width;
  final double height;
  final _TextBuilder text;
  final Widget Function(String key) image;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image('home_hero'),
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
              padding: const EdgeInsets.all(16),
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
                  text(context, 'home_hero', 'title', style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ), maxLines: 2, onDark: true, textAlign: null),
                  const SizedBox(height: 4),
                  text(context, 'home_hero', 'body', style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white,
                    ), maxLines: 2, onDark: true, textAlign: null),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        text(context, 'home_hero', 'cta', style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.forestDark,
                          ), maxLines: 1, onDark: false, textAlign: null),
                        const SizedBox(width: 4),
                        Icon(
                          DirectionalIcons.forward(context),
                          size: 16,
                          color: AppColors.forestDark,
                        ),
                      ],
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

class _BespokeCard extends StatelessWidget {
  const _BespokeCard({required this.text, required this.image});

  final _TextBuilder text;
  final Widget Function(String key) image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F1E5), Color(0xFFD1E9D5)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: image('home_bespoke'),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  text(context, 'home_bespoke', 'title', style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.forestDark,
                      fontWeight: FontWeight.w700,
                    ), maxLines: 1),
                  const SizedBox(height: 3),
                  text(context, 'home_bespoke', 'body', style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.forestDark,
                    ), maxLines: 2),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: text(context, 'home_bespoke', 'cta', style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.white,
                      ), maxLines: 1),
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

class _SeasonalCard extends StatelessWidget {
  const _SeasonalCard({required this.text, required this.image});

  final _TextBuilder text;
  final Widget Function(String key) image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 176,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2E4534), Color(0xFF1B3024)],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
              ),
            ),
            image('categories_seasonal'),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x661B3024), Color(0xE61B3024)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  text(context, 'categories_seasonal', 'title', style: theme.textTheme.titleLarge?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ), maxLines: 2, onDark: true),
                  const SizedBox(height: 4),
                  text(context, 'categories_seasonal', 'body', style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.white,
                    ), maxLines: 2, onDark: true),
                  const Spacer(),
                  text(context, 'categories_seasonal', 'cta', style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.white,
                    ), maxLines: 1, onDark: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.text});

  final _TextBuilder text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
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
            Icons.card_giftcard_outlined,
            color: AppColors.secondaryContainer,
            size: 26,
          ),
          const SizedBox(height: 10),
          text(context, 'gift_card', 'title', style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ), maxLines: 1),
          const SizedBox(height: 4),
          text(context, 'gift_card', 'body', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.white), maxLines: 3),
        ],
      ),
    );
  }
}

class _CopyGroup extends StatelessWidget {
  const _CopyGroup({
    required this.title,
    required this.keys,
    required this.text,
    required this.block,
  });

  final String title;
  final List<String> keys;
  final _TextBuilder text;
  final StoreContentEntity Function(String key) block;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        title: Text(title, style: theme.textTheme.titleMedium),
        children: [
          for (final key in keys)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    key,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: context.mutedText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  text(
                    context,
                    key,
                    'body',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.primaryText,
                    ),
                    maxLines: 3,
                    onDark: false,
                    textAlign: null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CustomCard extends StatelessWidget {
  const _CustomCard({required this.item, required this.text, required this.image});

  final StoreContentEntity item;
  final _TextBuilder text;
  final Widget Function(String key) image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = item.imagePath.trim().isNotEmpty ||
        item.key.startsWith('custom_image');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.key,
              style: theme.textTheme.labelSmall?.copyWith(
                color: context.mutedText,
              ),
            ),
            if (hasImage) ...[
              const SizedBox(height: 10),
              image(item.key),
            ],
            const SizedBox(height: 10),
            text(
              context,
              item.key,
              'title',
              style: theme.textTheme.titleMedium?.copyWith(
                color: context.primaryText,
              ),
              maxLines: 2,
              onDark: false,
              textAlign: null,
            ),
            const SizedBox(height: 6),
            text(
              context,
              item.key,
              'body',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.primaryText,
              ),
              maxLines: 4,
              onDark: false,
              textAlign: null,
            ),
            if (item.ctaLabelAr.isNotEmpty || item.ctaLabelEn.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: text(
                  context,
                  item.key,
                  'cta',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.white,
                  ),
                  maxLines: 1,
                  onDark: true,
                  textAlign: null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
