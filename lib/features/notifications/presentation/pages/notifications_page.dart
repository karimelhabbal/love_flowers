import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/state_views.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    di.sl<NotificationsCubit>().subscribe();
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _delete(BuildContext context, String id) async {
    final s = AppStrings.read(context);
    final deleted = await di.sl<NotificationsCubit>().deleteNotification(id);
    if (deleted && context.mounted) _toast(context, s.t('notificationDeleted'));
  }

  Future<void> _deleteAll(BuildContext context) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('clearAllNotifications')),
        content: Text(s.t('clearAllNotificationsConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await di.sl<NotificationsCubit>().clearNotifications();
    if (deleted && context.mounted) _toast(context, s.t('notificationsCleared'));
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cubit = di.sl<NotificationsCubit>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back(context);
      },
      child: Scaffold(
        appBar: AppBar(
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            tooltip: s.t('back'),
            onPressed: () => _back(context),
            icon: Icon(DirectionalIcons.back(context)),
          ),
          title: Text(
            s.t('notificationsTitle'),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: s.t('home'),
              onPressed: () => context.go('/home'),
              icon: const Icon(Icons.home_outlined),
            ),
            BlocBuilder<NotificationsCubit, NotificationsState>(
              builder: (context, state) {
                if (state.items.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  tooltip: s.t('clearAllNotifications'),
                  onPressed: () => _deleteAll(context),
                  icon: const Icon(Icons.delete_sweep_outlined),
                );
              },
            ),
            BlocBuilder<NotificationsCubit, NotificationsState>(
              builder: (context, state) {
                if (state.unreadCount == 0) return const SizedBox.shrink();
                return TextButton(
                  onPressed: () => cubit.markAllRead(),
                  child: Text(s.t('markAllRead')),
                );
              },
            ),
          ],
        ),
        body: BlocConsumer<NotificationsCubit, NotificationsState>(
          bloc: cubit,
          listenWhen: (previous, current) =>
              current.message != null && current.message != previous.message,
          listener: (context, state) {
            final message = state.message;
            if (message == null) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          },
          builder: (context, state) {
            if (state.status == NotificationsStatus.initial ||
                state.status == NotificationsStatus.loading) {
              return const LoadingView();
            }
            if (state.status == NotificationsStatus.failure &&
                state.items.isEmpty) {
              return ErrorView(
                message: s.t('notificationsLoadError'),
                onRetry: () => cubit.retry(),
              );
            }
            if (state.items.isEmpty) {
              return RefreshIndicator(
                onRefresh: () => cubit.load(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.65,
                      child: EmptyView(
                        title: s.t('noNotifications'),
                        subtitle: s.t('noNotificationsSubtitle'),
                        icon: Icons.notifications_none_rounded,
                        actionLabel: s.t('browseFlowers'),
                        onAction: () => context.go('/shop'),
                      ),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => cubit.load(),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                itemCount: state.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  final scheme = Theme.of(context).colorScheme;
                  final locale = s.isArabic ? 'ar_EG' : 'en_US';
                  return Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                    onDismissed: (_) => _delete(context, item.id),
                    child: Card(
                      margin: EdgeInsets.zero,
                      color: item.isRead
                          ? scheme.surfaceContainerLow
                          : scheme.secondaryContainer.withValues(alpha: 0.55),
                      child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        cubit.markRead(item.id);
                        if (item.orderId.isNotEmpty) {
                          context.push('/orders/${item.orderId}');
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: scheme.surface,
                              child: Icon(
                                item.orderId.isEmpty
                                    ? Icons.notifications_none_rounded
                                    : Icons.local_florist_outlined,
                                color: scheme.primary,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title(s.isArabic),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: item.isRead
                                                    ? FontWeight.w600
                                                    : FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      if (!item.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.body(s.isArabic),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Text(
                                        item.createdAt == null
                                            ? ''
                                            : DateFormat(
                                                'd MMM · h:mm a',
                                                locale,
                                              ).format(
                                                item.createdAt!.toLocal(),
                                              ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(fontSize: 10),
                                      ),
                                      const Spacer(),
                                      if (item.orderId.isNotEmpty)
                                        Row(
                                          children: [
                                            Text(
                                              s.t('trackOrder'),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: scheme.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Icon(
                                              DirectionalIcons.forward(context),
                                              size: 13,
                                              color: scheme.primary,
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 2),
                            IconButton(
                              tooltip: s.t('deleteNotification'),
                              onPressed: () => _delete(context, item.id),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                              ),
                              color: scheme.onSurfaceVariant,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 36,
                                height: 36,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
