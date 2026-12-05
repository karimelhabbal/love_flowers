import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../features/catalog/domain/entities/store_content.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';
import 'content_studio/storefront_preview.dart';

/// Storefront content studio: the real customer layout becomes the editor.
/// Text fields appear where the copy lives and images can be replaced in
/// place. Every change is saved through AdminCubit, which also refreshes the
/// storefront copy cache.
class AdminContentBlocksView extends StatefulWidget {
  const AdminContentBlocksView({super.key});

  @override
  State<AdminContentBlocksView> createState() => _AdminContentBlocksViewState();
}

class _AdminContentBlocksViewState extends State<AdminContentBlocksView> {
  final Set<String> _savingKeys = <String>{};
  String? _selectedKey;
  late bool _editArabic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _editArabic = AppStrings.read(context).isArabic;
  }

  AdminCubit get _cubit => di.sl<AdminCubit>();

  StoreContentEntity _block(String key) =>
      _cubit.state.contentBlocks.firstWhere(
        (item) => item.key == key,
        orElse: () => StoreContentEntity(key: key),
      );

  Future<void> _saveField(String key, String field, String value) async {
    final s = AppStrings.read(context);
    final current = _block(key);
    final arabic = _editArabic;
    final updated = switch (field) {
      'title' => current.copyWith(
        titleAr: arabic ? value : current.titleAr,
        titleEn: arabic ? current.titleEn : value,
      ),
      'cta' => current.copyWith(
        ctaLabelAr: arabic ? value : current.ctaLabelAr,
        ctaLabelEn: arabic ? current.ctaLabelEn : value,
      ),
      _ => current.copyWith(
        bodyAr: arabic ? value : current.bodyAr,
        bodyEn: arabic ? current.bodyEn : value,
      ),
    };
    if (updated == current) return;
    setState(() => _savingKeys.add(key));
    final ok = await _cubit.saveContentBlock(updated);
    if (mounted) setState(() => _savingKeys.remove(key));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.t('saved') : (_cubit.state.message ?? s.t('errorGeneric')),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleActive(StoreContentEntity block) async {
    final s = AppStrings.read(context);
    setState(() => _savingKeys.add(block.key));
    final ok = await _cubit.saveContentBlock(
      block.copyWith(isActive: !block.isActive),
    );
    if (mounted) setState(() => _savingKeys.remove(block.key));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.t('saved') : (_cubit.state.message ?? s.t('errorGeneric')),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveImage(String key, String path) async {
    final s = AppStrings.read(context);
    final current = _block(key);
    if (current.imagePath == path) return;
    setState(() => _savingKeys.add(key));
    final ok = await _cubit.saveContentBlock(current.copyWith(imagePath: path));
    if (mounted) setState(() => _savingKeys.remove(key));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.t('saved') : (_cubit.state.message ?? s.t('errorGeneric')),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _addBlock(String type) async {
    final s = AppStrings.read(context);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final key = 'custom_${type}_$stamp';
    final block = switch (type) {
      'text' => StoreContentEntity(
        key: key,
        titleAr: 'نص جديد',
        titleEn: 'New text',
        bodyAr: 'اكتب النص هنا',
        bodyEn: 'Write your copy here',
        sortOrder: 900,
      ),
      'image' => StoreContentEntity(
        key: key,
        titleAr: 'صورة جديدة',
        titleEn: 'New image',
        sortOrder: 901,
      ),
      _ => StoreContentEntity(
        key: key,
        titleAr: 'عنصر جديد',
        titleEn: 'New element',
        ctaLabelAr: 'اعرف المزيد',
        ctaLabelEn: 'Learn more',
        ctaRoute: '/shop',
        sortOrder: 902,
      ),
    };
    setState(() => _savingKeys.add(key));
    final ok = await _cubit.saveContentBlock(block);
    if (mounted) {
      _savingKeys.remove(key);
      if (ok) _selectedKey = key;
      setState(() {});
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.t('saved') : (_cubit.state.message ?? s.t('errorGeneric')),
        ),
      ),
    );
  }

  Future<void> _delete(StoreContentEntity block) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('confirmDeleteBlock')),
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
    setState(() => _savingKeys.add(block.key));
    final ok = await _cubit.deleteContentBlock(block.key);
    if (mounted) {
      _savingKeys.remove(block.key);
      if (_selectedKey == block.key) _selectedKey = null;
      setState(() {});
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? s.t('success') : (_cubit.state.message ?? s.t('errorGeneric')),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<AdminCubit, AdminState>(
      bloc: _cubit,
      builder: (context, state) {
        final blocks = state.contentBlocks;
        if (state.status == AdminStatus.loading && blocks.isEmpty) {
          return const LoadingView();
        }
        if (state.status == AdminStatus.failure && blocks.isEmpty) {
          return ErrorView(
            message: state.message ?? s.t('errorGeneric'),
            onRetry: () => _cubit.loadContentBlocks(),
          );
        }
        final map = {for (final block in blocks) block.key: block};
        final selected = _selectedKey == null ? null : map[_selectedKey];

        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Toolbar(
                  editArabic: _editArabic,
                  onLanguage: (arabic) => setState(() => _editArabic = arabic),
                  onAdd: _addBlock,
                  selected: selected,
                  onToggleActive: _toggleActive,
                  onDelete: _delete,
                  saving: _savingKeys.isNotEmpty,
                ),
                Expanded(
                  child: StorefrontPreview(
                    blocks: map,
                    isArabic: _editArabic,
                    selectedKey: _selectedKey,
                    onSelect: (key) => setState(() => _selectedKey = key),
                    onText: _saveField,
                    onImage: _saveImage,
                  ),
                ),
              ],
            ),
            if (_savingKeys.isNotEmpty)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        );
      },
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.editArabic,
    required this.onLanguage,
    required this.onAdd,
    required this.selected,
    required this.onToggleActive,
    required this.onDelete,
    required this.saving,
  });

  final bool editArabic;
  final ValueChanged<bool> onLanguage;
  final void Function(String type) onAdd;
  final StoreContentEntity? selected;
  final void Function(StoreContentEntity block) onToggleActive;
  final void Function(StoreContentEntity block) onDelete;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('contentBlocks'),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              s.t('studioHint'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.mutedText,
              ),
            ),
          ],
        );
        final controls = Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(s.t('arabic'))),
                ButtonSegment(value: false, label: Text(s.t('english'))),
              ],
              selected: {editArabic},
              onSelectionChanged: (value) => onLanguage(value.first),
            ),
            MenuAnchor(
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.text_fields_outlined),
                  onPressed: () => onAdd('text'),
                  child: Text(s.t('addText')),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: () => onAdd('image'),
                  child: Text(s.t('addImage')),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.widgets_outlined),
                  onPressed: () => onAdd('cta'),
                  child: Text(s.t('addElement')),
                ),
              ],
              builder: (context, controller, _) => FilledButton.icon(
                onPressed: controller.open,
                icon: const Icon(Icons.add_rounded),
                label: Text(s.t('addElement')),
              ),
            ),
            if (saving)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.t('saving'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
        final selectedBar = selected == null
            ? const SizedBox.shrink()
            : Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: context.subtleSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.touch_app_outlined,
                      size: 15,
                      color: context.accentText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        selected!.key,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: context.mutedText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Switch(
                      value: selected!.isActive,
                      onChanged: (_) => onToggleActive(selected!),
                    ),
                    IconButton(
                      tooltip: s.t('delete'),
                      onPressed: () => onDelete(selected!),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              );

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 4),
          child: wide
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [Expanded(child: heading), controls],
                    ),
                    selectedBar,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [heading, const SizedBox(height: 10), controls, selectedBar],
                ),
        );
      },
    );
  }
}
