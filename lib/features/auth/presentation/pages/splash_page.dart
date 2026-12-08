import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/storage_urls.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../catalog/presentation/cubit/store_location_cubit.dart';
import '../../../catalog/presentation/cubit/store_location_state.dart';
import '../cubit/auth_cubit.dart';

/// Opening screen: the shop's own photo, then straight into the storefront.
///
/// The photo is `branches.image_path` when the owner uploaded one from the
/// dashboard, otherwise the bundled storefront shot, so the first thing a
/// customer sees is the actual shop rather than a generic splash.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, this.cubit});

  /// Injected by tests; production resolves the registered factory.
  final StoreLocationCubit? cubit;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  Timer? _timer;
  StoreLocationCubit? _cubit;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _timer = Timer(const Duration(milliseconds: 2100), _navigate);
    _loadPhoto();
  }

  /// A failure here must never block the launch: the bundled photo is already
  /// on screen, so the splash simply keeps it.
  void _loadPhoto() {
    try {
      _cubit = widget.cubit ?? di.sl<StoreLocationCubit>();
      unawaited(_cubit!.load());
    } catch (_) {
      _cubit = null;
    }
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    if (di.sl<AuthCubit>().state.isAdmin) {
      context.go('/admin');
      return;
    }
    final prefs = di.sl<SharedPreferences>();
    final seen = prefs.getBool(AppConstants.onboardingPrefKey) ?? false;
    context.go(seen ? '/home' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _photo() {
    final cubit = _cubit;
    if (cubit == null) return const _StorePhoto(url: '');
    return BlocBuilder<StoreLocationCubit, StoreLocationState>(
      bloc: cubit,
      builder: (context, state) => _StorePhoto(
        url: StorageUrls.publicUrl(state.location?.imagePath) ?? '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      backgroundColor: AppColors.forestDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _photo(),
          // The shop photo is a real, busy photograph: the scrim keeps the
          // brand copy readable on any exposure.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x8A0F1C15),
                  Color(0x330F1C15),
                  Color(0xD90F1C15),
                ],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 24, 26, 26),
              child: Column(
                children: [
                  const Spacer(),
                  FadeTransition(
                    opacity: _fade,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            AppConstants.officialAppIconAsset,
                            width: 96,
                            height: 96,
                            fit: BoxFit.cover,
                            semanticLabel: s.t('appName'),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          s.t('appName'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displayLarge
                              ?.copyWith(color: AppColors.white),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'LOVE FLOWERS — BOTANICAL ATELIER',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.82),
                                letterSpacing: 1.4,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.t('tagline'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: AppColors.white.withValues(alpha: 0.9),
                              ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      backgroundColor: AppColors.white.withValues(alpha: 0.28),
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.t('loading'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StorePhoto extends StatelessWidget {
  const _StorePhoto({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return AppImage(
      url: url,
      fit: BoxFit.cover,
      fallbackAsset: AppConstants.storeFrontAsset,
      placeholderAsset: AppConstants.storeFrontAsset,
    );
  }
}
