import 'package:flutter/material.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/orders/domain/entities/order.dart';

class AdminReportsView extends StatelessWidget {
  const AdminReportsView({
    super.key,
    required this.orders,
    required this.products,
  });

  final List<OrderEntity> orders;
  final List<ProductEntity> products;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final completed = orders
        .where((order) => order.status == OrderStatus.delivered)
        .toList();
    final cancelled = orders
        .where((order) => order.status == OrderStatus.cancelled)
        .length;
    final revenue = completed.fold<double>(
      0,
      (sum, order) => sum + order.total,
    );
    final average = completed.isEmpty ? 0.0 : revenue / completed.length;
    final cancellationRate = orders.isEmpty ? 0.0 : cancelled / orders.length;

    final now = DateTime.now();
    final days = List.generate(7, (index) {
      final day = DateTime(now.year, now.month, now.day - (6 - index));
      final total = completed
          .where((order) {
            final createdAt = order.createdAt?.toLocal();
            return createdAt != null &&
                createdAt.year == day.year &&
                createdAt.month == day.month &&
                createdAt.day == day.day;
          })
          .fold<double>(0, (sum, order) => sum + order.total);
      return (day, total);
    });
    final maxDay = days.fold<double>(
      0,
      (max, day) => day.$2 > max ? day.$2 : max,
    );

    final productRevenue = <String, double>{};
    for (final order in completed) {
      for (final item in order.items) {
        final key = item.name(s.isArabic);
        productRevenue[key] = (productRevenue[key] ?? 0) + item.lineTotal;
      }
    }
    final topProducts = productRevenue.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          s.t('reports'),
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          s.t('reportsSubtitle'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.mutedText),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric(
              label: s.t('revenue'),
              value: s.money(revenue),
              icon: Icons.attach_money_rounded,
            ),
            _Metric(
              label: s.t('averageOrderValue'),
              value: s.money(average),
              icon: Icons.trending_up_rounded,
            ),
            _Metric(
              label: s.t('deliveredOrders'),
              value: '${completed.length}',
              icon: Icons.verified_outlined,
            ),
            _Metric(
              label: s.t('cancellationRate'),
              value: '${(cancellationRate * 100).round()}%',
              icon: Icons.cancel_outlined,
              alert: cancellationRate > 0.1,
            ),
            _Metric(
              label: s.t('products'),
              value: '${products.length}',
              icon: Icons.local_florist_outlined,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('revenueLast7Days'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 190,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final day in days) ...[
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  day.$2 == 0 ? '' : '${day.$2.round()}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 9),
                                ),
                                const SizedBox(height: 4),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: maxDay == 0
                                          ? 0.02
                                          : (day.$2 / maxDay).clamp(0.02, 1),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: AppColors.forest,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${day.$1.day}/${day.$1.month}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 9),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final statusCard = _StatusBreakdown(orders: orders);
            final productsCard = _TopProducts(products: topProducts);
            if (constraints.maxWidth < 900) {
              return Column(
                children: [
                  statusCard,
                  const SizedBox(height: 16),
                  productsCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: statusCard),
                const SizedBox(width: 16),
                Expanded(child: productsCard),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    this.alert = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: alert ? AppColors.danger : context.accentText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBreakdown extends StatelessWidget {
  const _StatusBreakdown({required this.orders});

  final List<OrderEntity> orders;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('statusBreakdown'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final status in OrderStatus.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(s.t(status.labelKey))),
                    Text(
                      '${orders.where((order) => order.status == status).length}',
                      style: Theme.of(context).textTheme.labelLarge,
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

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.products});

  final List<MapEntry<String, double>> products;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('topProducts'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (products.isEmpty)
              Text(s.t('noData'))
            else
              for (final entry in products.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        s.money(entry.value),
                        style: Theme.of(context).textTheme.labelLarge,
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
