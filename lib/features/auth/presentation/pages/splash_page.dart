import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../app/di/injection_container.dart' as di;
import '../cubit/auth_cubit.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _timer = Timer(const Duration(milliseconds: 2100), _navigate);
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

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.9,
                  colors: [AppColors.white, AppColors.cream],
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _scale,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset(
                        AppConstants.officialAppIconAsset,
                        width: 132,
                        height: 132,
                        fit: BoxFit.cover,
                        semanticLabel: s.t('appName'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    s.t('appName'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayLarge
                        ?.copyWith(color: AppColors.forestDark),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'LOVE FLOWERS — BOTANICAL ATELIER',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: AppColors.sage, letterSpacing: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    s.t('tagline'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: context.mutedText),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      _SplashBenefit(
                        icon: Icons.eco_outlined,
                        label: s.t('freshCutBenefit'),
                      ),
                      _SplashBenefit(
                        icon: Icons.local_shipping_outlined,
                        label: s.t('chilledDeliveryBenefit'),
                      ),
                      _SplashBenefit(
                        icon: Icons.edit_note_rounded,
                        label: s.t('personalizedGiftBenefit'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 36,
            right: 36,
            bottom: 42,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const LinearProgressIndicator(
                    minHeight: 8,
                    backgroundColor: AppColors.sand,
                    color: AppColors.forestDark,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.t('loading'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBenefit extends StatelessWidget {
  const _SplashBenefit({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: AppColors.sage),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
