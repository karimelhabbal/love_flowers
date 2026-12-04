import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/platform/external_links.dart';
import '../../domain/entities/store_location.dart';

/// Full "visit us" card: the shop's place panel, address, hours, phone and the
/// three actions a customer needs (directions, call, share).
class StoreLocationCard extends StatelessWidget {
  const StoreLocationCard({super.key, required this.location});

  final StoreLocation location;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final address = location.addressText(s.isArabic);
    final hours = location.hours(s.isArabic);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.elevatedSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.isDarkMode ? AppColors.darkOutline : AppColors.sand,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlacePanel(location: location),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (address.isNotEmpty)
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: s.t('address'),
                    value: address,
                  ),
                if (hours.isNotEmpty)
                  _DetailRow(
                    icon: Icons.schedule_rounded,
                    label: s.t('openingHours'),
                    value: hours,
                  ),
                if (location.hasPhone)
                  _DetailRow(
                    icon: Icons.call_outlined,
                    label: s.t('phone'),
                    value: location.phone,
                    ltrValue: true,
                  ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => _openDirections(context),
                  icon: const Icon(Icons.near_me_outlined, size: 18),
                  label: Text(s.t('getDirections')),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: location.hasPhone
                            ? () => _call(context)
                            : null,
                        icon: const Icon(Icons.call_outlined, size: 17),
                        label: Text(s.t('callStore')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _share(context),
                        icon: const Icon(Icons.ios_share_rounded, size: 17),
                        label: Text(s.t('shareLocation')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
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
    );
  }

  Future<void> _openDirections(BuildContext context) async {
    final s = AppStrings.read(context);
    final uri = location.directionsUri;
    if (uri == null) {
      _toast(context, s.t('locationUnavailable'));
      return;
    }
    final opened = await ExternalLinks.open(uri);
    if (!opened && context.mounted) {
      await ExternalLinks.copy(uri.toString());
      if (context.mounted) _toast(context, s.t('linkCopied'));
    }
  }

  Future<void> _call(BuildContext context) async {
    final s = AppStrings.read(context);
    final uri = location.callUri;
    if (uri == null) return;
    final opened = await ExternalLinks.dial(uri);
    if (!opened && context.mounted) {
      await ExternalLinks.copy(location.phone);
      if (context.mounted) _toast(context, s.t('phoneCopied'));
    }
  }

  Future<void> _share(BuildContext context) async {
    final s = AppStrings.read(context);
    final text = location.shareMessage(s.isArabic);
    final shared = await ExternalLinks.share(text, subject: location.name(s.isArabic));
    if (!shared && context.mounted) {
      await ExternalLinks.copy(text);
      if (context.mounted) _toast(context, s.t('locationCopied'));
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

/// Compact entry point for the home page: one tap opens the full card.
class StoreLocationBanner extends StatelessWidget {
  const StoreLocationBanner({
    super.key,
    required this.location,
    required this.onTap,
  });

  final StoreLocation location;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final address = location.addressText(s.isArabic);
    return Material(
      color: context.elevatedSurface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: context.isDarkMode ? AppColors.darkOutline : AppColors.sand,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryContainer, AppColors.forestDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.t('visitOurStore'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address.isEmpty ? s.t('getDirections') : address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.isDarkMode
                            ? AppColors.darkMuted
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlacePanel extends StatelessWidget {
  const _PlacePanel({required this.location});

  final StoreLocation location;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final coordinates = location.hasCoordinates
        ? '${location.latitude!.toStringAsFixed(5)}, '
              '${location.longitude!.toStringAsFixed(5)}'
        : null;
    return SizedBox(
      height: 152,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryContainer, AppColors.forestDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          CustomPaint(
            painter: _MapBackdropPainter(
              lineColor: AppColors.white.withValues(alpha: 0.10),
              roadColor: AppColors.white.withValues(alpha: 0.16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location.name(s.isArabic),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          if (location.city.trim().isNotEmpty)
                            Text(
                              location.city,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.white.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.public_rounded,
                      size: 14,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      // The Align keeps the pair against the globe icon on the
                      // page's start edge; the inner Directionality only stops
                      // the RTL paragraph from printing longitude first.
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            // No coordinates yet: show the city rather than a
                            // label that promises data the branch does not have.
                            coordinates ?? location.city,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.white.withValues(alpha: 0.75),
                                  letterSpacing: 0.4,
                                ),
                          ),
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
    );
  }
}

/// Decorative only: a soft street grid so the panel reads as a place, without
/// pretending to be a live map (the app ships no maps SDK).
class _MapBackdropPainter extends CustomPainter {
  const _MapBackdropPainter({required this.lineColor, required this.roadColor});

  final Color lineColor;
  final Color roadColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final road = Paint()
      ..color = roadColor
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-10, size.height * 0.78),
      Offset(size.width + 10, size.height * 0.62),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.22, -10),
      Offset(size.width * 0.34, size.height + 10),
      road,
    );
  }

  @override
  bool shouldRepaint(_MapBackdropPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.roadColor != roadColor;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.ltrValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool ltrValue;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      value,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.5,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? AppColors.darkCanvas
                  : AppColors.surfaceLow,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: AppColors.sageFoliage),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.isDarkMode
                        ? AppColors.darkMuted
                        : AppColors.muted,
                  ),
                ),
                // The digits stay LTR while the block keeps the parent's
                // start edge, so the value sits under its own label.
                ltrValue
                    ? Directionality(textDirection: TextDirection.ltr, child: text)
                    : text,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
