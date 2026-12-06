import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../features/orders/domain/entities/order.dart';
import 'admin_shared_widgets.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({
    super.key,
    required this.stats,
    required this.orders,
  });

  final Map<String, num> stats;
  final List<OrderEntity> orders;

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  int _range = 0;

  List<OrderEntity> _filteredOrders() {
    final now = DateTime.now();
    return widget.orders.where((order) {
      final created = order.createdAt;
      if (created == null) return false;
      final localCreated = created.toLocal();
      final today = DateTime(now.year, now.month, now.day);
      final orderDate = DateTime(
        localCreated.year,
        localCreated.month,
        localCreated.day,
      );
      final diff = today.difference(orderDate).inDays;
      return switch (_range) {
        0 => diff == 0,
        1 => diff == 1,
        _ => diff >= 0 && diff < 7,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final stats = widget.stats;
    final orders = _filteredOrders();
    // KPIs must follow the selected range; showing global totals above a
    // filtered order list is misleading. Cancelled orders never count as
    // sales, matching the reports screen and the server-side revenue rule.
    final billableOrders = orders
        .where((order) => order.status != OrderStatus.cancelled)
        .toList();
    final rangeRevenue = billableOrders.fold<double>(
      0,
      (sum, order) => sum + order.total,
    );
    final preparingOrders = orders
        .where(
          (order) =>
              order.status == OrderStatus.preparing ||
              order.status == OrderStatus.ready,
        )
        .toList();
    final cashOrders = orders
        .where((order) => order.paymentMethod == 'cash_on_delivery')
        .length;
    final cards = [
      (
        _range == 0 ? s.t('salesToday') : s.t('revenue'),
        s.money(rangeRevenue),
        Icons.attach_money_rounded,
      ),
      (
        s.t('preparingOrders'),
        '${preparingOrders.length}',
        Icons.hourglass_top_rounded,
      ),
      (s.t('cashOrders'), '$cashOrders', Icons.payments_outlined),
      (
        s.t('lowStockItems'),
        '${stats['lowStock'] ?? 0}',
        Icons.warning_amber_rounded,
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                constraints.maxWidth < 720
                    ? s.t('overviewGroup')
                    : s.t('dashboard'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium,
              );
              Widget rangeChip(int value, String label) => ChoiceChip(
                label: Text(label),
                selected: _range == value,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _range = value),
              );
              // On phones the heading gets its own line and the range options
              // wrap as chips. Keeping them in one Expanded row let the
              // selected segment squeeze "لوحة التحكم" until it wrapped one
              // letter per line, which looked like a rotated word.
              if (constraints.maxWidth < 720) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        rangeChip(0, s.t('today')),
                        rangeChip(1, s.t('yesterday')),
                        rangeChip(2, s.t('last7DaysLabel')),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 12),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 0, label: Text(s.t('today'))),
                      ButtonSegment(value: 1, label: Text(s.t('yesterday'))),
                      ButtonSegment(
                        value: 2,
                        label: Text(s.t('last7DaysLabel')),
                      ),
                    ],
                    selected: {_range},
                    onSelectionChanged: (value) =>
                        setState(() => _range = value.first),
                    style: ButtonStyle(
                      padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth < 600
                  ? (constraints.maxWidth - 12) / 2
                  : 210.0;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: cards
                    .map(
                      (card) => SizedBox(
                        width: cardWidth,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(card.$3, color: AppColors.sage, size: 20),
                                const SizedBox(height: 8),
                                Text(
                                  card.$1,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  card.$2,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final chart = _OrdersVolumeCard(
                orders: orders,
                range: _range,
                isArabic: s.isArabic,
              );
              final workstation = _WorkstationCard(orders: preparingOrders);
              if (constraints.maxWidth < 900) {
                return Column(
                  children: [chart, const SizedBox(height: 16), workstation],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: chart),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: workstation),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const ColdStorageSopCard(),
          const SizedBox(height: 24),
          Text(
            s.t('quickActions'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _QuickAction(
                icon: Icons.receipt_long_outlined,
                label: s.t('orders'),
                onTap: () => context.go('/admin/orders'),
              ),
              _QuickAction(
                icon: Icons.local_florist_outlined,
                label: s.t('products'),
                onTap: () => context.go('/admin/products'),
              ),
              _QuickAction(
                icon: Icons.inventory_2_outlined,
                label: s.t('flowerStock'),
                onTap: () => context.go('/admin/inventory'),
              ),
              _QuickAction(
                icon: Icons.auto_awesome_outlined,
                label: s.t('bespokeOrders'),
                onTap: () => context.go('/admin/bespoke-orders'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('recentOrders'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/orders'),
                child: Text(s.t('viewAll')),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            clipBehavior: Clip.antiAlias,
            child: orders.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(s.t('noOrders')),
                  )
                : Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        color: AppColors.surfaceLow,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                s.t('orderNumber'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                s.t('customer'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                s.t('total'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                s.t('orderStatus'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...orders.take(6).map((order) {
                        final number = order.orderNumber.isNotEmpty
                            ? order.orderNumber
                            : order.id.substring(
                                0,
                                order.id.length.clamp(0, 8),
                              );
                        return InkWell(
                          onTap: () => context.go('/admin/orders/${order.id}'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '#$number',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    order.customerName.isEmpty
                                        ? order.customerPhone
                                        : order.customerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    s.money(order.total),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                                Expanded(
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryContainer
                                            .withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        s.t(order.status.labelKey),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.forestDark,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrdersVolumeCard extends StatelessWidget {
  const _OrdersVolumeCard({
    required this.orders,
    required this.range,
    required this.isArabic,
  });

  final List<OrderEntity> orders;
  final int range;
  final bool isArabic;

  List<int> _values() {
    final values = List<int>.filled(range == 2 ? 7 : 6, 0);
    final now = DateTime.now();
    for (final order in orders) {
      final createdAt = order.createdAt?.toLocal();
      if (createdAt == null) continue;
      final index = range == 2
          ? 6 -
                DateTime(now.year, now.month, now.day)
                    .difference(
                      DateTime(createdAt.year, createdAt.month, createdAt.day),
                    )
                    .inDays
          : createdAt.hour ~/ 4;
      if (index >= 0 && index < values.length) values[index]++;
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.t('ordersHourly'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              s.t(range == 2 ? 'last7DaysLabel' : 'orderVolume'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            if (orders.isEmpty)
              SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    s.t('noOrders'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 190,
                child: CustomPaint(
                  painter: _OrdersVolumePainter(
                    values: _values(),
                    lineColor: context.accentText,
                    fillColor: context.accentText.withValues(alpha: 0.14),
                    gridColor: context.isDarkMode
                        ? AppColors.darkOutline
                        : AppColors.sand,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${orders.length} ${s.t('orders').toLowerCase()}',
                textAlign: isArabic ? TextAlign.start : TextAlign.end,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrdersVolumePainter extends CustomPainter {
  const _OrdersVolumePainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });

  final List<int> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalInset = 8.0;
    const verticalInset = 8.0;
    final chartWidth = size.width - horizontalInset * 2;
    final chartHeight = size.height - verticalInset * 2;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var row = 0; row < 4; row++) {
      final y = verticalInset + chartHeight * row / 3;
      canvas.drawLine(
        Offset(horizontalInset, y),
        Offset(size.width - horizontalInset, y),
        gridPaint,
      );
    }
    if (values.isEmpty) return;

    final maximum = values.fold<int>(0, (current, value) {
      return value > current ? value : current;
    });
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          horizontalInset + chartWidth * index / (values.length - 1),
          verticalInset +
              chartHeight -
              chartHeight * values[index] / (maximum == 0 ? 1 : maximum),
        ),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final middleX = (previous.dx + current.dx) / 2;
      line.cubicTo(
        middleX,
        previous.dy,
        middleX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height - verticalInset)
      ..lineTo(points.first.dx, size.height - verticalInset)
      ..close();
    canvas.drawPath(area, Paint()..color = fillColor);
    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _OrdersVolumePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.gridColor != gridColor;
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.subtleSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: context.accentText),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: context.primaryText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkstationCard extends StatelessWidget {
  const _WorkstationCard({required this.orders});

  final List<OrderEntity> orders;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('workstationStatus'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Icon(Icons.content_cut_rounded, color: context.accentText),
              ],
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(s.t('noActiveOrders')),
              )
            else
              ...orders.take(4).map((order) {
                final number = order.orderNumber.isNotEmpty
                    ? order.orderNumber
                    : order.id.substring(0, order.id.length.clamp(0, 8));
                final productName = order.items.isEmpty
                    ? s.t('orderItems')
                    : order.items.first.name(s.isArabic);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('#$number · ${s.t(order.status.labelKey)}'),
                  trailing: Text(s.money(order.total)),
                );
              }),
          ],
        ),
      ),
    );
  }
}
