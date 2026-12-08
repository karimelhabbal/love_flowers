import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/platform/external_links.dart';
import '../../../../core/widgets/store_copy_text.dart';
import '../../domain/entities/store_location.dart';
import '../cubit/store_location_cubit.dart';
import '../cubit/store_location_state.dart';

/// "Contact us" with a real choice: call the shop on its own number, or open
/// WhatsApp on that same number.
///
/// The number is never hardcoded — it is the branch phone the owner maintains
/// in the dashboard, so changing it there changes both buttons at once.
class ContactPage extends StatefulWidget {
  const ContactPage({super.key, this.cubit});

  /// Injected by tests; production resolves the registered factory.
  final StoreLocationCubit? cubit;

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  // Resolve once: StoreLocationCubit is registered as a factory, so resolving
  // it in build() would silently drop the loaded phone on every rebuild.
  late final StoreLocationCubit _cubit =
      widget.cubit ?? di.sl<StoreLocationCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocProvider<StoreLocationCubit>.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('contactUs'))),
        body: SafeArea(
          child: BlocBuilder<StoreLocationCubit, StoreLocationState>(
            builder: (context, state) {
              final location = state.location;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  _ContactHeader(
                    name: location?.name(s.isArabic) ?? s.t('appName'),
                  ),
                  const SizedBox(height: 16),
                  if (location != null && location.hasPhone)
                    _PhonePanel(location: location),
                  if (location != null && location.hasPhone)
                    const SizedBox(height: 18),
                  _ActionButtons(
                    location: location,
                    loading:
                        state.status == StoreLocationStatus.loading ||
                        state.status == StoreLocationStatus.initial,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    s.t('contactIntro'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  CopyText(
                    'contact_body',
                    s.t('contactBody'),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ContactHeader extends StatelessWidget {
  const _ContactHeader({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('contactUs'),
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(name, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// The number both actions use, kept visible so the customer can copy it if
/// neither app is installed.
class _PhonePanel extends StatelessWidget {
  const _PhonePanel({required this.location});

  final StoreLocation location;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.elevatedSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.isDarkMode ? AppColors.darkOutline : AppColors.sand,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryContainer, AppColors.forestDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.call_outlined,
              color: AppColors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('phone'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.mutedText,
                  ),
                ),
                // Digits stay LTR inside an RTL card.
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    location.phone,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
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

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.location, required this.loading});

  final StoreLocation? location;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final callUri = location?.callUri;
    final whatsappUri = location?.whatsappUri;
    final enabled = !loading && callUri != null && whatsappUri != null;

    return Column(
      children: [
        FilledButton.icon(
          onPressed: enabled ? () => _call(context, callUri) : null,
          icon: const Icon(Icons.call_rounded, size: 20),
          label: Text(s.t('callNow')),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: enabled ? () => _whatsapp(context, whatsappUri) : null,
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
          label: Text(s.t('whatsapp')),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            side: BorderSide(color: AppColors.sageFoliage.withValues(alpha: 0.6)),
            foregroundColor: context.isDarkMode
                ? AppColors.white
                : AppColors.forestDark,
          ),
        ),
        if (!loading && !enabled) ...[
          const SizedBox(height: 12),
          Text(
            s.t('contactNoPhone'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Future<void> _call(BuildContext context, Uri uri) async {
    final s = AppStrings.read(context);
    final opened = await ExternalLinks.dial(uri);
    if (!opened && context.mounted) {
      await ExternalLinks.copy(location?.phone ?? '');
      if (context.mounted) _toast(context, s.t('phoneCopied'));
    }
  }

  Future<void> _whatsapp(BuildContext context, Uri uri) async {
    final s = AppStrings.read(context);
    final opened = await ExternalLinks.open(uri);
    if (!opened && context.mounted) {
      // No WhatsApp installed (or the browser could not take the link): copy
      // the number so the customer still has a way to reach the shop.
      await ExternalLinks.copy(location?.phone ?? '');
      if (context.mounted) _toast(context, s.t('whatsappUnavailable'));
    }
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
