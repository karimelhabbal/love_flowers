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
      appBar: AppBar(title: Text(s.t('addresses'))),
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
          final addButton = Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: FilledButton.icon(
              onPressed: () => _showEditor(),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.t('addAddress')),
            ),
          );
          if (state.addresses.isEmpty) {
            return Column(
              children: [
                addButton,
                Expanded(
                  child: EmptyView(
                    title: s.t('addressRequired'),
                    subtitle: s.t('addAddress'),
                    icon: Icons.location_off_outlined,
                  ),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            itemCount: state.addresses.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) return addButton;
              final address = state.addresses[index - 1];
              return _AddressCard(
                address: address,
                s: s,
                onEdit: () => _showEditor(address: address),
                onDelete: () => di.sl<AddressCubit>().remove(address.id),
                onDefault: () => di.sl<AddressCubit>().setDefault(address.id),
              );
            },
          );
          /* legacy list
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 90),
            itemCount: state.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final address = state.addresses[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.blush,
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 19,
                      color: AppColors.sage,
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        address.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (address.isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.sage.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.t('defaultAddress'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.sage,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    '${address.fullName}\n${address.displayLine}\n${address.phone}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showEditor(address: address);
                      } else if (value == 'delete') {
                        di.sl<AddressCubit>().remove(address.id);
                      } else if (value == 'default') {
                        di.sl<AddressCubit>().setDefault(address.id);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'edit', child: Text(s.t('edit'))),
                      PopupMenuItem(
                        value: 'default',
                        child: Text(s.t('defaultAddress')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(s.t('delete')),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
          // end legacy list
          */
        },
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.s,
    required this.onEdit,
    required this.onDelete,
    required this.onDefault,
  });

  final AddressEntity address;
  final AppStrings s;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDefault;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.blush,
                child: Icon(
                  Icons.location_on_outlined,
                  size: 19,
                  color: AppColors.sage,
                ),
              ),
              title: Row(
                children: [
                  Text(
                    address.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 8),
                  if (address.isDefault)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.forest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        s.t('defaultAddress'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(
                '${address.fullName}\n${address.displayLine}\n${address.phone}',
              ),
              isThreeLine: true,
              trailing: Icon(
                address.isDefault
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: AppColors.forest,
              ),
              onTap: onDefault,
            ),
            const Divider(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(s.t('edit')),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(s.t('delete')),
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                ),
              ],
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
    _label = TextEditingController(
      text: address?.label ?? s.t('homeAddress'),
    );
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
        SnackBar(
          content: Text(state.message ?? s.t('deliveryZoneRequired')),
        ),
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
        title: Text(
          s.t(widget.address == null ? 'addAddress' : 'editAddress'),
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
          final selectedZoneId = state.zones.any(
            (zone) => zone.id == _zoneId,
          )
              ? _zoneId
              : null;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  children: [
                    Text(
                      s.t('recipientDetails'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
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
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      s.t('deliveryAddressDetails'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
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
                                labelText: s.t('deliveryZone'),
                              ),
                              validator: (_) => state.zones.isEmpty
                                  ? s.t('deliveryZoneRequired')
                                  : null,
                              items: [
                                for (final zone in state.zones)
                                  DropdownMenuItem(
                                    value: zone.id,
                                    child: Text(zone.name(s.isArabic)),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _zoneId = value),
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
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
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
            onPressed: state.status == AddressStatus.loading ||
                    state.status == AddressStatus.failure
                ? null
                : () => _save(state),
            child: Text(s.t('save')),
          ),
        ),
      ),
    );
  }
}
