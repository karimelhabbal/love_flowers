import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/store_copy_text.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  static const _titleKeys = [
    'onboarding1Title',
    'onboarding2Title',
    'onboarding3Title',
  ];

  static const _bodyKeys = [
    'onboarding1Body',
    'onboarding2Body',
    'onboarding3Body',
  ];

  static const _images = [
    AppConstants.whiteRoseBouquetAsset,
    AppConstants.orchidArrangementAsset,
    AppConstants.pastelBouquetAsset,
  ];

  Future<void> _navigate(String location) async {
    await di.sl<SharedPreferences>().setBool(
      AppConstants.onboardingPrefKey,
      true,
    );
    if (mounted) context.go(location);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: s.t('myAccount'),
                    onPressed: () => context.go('/login'),
                    icon: const Icon(Icons.person_outline_rounded),
                  ),
                  const Spacer(),
                  Image.asset(
                    AppConstants.lightLogoAsset,
                    width: 120,
                    height: 64,
                    fit: BoxFit.contain,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _navigate('/home'),
                    child: Text(s.t('skip')),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: AppConstants.onboardingPages,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) => _OnboardingSlide(
                    image: _images[index],
                    titleKey: 'onboarding_${index + 1}_title',
                    titleFallback: s.t(_titleKeys[index]),
                    bodyKey: 'onboarding_${index + 1}_body',
                    bodyFallback: s.t(_bodyKeys[index]),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(AppConstants.onboardingPages, (index) {
                  final active = index == _page;
                  return Semantics(
                    button: true,
                    selected: active,
                    child: InkWell(
                      onTap: () => _controller.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.forestDark : AppColors.sand,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              _ValueProps(s: s),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => _navigate('/login'),
                icon: const Icon(Icons.login_rounded),
                label: Text(s.t('login')),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => _navigate('/register'),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(s.t('register')),
              ),
              TextButton.icon(
                onPressed: () => _navigate('/home'),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(s.t('continueAsGuest')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.image,
    required this.titleKey,
    required this.titleFallback,
    required this.bodyKey,
    required this.bodyFallback,
  });

  final String image;
  final String titleKey;
  final String titleFallback;
  final String bodyKey;
  final String bodyFallback;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(image, fit: BoxFit.cover),
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Chip(
                        avatar: const Icon(
                          Icons.eco_outlined,
                          size: 17,
                          color: AppColors.forest,
                        ),
                        label: Text(s.t('freshCutBenefit')),
                        // The chip keeps a cream background in dark mode, so
                        // the label must not follow the light theme text color.
                        labelStyle: const TextStyle(
                          color: AppColors.forestDark,
                          fontWeight: FontWeight.w600,
                        ),
                        backgroundColor: AppColors.cream.withValues(alpha: 0.94),
                        side: BorderSide.none,
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Chip(
                        avatar: const Icon(
                          Icons.local_florist_outlined,
                          size: 17,
                          color: AppColors.white,
                        ),
                        label: Text(
                          s.t('appName'),
                          style: const TextStyle(color: AppColors.white),
                        ),
                        backgroundColor:
                            AppColors.forestDark.withValues(alpha: 0.88),
                        side: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          CopyText(
            titleKey,
            titleFallback,
            title: true,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 8),
          CopyText(
            bodyKey,
            bodyFallback,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkMuted
                      : AppColors.muted,
                ),
          ),
        ],
      ),
    );
  }
}

class _ValueProps extends StatelessWidget {
  const _ValueProps({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.sand.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          _ValueProp(
            icon: Icons.verified_outlined,
            label: const FreshnessText(),
          ),
          _ValueProp(
            icon: Icons.payments_outlined,
            label: Text(s.t('cashOnDelivery')),
          ),
          _ValueProp(
            icon: Icons.ac_unit_rounded,
            label: Text(s.t('chilledDeliveryBenefit')),
          ),
        ],
      ),
    );
  }
}

class _ValueProp extends StatelessWidget {
  const _ValueProp({required this.icon, required this.label});

  final IconData icon;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.white,
            child: Icon(icon, color: AppColors.forestDark, size: 22),
          ),
          const SizedBox(height: 7),
          DefaultTextStyle(
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
                    ) ??
                const TextStyle(),
            child: label,
          ),
        ],
      ),
    );
  }
}
