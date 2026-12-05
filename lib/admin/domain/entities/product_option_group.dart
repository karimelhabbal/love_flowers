import 'package:equatable/equatable.dart';

class ProductOptionValueEntity extends Equatable {
  const ProductOptionValueEntity({
    required this.id,
    required this.groupId,
    required this.nameAr,
    required this.nameEn,
    this.priceDelta = 0,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final String id;
  final String groupId;
  final String nameAr;
  final String nameEn;
  final double priceDelta;
  final int sortOrder;
  final bool isActive;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  factory ProductOptionValueEntity.fromMap(Map<String, dynamic> map) {
    return ProductOptionValueEntity(
      id: map['id'] as String? ?? '',
      groupId: map['group_id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      priceDelta: (map['price_delta_egp'] as num?)?.toDouble() ?? 0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
    id,
    groupId,
    nameAr,
    nameEn,
    priceDelta,
    sortOrder,
    isActive,
  ];
}

class ProductOptionGroupEntity extends Equatable {
  const ProductOptionGroupEntity({
    required this.id,
    required this.productId,
    required this.nameAr,
    required this.nameEn,
    this.selectionType = 'single',
    this.isRequired = false,
    this.minSelections = 0,
    this.maxSelections = 1,
    this.sortOrder = 0,
    this.isActive = true,
    this.options = const [],
  });

  final String id;
  final String productId;
  final String nameAr;
  final String nameEn;
  final String selectionType;
  final bool isRequired;
  final int minSelections;
  final int maxSelections;
  final int sortOrder;
  final bool isActive;
  final List<ProductOptionValueEntity> options;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  factory ProductOptionGroupEntity.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['product_options'];
    return ProductOptionGroupEntity(
      id: map['id'] as String? ?? '',
      productId: map['product_id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      selectionType: map['selection_type'] as String? ?? 'single',
      isRequired: map['is_required'] as bool? ?? false,
      minSelections: (map['min_selections'] as num?)?.toInt() ?? 0,
      maxSelections: (map['max_selections'] as num?)?.toInt() ?? 1,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
      options: rawOptions is List
          ? rawOptions
                .map(
                  (option) => ProductOptionValueEntity.fromMap(
                    Map<String, dynamic>.from(option as Map),
                  ),
                )
                .toList()
          : const [],
    );
  }

  @override
  List<Object?> get props => [
    id,
    productId,
    nameAr,
    nameEn,
    selectionType,
    isRequired,
    minSelections,
    maxSelections,
    sortOrder,
    isActive,
    options,
  ];
}
