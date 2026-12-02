import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/directional_icons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/order.dart';
import '../cubit/orders_cubit.dart';
import '../cubit/orders_state.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    di.sl<OrdersCubit>().load();
  }

  List<OrderEntity> _filtered(List<OrderEntity> orders) {
    return switch (_tab) {
      0 =>
        orders
            .where(
              (order) =>
                  order.status != OrderStatus.delivered &&
                  order.status != OrderStatus.cancelled,
            )
            .toList(),
      1 =>
        orders.where((order) => order.status == OrderStatus.delivered).toList(),
      _ =>
        orders.where((order) => order.status == OrderStatus.cancelled).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          s.t('orderHistory'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, state) {
          if (state.status == OrdersStatus.loading ||
              state.status == OrdersStatus.initial) {
            return const LoadingView();
          }
          if (state.status == OrdersStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => di.sl<OrdersCubit>().load(),
            );
          }
          final active = _filtered(state.orders);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 2, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatusChip(
                        label: s.t('currentOrders'),
                        count: state.orders
                            .where(
                              (order) =>
                                  order.status != OrderStatus.delivered &&
                                  order.status != OrderStatus.cancelled,
                            )
                            .length,
                        selected: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatusChip(
                        label: s.t('previousOrders'),
                        count: state.orders
                            .where(
                              (order) => order.status == OrderStatus.delivered,
                            )
                            .length,
                        selected: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatusChip(
                        label: s.t('cancelledOrders'),
                        count: state.orders
                            .where(
                              (order) => order.status == OrderStatus.cancelled,
                            )
                            .length,
                        selected: _tab == 2,
                        onTap: () => setState(() => _tab = 2),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: active.isEmpty
                    ? EmptyView(
                        title: s.t('noOrders'),
                        subtitle: s.t('noOrdersSubtitle'),
                        icon: Icons.receipt_long_outlined,
                        actionLabel: s.t('continueShopping'),
                        onAction: () => context.go('/shop'),
                      )
                    : RefreshIndicator(
                        onRefresh: () => di.sl<OrdersCubit>().load(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: active.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final order = active[index];
                            return _OrderCard(
                              order: order,
                              onTap: () => context.push('/orders/${order.id}'),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderEntity order;
  final VoidCallback onTap;

  String get _reference => order.orderNumber.isNotEmpty
      ? order.orderNumber
      : order.id.substring(0, order.id.length.clamp(0, 8));

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = s.isArabic ? 'ar_EG' : 'en_US';
    final preview = order.items.isEmpty ? null : order.items.first;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '#$_reference',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '· ${s.t('cashOnDelivery')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusPill(status: order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                order.createdAt == null
                    ? ''
                    : DateFormat.yMMMd(locale)
                          .add_jm()
                          .format(order.createdAt!.toLocal()),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
              const Divider(height: 18),
              Row(
                children: [
                  if (preview != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppImage(
                        url: preview.imageUrl,
                        width: 54,
                        height: 60,
                      ),
                    )
                  else
                    Container(
                      width: 54,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.local_florist_outlined,
                        color: AppColors.sage,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preview?.name(s.isArabic) ?? s.t('yourOrder'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          '${order.items.length} ${s.t('items')}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        s.money(order.total),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.forest,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        s.t('includesTax'),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontSize: 9, color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.secondaryContainer.withValues(
                      alpha: 0.6,
                    ),
                    foregroundColor: AppColors.forestDark,
                    minimumSize: const Size.fromHeight(42),
                  ),
                  icon: Icon(DirectionalIcons.forward(context), size: 16),
                  label: Text(s.t('trackOrder')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final failed = status == OrderStatus.cancelled;
    final done = status == OrderStatus.delivered;
    final background = failed
        ? AppColors.blush
        : done
        ? AppColors.secondaryContainer
        : AppColors.secondaryContainer.withValues(alpha: 0.55);
    final foreground = failed ? AppColors.roseInk : AppColors.forestDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        s.t(status.labelKey),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.white : AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.white : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
