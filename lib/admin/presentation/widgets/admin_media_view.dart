import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../domain/entities/media_item.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminMediaView extends StatefulWidget {
  const AdminMediaView({super.key});

  @override
  State<AdminMediaView> createState() => _AdminMediaViewState();
}

class _AdminMediaViewState extends State<AdminMediaView> {
  final _search = TextEditingController();
  String? _busyId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _typeLabel(AppStrings s, MediaOwnerType type) => switch (type) {
    MediaOwnerType.product => s.t('productImageType'),
    MediaOwnerType.category => s.t('categoryImageType'),
    MediaOwnerType.flowerType => s.t('flowerImageType'),
  };

  List<MediaItem> _filtered(AdminState state, AppStrings s) {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return state.mediaItems;
    return state.mediaItems.where((item) {
      final haystack = [
        item.ownerNameAr,
        item.ownerNameEn,
        item.storagePath,
        _typeLabel(s, item.type),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  Future<XFile?> _pickImage() {
    return ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 88,
    );
  }

  Future<Uint8List?> _validatedBytes(BuildContext context, XFile file) async {
    final s = AppStrings.read(context);
    final extension = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : '';
    if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      _showMessage(s.t('unsupportedImage'));
      return null;
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _showMessage(s.t('imageTooLarge'));
      return null;
    }
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
    } catch (_) {
      _showMessage(s.t('unsupportedImage'));
      return null;
    }
    return bytes;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _replace(MediaItem item) async {
    final file = await _pickImage();
    if (file == null || !mounted) return;
    final bytes = await _validatedBytes(context, file);
    if (bytes == null || !mounted) return;
    setState(() => _busyId = item.id);
    final ok = await di.sl<AdminCubit>().replaceMediaItem(
      item: item,
      bytes: bytes,
      fileName: file.name,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    _showMessage(
      ok
          ? AppStrings.read(context).t('imageUpdated')
          : di.sl<AdminCubit>().state.message ??
                AppStrings.read(context).t('imageUploadFailed'),
    );
  }

  Future<void> _delete(MediaItem item) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('deleteImage')),
        content: Text(s.t('deleteImageConfirm')),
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
    setState(() => _busyId = item.id);
    final ok = await di.sl<AdminCubit>().deleteMediaItem(item);
    if (!mounted) return;
    setState(() => _busyId = null);
    _showMessage(
      ok
          ? s.t('imageDeleted')
          : di.sl<AdminCubit>().state.message ?? s.t('imageUploadFailed'),
    );
  }

  Future<void> _uploadNew(AdminState state) async {
    final s = AppStrings.read(context);
    var type = MediaOwnerType.product;
    String? ownerId;
    var isPrimary = true;

    final flowerOwners = <String, String>{
      for (final flower in state.flowerTypeOwners)
        flower.id: flower.name(s.isArabic),
    };

    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final owners = switch (type) {
            MediaOwnerType.product => {
              for (final product in state.products)
                product.id: product.name(s.isArabic),
            },
            MediaOwnerType.category => {
              for (final category in state.categories)
                category.id: category.name(s.isArabic),
            },
            MediaOwnerType.flowerType => flowerOwners,
          };
          final selectedOwner = owners.containsKey(ownerId) ? ownerId : null;
          return AlertDialog(
            title: Text(s.t('uploadImage')),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<MediaOwnerType>(
                    initialValue: type,
                    decoration: InputDecoration(
                      labelText: s.t('selectOwnerType'),
                    ),
                    items: MediaOwnerType.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(_typeLabel(s, value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      type = value ?? MediaOwnerType.product;
                      ownerId = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedOwner,
                    decoration: InputDecoration(labelText: s.t('selectOwner')),
                    items: owners.entries
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() => ownerId = value),
                  ),
                  if (type == MediaOwnerType.product)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isPrimary,
                      onChanged: (value) =>
                          setDialogState(() => isPrimary = value ?? false),
                      title: Text(s.t('setAsPrimary')),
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
                onPressed: selectedOwner == null
                    ? null
                    : () => Navigator.pop(dialogContext, true),
                child: Text(s.t('chooseImage')),
              ),
            ],
          );
        },
      ),
    );
    if (proceed != true || ownerId == null || !mounted) return;

    final file = await _pickImage();
    if (file == null || !mounted) return;
    final bytes = await _validatedBytes(context, file);
    if (bytes == null || !mounted) return;

    setState(() => _busyId = 'upload');
    final ok = await di.sl<AdminCubit>().addMediaItem(
      type: type,
      ownerId: ownerId!,
      bytes: bytes,
      fileName: file.name,
      isPrimary: isPrimary,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    _showMessage(ok ? s.t('imageUploaded') : s.t('imageUploadFailed'));
  }

  Future<void> _editDetails(MediaItem item) async {
    final s = AppStrings.read(context);
    final altAr = TextEditingController(text: item.altTextAr);
    final altEn = TextEditingController(text: item.altTextEn);
    var primary = item.isPrimary;
    var busy = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(s.t('imageDetails')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: altAr,
                    decoration: InputDecoration(labelText: s.t('altTextAr')),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: altEn,
                    decoration: InputDecoration(labelText: s.t('altTextEn')),
                    maxLines: 2,
                  ),
                  if (item.type == MediaOwnerType.product) ...[
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: primary,
                      onChanged: busy
                          ? null
                          : (value) => setDialogState(() => primary = value),
                      title: Text(s.t('primaryImage')),
                    ),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  setDialogState(() => busy = true);
                                  final ok = await di.sl<AdminCubit>()
                                      .moveProductImage(item, -1);
                                  if (!dialogContext.mounted) return;
                                  setDialogState(() => busy = false);
                                  if (!ok) {
                                    _showMessage(
                                      di.sl<AdminCubit>().state.message ??
                                          s.t('errorGeneric'),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                          label: Text(s.t('moveUp')),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () async {
                                  setDialogState(() => busy = true);
                                  final ok = await di.sl<AdminCubit>()
                                      .moveProductImage(item, 1);
                                  if (!dialogContext.mounted) return;
                                  setDialogState(() => busy = false);
                                  if (!ok) {
                                    _showMessage(
                                      di.sl<AdminCubit>().state.message ??
                                          s.t('errorGeneric'),
                                    );
                                  }
                                },
                          icon: const Icon(
                            Icons.arrow_downward_rounded,
                            size: 16,
                          ),
                          label: Text(s.t('moveDown')),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );
    altAr.dispose();
    altEn.dispose();
    if (saved != true || !mounted) return;
    setState(() => _busyId = item.id);
    final ok = await di.sl<AdminCubit>().updateProductImage(
      id: item.id,
      altTextAr: altAr.text,
      altTextEn: altEn.text,
      makePrimary: item.type == MediaOwnerType.product && primary && !item.isPrimary,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    _showMessage(
      ok ? s.t('success') : di.sl<AdminCubit>().state.message ?? s.t('errorGeneric'),
    );
  }

  void _preview(MediaItem item) {
    final s = AppStrings.read(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.ownerName(s.isArabic),
                      style: Theme.of(dialogContext).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AppImage(
                  url: StorageUrls.publicUrl(item.storagePath) ?? '',
                  width: double.infinity,
                  height: 360,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.storagePath,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ),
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
        if (state.status == AdminStatus.loading && state.mediaItems.isEmpty) {
          return const LoadingView();
        }
        if (state.status == AdminStatus.failure && state.mediaItems.isEmpty) {
          return ErrorView(
            message: state.message ?? s.t('errorGeneric'),
            onRetry: () => di.sl<AdminCubit>().loadMedia(),
          );
        }
        final items = _filtered(state, s);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final title = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('mediaLibrary'),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.t('manageImages'),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.mutedText),
                      ),
                    ],
                  );
                  final upload = FilledButton.icon(
                    onPressed: _busyId == null ? () => _uploadNew(state) : null,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _busyId == 'upload'
                          ? s.t('uploadingImage')
                          : s.t('uploadImage'),
                    ),
                  );
                  if (constraints.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        title,
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: upload,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: 12),
                      upload,
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.t('searchImages'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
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
              child: items.isEmpty
                  ? EmptyView(
                      title: s.t('noImagesFound'),
                      subtitle: s.t('manageImages'),
                      icon: Icons.photo_library_outlined,
                      actionLabel: s.t('uploadImage'),
                      onAction: () => _uploadNew(state),
                    )
                  : RefreshIndicator(
                      onRefresh: () => di.sl<AdminCubit>().loadMedia(),
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 340,
                              mainAxisExtent: 318,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final busy = _busyId == item.id;
                          return Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    AppImage(
                                      url:
                                          StorageUrls.publicUrl(
                                            item.storagePath,
                                          ) ??
                                          '',
                                      width: double.infinity,
                                      height: 168,
                                    ),
                                    if (busy)
                                      const Positioned.fill(
                                        child: ColoredBox(
                                          color: Color(0x66000000),
                                          child: Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        ),
                                      ),
                                    PositionedDirectional(
                                      top: 8,
                                      start: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.forestDark
                                              .withValues(alpha: 0.88),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          _typeLabel(s, item.type),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (item.isPrimary)
                                      PositionedDirectional(
                                        top: 8,
                                        end: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            s.t('primaryImage'),
                                            style: const TextStyle(
                                              fontSize: 9,
                                              color: AppColors.forestDark,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.ownerName(s.isArabic).isEmpty
                                              ? item.ownerId
                                              : item.ownerName(s.isArabic),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.storagePath,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 10,
                                                color: context.mutedText,
                                              ),
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            IconButton(
                                              onPressed: () => _preview(item),
                                              tooltip: s.t('preview'),
                                              icon: const Icon(
                                                Icons.visibility_outlined,
                                                size: 18,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => _editDetails(item),
                                              tooltip: s.t('imageDetails'),
                                              icon: const Icon(
                                                Icons.tune_outlined,
                                                size: 18,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => _replace(item),
                                              tooltip: s.t('replaceImage'),
                                              icon: const Icon(
                                                Icons.swap_horiz_rounded,
                                                size: 18,
                                              ),
                                            ),
                                            const Spacer(),
                                            IconButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => _delete(item),
                                              tooltip: s.t('deleteImage'),
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 18,
                                                color: AppColors.danger,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
