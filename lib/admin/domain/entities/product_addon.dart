import 'package:equatable/equatable.dart';

class ProductAddonEntity extends Equatable {
  const ProductAddonEntity({
    required this.id,
    required this.productId,
    required this.addonVariantId,
    this.nameAr = '',
    this.nameEn = '',
    this.priceOverride,
    this.maxQuantity = 1,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final String id;
  final String productId;
  final String addonVariantId;
  final String nameAr;
  final String nameEn;
  final double? priceOverride;
  final int maxQuantity;
  final int sortOrder;
  final bool isActive;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [
    id,
    productId,
    addonVariantId,
    nameAr,
    nameEn,
    priceOverride,
    maxQuantity,
    sortOrder,
    isActive,
  ];
}

class AddonVariantOption extends Equatable {
  const AddonVariantOption({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  final String id;
  final String nameAr;
  final String nameEn;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, nameAr, nameEn];
}
