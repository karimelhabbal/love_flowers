import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/product_variant.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminProductVariantsPage extends StatefulWidget {
  const AdminProductVariantsPage({
    super.key,
    required this.productId,
    required this.productName,
  });

  final String productId;
  final String productName;

  @override
  State<AdminProductVariantsPage> createState() =>
      _AdminProductVariantsPageState();
}

class _AdminProductVariantsPageState extends State<AdminProductVariantsPage> {
  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadProductVariants(widget.productId);
  }

  Future<void> _edit({ProductVariantEntity? variant}) async {
    final s = AppStrings.read(context);
    final nameAr = TextEditingController(text: variant?.nameAr ?? '');
    final nameEn = TextEditingController(text: variant?.nameEn ?? '');
    final sku = TextEditingController(text: variant?.sku ?? '');
    final price = TextEditingController(
      text: (variant?.price ?? 0).toStringAsFixed(0),
    );
    final compare = TextEditingController(
      text: variant?.compareAtPrice == null
          ? ''
          : variant!.compareAtPrice!.toStringAsFixed(0),
    );
    var isDefault = variant?.isDefault ?? false;
    var active = variant?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(variant == null ? s.t('addVariant') : s.t('edit')),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: '${s.t('name')} (AR)',
                      controller: nameAr,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('name')} (EN)',
                      controller: nameEn,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(label: s.t('sku'), controller: sku),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: s.t('currentPriceEgp'),
                            controller: price,
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final parsed = double.tryParse(value ?? '');
                              return parsed == null || parsed < 0
                                  ? s.t('validationError')
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: s.t('compareAtPriceEgp'),
                            controller: compare,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isDefault,
                      onChanged: (value) =>
                          setDialogState(() => isDefault = value ?? false),
                      title: Text(s.t('setDefaultDeliveryAddress')),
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
      ),
    );

    if (saved == true && mounted) {
      final ok = await di.sl<AdminCubit>().saveProductVariant(
        ProductVariantEntity(
          id: variant?.id ?? '',
          productId: widget.productId,
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          price: double.tryParse(price.text.trim()) ?? 0,
          compareAtPrice: double.tryParse(compare.text.trim()),
          sku: sku.text.trim(),
          isDefault: isDefault,
          isActive: active,
        ),
      );
      if (mounted) _toast(ok, s);
    }
    for (final controller in [nameAr, nameEn, sku, price, compare]) {
      controller.dispose();
    }
  }

  Future<void> _delete(ProductVariantEntity variant) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('delete')),
        content: Text(variant.name(s.isArabic)),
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
    if (confirmed != true || !mounted) return;
    final ok = await di.sl<AdminCubit>().deleteProductVariant(variant);
    if (mounted) _toast(ok, s);
  }

  void _toast(bool ok, AppStrings s) {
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
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.t('variants'), style: const TextStyle(fontSize: 16)),
            Text(
              widget.productName,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _edit(),
            tooltip: s.t('addVariant'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        bloc: di.sl<AdminCubit>(),
        builder: (context, state) {
          if (state.status == AdminStatus.loading) {
            return const LoadingView();
          }
          if (state.status == AdminStatus.failure) {
            return ErrorView(
              message: state.message ?? s.t('errorGeneric'),
              onRetry: () =>
                  di.sl<AdminCubit>().loadProductVariants(widget.productId),
            );
          }
          if (state.productVariants.isEmpty) {
            return EmptyView(
              title: s.t('variants'),
              subtitle: s.t('addVariant'),
              icon: Icons.tune_rounded,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.productVariants.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final variant = state.productVariants[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(variant.name(s.isArabic)),
                  subtitle: Text(
                    '${s.money(variant.price)}'
                    '${variant.sku.isEmpty ? '' : ' · ${variant.sku}'}'
                    '${variant.isDefault ? ' · ${s.t('active')}' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (variant.isDefault)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.success,
                        ),
                      IconButton(
                        onPressed: () => _edit(variant: variant),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        tooltip: s.t('edit'),
                      ),
                      IconButton(
                        onPressed: () => _delete(variant),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        tooltip: s.t('delete'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
