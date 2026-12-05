import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/order.dart';
import '../cubit/order_details_cubit.dart';

class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({
    super.key,
    required this.orderId,
    this.placed = false,
  });

  final String orderId;
  final bool placed;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: di.sl<OrderDetailsCubit>()..load(orderId),
      child: _OrderDetailsView(placed: placed, orderId: orderId),
    );
  }
}

class _OrderDetailsView extends StatelessWidget {
  const _OrderDetailsView({required this.placed, required this.orderId});

  final bool placed;
  final String orderId;

  Future<void> _copyReference(BuildContext context, String value) async {
    final s = AppStrings.read(context);
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.t('copied'))));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = s.isArabic ? 'ar_EG' : 'en_US';
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          placed ? s.t('orderConfirmedTitle') : s.t('orderDetailsTitle'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
        builder: (context, state) {
          if (state.status == OrderDetailsStatus.initial ||
              state.status == OrderDetailsStatus.loading) {
            return const LoadingView();
          }
          if (state.status == OrderDetailsStatus.failure ||
              state.order == null) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => context.read<OrderDetailsCubit>().load(orderId),
            );
          }
          final order = state.order!;
          final reference = order.orderNumber.isNotEmpty
              ? order.orderNumber
              : order.id.substring(0, order.id.length.clamp(0, 8));
          return RefreshIndicator(
            onRefresh: () => context.read<OrderDetailsCubit>().load(order.id),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (placed) ...[
                  const _SuccessBanner(),
                  const SizedBox(height: 14),
                ],
                _OrderReferenceCard(
                  reference: reference,
                  order: order,
                  locale: locale,
                  onCopy: () => _copyReference(context, '#$reference'),
                ),
                const SizedBox(height: 14),
                _ProgressCard(order: order, locale: locale),
                const SizedBox(height: 14),
                _ItemsCard(order: order),
                const SizedBox(height: 14),
                _DeliveryCard(order: order),
                const SizedBox(height: 14),
                _TotalsCard(order: order),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F1E5), Color(0xFFD1E9D5)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.cream,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.spa_outlined,
              size: 30,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.t('orderPlaced'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            s.t('orderPlacedSubtitle'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.forestDark.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }
}

class _OrderReferenceCard extends StatelessWidget {
  const _OrderReferenceCard({
    required this.reference,
    required this.order,
    required this.locale,
    required this.onCopy,
  });

  final String reference;
  final OrderEntity order;
  final String locale;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final createdAt = order.createdAt?.toLocal();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('orderReference'),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.mutedText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#$reference',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: onCopy,
                  tooltip: s.t('copy'),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceLow,
                    foregroundColor: AppColors.forest,
                  ),
                  icon: const Icon(Icons.content_copy_rounded, size: 17),
                ),
              ],
            ),
            const Divider(height: 22),
            _InfoLine(
              icon: Icons.schedule_rounded,
              label: s.t('orderDateTime'),
              value: createdAt == null
                  ? '—'
                  : DateFormat.yMMMd(locale).add_jm().format(createdAt),
            ),
            _InfoLine(
              icon: Icons.payments_outlined,
              label: s.t('paymentMethod'),
              value: order.paymentMethod == 'cash_on_delivery'
                  ? s.t('cashOnDelivery')
                  : order.paymentMethod,
            ),
            _InfoLine(
              icon: Icons.receipt_long_outlined,
              label: s.t('total'),
              value: s.money(order.total),
              emphasize: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.sage),
          const SizedBox(width: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: emphasize ? FontWeight.w700 : null,
              color: emphasize ? AppColors.forest : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.order, required this.locale});

  final OrderEntity order;
  final String locale;

  static const _statuses = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  static const _titles = [
    'statusPending',
    'statusConfirmed',
    'statusPreparing',
    'statusReady',
    'statusOutForDelivery',
    'statusDelivered',
  ];

  static const _descriptions = [
    'stage1Desc',
    'stage2Desc',
    'stage3Desc',
    'stage4Desc',
    'stage5Desc',
    'stage6Desc',
  ];

  static const _icons = [
    Icons.receipt_long_outlined,
    Icons.verified_outlined,
    Icons.local_florist_outlined,
    Icons.inventory_2_outlined,
    Icons.local_shipping_outlined,
    Icons.home_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (order.status == OrderStatus.cancelled) {
      return Card(
        margin: EdgeInsets.zero,
        color: AppColors.danger.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.cancel_rounded, color: AppColors.danger),
              const SizedBox(width: 10),
              Text(s.t('statusCancelled')),
            ],
          ),
        ),
      );
    }
    final current = order.status.stepIndex;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.psychology_alt_outlined,
                  size: 18,
                  color: context.accentText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('liveStages'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${s.t('stageWord')} ${current + 1} ${s.t('ofWord')} 6',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.mutedText),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < _statuses.length; index++)
              _StageRow(
                title: s.t(_titles[index]),
                description: s.t(_descriptions[index]),
                icon: _icons[index],
                done: index <= current,
                active: index == current,
                time: _eventTime(_statuses[index]),
                isLast: index == _statuses.length - 1,
              ),
          ],
        ),
      ),
    );
  }

  String _eventTime(OrderStatus status) {
    for (final event in order.events) {
      if (event.status == status && event.createdAt != null) {
        return DateFormat.jm(locale).format(event.createdAt!.toLocal());
      }
    }
    return '';
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.title,
    required this.description,
    required this.icon,
    required this.done,
    required this.active,
    required this.time,
    required this.isLast,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool done;
  final bool active;
  final String time;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: done ? AppColors.forest : AppColors.surfaceLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: active ? AppColors.forest : AppColors.sand,
                    width: active ? 2 : 1,
                  ),
                ),
                child: Icon(
                  done ? Icons.check_rounded : icon,
                  size: 15,
                  color: done ? AppColors.white : AppColors.muted,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: done ? AppColors.forest : AppColors.sand,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: done ? AppColors.ink : AppColors.muted,
                              ),
                        ),
                      ),
                      if (time.isNotEmpty)
                        Text(
                          time,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.mutedText),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: done ? context.mutedText : context.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_florist_outlined,
                  size: 18,
                  color: context.accentText,
                ),
                const SizedBox(width: 8),
                Text(
                  s.t('yourOrder'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                Text(
                  '${order.items.length} ${s.t('items')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppImage(
                        url: item.imageUrl,
                        width: 58,
                        height: 64,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name(s.isArabic),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '${item.quantity} × ${s.money(item.unitPrice)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          for (final line in item.customizationLines)
                            Text(
                              '• $line',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: context.mutedText),
                            ),
                          if (item.giftMessage.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.mail_outline_rounded,
                                    size: 13,
                                    color: AppColors.sage,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      item.giftMessage,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontStyle: FontStyle.italic,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.money(item.lineTotal),
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order});

  final OrderEntity order;

  String _snapshot(String key) {
    final value = order.addressSnapshot[key];
    return value is String ? value.trim() : '';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final address = [
      _snapshot('delivery_street'),
      _snapshot('delivery_building'),
      _snapshot('delivery_floor'),
      _snapshot('delivery_apartment'),
      _snapshot('delivery_district'),
      _snapshot('delivery_city'),
    ].where((part) => part.isNotEmpty).join('، ');
    final window = [
      order.deliveryDate,
      order.deliveryTimeSlot,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: context.accentText,
                ),
                const SizedBox(width: 8),
                Text(
                  s.t('deliveryDetails'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (order.isPickup)
              _DetailLine(
                icon: Icons.storefront_outlined,
                title: s.t('pickupFromStore'),
                body: s.t('pickupFromStoreBody'),
              )
            else ...[
              _DetailLine(
                icon: Icons.home_outlined,
                title: s.t('shippingAddress'),
                body: address.isEmpty ? s.t('noDeliveryAddress') : address,
              ),
              if (window.isNotEmpty)
                _DetailLine(
                  icon: Icons.schedule_rounded,
                  title: s.t('expectedDelivery'),
                  body: window,
                ),
            ],
            if (order.deliveryInstructions.isNotEmpty)
              _DetailLine(
                icon: Icons.notes_rounded,
                title: s.t('deliveryInstructions'),
                body: order.deliveryInstructions,
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.sage),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.mutedText),
                ),
                Text(body, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.order});

  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _SummaryRow(label: s.t('subtotal'), value: s.money(order.subtotal)),
            if (order.discount > 0)
              _SummaryRow(
                label: s.t('discount'),
                value: '- ${s.money(order.discount)}',
              ),
            _SummaryRow(
              label: s.t('deliveryFee'),
              value: s.money(order.deliveryFee),
            ),
            const Divider(height: 18),
            _SummaryRow(
              label: s.t('total'),
              value: s.money(order.total),
              bold: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(
            value,
            style: style?.copyWith(
              fontWeight: bold ? FontWeight.w700 : null,
              color: bold ? AppColors.forest : null,
            ),
          ),
        ],
      ),
    );
  }
}
