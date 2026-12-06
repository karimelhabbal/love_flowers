import 'package:flutter/material.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../features/orders/domain/entities/order.dart';
import '../cubit/admin_cubit.dart';

/// Asks before deleting a product and performs the deletion once confirmed.
Future<void> confirmAndDeleteProduct(
  BuildContext context, {
  required String productId,
}) async {
  final s = AppStrings.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(s.t('delete')),
      content: Text(s.t('deleteProductConfirm')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(s.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(s.t('delete')),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await di.sl<AdminCubit>().deleteProduct(productId);
  }
}

/// Confirms a cancellation, applies the status change and reports the result.
/// Returns true only when the server accepted the change; the caller uses it
/// to decide whether a mobile detail sheet should be closed.
Future<bool> updateAdminOrderStatus({
  required BuildContext context,
  required String orderId,
  required OrderStatus status,
  BuildContext? sheetContext,
}) async {
  final s = AppStrings.of(context);
  if (status == OrderStatus.cancelled) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('cancel')),
        content: Text(s.t('cancelOrderConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.t('updateStatus')),
          ),
        ],
      ),
    );
    if (confirm != true) return false;
  }

  final ok = await di.sl<AdminCubit>().setOrderStatus(orderId, status);
  final messengerContext = sheetContext ?? context;
  if (messengerContext.mounted) {
    ScaffoldMessenger.of(messengerContext).showSnackBar(
      SnackBar(
        content: Text(s.t(ok ? 'success' : 'errorGeneric')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  if (ok && sheetContext != null && sheetContext.mounted) {
    Navigator.pop(sheetContext);
  }
  return ok;
}

class AdminMetricCard extends StatelessWidget {
  const AdminMetricCard({
    super.key,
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
      width: 190,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: alert ? AppColors.danger : context.accentText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    Text(value, style: Theme.of(context).textTheme.titleLarge),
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

class ColdStorageSopCard extends StatelessWidget {
  const ColdStorageSopCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Card(
      // Keep the approved green tint but light enough (light mode) and dark
      // enough (dark mode) for muted captions to stay at WCAG AA.
      color: AppColors.secondaryContainer.withValues(
        alpha: context.isDarkMode ? 0.22 : 0.26,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 12,
          spacing: 20,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('coldStorageSop'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t('informationalOnly'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            _SopFact(
              icon: Icons.thermostat_outlined,
              label: s.t('recommendedTemperature'),
              value: s.t('temperatureRange'),
            ),
            _SopFact(
              icon: Icons.water_drop_outlined,
              label: s.t('waterChangeSchedule'),
              value: s.t('twiceDaily'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SopFact extends StatelessWidget {
  const _SopFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: context.accentText),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
