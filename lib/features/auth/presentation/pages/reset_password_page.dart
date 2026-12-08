import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/flower_mark.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final s = AppStrings.read(context);
    final cubit = di.sl<AuthCubit>();
    final ok = await cubit.updatePassword(_password.text);
    if (!mounted) return;
    if (ok) {
      // A recovery session must not remain signed in after the password is
      // changed; sign out so the new password is actually required.
      await cubit.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('passwordUpdated'))),
      );
      context.go('/login');
      return;
    }
    // A failed update must never leave the user staring at an unchanged form.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.errorText(cubit.state.errorCode))),
    );
  }

  Widget _invalidLink(BuildContext context, AppStrings s) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.t('back'),
          onPressed: () => context.go('/login'),
          icon: Icon(DirectionalIcons.back(context)),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FlowerMark(size: 88),
              const SizedBox(height: 24),
              Text(
                s.t('resetPassword'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 12),
              Text(
                s.t('invalidResetLink'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () => context.push('/forgot-password'),
                child: Text(s.t('requestNewLink')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // Reaching this route without a recovery session means the link was used,
    // expired or opened on a different device. Do not show a form that can only
    // fail with an opaque "not authenticated" error.
    if (di.sl<AuthCubit>().state.status == AuthStatus.unauthenticated) {
      return _invalidLink(context, s);
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.t('back'),
          onPressed: () => context.go('/login'),
          icon: Icon(DirectionalIcons.back(context)),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FlowerMark(size: 88),
                const SizedBox(height: 20),
                Text(
                  s.t('resetPassword'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('resetPasswordSubtitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.mutedText,
                      ),
                ),
                const SizedBox(height: 36),
                AppTextField(
                  label: s.t('newPassword'),
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: _obscure,
                  controller: _password,
                  suffixIcon: IconButton(
                    tooltip: s.t(_obscure ? 'showPassword' : 'hidePassword'),
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                  validator: (value) => Validators.password(
                    value,
                    message: s.t('validationError'),
                    minLength: 8,
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: s.t('confirmPassword'),
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: _obscure,
                  controller: _confirmation,
                  validator: (value) {
                    if (value != _password.text) {
                      return s.t('passwordMismatch');
                    }
                    return Validators.password(
                      value,
                      message: s.t('validationError'),
                      minLength: 8,
                    );
                  },
                ),
                const SizedBox(height: 24),
                BlocBuilder<AuthCubit, AuthState>(
                  bloc: di.sl<AuthCubit>(),
                  builder: (context, state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: state.isLoading ? null : _submit,
                        child: state.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : Text(s.t('updatePassword')),
                      ),
                      if (state.status == AuthStatus.failure &&
                          state.errorCode != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          s.errorText(state.errorCode),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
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
