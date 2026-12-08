import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../features/auth/domain/entities/app_user.dart';
import '../../domain/entities/notification_audience.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

/// One-off message to customers. Order-event copy stays in templates; this
/// screen is for announcements, offers and service updates.
class AdminManualNotificationsView extends StatefulWidget {
  const AdminManualNotificationsView({super.key, this.cubit});

  /// Injected by tests; production resolves the dashboard singleton.
  final AdminCubit? cubit;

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
  final _search = TextEditingController();
  final _selectedIds = <String>{};
  NotificationAudience _audience = NotificationAudience.customers;
  bool _busy = false;
  bool _loadingRecipients = true;

  AdminCubit get _cubit => widget.cubit ?? di.sl<AdminCubit>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cubit.showManualNotifications();
      _loadRecipients();
    });
  }

  Future<void> _loadRecipients() async {
    await _cubit.loadNotificationRecipients();
    if (mounted) setState(() => _loadingRecipients = false);
  }

  @override
  void dispose() {
    _titleAr.dispose();
    _titleEn.dispose();
    _bodyAr.dispose();
    _bodyEn.dispose();
    _search.dispose();
    super.dispose();
  }

  List<AppUser> _recipients(List<AppUser> customers) {
    return switch (_audience) {
      NotificationAudience.all => customers,
      NotificationAudience.customers =>
        customers.where((user) => !user.isAdmin).toList(),
      NotificationAudience.admins =>
        customers.where((user) => user.isAdmin).toList(),
      NotificationAudience.selected => customers
          .where((user) => _selectedIds.contains(user.id))
          .toList(),
    };
  }

  String _audienceLabel(AppStrings s, NotificationAudience audience) {
    return switch (audience) {
      NotificationAudience.all => s.t('everyone'),
      NotificationAudience.customers => s.t('customersOnly'),
      NotificationAudience.admins => s.t('adminsOnly'),
      NotificationAudience.selected => s.t('selectedUsers'),
    };
  }

  String _userName(AppStrings s, AppUser user) {
    if (user.fullName.trim().isNotEmpty) return user.fullName.trim();
    if (user.phone.trim().isNotEmpty) return user.phone.trim();
    if (user.email.trim().isNotEmpty) return user.email.trim();
    return s.t('customer');
  }

  List<AppUser> _filteredRecipients(
    AppStrings s,
    List<AppUser> customers,
  ) {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return customers;
    return customers.where((user) {
      return _userName(s, user).toLowerCase().contains(query) ||
          user.phone.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _send(AppStrings s, List<AppUser> customers) async {
    if (!_formKey.currentState!.validate() || _busy) return;
    final recipients = _recipients(customers);
    if (recipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('noRecipientsSelected'))),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('confirm')),
        content: Text(
          '${s.t('willSendTo')} ${recipients.length} '
          '${s.t('notificationRecipients')}.\n'
          '${s.t('notificationAudience')}: ${_audienceLabel(s, _audience)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.t('sendNotification')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final count = await _cubit.sendManualNotification(
      titleAr: _titleAr.text.trim(),
      titleEn: _titleEn.text.trim(),
      bodyAr: _bodyAr.text.trim(),
      bodyEn: _bodyEn.text.trim(),
      audience: _audience,
      userIds: _selectedIds.toList(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    final message = count == null
        ? (_cubit.state.message ?? s.t('errorGeneric'))
        : '${s.t('notificationSentTo')} $count '
            '${s.t('notificationRecipients')}';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    if (count != null) {
      _titleAr.clear();
      _titleEn.clear();
      _bodyAr.clear();
      _bodyEn.clear();
      setState(() {
        _selectedIds.clear();
        _audience = NotificationAudience.customers;
      });
    }
  }

  Widget _audiencePicker(AppStrings s, List<AppUser> customers) {
    final selected = _selectedIds;
    final filtered = _filteredRecipients(s, customers);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('notificationAudience'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: NotificationAudience.values
              .map(
                (audience) => ChoiceChip(
                  label: Text(_audienceLabel(s, audience)),
                  selected: _audience == audience,
                  showCheckmark: false,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _audience = audience),
                ),
              )
              .toList(),
        ),
        if (_audience == NotificationAudience.selected) ...[
          const SizedBox(height: 10),
          Text(
            s.t('selectRecipientsHint'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          AppTextField(
            controller: _search,
            label: s.t('searchRecipients'),
            prefixIcon: Icons.search_rounded,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          if (_loadingRecipients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    s.t('loadingRecipients'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                s.t('noRecipientsFound'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            Container(
              constraints: const BoxConstraints(maxHeight: 260),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.sand),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final user = filtered[index];
                  final name = _userName(s, user);
                  return CheckboxListTile(
                    dense: true,
                    value: selected.contains(user.id),
                    onChanged: _busy
                        ? null
                        : (checked) => setState(() {
                            if (checked == true) {
                              selected.add(user.id);
                            } else {
                              selected.remove(user.id);
                            }
                          }),
                    title: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      user.phone.trim().isNotEmpty
                          ? user.phone.trim()
                          : user.isAdmin
                          ? s.t('admin')
                          : s.t('customer'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.t('selectedRecipients')}: ${selected.length}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              TextButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => setState(selected.clear),
                child: Text(s.t('clearSelection')),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AdminCubit, AdminState>(
      bloc: _cubit,
      builder: (context, state) {
        final customers = state.customers;
        final recipients = _recipients(customers);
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        label: s.t('notificationTitleAr'),
                        controller: _titleAr,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationTitleEn'),
                        controller: _titleEn,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationBodyAr'),
                        controller: _bodyAr,
                        maxLines: 3,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: s.t('notificationBodyEn'),
                        controller: _bodyEn,
                        maxLines: 3,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? s.t('validationError')
                            : null,
                      ),
                      const SizedBox(height: 18),
                      _audiencePicker(s, customers),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.subtleSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              recipients.isEmpty
                                  ? Icons.error_outline_rounded
                                  : Icons.groups_2_outlined,
                              size: 20,
                              color: recipients.isEmpty
                                  ? AppColors.danger
                                  : context.accentText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                recipients.isEmpty
                                    ? s.t('noRecipientsSelected')
                                    : '${s.t('willSendTo')} '
                                        '${recipients.length} '
                                        '${s.t('notificationRecipients')}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton.icon(
                          onPressed: _busy || recipients.isEmpty
                              ? null
                              : () => _send(s, customers),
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
