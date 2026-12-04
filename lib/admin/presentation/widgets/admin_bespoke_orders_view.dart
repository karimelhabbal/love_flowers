import 'package:flutter/material.dart';

import '../../../app/localization/app_strings.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/orders/domain/entities/order.dart';
import 'admin_orders_view.dart';
import 'admin_shared_widgets.dart';

class AdminBespokeOrdersView extends StatefulWidget {
  const AdminBespokeOrdersView({
    super.key,
    required this.orders,
    required this.isSaving,
  });

  final List<OrderEntity> orders;
  final bool isSaving;

  @override
  State<AdminBespokeOrdersView> createState() => _AdminBespokeOrdersViewState();
}

class _AdminBespokeOrdersViewState extends State<AdminBespokeOrdersView> {
  String? _selectedOrderId;
  OrderStatus? _statusFilter;

  List<OrderEntity> get _customOrders => widget.orders
      .where(
        (order) =>
            order.items.any((item) => item.customizationLines.isNotEmpty),
      )
      .toList();

  List<OrderEntity> get _visibleOrders => _customOrders
      .where((order) => _statusFilter == null || order.status == _statusFilter)
      .toList();

  void _openOrder(BuildContext context, OrderEntity order, bool wide) {
    if (wide) {
      setState(() => _selectedOrderId = order.id);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.92,
        child: AdminOrderDetailsPanel(
          order: order,
          isSaving: widget.isSaving,
          onUpdateStatus: (status) => updateAdminOrderStatus(
            context: context,
            sheetContext: sheetContext,
            orderId: order.id,
            status: status,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final orders = _visibleOrders;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    OrderEntity? selectedOrder;
    for (final order in orders) {
      if (order.id == _selectedOrderId) {
        selectedOrder = order;
        break;
      }
    }
    selectedOrder ??= orders.isEmpty ? null : orders.first;
    final activeCount = _customOrders
        .where(
          (order) =>
              order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled,
        )
        .length;
    final preparingCount = _customOrders
        .where((order) => order.status == OrderStatus.preparing)
        .length;
    final averageValue = _customOrders.isEmpty
        ? 0
        : _customOrders.fold<double>(0, (total, order) => total + order.total) /
              _customOrders.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.t('bespokeOrders'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AdminMetricCard(
                label: s.t('activeBespokeOrders'),
                value: '$activeCount',
                icon: Icons.auto_awesome_outlined,
              ),
              AdminMetricCard(
                label: s.t('preparingOrders'),
                value: '$preparingCount',
                icon: Icons.content_cut_rounded,
              ),
              AdminMetricCard(
                label: s.t('averageOrderValue'),
                value: s.money(averageValue),
                icon: Icons.payments_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('${s.t('all')} (${_customOrders.length})'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...OrderStatus.values.map((status) {
                  final count = _customOrders
                      .where((order) => order.status == status)
                      .length;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('${s.t(status.labelKey)} ($count)'),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: orders.isEmpty
                ? EmptyView(
                    title: _customOrders.isEmpty
                        ? s.t('noActiveOrders')
                        : s.t('noMatchingOrders'),
                    subtitle: s.t('bespokeOrders'),
                    icon: Icons.auto_awesome_outlined,
                  )
                : wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: AdminOrderList(
                          orders: orders,
                          selectedOrderId: selectedOrder?.id,
                          onSelect: (order) => _openOrder(context, order, true),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: selectedOrder == null
                            ? const SizedBox.shrink()
                            : AdminOrderDetailsPanel(
                                order: selectedOrder,
                                isSaving: widget.isSaving,
                                onUpdateStatus: (status) =>
                                    updateAdminOrderStatus(
                                      context: context,
                                      orderId: selectedOrder!.id,
                                      status: status,
                                    ),
                              ),
                      ),
                    ],
                  )
                : AdminOrderList(
                    orders: orders,
                    selectedOrderId: null,
                    onSelect: (order) => _openOrder(context, order, false),
                  ),
          ),
        ],
      ),
    );
  }
}
