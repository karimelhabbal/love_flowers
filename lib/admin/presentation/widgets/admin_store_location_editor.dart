import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../features/catalog/domain/entities/store_location.dart';
import '../cubit/admin_cubit.dart';

/// Bottom sheet the owner uses to edit the shop's branch row.
///
/// It only updates the existing branch: there is no "create branch" path, so a
/// second row can never split inventory or delivery zones.
Future<bool?> showStoreLocationEditor(
  BuildContext context,
  StoreLocation location,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.elevatedSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => BlocProvider.value(
      value: context.read<AdminCubit>(),
      child: _StoreLocationEditor(location: location),
    ),
  );
}

class _StoreLocationEditor extends StatefulWidget {
  const _StoreLocationEditor({required this.location});

  final StoreLocation location;

  @override
  State<_StoreLocationEditor> createState() => _StoreLocationEditorState();
}

class _StoreLocationEditorState extends State<_StoreLocationEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _address;
  late final TextEditingController _addressEn;
  late final TextEditingController _phone;
  late final TextEditingController _hoursAr;
  late final TextEditingController _hoursEn;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _mapUrl;
  late final TextEditingController _image;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final location = widget.location;
    _address = TextEditingController(text: location.address);
    _addressEn = TextEditingController(text: location.addressEn);
    _phone = TextEditingController(text: location.phone);
    _hoursAr = TextEditingController(text: location.openingHoursAr);
    _hoursEn = TextEditingController(text: location.openingHoursEn);
    _latitude = TextEditingController(
      text: location.latitude == null ? '' : location.latitude.toString(),
    );
    _longitude = TextEditingController(
      text: location.longitude == null ? '' : location.longitude.toString(),
    );
    _mapUrl = TextEditingController(text: location.mapUrl);
    _image = TextEditingController(text: location.imagePath);
  }

  @override
  void dispose() {
    _address.dispose();
    _addressEn.dispose();
    _phone.dispose();
    _hoursAr.dispose();
    _hoursEn.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _mapUrl.dispose();
    _image.dispose();
    super.dispose();
  }

  String? _validateCoordinate(String? value, {required double limit}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed.abs() > limit) {
      return AppStrings.read(context).t('validationError');
    }
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    // Built field by field instead of copyWith so clearing a field really
    // clears it (copyWith treats null as "keep the old value").
    final saved = await context.read<AdminCubit>().saveStoreLocation(
      StoreLocation(
        id: widget.location.id,
        nameAr: widget.location.nameAr,
        nameEn: widget.location.nameEn,
        city: widget.location.city,
        address: _address.text.trim(),
        addressEn: _addressEn.text.trim(),
        phone: _phone.text.trim(),
        mapUrl: _mapUrl.text.trim(),
        imagePath: _image.text.trim(),
        openingHoursAr: _hoursAr.text.trim(),
        openingHoursEn: _hoursEn.text.trim(),
        latitude: double.tryParse(_latitude.text.trim()),
        longitude: double.tryParse(_longitude.text.trim()),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) Navigator.of(context).pop(true);
  }

  Future<void> _pickPhoto() async {
    final cubit = context.read<AdminCubit>();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 88,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final path = await cubit.uploadImage(
      bytes: bytes,
      fileName: picked.name,
      folder: 'store',
    );
    if (path == null || !mounted) return;
    setState(() => _image.text = path);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('editStoreLocation'),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                widget.location.name(s.isArabic),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              AppTextField(
                controller: _address,
                label: s.t('addressAr'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _addressEn,
                label: s.t('addressEn'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phone,
                label: s.t('phone'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              AppTextField(controller: _hoursAr, label: s.t('openingHoursAr')),
              const SizedBox(height: 12),
              AppTextField(controller: _hoursEn, label: s.t('openingHoursEn')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _latitude,
                      label: s.t('latitude'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      validator: (value) =>
                          _validateCoordinate(value, limit: 90),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      controller: _longitude,
                      label: s.t('longitude'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      validator: (value) =>
                          _validateCoordinate(value, limit: 180),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.t('storePhoto'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.t('storePhotoHint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: AppImage(
                    url: StorageUrls.publicUrl(_image.text.trim()) ?? '',
                    fit: BoxFit.cover,
                    fallbackAsset: AppConstants.storeFrontAsset,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : _pickPhoto,
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 18,
                      ),
                      label: Text(s.t('changePhoto')),
                    ),
                  ),
                  if (_image.text.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _image.clear()),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: Text(s.t('removePhoto')),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              AppTextField(controller: _image, label: s.t('imagePath')),
              const SizedBox(height: 12),
              AppTextField(
                controller: _mapUrl,
                label: s.t('mapUrl'),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : Text(s.t('save')),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: Text(s.t('cancel')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
