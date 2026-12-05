import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/notification_template.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminNotificationTemplatesView extends StatefulWidget {
  const AdminNotificationTemplatesView({super.key});

  @override
  State<AdminNotificationTemplatesView> createState() =>
      _AdminNotificationTemplatesViewState();
}

class _AdminNotificationTemplatesViewState
    extends State<AdminNotificationTemplatesView> {
  String? _busy;

  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadNotificationTemplates();
  }

  Future<void> _edit(NotificationTemplateEntity template) async {
    final s = AppStrings.read(context);
    final titleAr = TextEditingController(text: template.titleAr);
    final titleEn = TextEditingController(text: template.titleEn);
    final bodyAr = TextEditingController(text: template.bodyAr);
    final bodyEn = TextEditingController(text: template.bodyEn);
    var active = template.isActive;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(template.status),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: '${s.t('title')} (AR)',
                      controller: titleAr,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('title')} (EN)',
                      controller: titleEn,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('body')} (AR)',
                      controller: bodyAr,
                      maxLines: 3,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('body')} (EN)',
                      controller: bodyEn,
                      maxLines: 3,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      onChanged: (value) =>
                          setDialogState(() => active = value ?? true),
                      title: Text(s.t('active')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() => _busy = template.status);
      final ok = await di.sl<AdminCubit>().saveNotificationTemplate(
        NotificationTemplateEntity(
          status: template.status,
          titleAr: titleAr.text.trim(),
          titleEn: titleEn.text.trim(),
          bodyAr: bodyAr.text.trim(),
          bodyEn: bodyEn.text.trim(),
          isActive: active,
        ),
      );
      if (mounted) {
        setState(() => _busy = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? s.t('success')
                  : (di.sl<AdminCubit>().state.message ?? s.t('errorGeneric')),
            ),
          ),
        );
      }
    }
    for (final controller in [titleAr, titleEn, bodyAr, bodyEn]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AdminCubit, AdminState>(
      bloc: di.sl<AdminCubit>(),
      builder: (context, state) {
        if (state.status == AdminStatus.loading) {
          return const LoadingView();
        }
        if (state.status == AdminStatus.failure) {
          return ErrorView(
            message: state.message ?? s.t('errorGeneric'),
            onRetry: () => di.sl<AdminCubit>().loadNotificationTemplates(),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: state.notificationTemplates.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final template = state.notificationTemplates[index];
            final busy = _busy == template.status;
            return Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  template.titleAr.isEmpty ? template.status : template.titleAr,
                ),
                subtitle: Text(
                  '${template.status} · ${template.titleEn}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!template.isActive)
                      Text(
                        s.t('inactive'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      ),
                    IconButton(
                      onPressed: busy ? null : () => _edit(template),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: s.t('edit'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
