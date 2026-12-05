import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/flower_type.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminFlowerTypesView extends StatefulWidget {
  const AdminFlowerTypesView({super.key});

  @override
  State<AdminFlowerTypesView> createState() => _AdminFlowerTypesViewState();
}

class _AdminFlowerTypesViewState extends State<AdminFlowerTypesView> {
  final _search = TextEditingController();
  String? _busyId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit({FlowerTypeEntity? flower}) async {
    final s = AppStrings.read(context);
    final nameAr = TextEditingController(text: flower?.nameAr ?? '');
    final nameEn = TextEditingController(text: flower?.nameEn ?? '');
    final price = TextEditingController(
      text: (flower?.basePrice ?? 0).toStringAsFixed(0),
    );
    final image = TextEditingController(text: flower?.imagePath ?? '');
    final sort = TextEditingController(text: '${flower?.sortOrder ?? 0}');
    var active = flower?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(flower == null ? s.t('addFlowerType') : s.t('edit')),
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
                            label: s.t('basePrice'),
                            controller: price,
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
                    const SizedBox(height: 10),
                    AppTextField(label: s.t('imagePath'), controller: image),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1600,
                            imageQuality: 86,
                          );
                          if (picked == null) return;
                          final bytes = await picked.readAsBytes();
                          final path = await di.sl<AdminCubit>().uploadImage(
                            bytes: bytes,
                            fileName: picked.name,
                            folder: 'flowers',
                          );
                          if (path != null) {
                            image.text = path;
                            setDialogState(() {});
                          }
                        },
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 18,
                        ),
                        label: Text(s.t('chooseImage')),
                      ),
                    ),
                    if (image.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(
                          url: StorageUrls.publicUrl(image.text.trim()) ?? '',
                          width: 120,
                          height: 88,
                        ),
                      ),
                    ],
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
      setState(() => _busyId = flower?.id ?? 'new');
      final ok = await di.sl<AdminCubit>().saveFlowerType(
        FlowerTypeEntity(
          id: flower?.id ?? '',
          nameAr: nameAr.text.trim(),
          nameEn: nameEn.text.trim(),
          basePrice: double.tryParse(price.text.trim()) ?? 0,
          imagePath: image.text.trim(),
          isActive: active,
          sortOrder: int.tryParse(sort.text.trim()) ?? 0,
        ),
      );
      if (mounted) {
        setState(() => _busyId = null);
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
    }
    for (final controller in [nameAr, nameEn, price, image, sort]) {
      controller.dispose();
    }
  }

  Future<void> _delete(FlowerTypeEntity flower) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('delete')),
        content: Text('${flower.name(s.isArabic)}؟'),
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
    setState(() => _busyId = flower.id);
    final ok = await di.sl<AdminCubit>().deleteFlowerType(flower.id);
    if (!mounted) return;
    setState(() => _busyId = null);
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
        if (state.status == AdminStatus.loading) {
          return const LoadingView();
        }
        if (state.status == AdminStatus.failure) {
          return ErrorView(
            message: state.message ?? s.t('errorGeneric'),
            onRetry: () => di.sl<AdminCubit>().loadFlowerTypes(),
          );
        }
        final query = _search.text.trim().toLowerCase();
        final flowers = state.flowerTypes.where((flower) {
          if (query.isEmpty) return true;
          return '${flower.nameAr} ${flower.nameEn}'.toLowerCase().contains(
            query,
          );
        }).toList();

        // Keep the controls in one scroll view: an Expanded column nested in
        // the admin shell pushed this page below the visible area on phones.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final title = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('flowerTypes'),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        s.t('manageImages'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.isDarkMode
                                  ? AppColors.darkMuted
                                  : AppColors.muted,
                            ),
                      ),
                    ],
                  );
                  final add = FilledButton.icon(
                    onPressed: _busyId == null ? () => _edit() : null,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(s.t('addFlowerType')),
                  );
                  if (constraints.maxWidth < 620) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        title,
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: add,
                        ),
                      ],
                    );
                  }
                  return Row(children: [Expanded(child: title), add]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 10),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.t('search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
            if (flowers.isEmpty)
              SizedBox(
                height: 280,
                child: EmptyView(
                  title: s.t('noResults'),
                  subtitle: s.t('addFlowerType'),
                  icon: Icons.spa_outlined,
                ),
              )
            else
              for (final flower in flowers) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: AppImage(
                      url: StorageUrls.publicUrl(flower.imagePath) ?? '',
                      width: 54,
                      height: 54,
                      borderRadius: 10,
                    ),
                    title: Text(flower.name(s.isArabic)),
                    subtitle: Text(
                      '${flower.name(!s.isArabic)} · ${s.money(flower.basePrice)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!flower.isActive)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: Text(
                              s.t('inactive'),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        IconButton(
                          onPressed: _busyId == null
                              ? () => _edit(flower: flower)
                              : null,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: s.t('edit'),
                        ),
                        IconButton(
                          onPressed: _busyId == null
                              ? () => _delete(flower)
                              : null,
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
                ),
                const SizedBox(height: 8),
              ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
