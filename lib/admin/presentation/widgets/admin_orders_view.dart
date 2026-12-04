import 'package:flutter/material.dart';

import '../../../app/di/injection_container.dart' as di;
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/directional_icons.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/orders/domain/entities/order.dart';
import '../cubit/admin_cubit.dart';
import 'admin_shared_widgets.dart';

class AdminOrdersView extends StatefulWidget {
  const AdminOrdersView({
    super.key,
    required this.orders,
    required this.isSaving,
    this.selectedOrderId,
    this.initialQuery,
  });

  final List<OrderEntity> orders;
  final bool isSaving;
  final String? selectedOrderId;
  final String? initialQuery;

  @override
  State<AdminOrdersView> createState() => _AdminOrdersViewState();
}

class _AdminOrdersViewState extends State<AdminOrdersView> {
  final _searchController = TextEditingController();
  OrderStatus? _statusFilter;
  late String? _selectedOrderId = widget.selectedOrderId;

  @override
  void initState() {
    super.initState();
    final query = widget.initialQuery?.trim();
    if (query != null && query.isNotEmpty) _searchController.text = query;
  }

  @override
  void didUpdateWidget(covariant AdminOrdersView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedOrderId != oldWidget.selectedOrderId) {
      _selectedOrderId = widget.selectedOrderId;
    }
    final selected = _selectedOrderId;
    if (selected != null &&
        !widget.orders.any((order) => order.id == selected)) {
      _selectedOrderId = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OrderEntity> _filteredOrders() {
    final query = _searchController.text.trim().toLowerCase();
    return widget.orders.where((order) {
      if (_statusFilter != null && order.status != _statusFilter) return false;
      if (query.isEmpty) return true;
      final searchable = [
        order.id,
        order.orderNumber,
        order.customerName,
        order.customerPhone,
        ...order.items.expand(
          (item) => [item.productNameAr, item.productNameEn],
        ),
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  void _openOrderDetails(BuildContext context, OrderEntity order, bool wide) {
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
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final filtered = _filteredOrders();
    OrderEntity? selectedOrder;
    for (final order in filtered) {
      if (order.id == _selectedOrderId) {
        selectedOrder = order;
        break;
      }
    }
    selectedOrder ??= filtered.isEmpty ? null : filtered.first;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('orders'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.adminManualOrder),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(s.t('manualOrder')),
              ),
              const SizedBox(width: 8),
              Text(
                '${filtered.length} / ${widget.orders.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: s.t('searchOrders'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: s.t('clear'),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('${s.t('all')} (${widget.orders.length})'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...OrderStatus.values.map((status) {
                  final count = widget.orders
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
            child: filtered.isEmpty
                ? EmptyView(
                    title: widget.orders.isEmpty
                        ? s.t('noOrders')
                        : s.t('noMatchingOrders'),
                    subtitle: s.t('noOrdersSubtitle'),
                    icon: Icons.receipt_long_outlined,
                  )
                : wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLow,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      s.t('orderNumber'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      s.t('customer'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.t('total'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.t('orderStatus'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: AdminOrderList(
                                orders: filtered,
                                selectedOrderId: selectedOrder?.id,
                                onSelect: (order) =>
                                    _openOrderDetails(context, order, true),
                              ),
                            ),
                          ],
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
                    orders: filtered,
                    selectedOrderId: null,
                    onSelect: (order) =>
                        _openOrderDetails(context, order, false),
                  ),
          ),
        ],
      ),
    );
  }
}

class AdminOrderList extends StatelessWidget {
  const AdminOrderList({
    super.key,
    required this.orders,
    required this.selectedOrderId,
    required this.onSelect,
  });

  final List<OrderEntity> orders;
  final String? selectedOrderId;
  final ValueChanged<OrderEntity> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return ListView.separated(
      padding: const EdgeInsetsDirectional.only(bottom: 12),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final order = orders[index];
        final orderNumber = order.orderNumber.isNotEmpty
            ? order.orderNumber
            : order.id.substring(0, order.id.length.clamp(0, 8));
        return Card(
          color: order.id == selectedOrderId
              ? AppColors.secondaryContainer
              : null,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelect(order),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#$orderNumber',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          order.customerName.isEmpty
                              ? order.customerPhone
                              : order.customerName,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${order.items.length} ${s.t('items')} · ${s.t(order.status.labelKey)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.money(order.total),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 4),
                  Icon(DirectionalIcons.forward(context)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AdminOrderDetailsPanel extends StatefulWidget {
  const AdminOrderDetailsPanel({
    super.key,
    required this.order,
    required this.isSaving,
    required this.onUpdateStatus,
  });

  final OrderEntity order;
  final bool isSaving;
  final ValueChanged<OrderStatus> onUpdateStatus;

  @override
  State<AdminOrderDetailsPanel> createState() => _AdminOrderDetailsPanelState();
}

class _AdminOrderDetailsPanelState extends State<AdminOrderDetailsPanel> {
  late OrderStatus _nextStatus;
  late String _fulfillmentType;
  late TextEditingController _feeController;
  bool _savingFulfillment = false;

  @override
  void initState() {
    super.initState();
    _nextStatus = widget.order.status;
    _fulfillmentType = widget.order.fulfillmentType;
    _feeController = TextEditingController(
      text: widget.order.deliveryFee.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _feeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AdminOrderDetailsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.status != widget.order.status) {
      _nextStatus = widget.order.status;
    }
    if (oldWidget.order.fulfillmentType != widget.order.fulfillmentType) {
      _fulfillmentType = widget.order.fulfillmentType;
      _feeController.text = widget.order.deliveryFee.toStringAsFixed(0);
    }
  }

  String _addressValue(String key) {
    final value = widget.order.addressSnapshot[key];
    return value is String ? value.trim() : '';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final order = widget.order;
    final orderNumber = order.orderNumber.isNotEmpty
        ? order.orderNumber
        : order.id.substring(0, order.id.length.clamp(0, 8));
    final addressParts = [
      _addressValue('delivery_city'),
      _addressValue('delivery_district'),
      _addressValue('delivery_street'),
      _addressValue('delivery_building'),
      _addressValue('delivery_floor'),
      _addressValue('delivery_apartment'),
      _addressValue('delivery_landmark'),
    ].where((part) => part.isNotEmpty).toList();
    final giftMessage = order.giftSnapshot['gift_message'];
    final allowedStatuses = [order.status, ...order.status.allowedNextStatuses];

    return Card(
      margin: EdgeInsets.zero,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.t('orderNumber')} #$orderNumber',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(label: Text(s.t(order.status.labelKey))),
              ],
            ),
            const Divider(height: 24),
            _OrderDetailSection(
              title: s.t('recipientDetails'),
              icon: Icons.person_outline_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName.isEmpty
                        ? s.t('customer')
                        : order.customerName,
                  ),
                  if (order.customerPhone.isNotEmpty) Text(order.customerPhone),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('fulfillmentType'),
              icon: Icons.storefront_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(s.t('deliverToCustomer')),
                        selected: _fulfillmentType == 'delivery',
                        onSelected: (_) => setState(() {
                          _fulfillmentType = 'delivery';
                        }),
                      ),
                      ChoiceChip(
                        label: Text(s.t('pickupFromStore')),
                        selected: _fulfillmentType == 'pickup',
                        onSelected: (_) => setState(() {
                          _fulfillmentType = 'pickup';
                          _feeController.text = '0';
                        }),
                      ),
                    ],
                  ),
                  if (_fulfillmentType == 'delivery') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _feeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('deliveryFeeAdmin'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _savingFulfillment
                        ? null
                        : () async {
                            final fee = _fulfillmentType == 'pickup'
                                ? 0.0
                                : double.tryParse(_feeController.text.trim()) ??
                                      0;
                            setState(() => _savingFulfillment = true);
                            final ok = await di
                                .sl<AdminCubit>()
                                .setOrderFulfillment(
                                  orderId: widget.order.id,
                                  fulfillmentType: _fulfillmentType,
                                  deliveryFee: fee,
                                );
                            if (!context.mounted) return;
                            setState(() => _savingFulfillment = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? s.t('fulfillmentUpdated')
                                      : s.t('errorGeneric'),
                                ),
                              ),
                            );
                          },
                    icon: _savingFulfillment
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(s.t('saveFulfillment')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('deliveryAddressDetails'),
              icon: Icons.location_on_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (addressParts.isEmpty)
                    Text(s.t('noDeliveryAddress'))
                  else
                    ...addressParts.map(
                      (part) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(part),
                      ),
                    ),
                  if (order.deliveryDate.isNotEmpty ||
                      order.deliveryTimeSlot.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        [
                          order.deliveryDate,
                          order.deliveryTimeSlot,
                        ].where((value) => value.isNotEmpty).join(' · '),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('orderItems'),
              icon: Icons.local_florist_outlined,
              child: order.items.isEmpty
                  ? Text(s.t('noProducts'))
                  : Column(
                      children: order.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.name(s.isArabic)} × ${item.quantity}',
                                    ),
                                    for (final line in item.customizationLines)
                                      Text(
                                        '• $line',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(s.money(item.computedLineTotal)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            if (giftMessage is String && giftMessage.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('giftMessage'),
                icon: Icons.mail_outline_rounded,
                child: Text(giftMessage),
              ),
            ],
            if (order.deliveryInstructions.isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('deliveryInstructions'),
                icon: Icons.notes_rounded,
                child: Text(order.deliveryInstructions),
              ),
            ],
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('paymentMethod'),
              icon: Icons.payments_outlined,
              child: Text(
                order.paymentMethod == 'cash_on_delivery'
                    ? s.t('cashOnDelivery')
                    : order.paymentMethod,
              ),
            ),
            const SizedBox(height: 16),
            _OrderDetailSection(
              title: s.t('total'),
              icon: Icons.receipt_long_outlined,
              child: Column(
                children: [
                  _OrderAmountRow(
                    label: s.t('subtotal'),
                    amount: order.subtotal,
                  ),
                  _OrderAmountRow(
                    label: s.t('deliveryFee'),
                    amount: order.deliveryFee,
                  ),
                  if (order.discount > 0)
                    _OrderAmountRow(
                      label: s.t('discount'),
                      amount: -order.discount,
                    ),
                  const Divider(height: 18),
                  _OrderAmountRow(
                    label: s.t('grandTotal'),
                    amount: order.total,
                    emphasize: true,
                  ),
                ],
              ),
            ),
            if (order.events.isNotEmpty) ...[
              const SizedBox(height: 16),
              _OrderDetailSection(
                title: s.t('orderStatus'),
                icon: Icons.history_rounded,
                child: Column(
                  children: order.events.map((event) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(
                        Icons.circle,
                        size: 10,
                        color: AppColors.sage,
                      ),
                      title: Text(s.t(event.status.labelKey)),
                      subtitle: event.note.isEmpty ? null : Text(event.note),
                    );
                  }).toList(),
                ),
              ),
            ],
            if (order.status.allowedNextStatuses.isNotEmpty) ...[
              const SizedBox(height: 18),
              DropdownButtonFormField<OrderStatus>(
                initialValue: _nextStatus,
                decoration: InputDecoration(
                  labelText: s.t('updateStatus'),
                  border: const OutlineInputBorder(),
                ),
                items: allowedStatuses
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(s.t(status.labelKey)),
                      ),
                    )
                    .toList(),
                onChanged: widget.isSaving
                    ? null
                    : (status) {
                        if (status != null) {
                          setState(() => _nextStatus = status);
                        }
                      },
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: widget.isSaving || _nextStatus == order.status
                    ? null
                    : () => widget.onUpdateStatus(_nextStatus),
                icon: widget.isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(s.t('updateStatus')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderDetailSection extends StatelessWidget {
  const _OrderDetailSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: context.isDarkMode ? AppColors.darkSage : AppColors.forest,
            ),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _OrderAmountRow extends StatelessWidget {
  const _OrderAmountRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final double amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = emphasize
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(AppStrings.of(context).money(amount), style: style),
        ],
      ),
    );
  }
}
