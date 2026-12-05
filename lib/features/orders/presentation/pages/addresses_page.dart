import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection_container.dart' as di;
import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/address.dart';
import '../cubit/address_cubit.dart';
import '../cubit/address_state.dart';

class AddressesPage extends StatefulWidget {
  const AddressesPage({super.key});

  @override
  State<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends State<AddressesPage> {
  @override
  void initState() {
    super.initState();
    di.sl<AddressCubit>().load();
  }

  Future<void> _showEditor({AddressEntity? address}) async {
    await context.push('/address-form', extra: address);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          s.t('addressBook'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: s.t('helpSupport'),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(s.t('coldCareTitle')),
                content: Text(s.t('coldCareBody')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(s.t('close')),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
      body: BlocBuilder<AddressCubit, AddressState>(
        builder: (context, state) {
          if (state.status == AddressStatus.loading ||
              state.status == AddressStatus.initial) {
            return const LoadingView();
          }
          if (state.status == AddressStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => di.sl<AddressCubit>().load(),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const _ColdCareBanner(),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _showEditor(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: Text(s.t('addNewAddress')),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    s.t('registeredAddresses'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '(${state.addresses.length})',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.mutedText),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.addresses.isEmpty)
                SizedBox(
                  height: 240,
                  child: EmptyView(
                    title: s.t('addressRequired'),
                    subtitle: s.t('addAddress'),
                    icon: Icons.location_off_outlined,
                  ),
                )
              else
                for (final address in state.addresses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AddressCard(
                      address: address,
                      zone: state.zoneFor(address.zoneId),
                      s: s,
                      onEdit: () => _showEditor(address: address),
                      onDelete: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(s.t('delete')),
                            content: Text('${address.label}؟'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text(s.t('cancel')),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: Text(s.t('delete')),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await di.sl<AddressCubit>().remove(address.id);
                        }
                      },
                      onDefault: () =>
                          di.sl<AddressCubit>().setDefault(address.id),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _ColdCareBanner extends StatelessWidget {
  const _ColdCareBanner();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.ac_unit_rounded, color: AppColors.forest, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('coldCareTitle'),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  s.t('coldCareBody'),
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

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.zone,
    required this.s,
    required this.onEdit,
    required this.onDelete,
    required this.onDefault,
  });

  final AddressEntity address;
  final DeliveryZoneEntity? zone;
  final AppStrings s;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDefault;

  IconData get _icon {
    final label = address.label.toLowerCase();
    if (label.contains('work') || label.contains('عمل')) {
      return Icons.business_center_outlined;
    }
    if (label.contains('gift') || label.contains('إهداء')) {
      return Icons.card_giftcard_outlined;
    }
    return Icons.home_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceLow,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_icon, size: 18, color: AppColors.forest),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          address.label.isEmpty
                              ? s.t('shippingAddress')
                              : address.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (address.isDefault) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.forest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            s.t('defaultBadge'),
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: s.t('edit'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: s.t('delete'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${address.fullName} • ${address.phone}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 15,
                  color: AppColors.sage,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    zone == null
                        ? s.t('deliveryZoneRequired')
                        : zone!.name(s.isArabic),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (zone != null)
                  Text(
                    s.money(zone!.fee),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: context.accentText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              address.displayLine,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (address.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.sage,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      address.notes,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: context.mutedText),
                    ),
                  ),
                ],
              ),
            ],
            const Divider(height: 18),
            InkWell(
              onTap: address.isDefault ? null : onDefault,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Icon(
                    address.isDefault
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: context.accentText,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    address.isDefault
                        ? s.t('setDefaultDeliveryAddress')
                        : s.t('changeDefault'),
                    style: Theme.of(context).textTheme.bodySmall,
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

class AddressFormPage extends StatefulWidget {
  const AddressFormPage({super.key, this.address});

  final AddressEntity? address;

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;
  bool _isDefault = false;
  String? _zoneId;
  late TextEditingController _label;
  late TextEditingController _name;
  late TextEditingController _phone;
  late TextEditingController _city;
  late TextEditingController _district;
  late TextEditingController _street;
  late TextEditingController _building;
  late TextEditingController _floor;
  late TextEditingController _apartment;
  late TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final cubit = di.sl<AddressCubit>();
    if (cubit.state.status == AddressStatus.initial) cubit.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final s = AppStrings.read(context);
    final address = widget.address;
    _label = TextEditingController(text: address?.label ?? s.t('homeAddress'));
    _name = TextEditingController(text: address?.fullName ?? '');
    _phone = TextEditingController(text: address?.phone ?? '');
    _city = TextEditingController(
      text: address?.city ?? (s.isArabic ? 'القاهرة' : 'Cairo'),
    );
    _district = TextEditingController(text: address?.district ?? '');
    _street = TextEditingController(text: address?.street ?? '');
    _building = TextEditingController(text: address?.building ?? '');
    _floor = TextEditingController(text: address?.floor ?? '');
    _apartment = TextEditingController(text: address?.apartment ?? '');
    _notes = TextEditingController(text: address?.notes ?? '');
    _isDefault = address?.isDefault ?? false;
    _zoneId = address?.zoneId.isEmpty ?? true ? null : address!.zoneId;
  }

  @override
  void dispose() {
    _label.dispose();
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _district.dispose();
    _street.dispose();
    _building.dispose();
    _floor.dispose();
    _apartment.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save(AddressState state) async {
    final s = AppStrings.read(context);
    if (!_formKey.currentState!.validate()) return;
    final zoneId = state.zones.any((zone) => zone.id == _zoneId)
        ? _zoneId
        : null;
    if (zoneId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message ?? s.t('deliveryZoneRequired'))),
      );
      return;
    }

    final cubit = di.sl<AddressCubit>();
    final saved = await cubit.save(
      AddressEntity(
        id: widget.address?.id ?? '',
        label: _label.text.trim(),
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        city: _city.text.trim(),
        district: _district.text.trim(),
        street: _street.text.trim(),
        building: _building.text.trim(),
        floor: _floor.text.trim(),
        apartment: _apartment.text.trim(),
        notes: _notes.text.trim(),
        isDefault: _isDefault,
        zoneId: zoneId,
      ),
    );
    if (!mounted) return;
    if (saved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cubit.state.message ?? s.t('errorGeneric'))),
      );
      return;
    }
    await cubit.load();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          s.t(widget.address == null ? 'addAddress' : 'editAddress'),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: BlocBuilder<AddressCubit, AddressState>(
        bloc: di.sl<AddressCubit>(),
        builder: (context, state) {
          if (state.status == AddressStatus.initial ||
              state.status == AddressStatus.loading) {
            return const LoadingView();
          }
          if (state.status == AddressStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () => di.sl<AddressCubit>().load(),
            );
          }
          final selectedZoneId = state.zones.any((zone) => zone.id == _zoneId)
              ? _zoneId
              : null;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    const _ColdCareBanner(),
                    const SizedBox(height: 18),
                    Text(
                      s.t('addressType'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _TypeChip(
                          label: s.t('homeAddress'),
                          icon: Icons.home_outlined,
                          selected: _label.text == s.t('homeAddress'),
                          onTap: () =>
                              setState(() => _label.text = s.t('homeAddress')),
                        ),
                        const SizedBox(width: 8),
                        _TypeChip(
                          label: s.t('workAddress'),
                          icon: Icons.business_center_outlined,
                          selected: _label.text == s.t('workAddress'),
                          onTap: () =>
                              setState(() => _label.text = s.t('workAddress')),
                        ),
                        const SizedBox(width: 8),
                        _TypeChip(
                          label: s.t('giftAddress'),
                          icon: Icons.card_giftcard_outlined,
                          selected: _label.text == s.t('giftAddress'),
                          onTap: () =>
                              setState(() => _label.text = s.t('giftAddress')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _FormSection(
                      icon: Icons.person_outline_rounded,
                      title: s.t('recipientDetails'),
                      children: [
                        AppTextField(
                          label: s.t('label'),
                          controller: _label,
                          validator: (value) => Validators.required(
                            value,
                            message: s.t('validationError'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('fullName'),
                          controller: _name,
                          validator: (value) => Validators.required(
                            value,
                            message: s.t('validationError'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('phone'),
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          validator: (value) => Validators.phone(
                            value,
                            message: s.t('validationError'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FormSection(
                      icon: Icons.location_on_outlined,
                      title: s.t('deliveryAddressDetails'),
                      children: [
                        AppTextField(
                          label: s.t('city'),
                          controller: _city,
                          validator: (value) => Validators.required(
                            value,
                            message: s.t('validationError'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedZoneId,
                          decoration: InputDecoration(
                            labelText: s.t('selectDeliveryZone'),
                          ),
                          validator: (_) => state.zones.isEmpty
                              ? s.t('deliveryZoneRequired')
                              : null,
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
                        if (state.message != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              state.message!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('district'),
                          controller: _district,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('street'),
                          controller: _street,
                          validator: (value) => Validators.required(
                            value,
                            message: s.t('validationError'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('building'),
                          controller: _building,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: s.t('floor'),
                                controller: _floor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                label: s.t('apartment'),
                                controller: _apartment,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: s.t('deliveryInstructions'),
                          controller: _notes,
                          maxLines: 3,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: SwitchListTile(
                        value: _isDefault,
                        onChanged: (value) =>
                            setState(() => _isDefault = value),
                        title: Text(s.t('setDefaultDeliveryAddress')),
                        secondary: const Icon(
                          Icons.push_pin_outlined,
                          color: AppColors.sage,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<AddressCubit, AddressState>(
        bloc: di.sl<AddressCubit>(),
        builder: (context, state) => SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed:
                state.status == AddressStatus.loading ||
                    state.status == AddressStatus.failure
                ? null
                : () => _save(state),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(s.t('save')),
          ),
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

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
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.secondaryContainer.withValues(alpha: 0.5)
                : AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.forest : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.forest : AppColors.muted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
