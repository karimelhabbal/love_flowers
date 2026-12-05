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
import '../../../features/catalog/domain/entities/store_content.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminContentBlocksView extends StatefulWidget {
  const AdminContentBlocksView({super.key});

  @override
  State<AdminContentBlocksView> createState() => _AdminContentBlocksViewState();
}

class _AdminContentBlocksViewState extends State<AdminContentBlocksView> {
  final _search = TextEditingController();
  String? _busyKey;

  /// Keys the storefront reads for copy that used to be hard-coded.
  static const _copyPresets = [
    'onboarding_1_title',
    'onboarding_1_body',
    'onboarding_2_title',
    'onboarding_2_body',
    'onboarding_3_title',
    'onboarding_3_body',
    'about_body',
    'privacy_body',
    'contact_body',
    'care_instructions_body',
    'delivery_schedule_body',
    'delivery_within_two_hours',
    'care_guarantee_body',
    'freshness_guarantee',
    'help_support_body',
    'occasion_love_and_romance',
    'occasion_birthdays',
    'occasion_new_baby',
    'occasion_apology',
    'occasion_weddings',
    'occasion_thank_you',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit({StoreContentEntity? block}) async {
    final s = AppStrings.read(context);
    final key = TextEditingController(text: block?.key ?? '');
    final titleAr = TextEditingController(text: block?.titleAr ?? '');
    final titleEn = TextEditingController(text: block?.titleEn ?? '');
    final bodyAr = TextEditingController(text: block?.bodyAr ?? '');
    final bodyEn = TextEditingController(text: block?.bodyEn ?? '');
    final ctaAr = TextEditingController(text: block?.ctaLabelAr ?? '');
    final ctaEn = TextEditingController(text: block?.ctaLabelEn ?? '');
    final route = TextEditingController(text: block?.ctaRoute ?? '');
    final image = TextEditingController(text: block?.imagePath ?? '');
    final sort = TextEditingController(text: '${block?.sortOrder ?? 0}');
    var active = block?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(block == null ? s.t('addContentBlock') : s.t('edit')),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: s.t('contentKey'),
                      controller: key,
                      enabled: block == null,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? s.t('validationError')
                          : null,
                    ),
                    if (block == null) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: null,
                        decoration: InputDecoration(
                          labelText: s.t('copyPresets'),
                          border: const OutlineInputBorder(),
                        ),
                        isExpanded: true,
                        items: [
                          for (final key in _copyPresets)
                            DropdownMenuItem(value: key, child: Text(key)),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          key.text = value;
                          setDialogState(() {});
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.t('copyHint'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: '${s.t('title')} (AR)',
                            controller: titleAr,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: '${s.t('title')} (EN)',
                            controller: titleEn,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('body')} (AR)',
                      controller: bodyAr,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    AppTextField(
                      label: '${s.t('body')} (EN)',
                      controller: bodyEn,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: '${s.t('ctaLabel')} (AR)',
                            controller: ctaAr,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppTextField(
                            label: '${s.t('ctaLabel')} (EN)',
                            controller: ctaEn,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppTextField(label: s.t('ctaRoute'), controller: route),
                    const SizedBox(height: 10),
                    AppTextField(label: s.t('imagePath'), controller: image),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1800,
                            imageQuality: 88,
                          );
                          if (picked == null) return;
                          final bytes = await picked.readAsBytes();
                          final path = await di.sl<AdminCubit>().uploadImage(
                            bytes: bytes,
                            fileName: picked.name,
                            folder: 'content',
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
                          width: 140,
                          height: 90,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: s.t('sortOrder'),
                            controller: sort,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: active,
                          onChanged: (value) =>
                              setDialogState(() => active = value ?? true),
                          title: Text(s.t('active')),
                        ),
                      ],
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
      setState(() => _busyKey = block?.key ?? key.text.trim());
      final ok = await di.sl<AdminCubit>().saveContentBlock(
        StoreContentEntity(
          key: key.text.trim(),
          imagePath: image.text.trim(),
          titleAr: titleAr.text.trim(),
          titleEn: titleEn.text.trim(),
          bodyAr: bodyAr.text.trim(),
          bodyEn: bodyEn.text.trim(),
          ctaLabelAr: ctaAr.text.trim(),
          ctaLabelEn: ctaEn.text.trim(),
          ctaRoute: route.text.trim(),
          isActive: active,
          sortOrder: int.tryParse(sort.text.trim()) ?? 0,
        ),
      );
      if (mounted) {
        setState(() => _busyKey = null);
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
    for (final controller in [
      key,
      titleAr,
      titleEn,
      bodyAr,
      bodyEn,
      ctaAr,
      ctaEn,
      route,
      image,
      sort,
    ]) {
      controller.dispose();
    }
  }

  Future<void> _delete(StoreContentEntity block) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('delete')),
        content: Text(block.key),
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
    final ok = await di.sl<AdminCubit>().deleteContentBlock(block.key);
    if (!mounted) return;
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
            onRetry: () => di.sl<AdminCubit>().loadContentBlocks(),
          );
        }
        final query = _search.text.trim().toLowerCase();
        final blocks = state.contentBlocks.where((block) {
          if (query.isEmpty) return true;
          return '${block.key} ${block.titleAr} ${block.titleEn}'
              .toLowerCase()
              .contains(query);
        }).toList();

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
                        s.t('contentBlocks'),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        s.t('adminSubtitle'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.isDarkMode
                                  ? AppColors.darkMuted
                                  : AppColors.muted,
                            ),
                      ),
                    ],
                  );
                  final add = FilledButton.icon(
                    onPressed: _busyKey == null ? () => _edit() : null,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(s.t('addContentBlock')),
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
                  return Row(
                    children: [Expanded(child: title), add],
                  );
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
            if (blocks.isEmpty)
              SizedBox(
                height: 280,
                child: EmptyView(
                  title: s.t('noResults'),
                  subtitle: s.t('contentBlocks'),
                  icon: Icons.view_quilt_outlined,
                ),
              )
            else
              for (final block in blocks) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: block.imagePath.isEmpty
                        ? const SizedBox(
                            width: 54,
                            height: 54,
                            child: Icon(
                              Icons.view_quilt_outlined,
                              color: AppColors.sage,
                            ),
                          )
                        : AppImage(
                            url: StorageUrls.publicUrl(block.imagePath) ?? '',
                            width: 54,
                            height: 54,
                            borderRadius: 10,
                          ),
                    title: Text(
                      block.titleAr.isEmpty ? block.key : block.titleAr,
                    ),
                    subtitle: Text(
                      '${block.key} · ${block.titleEn}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!block.isActive)
                          Text(
                            s.t('inactive'),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.muted,
                            ),
                          ),
                        IconButton(
                          onPressed: _busyKey == null
                              ? () => _edit(block: block)
                              : null,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: s.t('edit'),
                        ),
                        IconButton(
                          onPressed: _busyKey == null
                              ? () => _delete(block)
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
