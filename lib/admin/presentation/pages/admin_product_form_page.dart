import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/di/injection_container.dart' as di;
import '../../../app/localization/app_strings.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/storage_urls.dart';
import '../../../core/widgets/app_image.dart';
import '../../../features/catalog/domain/entities/product.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class AdminProductFormPage extends StatefulWidget {
  const AdminProductFormPage({super.key, this.product});

  final ProductEntity? product;

  @override
  State<AdminProductFormPage> createState() => _AdminProductFormPageState();
}

class _AdminProductFormPageState extends State<AdminProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameAr;
  late final TextEditingController _nameEn;
  late final TextEditingController _descriptionAr;
  late final TextEditingController _descriptionEn;
  late final TextEditingController _currentPrice;
  late final TextEditingController _compareAtPrice;
  late final TextEditingController _stock;
  late final TextEditingController _imagePath;
  late final TextEditingController _sortOrder;
  late final TextEditingController _cost;
  late final TextEditingController _barcode;
  late final TextEditingController _freshness;

  String? _categoryId;
  late bool _isActive;
  late bool _isFeatured;
  late bool _allowCustomization;
  bool _uploadingImage = false;
  Uint8List? _previewBytes;

  @override
  void initState() {
    super.initState();
    final cubit = di.sl<AdminCubit>();
    if (cubit.state.categories.isEmpty) cubit.loadProducts();
    final product = widget.product;
    _nameAr = TextEditingController(text: product?.nameAr ?? '');
    _nameEn = TextEditingController(text: product?.nameEn ?? '');
    _descriptionAr = TextEditingController(text: product?.descriptionAr ?? '');
    _descriptionEn = TextEditingController(text: product?.descriptionEn ?? '');
    _currentPrice = TextEditingController(
      text: '${product?.effectivePrice ?? ''}',
    );
    _compareAtPrice = TextEditingController(
      text: product != null && product.hasDiscount ? '${product.price}' : '',
    );
    _stock = TextEditingController(text: '${product?.stock ?? 0}');
    _imagePath = TextEditingController(text: _storedImagePath(product));
    _sortOrder = TextEditingController(text: '${product?.sortOrder ?? 0}');
    _cost = TextEditingController(text: product?.costEgp?.toString() ?? '');
    _barcode = TextEditingController(text: product?.barcode ?? '');
    _freshness = TextEditingController(
      text: product?.freshnessDays?.toString() ?? '',
    );
    _categoryId = product?.categoryId.isNotEmpty == true
        ? product!.categoryId
        : null;
    _isActive = product?.isActive ?? true;
    _isFeatured = product?.isFeatured ?? false;
    _allowCustomization = product?.allowCustomization ?? false;
  }

  String _storedImagePath(ProductEntity? product) {
    final image = product?.coverImage?.trim() ?? '';
    if (image.isEmpty) return '';
    final marker =
        '/storage/v1/object/public/${AppConstants.productImagesBucket}/';
    final markerIndex = image.indexOf(marker);
    if (markerIndex >= 0) {
      return Uri.decodeComponent(image.substring(markerIndex + marker.length));
    }
    return image.startsWith('http') ? '' : image;
  }

  @override
  void dispose() {
    for (final controller in [
      _nameAr,
      _nameEn,
      _descriptionAr,
      _descriptionEn,
      _currentPrice,
      _compareAtPrice,
      _stock,
      _imagePath,
      _sortOrder,
      _cost,
      _barcode,
      _freshness,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _requiredText(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  String? _positiveAmount(String? value, String message) {
    final amount = int.tryParse(value?.trim() ?? '');
    return amount == null || amount <= 0 ? message : null;
  }

  String? _nonNegativeInteger(String? value, String message) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number < 0 ? message : null;
  }

  String _marginLabel() {
    final price = double.tryParse(_currentPrice.text.trim());
    final cost = double.tryParse(_cost.text.trim());
    if (price == null || cost == null || price <= 0 || cost <= 0) return '—';
    return '${(((price - cost) / price) * 100).round()}%';
  }

  Future<void> _pickImage() async {
    final strings = AppStrings.read(context);
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (mounted) {
      setState(() {
        _previewBytes = bytes;
        _uploadingImage = true;
      });
    }
    final path = await di.sl<AdminCubit>().uploadImage(
      bytes: bytes,
      fileName: picked.name,
      folder: 'products',
    );
    if (!mounted) return;
    setState(() {
      _uploadingImage = false;
      if (path != null) {
        _imagePath.text = path;
      } else {
        _previewBytes = null;
      }
    });
    final cubit = di.sl<AdminCubit>();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          path != null
              ? strings.t('imageUploaded')
              : (cubit.state.message ?? strings.t('imageUploadFailed')),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final strings = AppStrings.read(context);
    if (!_formKey.currentState!.validate()) return;

    final currentPrice = int.parse(_currentPrice.text.trim()).toDouble();
    final compareAt = _compareAtPrice.text.trim().isEmpty
        ? 0.0
        : int.parse(_compareAtPrice.text.trim()).toDouble();
    final parsedCost = double.tryParse(_cost.text.trim());
    final parsedFreshness = int.tryParse(_freshness.text.trim());
    final imagePath = _imagePath.text.trim();
    if (imagePath.toLowerCase().startsWith('http')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.t('imagePathHelp'))));
      return;
    }

    final saved = await di.sl<AdminCubit>().saveProduct(
      ProductEntity(
        id: widget.product?.id ?? '',
        categoryId: _categoryId ?? '',
        nameAr: _nameAr.text.trim(),
        nameEn: _nameEn.text.trim(),
        descriptionAr: _descriptionAr.text.trim(),
        descriptionEn: _descriptionEn.text.trim(),
        price: compareAt > currentPrice ? compareAt : currentPrice,
        salePrice: compareAt > currentPrice ? currentPrice : 0,
        stock: int.parse(_stock.text.trim()),
        isActive: _isActive,
        isFeatured: _isFeatured,
        imageUrls: imagePath.isEmpty ? const [] : [imagePath],
        sortOrder: int.parse(_sortOrder.text.trim()),
        allowCustomization: _allowCustomization,
        costEgp: parsedCost != null && parsedCost > 0 ? parsedCost : null,
        barcode: _barcode.text.trim(),
        freshnessDays: parsedFreshness != null && parsedFreshness > 0
            ? parsedFreshness
            : null,
      ),
    );
    if (!mounted) return;
    if (saved) {
      context.pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            di.sl<AdminCubit>().state.message ?? strings.t('errorGeneric'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final adminCubit = di.sl<AdminCubit>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.t(widget.product == null ? 'addProduct' : 'editProduct'),
        ),
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        bloc: adminCubit,
        builder: (context, state) {
          final categories = state.categories;
          final categoryIds = categories.map((item) => item.id).toSet();
          final categoryValue = categoryIds.contains(_categoryId)
              ? _categoryId
              : null;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              strings.t('productInformation'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              controller: _nameAr,
                              label: strings.t('nameAr'),
                              validator: (value) => _requiredText(
                                value,
                                strings.t('requiredField'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _nameEn,
                              label: strings.t('nameEn'),
                              validator: (value) => _requiredText(
                                value,
                                strings.t('requiredField'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _descriptionAr,
                              label: strings.t('descriptionAr'),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _descriptionEn,
                              label: strings.t('descriptionEn'),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String?>(
                              initialValue: categoryValue,
                              decoration: InputDecoration(
                                labelText: strings.t('category'),
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(strings.t('noCategory')),
                                ),
                                ...categories.map(
                                  (category) => DropdownMenuItem<String?>(
                                    value: category.id,
                                    child: Text(
                                      category.name(strings.isArabic),
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _categoryId = value),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              strings.t('priceAndInventory'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final current = _field(
                                  controller: _currentPrice,
                                  label: strings.t('currentPriceEgp'),
                                  keyboardType: TextInputType.number,
                                  validator: (value) => _positiveAmount(
                                    value,
                                    strings.t('priceMustBePositive'),
                                  ),
                                );
                                final compare = _field(
                                  controller: _compareAtPrice,
                                  label: strings.t('compareAtPriceEgp'),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    final compareAt = int.tryParse(
                                      value.trim(),
                                    );
                                    final current = int.tryParse(
                                      _currentPrice.text,
                                    );
                                    if (compareAt == null ||
                                        current == null ||
                                        compareAt <= current) {
                                      return strings.t('compareAtMustBeHigher');
                                    }
                                    return null;
                                  },
                                );
                                if (constraints.maxWidth < 540) {
                                  return Column(
                                    children: [
                                      current,
                                      const SizedBox(height: 12),
                                      compare,
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    Expanded(child: current),
                                    const SizedBox(width: 12),
                                    Expanded(child: compare),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final cost = _field(
                                  controller: _cost,
                                  label: strings.t('costPriceEgp'),
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    final parsed = double.tryParse(
                                      value.trim(),
                                    );
                                    return parsed == null || parsed < 0
                                        ? strings.t('priceMustBePositive')
                                        : null;
                                  },
                                );
                                final margin = Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLow,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.trending_up_rounded,
                                        size: 18,
                                        color: AppColors.forest,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              strings.t('margin'),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                            Text(
                                              _marginLabel(),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    color: AppColors.forest,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (constraints.maxWidth < 540) {
                                  return Column(
                                    children: [
                                      cost,
                                      const SizedBox(height: 12),
                                      margin,
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    Expanded(child: cost),
                                    const SizedBox(width: 12),
                                    Expanded(child: margin),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _stock,
                              label: strings.t('stock'),
                              keyboardType: TextInputType.number,
                              validator: (value) => _nonNegativeInteger(
                                value,
                                strings.t('stockMustBeNonNegative'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _field(
                              controller: _sortOrder,
                              label: strings.t('sortOrder'),
                              keyboardType: TextInputType.number,
                              validator: (value) => _nonNegativeInteger(
                                value,
                                strings.t('sortMustBeNonNegative'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final barcode = _field(
                                  controller: _barcode,
                                  label:
                                      '${strings.t('barcode')} (${strings.t('optionalField')})',
                                );
                                final freshness = _field(
                                  controller: _freshness,
                                  label: strings.t('freshnessDays'),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    final parsed = int.tryParse(value.trim());
                                    return parsed == null || parsed <= 0
                                        ? strings.t('validationError')
                                        : null;
                                  },
                                );
                                if (constraints.maxWidth < 540) {
                                  return Column(
                                    children: [
                                      barcode,
                                      const SizedBox(height: 12),
                                      freshness,
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    Expanded(flex: 2, child: barcode),
                                    const SizedBox(width: 12),
                                    Expanded(child: freshness),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              strings.t('productImage'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(strings.t('imagePathHelp')),
                            const SizedBox(height: 12),
                            _field(
                              controller: _imagePath,
                              label: strings.t('imagePath'),
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _uploadingImage
                                        ? null
                                        : _pickImage,
                                    icon: _uploadingImage
                                        ? const SizedBox.square(
                                            dimension: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.add_photo_alternate_outlined,
                                            size: 18,
                                          ),
                                    label: Text(strings.t('chooseImage')),
                                  ),
                                ),
                                if (_previewBytes != null ||
                                    _imagePath.text.trim().isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: strings.t('removeImage'),
                                    onPressed: () => setState(() {
                                      _previewBytes = null;
                                      _imagePath.clear();
                                    }),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (_previewBytes != null) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  _previewBytes!,
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ] else if (_imagePath.text.trim().isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: AppImage(
                                  url:
                                      StorageUrls.publicUrl(
                                        _imagePath.text.trim(),
                                      ) ??
                                      '',
                                  width: 112,
                                  height: 112,
                                  borderRadius: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: _isActive,
                            onChanged: (value) =>
                                setState(() => _isActive = value),
                            title: Text(strings.t('active')),
                          ),
                          SwitchListTile(
                            value: _isFeatured,
                            onChanged: (value) =>
                                setState(() => _isFeatured = value),
                            title: Text(strings.t('bestSellers')),
                          ),
                          SwitchListTile(
                            value: _allowCustomization,
                            onChanged: (value) =>
                                setState(() => _allowCustomization = value),
                            title: Text(strings.t('allowCustomization')),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    BlocBuilder<AdminCubit, AdminState>(
                      bloc: adminCubit,
                      buildWhen: (previous, current) =>
                          previous.status != current.status,
                      builder: (context, state) => FilledButton(
                        onPressed:
                            state.status == AdminStatus.saving ||
                                _uploadingImage
                            ? null
                            : _save,
                        child: state.status == AdminStatus.saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(strings.t('save')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
