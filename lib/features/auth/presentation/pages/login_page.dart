import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/auth_navigation.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/flower_mark.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/google_sign_in_button.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _prefilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    _prefilled = true;
    final email = GoRouterState.of(context).uri.queryParameters['email'];
    if (email != null && email.isNotEmpty) _email.text = email;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _returnPath() {
    final then = GoRouterState.of(context).uri.queryParameters['then'];
    return then != null && then.startsWith('/') && !then.startsWith('//')
        ? then
        : null;
  }

  String _destination() => landingPathForRole(
    isAdmin: di.sl<AuthCubit>().state.isAdmin,
    returnPath: _returnPath(),
  );

  String _authRoute(String path) {
    final then = _returnPath();
    return then == null ? path : '$path?then=${Uri.encodeComponent(then)}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final cubit = di.sl<AuthCubit>();
    final ok = await cubit.signIn(email: _email.text, password: _password.text);
    // Never navigate on a session that has no resolved profile/role.
    if (ok && mounted && cubit.state.isAuthenticated) {
      context.go(_destination());
    }
  }

  Future<void> _googleSignIn() async {
    final cubit = di.sl<AuthCubit>();
    final ok = await cubit.signInWithGoogle();
    if (!mounted) return;
    if (ok && cubit.state.isAuthenticated) {
      context.go(_destination());
    }
  }

  Future<void> _resendConfirmation() async {
    final s = AppStrings.read(context);
    final email = _email.text.trim();
    if (email.isEmpty) return;
    final ok = await di.sl<AuthCubit>().resendConfirmation(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.t(ok ? 'authConfirmationSent' : 'errorGeneric')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocConsumer<AuthCubit, AuthState>(
      bloc: di.sl<AuthCubit>(),
      listener: (context, state) {
        if (state.status == AuthStatus.failure && state.errorCode != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(s.errorText(state.errorCode))));
        } else if (state.status == AuthStatus.emailConfirmationRequired) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(s.t('authEmailNotConfirmed'))));
        } else if (state.status == AuthStatus.profileMissing) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.t('authProfileMissing'))));
        } else if (state.isAuthenticated) {
          // Handles the session arriving from the Google OAuth deep link.
          context.go(_destination());
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        tooltip: s.t('back'),
                        onPressed: () => context.go('/home'),
                        icon: Icon(DirectionalIcons.back(context)),
                      ),
                    ),
                    const FlowerMark(size: 88),
                    const SizedBox(height: 20),
                    Text(
                      s.t('welcomeBack'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.t('tagline'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                    if (state.status == AuthStatus.emailConfirmationRequired ||
                        GoRouterState.of(context)
                                .uri
                                .queryParameters['confirm'] ==
                            '1') ...[
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.blush,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('authCheckEmail'),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(color: AppColors.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.t('authEmailNotConfirmed'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: _resendConfirmation,
                                child: Text(s.t('authResendConfirmation')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    GoogleSignInButton(
                      label: s.t('continueWithGoogle'),
                      loading: state.isLoading,
                      onPressed: _googleSignIn,
                    ),
                    const SizedBox(height: 18),
                    AuthDivider(label: s.t('orContinueWithEmail')),
                    const SizedBox(height: 18),
                    AppTextField(
                      label: s.t('email'),
                      hint: 'name@example.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      controller: _email,
                      validator: (value) => Validators.email(
                        value,
                        message: s.t('validationError'),
                        domainMessage: s.t('authEmailDomainInvalid'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppTextField(
                      label: s.t('password'),
                      hint: 'ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢ط£آ¢أ¢â€ڑآ¬ط¢آ¢',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscure,
                      controller: _password,
                      suffixIcon: IconButton(
                        tooltip: s.t(
                          _obscure ? 'showPassword' : 'hidePassword',
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                      ),
                      validator: (value) => Validators.password(
                        value,
                        message: s.t('validationError'),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => context.go('/forgot-password'),
                        child: Text(s.t('resetPassword')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: state.isLoading ? null : _submit,
                      child: state.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(s.t('login')),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(s.t('noAccount')),
                        TextButton(
                          onPressed: () => context.go(_authRoute('/register')),
                          child: Text(s.t('signUp')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
