import 'package:equatable/equatable.dart';

class ProductVariantEntity extends Equatable {
  const ProductVariantEntity({
    required this.id,
    required this.productId,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    this.sku = '',
    this.compareAtPrice,
    this.isDefault = false,
    this.isActive = true,
  });

  final String id;
  final String productId;
  final String nameAr;
  final String nameEn;
  final double price;
  final String sku;
  final double? compareAtPrice;
  final bool isDefault;
  final bool isActive;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  factory ProductVariantEntity.fromMap(Map<String, dynamic> map) {
    return ProductVariantEntity(
      id: map['id'] as String? ?? '',
      productId: map['product_id'] as String? ?? '',
      nameAr: map['name_ar'] as String? ?? '',
      nameEn: map['name_en'] as String? ?? '',
      price: (map['price_egp'] as num?)?.toDouble() ?? 0,
      sku: map['sku'] as String? ?? '',
      compareAtPrice: (map['compare_at_price_egp'] as num?)?.toDouble(),
      isDefault: map['is_default'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
    id,
    productId,
    nameAr,
    nameEn,
    price,
    sku,
    compareAtPrice,
    isDefault,
    isActive,
  ];
}
