import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/cubit/cart_state.dart';
import '../../../catalog/domain/entities/store_settings.dart';
import '../../../catalog/domain/repositories/catalog_repository.dart';
import '../../domain/entities/address.dart';
import '../cubit/address_cubit.dart';
import '../cubit/address_state.dart';
import '../cubit/orders_cubit.dart';
import '../cubit/orders_state.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final TextEditingController _instructions;
  DateTime _deliveryDate = DateTime.now();
  String _timeSlot = '18:00-21:00';
  StoreSettingsEntity _settings = const StoreSettingsEntity();

  @override
  void initState() {
    super.initState();
    _instructions = TextEditingController();
    _timeSlot = _firstAvailableSlot(_deliveryDate);
    di.sl<OrdersCubit>().startNewCheckoutAttempt();
    di.sl<CartCubit>().load();
    di.sl<AddressCubit>().load();
    di.sl<CatalogRepository>().getStoreSettings().then((result) {
      final settings = result.valueOrNull;
      if (settings == null || !mounted) return;
      setState(() {
        _settings = settings;
        if (!_settings.deliverySlots.contains(_timeSlot)) {
          _timeSlot = _firstAvailableSlot(_deliveryDate);
        }
      });
    });
  }

  List<String> get _slotStarts => _settings.deliverySlots;

  /// A slot that already started today can no longer be promised.
  bool _isSlotAvailable(DateTime date, String slot) {
    final parts = slot.split('-').first.split(':');
    if (parts.length != 2) return true;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return true;
    final start = DateTime(date.year, date.month, date.day, hour, minute);
    return start.isAfter(DateTime.now());
  }

  String _firstAvailableSlot(DateTime date) {
    for (final slot in _slotStarts) {
      if (_isSlotAvailable(date, slot)) return slot;
    }
    return _slotStarts.first;
  }

  void _selectDate(DateTime date) {
    setState(() {
      _deliveryDate = date;
      if (!_isSlotAvailable(date, _timeSlot)) {
        _timeSlot = _firstAvailableSlot(date);
      }
    });
  }

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  List<(String, String, String)> _timeSlots(AppStrings s) => [
    ('18:00-21:00', s.t('eveningSlot'), s.t('eveningSlotNote')),
    ('20:30-23:30', s.t('nightSlot'), s.t('nightSlotNote')),
    ('09:00-12:00', s.t('morningSlot'), s.t('morningSlotNote')),
  ];

  Future<bool> _ensurePhone() async {
    final auth = di.sl<AuthCubit>();
    if ((auth.state.user?.phone ?? '').trim().isNotEmpty) return true;
    final s = AppStrings.read(context);
    final phone = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('phoneRequiredForOrder')),
        content: Form(
          key: formKey,
          child: AppTextField(
            label: s.t('phone'),
            hint: s.t('phoneHint'),
            controller: phone,
            keyboardType: TextInputType.phone,
            validator: (value) =>
                Validators.phone(value, message: s.t('validationError')),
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
    );
    if (saved != true) {
      phone.dispose();
      return false;
    }
    final ok = await auth.updateProfile(phone: phone.text.trim());
    phone.dispose();
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('checkout'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              s.t('step3of3'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.mutedText, fontSize: 10),
            ),
          ],
        ),
      ),
      body: BlocConsumer<OrdersCubit, OrdersState>(
        bloc: di.sl<OrdersCubit>(),
        listener: (context, state) async {
          if (state.status == OrdersStatus.created &&
              state.lastCreatedOrder != null) {
            await di.sl<CartCubit>().load();
            if (context.mounted) {
              context.pushReplacement(
                '/orders/${state.lastCreatedOrder!.id}?placed=true',
              );
            }
          } else if (state.status == OrdersStatus.failure &&
              state.message != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message!)));
          }
        },
        builder: (context, orderState) {
          return BlocBuilder<CartCubit, CartState>(
            builder: (context, cart) {
              return BlocBuilder<AddressCubit, AddressState>(
                builder: (context, addresses) {
                  if (addresses.status == AddressStatus.initial ||
                      addresses.status == AddressStatus.loading ||
                      cart.status == CartStatus.loading ||
                      cart.status == CartStatus.initial) {
                    return const LoadingView();
                  }
                  if (addresses.status == AddressStatus.failure) {
                    return ErrorView(
                      message: addresses.message ?? s.t('errorGeneric'),
                      onRetry: () => di.sl<AddressCubit>().load(),
                    );
                  }
                  if (cart.status == CartStatus.failure) {
                    return ErrorView(
                      message: cart.message ?? s.t('errorGeneric'),
                      onRetry: () => di.sl<CartCubit>().load(),
                    );
                  }
                  if (cart.items.isEmpty) {
                    return EmptyView(
                      title: s.t('emptyCart'),
                      subtitle: s.t('emptyCartSubtitle'),
                      icon: Icons.shopping_bag_outlined,
                      actionLabel: s.t('continueShopping'),
                      onAction: () => context.go('/shop'),
                    );
                  }
                  final address = addresses.defaultAddress;
                  final zone = addresses.zoneFor(address?.zoneId ?? '');
                  final deliveryFee = zone?.fee ?? 0;
                  final belowMinimum =
                      zone != null && cart.subtotal < zone.minimumOrder;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      _FreshNote(),
                      const SizedBox(height: 14),
                      _CheckoutSection(
                        icon: Icons.location_on_outlined,
                        title: s.t('shippingAddress'),
                        trailing: TextButton(
                          onPressed: () => context.push('/addresses'),
                          child: Text(s.t('change')),
                        ),
                        child: address == null
                            ? _EmptyAddress(
                                onTap: () => context.push('/addresses'),
                              )
                            : _AddressCard(
                                address: address,
                                zone: zone,
                                isArabic: s.isArabic,
                                onAddNew: () => context.push('/addresses'),
                              ),
                      ),
                      const SizedBox(height: 14),
                      _CheckoutSection(
                        icon: Icons.calendar_today_outlined,
                        title: s.t('deliveryDateTime'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _DateChips(
                              selected: _deliveryDate,
                              isArabic: s.isArabic,
                              onSelect: _selectDate,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.t('deliveryTimeSlot'),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            for (final slot in _timeSlots(s))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _TimeSlotTile(
                                  start: slot.$1,
                                  title: slot.$2,
                                  subtitle: slot.$3,
                                  selected: _timeSlot == slot.$1,
                                  enabled: _isSlotAvailable(
                                    _deliveryDate,
                                    slot.$1,
                                  ),
                                  onTap: () =>
                                      setState(() => _timeSlot = slot.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _CheckoutSection(
                        icon: Icons.payments_outlined,
                        title: s.t('paymentMethod'),
                        trailing: _Pill(
                          label: s.t('paymentExclusive'),
                          background: AppColors.blush,
                          foreground: AppColors.roseInk,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.radio_button_checked,
                                  color: AppColors.forest,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.t('cashOnDelivery'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                _Pill(
                                  label: s.t('paymentActivated'),
                                  background: AppColors.secondaryContainer,
                                  foreground: AppColors.forestDark,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _settings.codNote(s.isArabic).isEmpty
                                  ? s.t('cashOnlyNotice')
                                  : _settings.codNote(s.isArabic),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: context.mutedText),
                            ),
                            const SizedBox(height: 12),
                            _ColdChainNote(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _CheckoutSection(
                        icon: Icons.edit_note_rounded,
                        title: s.t('deliveryInstructions'),
                        trailing: Text(
                          s.t('notesMaxChars'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontSize: 10, color: context.mutedText),
                        ),
                        child: TextField(
                          controller: _instructions,
                          maxLines: 3,
                          maxLength: 250,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: s.t('giftMessageHint'),
                            filled: true,
                            fillColor: AppColors.surfaceLow,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _SummaryCard(
                        cart: cart,
                        deliveryFee: deliveryFee,
                        hasZone: zone != null,
                        isArabic: s.isArabic,
                      ),
                      if (address != null && zone == null) ...[
                        const SizedBox(height: 10),
                        Text(
                          s.t('zoneUnsupported'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
                      if (belowMinimum) ...[
                        const SizedBox(height: 10),
                        Text(
                          '${s.t('minimumOrder')}: ${s.money(zone.minimumOrder)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, orderState) {
          return BlocBuilder<CartCubit, CartState>(
            builder: (context, cart) {
              return BlocBuilder<AddressCubit, AddressState>(
                builder: (context, addressState) {
                  final address = addressState.defaultAddress;
                  final zone = addressState.zoneFor(address?.zoneId ?? '');
                  final deliveryFee = zone?.fee ?? 0;
                  final belowMinimum =
                      zone != null && cart.subtotal < zone.minimumOrder;
                  final canPlace =
                      address != null &&
                      cart.items.isNotEmpty &&
                      zone != null &&
                      !belowMinimum &&
                      _isSlotAvailable(_deliveryDate, _timeSlot) &&
                      orderState.status != OrdersStatus.creating;
                  return Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      12 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    decoration: BoxDecoration(
                      color: context.elevatedSurface,
                      boxShadow: [
                        BoxShadow(
                          color: context.chromeShadow,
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
                                s.t('total'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  s.money(cart.subtotal + deliveryFee),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: canPlace
                              ? () async {
                                  if (!await _ensurePhone()) return;
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(s.t('processing'))),
                                  );
                                  di.sl<OrdersCubit>().createOrder(
                                    addressId: address.id,
                                    deliveryDate: DateFormat('yyyy-MM-dd')
                                        .format(_deliveryDate),
                                    deliveryTimeSlot: _timeSlot,
                                    customerNotes: _instructions.text.trim(),
                                  );
                                }
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.forest,
                            foregroundColor: AppColors.white,
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: orderState.status == OrdersStatus.creating
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 17,
                                ),
                          label: Text(s.t('placeOrder')),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _FreshNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_florist_outlined,
            color: AppColors.forest,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('checkoutHeadline'),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  s.t('floristFreshNote'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.forestDark.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutSection extends StatelessWidget {
  const _CheckoutSection({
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
                Icon(icon, size: 18, color: context.accentText),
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
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.zone,
    required this.isArabic,
    required this.onAddNew,
  });

  final AddressEntity address;
  final DeliveryZoneEntity? zone;
  final bool isArabic;
  final VoidCallback onAddNew;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.home_outlined,
                        size: 17,
                        color: context.accentText,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          address.label.isEmpty
                              ? s.t('shippingAddress')
                              : address.label,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _Pill(
                        label: s.t('defaultBadge'),
                        background: AppColors.secondaryContainer,
                        foreground: AppColors.forestDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${address.fullName} • ${address.phone}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          address.displayLine,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (address.notes.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: AppColors.sage,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  address.notes,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 16,
                color: AppColors.sage,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${s.t('deliveryZoneLabel')}: ${zone?.name(isArabic) ?? s.t('zoneUnsupported')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                zone == null ? '—' : s.money(zone!.fee),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: onAddNew,
          icon: const Icon(Icons.add_location_alt_outlined, size: 17),
          label: Text(s.t('addNewAddress')),
        ),
      ],
    );
  }
}

class _EmptyAddress extends StatelessWidget {
  const _EmptyAddress({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add_location_alt_outlined, size: 18),
      label: Text(s.t('addNewAddress')),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    );
  }
}

class _DateChips extends StatelessWidget {
  const _DateChips({
    required this.selected,
    required this.isArabic,
    required this.onSelect,
  });

  final DateTime selected;
  final bool isArabic;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final now = DateTime.now();
    final days = [
      DateTime(now.year, now.month, now.day),
      DateTime(now.year, now.month, now.day + 1),
      DateTime(now.year, now.month, now.day + 2),
    ];
    final locale = isArabic ? 'ar_EG' : 'en_US';
    return Row(
      children: [
        for (var index = 0; index < days.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: () => onSelect(days[index]),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _sameDay(selected, days[index])
                      ? AppColors.secondaryContainer.withValues(alpha: 0.5)
                      : AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _sameDay(selected, days[index])
                        ? AppColors.forest
                        : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      index == 0
                          ? s.t('today')
                          : index == 1
                          ? s.t('tomorrow')
                          : DateFormat('EEEE', locale).format(days[index]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('d MMMM', locale).format(days[index]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: AppColors.forestDark.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _TimeSlotTile extends StatelessWidget {
  const _TimeSlotTile({
    required this.start,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String start;
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.secondaryContainer.withValues(alpha: 0.45)
                : AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.forest : AppColors.sand,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                size: 18,
                color: selected ? AppColors.forest : AppColors.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$title ($start)',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: AppColors.forestDark.withValues(alpha: 0.72),
                      ),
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

class _ColdChainNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.eco_outlined, size: 16, color: AppColors.sage),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.t('coldDeliveryBody'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.cart,
    required this.deliveryFee,
    required this.hasZone,
    required this.isArabic,
  });

  final CartState cart;
  final double deliveryFee;
  final bool hasZone;
  final bool isArabic;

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
            Text(
              s.t('finalSummary'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final item in cart.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.name(isArabic)} × ${item.quantity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text(s.money(item.lineTotal)),
                  ],
                ),
              ),
            const Divider(height: 18),
            _SummaryRow(
              label: s.t('itemsSubtotal'),
              value: s.money(cart.subtotal),
            ),
            _SummaryRow(
              label: s.t('chilledShipping'),
              value: hasZone ? s.money(deliveryFee) : s.t('feeAtCheckout'),
            ),
            _SummaryRow(label: s.t('vatIncluded'), value: s.t('fullyIncluded')),
            const Divider(height: 18),
            _SummaryRow(
              label: s.t('total'),
              value: s.money(cart.subtotal + deliveryFee),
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

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
