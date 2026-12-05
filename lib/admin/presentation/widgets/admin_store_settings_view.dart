import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/catalog/domain/entities/store_settings.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminStoreSettingsView extends StatefulWidget {
  const AdminStoreSettingsView({super.key});

  @override
  State<AdminStoreSettingsView> createState() => _AdminStoreSettingsViewState();
}

class _AdminStoreSettingsViewState extends State<AdminStoreSettingsView> {
  final _slots = TextEditingController();
  final _codAr = TextEditingController();
  final _codEn = TextEditingController();
  final _days = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadStoreSettings();
  }

  @override
  void dispose() {
    for (final controller in [_slots, _codAr, _codEn, _days]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _hydrate(StoreSettingsEntity settings) {
    if (_initialized) return;
    _initialized = true;
    _slots.text = settings.deliverySlots.join(', ');
    _codAr.text = settings.codNoteAr;
    _codEn.text = settings.codNoteEn;
    _days.text = '${settings.freshnessGuaranteeDays}';
  }

  Future<void> _save() async {
    final s = AppStrings.read(context);
    final slots = _slots.text
        .split(',')
        .map((slot) => slot.trim())
        .where((slot) => slot.isNotEmpty)
        .toList();
    setState(() => _saving = true);
    final ok = await di.sl<AdminCubit>().saveStoreSettings(
      StoreSettingsEntity(
        deliverySlots: slots.isEmpty
            ? const ['18:00-21:00', '20:30-23:30', '09:00-12:00']
            : slots,
        codNoteAr: _codAr.text.trim(),
        codNoteEn: _codEn.text.trim(),
        freshnessGuaranteeDays: int.tryParse(_days.text.trim()) ?? 7,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? s.t('success')
              : (di.sl<AdminCubit>().state.message ?? s.t('errorGeneric')),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AdminCubit, AdminState>(
      bloc: di.sl<AdminCubit>(),
      builder: (context, state) {
        if (state.status == AdminStatus.loading && !_initialized) {
          return const LoadingView();
        }
        _hydrate(state.storeSettings);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  s.t('storeSettings'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: s.t('deliveryTimeSlot'),
                  hint: '18:00-21:00, 20:30-23:30, 09:00-12:00',
                  controller: _slots,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: '${s.t('cashOnlyNotice')} (AR)',
                  controller: _codAr,
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: '${s.t('cashOnlyNotice')} (EN)',
                  controller: _codEn,
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: s.t('freshnessDays'),
                  controller: _days,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(s.t('save')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
