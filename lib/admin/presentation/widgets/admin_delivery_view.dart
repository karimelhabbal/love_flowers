import 'package:flutter/material.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/orders/domain/entities/address.dart';
import '../cubit/admin_cubit.dart';

class AdminDeliveryView extends StatelessWidget {
  const AdminDeliveryView({super.key, required this.zones});

  final List<DeliveryZoneEntity> zones;

  Future<void> _editor(BuildContext context, {DeliveryZoneEntity? zone}) async {
    final s = AppStrings.read(context);
    final formKey = GlobalKey<FormState>();
    final nameAr = TextEditingController(text: zone?.nameAr ?? '');
    final nameEn = TextEditingController(text: zone?.nameEn ?? '');
    final fee = TextEditingController(text: '${zone?.fee ?? 0}');
    final minimum = TextEditingController(text: '${zone?.minimumOrder ?? 0}');
    final minutes = TextEditingController(
      text: '${zone?.estimatedMinutes ?? 120}',
    );
    bool active = zone?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(zone == null ? s.t('addAddress') : s.t('editAddress')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    label: '${s.t('name')} (AR)',
                    controller: nameAr,
                    validator: (value) => Validators.required(
                      value,
                      message: s.t('validationError'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: '${s.t('name')} (EN)',
                    controller: nameEn,
                    validator: (value) => Validators.required(
                      value,
                      message: s.t('validationError'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: s.t('deliveryFee'),
                          controller: fee,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppTextField(
                          label: s.t('minimumOrder'),
                          controller: minimum,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: s.t('deliveryTime'),
                    controller: minutes,
                    keyboardType: TextInputType.number,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    onChanged: (value) =>
                        setDialogState(() => active = value ?? true),
                    title: Text(s.t('active')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.t('cancel')),
            ),
            TextButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final ok = await di.sl<AdminCubit>().saveZone(
        DeliveryZoneEntity(
          id: zone?.id ?? '',
          branchId: zone?.branchId ?? '',
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          fee: double.tryParse(fee.text) ?? 0,
          minimumOrder: double.tryParse(minimum.text) ?? 0,
          estimatedMinutes: int.tryParse(minutes.text) ?? 0,
          isActive: active,
          sortOrder: zone?.sortOrder ?? 0,
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t(ok ? 'success' : 'errorGeneric'))),
        );
      }
    }
    for (final controller in [nameAr, nameEn, fee, minimum, minutes]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editor(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: zones.isEmpty
          ? EmptyView(
              title: s.t('deliveryZoneRequired'),
              subtitle: s.t('addAddress'),
              icon: Icons.delivery_dining_outlined,
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: zones.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final zone = zones[index];
                return Card(
                  child: ListTile(
                    title: Text(zone.name(s.isArabic)),
                    subtitle: Text(
                      '${s.t('deliveryFee')}: ${s.money(zone.fee)} · '
                      '${s.t('minimumOrder')}: ${s.money(zone.minimumOrder)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: s.t('edit'),
                          onPressed: () => _editor(context, zone: zone),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: s.t('delete'),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(s.t('delete')),
                                content: Text('${zone.name(s.isArabic)}؟'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: Text(s.t('cancel')),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: Text(s.t('delete')),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await di.sl<AdminCubit>().deleteZone(zone.id);
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
