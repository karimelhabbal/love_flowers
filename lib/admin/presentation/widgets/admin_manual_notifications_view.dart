import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

/// One-off message to customers. Order-event copy stays in templates; this
/// screen is for announcements, offers and service updates.
class AdminManualNotificationsView extends StatefulWidget {
  const AdminManualNotificationsView({super.key});

  @override
  State<AdminManualNotificationsView> createState() =>
      _AdminManualNotificationsViewState();
}

class _AdminManualNotificationsViewState
    extends State<AdminManualNotificationsView> {
  final _formKey = GlobalKey<FormState>();
  final _titleAr = TextEditingController();
  final _titleEn = TextEditingController();
  final _bodyAr = TextEditingController();
  final _bodyEn = TextEditingController();
  bool _customersOnly = true;
  bool _busy = false;

  @override
  void dispose() {
    _titleAr.dispose();
    _titleEn.dispose();
    _bodyAr.dispose();
    _bodyEn.dispose();
    super.dispose();
  }

  Future<void> _send(AppStrings s) async {
    if (!_formKey.currentState!.validate() || _busy) return;
    setState(() => _busy = true);
    final recipients = await di.sl<AdminCubit>().sendManualNotification(
      titleAr: _titleAr.text.trim(),
      titleEn: _titleEn.text.trim(),
      bodyAr: _bodyAr.text.trim(),
      bodyEn: _bodyEn.text.trim(),
      customersOnly: _customersOnly,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    final cubit = di.sl<AdminCubit>();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          recipients == null
              ? cubit.state.message ?? s.t('errorGeneric')
              : '${s.t('notificationSentTo')} $recipients ${s.t('notificationRecipients')}',
        ),
      ),
    );
    if (recipients != null) {
      _titleAr.clear();
      _titleEn.clear();
      _bodyAr.clear();
      _bodyEn.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AdminCubit, AdminState>(
      bloc: di.sl<AdminCubit>(),
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            Text(
              s.t('manualNotifications'),
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              s.t('sendNotification'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.isDarkMode
                        ? AppColors.darkMuted
                        : AppColors.muted,
                  ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      AppTextField(
                        label: s.t('notificationTitleAr'),
                        controller: _titleAr,
                        validator: (value) => value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationTitleEn'),
                        controller: _titleEn,
                        validator: (value) => value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationBodyAr'),
                        controller: _bodyAr,
                        maxLines: 3,
                        validator: (value) => value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationBodyEn'),
                        controller: _bodyEn,
                        maxLines: 3,
                        validator: (value) => value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _customersOnly,
                        onChanged: _busy
                            ? null
                            : (value) =>
                                setState(() => _customersOnly = value),
                        title: Text(s.t('notificationAudience')),
                        subtitle: Text(
                          _customersOnly ? s.t('customersOnly') : s.t('everyone'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton.icon(
                          onPressed: _busy ? null : () => _send(s),
                          icon: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(s.t('sendNotification')),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
