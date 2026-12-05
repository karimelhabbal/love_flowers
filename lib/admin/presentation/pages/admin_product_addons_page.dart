import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/product_addon.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminProductAddonsPage extends StatefulWidget {
  const AdminProductAddonsPage({
    super.key,
    required this.productId,
    required this.productName,
  });

  final String productId;
  final String productName;

  @override
  State<AdminProductAddonsPage> createState() => _AdminProductAddonsPageState();
}

class _AdminProductAddonsPageState extends State<AdminProductAddonsPage> {
  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadProductAddons(widget.productId);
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

  Future<void> _edit({ProductAddonEntity? addon}) async {
    final s = AppStrings.read(context);
    final state = di.sl<AdminCubit>().state;
    var variantId = addon?.addonVariantId;
    final price = TextEditingController(
      text: addon?.priceOverride?.toStringAsFixed(0) ?? '',
    );
    final max = TextEditingController(text: '${addon?.maxQuantity ?? 1}');
    final sort = TextEditingController(text: '${addon?.sortOrder ?? 0}');
    var active = addon?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(addon == null ? s.t('addAddon') : s.t('edit')),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: variantId,
                      decoration: InputDecoration(
                        labelText: s.t('selectOwner'),
                      ),
                      items: state.addonVariants
                          .map(
                            (option) => DropdownMenuItem(
                              value: option.id,
                              child: Text(
                                option.name(s.isArabic),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      validator: (value) =>
                          value == null ? s.t('validationError') : null,
                      onChanged: (value) =>
                          setDialogState(() => variantId = value),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: s.t('priceDelta'),
                            controller: price,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: s.t('maxQuantity'),
                            controller: max,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: s.t('sortOrder'),
                            controller: sort,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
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
      final ok = await di.sl<AdminCubit>().saveProductAddon(
        ProductAddonEntity(
          id: addon?.id ?? '',
          productId: widget.productId,
          addonVariantId: variantId!,
          priceOverride: double.tryParse(price.text.trim()),
          maxQuantity: int.tryParse(max.text.trim()) ?? 1,
          sortOrder: int.tryParse(sort.text.trim()) ?? 0,
          isActive: active,
        ),
      );
      if (mounted) _toast(ok, s);
    }
    for (final controller in [price, max, sort]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.t('addons'), style: const TextStyle(fontSize: 16)),
            Text(
              widget.productName,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _edit(),
            tooltip: s.t('addAddon'),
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
                  di.sl<AdminCubit>().loadProductAddons(widget.productId),
            );
          }
          if (state.productAddons.isEmpty) {
            return EmptyView(
              title: s.t('addons'),
              subtitle: s.t('addAddon'),
              icon: Icons.card_giftcard_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.productAddons.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final addon = state.productAddons[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(addon.name(s.isArabic)),
                  subtitle: Text(
                    '${addon.priceOverride == null ? '' : s.money(addon.priceOverride!)} · ${s.t('maxQuantity')}: ${addon.maxQuantity}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _edit(addon: addon),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        tooltip: s.t('edit'),
                      ),
                      IconButton(
                        onPressed: () async {
                          final ok = await di
                              .sl<AdminCubit>()
                              .deleteProductAddon(addon);
                          if (mounted) _toast(ok, s);
                        },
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
