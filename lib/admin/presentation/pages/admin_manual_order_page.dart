import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/auth/domain/entities/app_user.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminManualOrderPage extends StatefulWidget {
  const AdminManualOrderPage({super.key});

  @override
  State<AdminManualOrderPage> createState() => _AdminManualOrderPageState();
}

class _AdminManualOrderPageState extends State<AdminManualOrderPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController(text: 'ط§ظ„ظ‚ط§ظ‡ط±ط©');
  final _district = TextEditingController();
  final _street = TextEditingController();
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _apartment = TextEditingController();
  final _landmark = TextEditingController();
  final _notes = TextEditingController();
  final _search = TextEditingController();
  final _checkoutKey = IdGenerator.uuidV4();
  final Map<String, int> _quantities = <String, int>{};

  String? _customerId;
  String? _zoneId;
  DateTime _date = DateTime.now();
  String _slot = '18:00-21:00';

  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadManualOrderData();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _city,
      _district,
      _street,
      _building,
      _floor,
      _apartment,
      _landmark,
      _notes,
      _search,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(AdminState state) async {
    final s = AppStrings.read(context);
    if (!_formKey.currentState!.validate()) return;
    if (_zoneId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('deliveryZoneRequired'))));
      return;
    }
    if (_quantities.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('noProductsSelected'))));
      return;
    }
    final number = await di.sl<AdminCubit>().createManualOrder(
      customerId: _customerId!,
      checkoutKey: _checkoutKey,
      deliveryDate: DateFormat('yyyy-MM-dd').format(_date),
      deliveryTimeSlot: _slot,
      customerNotes: _notes.text.trim(),
      address: <String, dynamic>{
        'zone_id': _zoneId,
        'recipient_name': _name.text.trim(),
        'recipient_phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'district': _district.text.trim(),
        'street': _street.text.trim(),
        'building': _building.text.trim(),
        'floor': _floor.text.trim(),
        'apartment': _apartment.text.trim(),
        'landmark': _landmark.text.trim(),
        'notes': _notes.text.trim(),
      },
      items: _quantities.entries
          .map(
            (entry) => <String, dynamic>{
              'product_id': entry.key,
              'quantity': entry.value,
            },
          )
          .toList(),
    );
    if (!mounted) return;
    if (number == null || number.isEmpty) {
      final message = di.sl<AdminCubit>().state.message ?? s.t('errorGeneric');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    di.sl<AdminCubit>().loadOrders();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${s.t('manualOrderCreated')} · $number')),
    );
    context.pop(true);
  }

  double _estimate(AdminState state) {
    var subtotal = 0.0;
    for (final product in state.products) {
      final quantity = _quantities[product.id] ?? 0;
      subtotal += product.effectivePrice * quantity;
    }
    final zone = _zone(state.zones);
    return subtotal + (zone?.fee ?? 0);
  }

  DeliveryZoneEntity? _zone(List<DeliveryZoneEntity> zones) {
    for (final zone in zones) {
      if (zone.id == _zoneId) return zone;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          s.t('manualOrder'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        bloc: di.sl<AdminCubit>(),
        builder: (context, state) {
          if (state.status == AdminStatus.loading ||
              state.status == AdminStatus.initial) {
            return const LoadingView();
          }
          if (state.status == AdminStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => di.sl<AdminCubit>().loadManualOrderData(),
            );
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _Section(
                  icon: Icons.person_outline_rounded,
                  title: s.t('selectCustomer'),
                  child: DropdownButtonFormField<String>(
                    initialValue: _customerId,
                    validator: (value) =>
                        value == null ? s.t('validationError') : null,
                    decoration: InputDecoration(labelText: s.t('customer')),
                    items: [
                      for (final customer in state.customers)
                        DropdownMenuItem(
                          value: customer.id,
                          child: Text(
                            customer.displayName.isEmpty
                                ? customer.email
                                : '${customer.displayName} · ${customer.email}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _customerId = value;
                        final customer = _customer(state.customers);
                        if (customer != null) {
                          _name.text = customer.displayName;
                          _phone.text = customer.phone;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 14),
                _Section(
                  icon: Icons.location_on_outlined,
                  title: s.t('deliveryAddressDetails'),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _zoneId,
                        decoration: InputDecoration(
                          labelText: s.t('selectDeliveryZone'),
                        ),
                        items: [
                          for (final zone in state.zones)
                            DropdownMenuItem(
                              value: zone.id,
                              child: Text(
                                '${zone.name(s.isArabic)} · ${s.money(zone.fee)}',
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() => _zoneId = value),
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        label: s.t('fullName'),
                        controller: _name,
                        validator: (value) => _required(value, s),
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        label: s.t('phone'),
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        validator: (value) => _required(value, s),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              label: s.t('city'),
                              controller: _city,
                              validator: (value) => _required(value, s),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppTextField(
                              label: s.t('district'),
                              controller: _district,
                              validator: (value) => _required(value, s),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        label: s.t('street'),
                        controller: _street,
                        validator: (value) => _required(value, s),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              label: s.t('building'),
                              controller: _building,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppTextField(
                              label: s.t('floor'),
                              controller: _floor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppTextField(
                              label: s.t('apartment'),
                              controller: _apartment,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppTextField(
                        label: s.t('notes'),
                        controller: _notes,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _Section(
                  icon: Icons.calendar_today_outlined,
                  title: s.t('deliveryDateTime'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          for (var index = 0; index < 3; index++) ...[
                            if (index > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _DateTile(
                                date: DateTime(
                                  DateTime.now().year,
                                  DateTime.now().month,
                                  DateTime.now().day + index,
                                ),
                                selected:
                                    _date.year == DateTime.now().year &&
                                    _date.month == DateTime.now().month &&
                                    _date.day == DateTime.now().day + index,
                                onTap: (date) => setState(() => _date = date),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final slot in const [
                            '09:00-12:00',
                            '18:00-21:00',
                            '20:30-23:30',
                          ])
                            ChoiceChip(
                              label: Text(slot),
                              selected: _slot == slot,
                              onSelected: (_) => setState(() => _slot = slot),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _Section(
                  icon: Icons.local_florist_outlined,
                  title: s.t('orderProducts'),
                  trailing: Text(
                    '${_quantities.values.fold<int>(0, (a, b) => a + b)} ${s.t('items')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: s.t('searchProducts'),
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final product in _filtered(state.products))
                        _ProductRow(
                          product: product,
                          quantity: _quantities[product.id] ?? 0,
                          onChanged: (quantity) => setState(() {
                            if (quantity < 1) {
                              _quantities.remove(product.id);
                            } else if (quantity <= product.stock) {
                              _quantities[product.id] = quantity;
                            }
                          }),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<AdminCubit, AdminState>(
        bloc: di.sl<AdminCubit>(),
        builder: (context, state) {
          return Container(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              12 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('estimatedTotal'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        s.money(_estimate(state)),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: state.status == AdminStatus.saving
                      ? null
                      : () => _submit(state),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: state.status == AdminStatus.saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.receipt_long_outlined, size: 18),
                  label: Text(s.t('placeOrder')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  AppUser? _customer(List<AppUser> customers) {
    for (final customer in customers) {
      if (customer.id == _customerId) return customer;
    }
    return null;
  }

  List<ProductEntity> _filtered(List<ProductEntity> products) {
    final query = _search.text.trim().toLowerCase();
    return products.where((product) {
      if (!product.isActive) return false;
      if (query.isEmpty) return true;
      return '${product.nameAr} ${product.nameEn}'.toLowerCase().contains(
        query,
      );
    }).toList();
  }

  String? _required(String? value, AppStrings s) {
    return value == null || value.trim().isEmpty
        ? s.t('validationError')
        : null;
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.forest),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                trailing ?? const SizedBox.shrink(),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onTap(date),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryContainer.withValues(alpha: 0.5)
              : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.forest : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Column(
          children: [
            Text(
              DateFormat('EEE', 'en_US').format(date),
              style: const TextStyle(fontSize: 10),
            ),
            Text(
              DateFormat('d/M').format(date),
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.quantity,
    required this.onChanged,
  });

  final ProductEntity product;
  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name(s.isArabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${s.money(product.effectivePrice)} · ${s.t('availableStock')}: ${product.stock}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: quantity > 0 ? () => onChanged(quantity - 1) : null,
            icon: const Icon(Icons.remove_circle_outline, size: 20),
          ),
          Text('$quantity'),
          IconButton(
            onPressed: quantity < product.stock
                ? () => onChanged(quantity + 1)
                : null,
            icon: const Icon(Icons.add_circle_outline, size: 20),
          ),
        ],
      ),
    );
  }
}
