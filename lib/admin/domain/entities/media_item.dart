import 'package:equatable/equatable.dart';

enum MediaOwnerType { product, category, flowerType }

/// A storefront image reference owned by one catalogue record.
///
/// Product images point at a `product_images` row; categories and flower
/// types store a single `image_path` directly on their row.
class MediaItem extends Equatable {
  const MediaItem({
    required this.id,
    required this.ownerId,
    required this.type,
    required this.ownerNameAr,
    required this.ownerNameEn,
    required this.storagePath,
    this.isPrimary = false,
    this.sortOrder = 0,
    this.altTextAr = '',
    this.altTextEn = '',
  });

  final String id;
  final String ownerId;
  final MediaOwnerType type;
  final String ownerNameAr;
  final String ownerNameEn;
  final String storagePath;
  final bool isPrimary;
  final int sortOrder;
  final String altTextAr;
  final String altTextEn;

  String ownerName(bool isArabic) => isArabic ? ownerNameAr : ownerNameEn;
  String altText(bool isArabic) => isArabic ? altTextAr : altTextEn;

  bool get isSingleOwner =>
      type == MediaOwnerType.category || type == MediaOwnerType.flowerType;

  @override
  List<Object?> get props => [
    id,
    ownerId,
    type,
    ownerNameAr,
    ownerNameEn,
    storagePath,
    isPrimary,
    sortOrder,
    altTextAr,
    altTextEn,
  ];
}

class MediaOwnerOption extends Equatable {
  const MediaOwnerOption({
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
