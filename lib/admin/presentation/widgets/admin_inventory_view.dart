import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../../domain/entities/cold_storage_log.dart';
import '../../domain/entities/flower_stock.dart';
import '../cubit/admin_cubit.dart';
import 'admin_shared_widgets.dart';

class AdminInventoryView extends StatefulWidget {
  const AdminInventoryView({
    super.key,
    required this.products,
    required this.flowerStock,
    this.coldStorageLogs = const [],
  });

  final List<ProductEntity> products;
  final List<FlowerStockEntity> flowerStock;
  final List<ColdStorageLogEntity> coldStorageLogs;

  @override
  State<AdminInventoryView> createState() => _AdminInventoryViewState();
}

class _ColdStorageLogsCard extends StatelessWidget {
  const _ColdStorageLogsCard({required this.logs, required this.onAdd});

  final List<ColdStorageLogEntity> logs;
  final VoidCallback onAdd;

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
            Row(
              children: [
                const Icon(
                  Icons.ac_unit_rounded,
                  size: 18,
                  color: AppColors.forest,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('coldStorageLogs'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(s.t('addReading')),
                ),
              ],
            ),
            if (logs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.t('noReadings'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.mutedText),
                ),
              )
            else
              for (final log in logs.take(4))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.thermostat_rounded,
                          size: 17,
                          color: log.temperatureC >= 2 && log.temperatureC <= 8
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${log.temperatureC.toStringAsFixed(1)}°C',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (log.humidityPercent != null) ...[
                          const SizedBox(width: 12),
                          Icon(
                            Icons.water_drop_outlined,
                            size: 15,
                            color: AppColors.sage,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${log.humidityPercent}%',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const Spacer(),
                        Text(
                          log.createdAt == null
                              ? ''
                              : DateFormat('d MMM – HH:mm')
                                    .format(log.createdAt!.toLocal()),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontSize: 10, color: context.mutedText),
                        ),
                      ],
                    ),
                  ),
                ),
            if (logs.isNotEmpty && logs.first.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  logs.first.note,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.mutedText),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminInventoryViewState extends State<AdminInventoryView> {
  final _searchController = TextEditingController();
  bool _lowStockOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addColdReading() async {
    final s = AppStrings.read(context);
    final temperature = TextEditingController();
    final humidity = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('addReading')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: temperature,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: '${s.t('temperature')} (°C)',
                ),
                validator: (value) {
                  final parsed = double.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < -30 || parsed > 30) {
                    return s.t('validationError');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: humidity,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '${s.t('humidity')} (%)',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final parsed = int.tryParse(value.trim());
                  if (parsed == null || parsed < 0 || parsed > 100) {
                    return s.t('validationError');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: note,
                maxLines: 2,
                decoration: InputDecoration(labelText: s.t('readingNote')),
              ),
            ],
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
    if (saved == true) {
      final ok = await di.sl<AdminCubit>().addColdStorageLog(
        temperatureC: double.parse(temperature.text.trim()),
        humidityPercent: humidity.text.trim().isEmpty
            ? null
            : int.parse(humidity.text.trim()),
        note: note.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t(ok ? 'success' : 'errorGeneric'))),
      );
    }
    temperature.dispose();
    humidity.dispose();
    note.dispose();
  }

  Future<void> _adjustFlowerQuantity(FlowerStockEntity stem) async {
    final s = AppStrings.read(context);
    final controller = TextEditingController(text: '${stem.quantity}');
    final formKey = GlobalKey<FormState>();
    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${s.t('adjustStock')} · ${stem.name(s.isArabic)}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: s.t('quantity')),
            validator: (value) {
              final parsed = int.tryParse(value?.trim() ?? '');
              if (parsed == null || parsed < 0) {
                return s.t('stockMustBeNonNegative');
              }
              if (parsed < stem.reservedQuantity) {
                return s.t('quantityBelowReserved');
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, int.parse(controller.text.trim()));
              }
            },
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null) return;

    final saved = await di.sl<AdminCubit>().updateFlowerStockQuantity(
      stem.id,
      quantity,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t(saved ? 'success' : 'errorGeneric'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final lowStockCount = widget.flowerStock
        .where((stem) => stem.available <= 5)
        .length;
    final totalStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.quantity,
    );
    final reservedStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.reservedQuantity,
    );
    final availableStems = widget.flowerStock.fold<int>(
      0,
      (total, stem) => total + stem.available,
    );
    final query = _searchController.text.trim().toLowerCase();
    final filteredProducts = widget.products.where((product) {
      if (_lowStockOnly && product.stock > 5) return false;
      if (query.isEmpty) return true;
      return [
        product.id,
        product.nameAr,
        product.nameEn,
        product.categoryNameAr,
        product.categoryNameEn,
      ].join(' ').toLowerCase().contains(query);
    }).toList()..sort((a, b) => a.stock.compareTo(b.stock));

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 24),
      children: [
        Text(
          s.t('flowerStock'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const ColdStorageSopCard(),
        const SizedBox(height: 12),
        _ColdStorageLogsCard(
          logs: widget.coldStorageLogs,
          onAdd: _addColdReading,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            AdminMetricCard(
              label: s.t('totalStems'),
              value: '$totalStems',
              icon: Icons.local_florist_outlined,
            ),
            AdminMetricCard(
              label: s.t('reservedQuantity'),
              value: '$reservedStems',
              icon: Icons.bookmark_border_rounded,
            ),
            AdminMetricCard(
              label: s.t('availableStems'),
              value: '$availableStems',
              icon: Icons.inventory_2_outlined,
            ),
            AdminMetricCard(
              label: s.t('lowStock'),
              value: '$lowStockCount',
              icon: Icons.warning_amber_rounded,
              alert: lowStockCount > 0,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.flowerStock.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              s.t('noFlowerStock'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(s.t('flowerStock'))),
                  DataColumn(label: Text(s.t('quantity'))),
                  DataColumn(label: Text(s.t('reservedQuantity'))),
                  DataColumn(label: Text(s.t('availableStems'))),
                  DataColumn(label: Text(s.t('edit'))),
                ],
                rows: widget.flowerStock.map((stem) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_florist_outlined,
                              color: AppColors.forest,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(stem.name(s.isArabic)),
                          ],
                        ),
                      ),
                      DataCell(Text('${stem.quantity}')),
                      DataCell(Text('${stem.reservedQuantity}')),
                      DataCell(
                        Text(
                          '${stem.available}',
                          style: TextStyle(
                            color: stem.available <= 5
                                ? AppColors.danger
                                : context.accentText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        IconButton(
                          tooltip: s.t('adjustStock'),
                          onPressed: () => _adjustFlowerQuantity(stem),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Text(
          s.t('productsInventory'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: s.t('searchInventory'),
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
        const SizedBox(height: 8),
        FilterChip(
          label: Text(s.t('showLowStockOnly')),
          selected: _lowStockOnly,
          onSelected: (value) => setState(() => _lowStockOnly = value),
        ),
        if (filteredProducts.isEmpty)
          SizedBox(
            height: 180,
            child: EmptyView(
              title: widget.products.isEmpty
                  ? s.t('noInventory')
                  : s.t('noInventoryMatches'),
              subtitle: widget.products.isEmpty
                  ? s.t('addProduct')
                  : s.t('clearFilters'),
            ),
          )
        else
          ...filteredProducts.map((product) {
            return Card(
              child: ListTile(
                onTap: () =>
                    context.push('/admin/products/form', extra: product),
                leading: AppImage(
                  url: product.coverImage ?? '',
                  width: 52,
                  height: 52,
                  borderRadius: 10,
                ),
                title: Text(product.name(s.isArabic)),
                subtitle: Text(
                  '${product.categoryName(s.isArabic)} · '
                  '${s.t('availableStock')}: ${product.stock}',
                ),
                trailing: IconButton(
                  tooltip: s.t('adjustStock'),
                  onPressed: () =>
                      context.push('/admin/products/form', extra: product),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
            );
          }),
      ],
    );
  }
}
