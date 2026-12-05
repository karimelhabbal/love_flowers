import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_cubit.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/theme_cubit.dart';
import '../../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../../features/auth/presentation/cubit/auth_state.dart';
import '../../../features/catalog/domain/entities/store_location.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../../../core/platform/external_links.dart';
import '../../../core/widgets/directional_icons.dart';
import 'admin_store_location_editor.dart';

class AdminSettingsView extends StatelessWidget {
  const AdminSettingsView({super.key, required this.zones, this.storeLocation});

  final List<DeliveryZoneEntity> zones;
  final StoreLocation? storeLocation;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          s.t('storeSettings'),
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          s.t('storePreferences'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.mutedText),
        ),
        const SizedBox(height: 16),
        _StoreLocationSection(location: storeLocation),
        const SizedBox(height: 14),
        _Section(
          icon: Icons.receipt_long_outlined,
          title: s.t('storeInformation'),
          children: [
            _InfoRow(label: s.t('appName'), value: s.t('appName')),
            _InfoRow(label: s.t('currency'), value: s.t('currencyEgp')),
            _InfoRow(label: s.t('paymentMethod'), value: s.t('cashOnDelivery')),
            _InfoRow(label: s.t('vatIncluded'), value: s.t('fullyIncluded')),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          icon: Icons.delivery_dining_outlined,
          title: s.t('deliveryZones'),
          trailing: TextButton(
            onPressed: () => context.go('/admin/delivery'),
            child: Text(s.t('manageDeliveryZones')),
          ),
          children: [
            if (zones.isEmpty)
              Text(s.t('noResults'))
            else
              for (final zone in zones.take(4))
                _InfoRow(
                  label: zone.name(s.isArabic),
                  value:
                      '${s.money(zone.fee)} · ${zone.estimatedMinutes} ${s.t('minutes')}',
                ),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          icon: Icons.tune_rounded,
          title: s.t('storePreferences'),
          children: [
            _ActionRow(
              icon: Icons.translate_rounded,
              label: s.t('appLanguage'),
              value: s.isArabic ? 'العربية' : 'English',
              onTap: () => context.read<LocaleCubit>().toggleLanguage(),
            ),
            BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, mode) => _ActionRow(
                icon: Icons.brightness_6_outlined,
                label: s.t('theme'),
                value: s.t(switch (mode) {
                  ThemeMode.system => 'themeSystem',
                  ThemeMode.light => 'themeLight',
                  ThemeMode.dark => 'themeDark',
                }),
                onTap: () => context.read<ThemeCubit>().setMode(
                  mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Section(
          icon: Icons.verified_outlined,
          title: s.t('operationalStandards'),
          children: [
            _StandardLine(
              icon: Icons.ac_unit_rounded,
              text: s.t('coldChainStandard'),
            ),
            _StandardLine(
              icon: Icons.eco_outlined,
              text: s.t('freshnessStandard'),
            ),
            _StandardLine(
              icon: Icons.local_florist_outlined,
              text: s.t('handcraftedStandard'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        BlocBuilder<AuthCubit, AuthState>(
          builder: (context, auth) {
            final user = auth.user;
            return _Section(
              icon: Icons.admin_panel_settings_outlined,
              title: s.t('adminAccount'),
              children: [
                _InfoRow(
                  label: s.t('name'),
                  value: user?.displayName ?? s.t('admin'),
                ),
                if (user != null && user.email.isNotEmpty)
                  _InfoRow(label: s.t('email'), value: user.email),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () {
                    context.read<AuthCubit>().signOut();
                    context.go('/home');
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(s.t('logout')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.accentText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                trailing ?? const SizedBox.shrink(),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.mutedText),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.sage),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(
              value,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.mutedText),
            ),
            const SizedBox(width: 6),
            Icon(
              DirectionalIcons.forward(context),
              size: 17,
              color: context.isDarkMode ? AppColors.darkMuted : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _StandardLine extends StatelessWidget {
  const _StandardLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: AppColors.surfaceLow,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: context.accentText),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Owner-editable copy of the shop's branch row: address, phone, opening hours,
/// coordinates and the Google Maps link. Editing reuses the same row the
/// customer app reads, so a change shows up in both places at once.
class _StoreLocationSection extends StatelessWidget {
  const _StoreLocationSection({required this.location});

  final StoreLocation? location;

  Future<void> _edit(BuildContext context) async {
    final current = location;
    if (current == null) return;
    final s = AppStrings.read(context);
    final saved = await showStoreLocationEditor(context, current);
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('storeLocationSaved')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openMap(BuildContext context) async {
    final s = AppStrings.read(context);
    final uri = location?.placeUri;
    if (uri == null) return;
    final opened = await ExternalLinks.open(uri);
    if (!opened && context.mounted) {
      await ExternalLinks.copy(uri.toString());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('linkCopied')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final current = location;
    final address = current?.addressText(s.isArabic) ?? '';
    final hours = current?.hours(s.isArabic) ?? '';
    return _Section(
      icon: Icons.storefront_outlined,
      title: s.t('storeLocation'),
      trailing: current == null
          ? const SizedBox.shrink()
          : TextButton(
              onPressed: () => _edit(context),
              child: Text(s.t('edit')),
            ),
      children: [
        if (current == null)
          Text(s.t('storeLocationUnavailableBody'))
        else ...[
          _InfoRow(label: s.t('storeName'), value: current.name(s.isArabic)),
          _InfoRow(
            label: s.t('address'),
            value: address.isEmpty ? '—' : address,
          ),
          _InfoRow(
            label: s.t('phone'),
            value: current.hasPhone ? current.phone : '—',
          ),
          _InfoRow(
            label: s.t('openingHours'),
            value: hours.isEmpty ? s.t('storeHoursNotSet') : hours,
          ),
          if (current.hasCoordinates)
            _InfoRow(
              label: '${s.t('latitude')} / ${s.t('longitude')}',
              value:
                  '${current.latitude!.toStringAsFixed(5)}, '
                  '${current.longitude!.toStringAsFixed(5)}',
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: current.placeUri == null
                ? null
                : () => _openMap(context),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: Text(s.t('viewOnMap')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
          ),
        ],
      ],
    );
  }
}
