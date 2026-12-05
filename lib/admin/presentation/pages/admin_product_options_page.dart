import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/product_option_group.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminProductOptionsPage extends StatefulWidget {
  const AdminProductOptionsPage({
    super.key,
    required this.productId,
    required this.productName,
  });

  final String productId;
  final String productName;

  @override
  State<AdminProductOptionsPage> createState() =>
      _AdminProductOptionsPageState();
}

class _AdminProductOptionsPageState extends State<AdminProductOptionsPage> {
  @override
  void initState() {
    super.initState();
    di.sl<AdminCubit>().loadProductOptionGroups(widget.productId);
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

  Future<void> _editGroup({ProductOptionGroupEntity? group}) async {
    final s = AppStrings.read(context);
    final nameAr = TextEditingController(text: group?.nameAr ?? '');
    final nameEn = TextEditingController(text: group?.nameEn ?? '');
    final min = TextEditingController(text: '${group?.minSelections ?? 0}');
    final max = TextEditingController(text: '${group?.maxSelections ?? 1}');
    final sort = TextEditingController(text: '${group?.sortOrder ?? 0}');
    var required = group?.isRequired ?? false;
    var active = group?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(group == null ? s.t('addOptionGroup') : s.t('edit')),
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
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: s.t('minSelections'),
                            controller: min,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: s.t('maxSelections'),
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
                      value: required,
                      onChanged: (value) =>
                          setDialogState(() => required = value ?? false),
                      title: Text(s.t('required')),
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
      final ok = await di.sl<AdminCubit>().saveProductOptionGroup(
        ProductOptionGroupEntity(
          id: group?.id ?? '',
          productId: widget.productId,
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          minSelections: int.tryParse(min.text.trim()) ?? 0,
          maxSelections: int.tryParse(max.text.trim()) ?? 1,
          sortOrder: int.tryParse(sort.text.trim()) ?? 0,
          isRequired: required,
          isActive: active,
        ),
      );
      if (mounted) _toast(ok, s);
    }
    for (final controller in [nameAr, nameEn, min, max, sort]) {
      controller.dispose();
    }
  }

  Future<void> _editValue(
    ProductOptionGroupEntity group, {
    ProductOptionValueEntity? value,
  }) async {
    final s = AppStrings.read(context);
    final nameAr = TextEditingController(text: value?.nameAr ?? '');
    final nameEn = TextEditingController(text: value?.nameEn ?? '');
    final delta = TextEditingController(
      text: (value?.priceDelta ?? 0).toStringAsFixed(0),
    );
    final sort = TextEditingController(text: '${value?.sortOrder ?? 0}');
    var active = value?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(value == null ? s.t('addOption') : s.t('edit')),
          content: SizedBox(
            width: 360,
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
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: s.t('priceDelta'),
                            controller: delta,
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
      final ok = await di.sl<AdminCubit>().saveProductOptionValue(
        ProductOptionValueEntity(
          id: value?.id ?? '',
          groupId: group.id,
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          priceDelta: double.tryParse(delta.text.trim()) ?? 0,
          sortOrder: int.tryParse(sort.text.trim()) ?? 0,
          isActive: active,
        ),
        widget.productId,
      );
      if (mounted) _toast(ok, s);
    }
    for (final controller in [nameAr, nameEn, delta, sort]) {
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
            Text(s.t('options'), style: const TextStyle(fontSize: 16)),
            Text(
              widget.productName,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _editGroup(),
            tooltip: s.t('addOptionGroup'),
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
                  di.sl<AdminCubit>().loadProductOptionGroups(widget.productId),
            );
          }
          if (state.productOptionGroups.isEmpty) {
            return EmptyView(
              title: s.t('options'),
              subtitle: s.t('addOptionGroup'),
              icon: Icons.tune_rounded,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.productOptionGroups.length,
            itemBuilder: (context, index) {
              final group = state.productOptionGroups[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              group.name(s.isArabic),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          if (group.isRequired)
                            Text(
                              s.t('required'),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.sage,
                              ),
                            ),
                          IconButton(
                            onPressed: () => _editGroup(group: group),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            tooltip: s.t('edit'),
                          ),
                          IconButton(
                            onPressed: () async {
                              final ok = await di
                                  .sl<AdminCubit>()
                                  .deleteProductOptionGroup(group);
                              if (mounted) _toast(ok, s);
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            tooltip: s.t('delete'),
                          ),
                          IconButton(
                            onPressed: () => _editValue(group),
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 18,
                            ),
                            tooltip: s.t('addOption'),
                          ),
                        ],
                      ),
                      for (final value in group.options)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${value.name(s.isArabic)} · ${s.money(value.priceDelta)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    _editValue(group, value: value),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                              ),
                              IconButton(
                                onPressed: () async {
                                  final ok = await di
                                      .sl<AdminCubit>()
                                      .deleteProductOptionValue(
                                        value,
                                        widget.productId,
                                      );
                                  if (mounted) _toast(ok, s);
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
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
