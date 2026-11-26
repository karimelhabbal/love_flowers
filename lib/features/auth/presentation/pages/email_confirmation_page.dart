import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/flower_mark.dart';
import '../cubit/auth_cubit.dart';

class EmailConfirmationPage extends StatefulWidget {
  const EmailConfirmationPage({super.key});

  @override
  State<EmailConfirmationPage> createState() => _EmailConfirmationPageState();
}

class _EmailConfirmationPageState extends State<EmailConfirmationPage> {
  static const _resendDelay = 55;
  Timer? _timer;
  int _secondsRemaining = _resendDelay;
  String _email = '';
  String? _returnTo;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final query = GoRouterState.of(context).uri.queryParameters;
    _email = query['email']?.trim() ?? '';
    _returnTo = query['then'];
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _secondsRemaining == 0) return;
      setState(() => _secondsRemaining--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    final s = AppStrings.read(context);
    final success = await di.sl<AuthCubit>().resendConfirmation(_email);
    if (!mounted) return;
    if (success) {
      setState(() => _secondsRemaining = _resendDelay);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('authConfirmationResent'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('errorGeneric'))),
      );
    }
  }

  void _continueToLogin() {
    final query = <String, String>{'email': _email};
    if (_returnTo != null &&
        _returnTo!.startsWith('/') &&
        !_returnTo!.startsWith('//')) {
      query['then'] = _returnTo!;
    }
    context.go('/login?${Uri(queryParameters: query).query}');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final hasEmail = _email.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.t('back'),
          onPressed: () => context.go('/register'),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.t('verificationCode')),
            const SizedBox(width: 8),
            const FlowerMark(size: 24),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.t('myAccount'),
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatusPill(
                          label: s.t('confirmationWaiting'),
                          selected: true,
                        ),
                        _StatusPill(label: s.t('confirmationComplete')),
                        _StatusPill(label: s.t('confirmationExpired')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 150,
                          decoration: BoxDecoration(
                            color: AppColors.sand,
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        Container(
                          width: 210,
                          height: 104,
                          margin: const EdgeInsets.only(top: 42),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.ink.withValues(alpha: 0.08),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                        ),
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: AppColors.tertiary,
                          child: const Icon(
                            Icons.local_florist_outlined,
                            color: AppColors.blush,
                            size: 30,
                          ),
                        ),
                        Positioned(
                          bottom: 14,
                          child: Icon(
                            Icons.mark_email_read_outlined,
                            color: Theme.of(context).colorScheme.primary,
                            size: 34,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          s.t('verifyEmail'),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.t('authCheckEmail'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.t('authConfirmationSent'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  if (hasEmail)
                    Center(
                      child: SelectableText(
                        _email,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    )
                  else
                    Text(
                      s.t('confirmationEmailMissing'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.secondaryContainer,
                            child: Icon(
                              Icons.touch_app_outlined,
                              color: AppColors.forest,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.t('confirmationNextStep'),
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.t('confirmationNextStepBody'),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: !hasEmail || _secondsRemaining > 0
                        ? null
                        : _resend,
                    icon: const Icon(Icons.forward_to_inbox_outlined),
                    label: Text(
                      _secondsRemaining > 0
                          ? '${s.t('authResendConfirmation')} '
                              '($_secondsRemaining ${s.t('secondsShort')})'
                          : s.t('authResendConfirmation'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _continueToLogin,
                    child: Text(s.t('confirmationIHaveConfirmed')),
                  ),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text(s.t('confirmationChangeEmail')),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.t('confirmationSpamHint'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(
        selected ? Icons.mail_outline_rounded : Icons.check_circle_outline,
        size: 16,
        color: selected ? AppColors.white : AppColors.muted,
      ),
      label: Text(label),
      backgroundColor:
          selected ? AppColors.forest : Theme.of(context).colorScheme.surface,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.ink,
      ),
      side: BorderSide.none,
    );
  }
}
