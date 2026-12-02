import 'package:equatable/equatable.dart';

class FlowerTypeEntity extends Equatable {
  const FlowerTypeEntity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.slug = '',
    this.basePrice = 0,
    this.imagePath = '',
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String slug;
  final double basePrice;
  final String imagePath;
  final bool isActive;
  final int sortOrder;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;

  FlowerTypeEntity copyWith({
    String? nameAr,
    String? nameEn,
    double? basePrice,
    String? imagePath,
    bool? isActive,
    int? sortOrder,
  }) {
    return FlowerTypeEntity(
      id: id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      slug: slug,
      basePrice: basePrice ?? this.basePrice,
      imagePath: imagePath ?? this.imagePath,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nameAr,
    nameEn,
    slug,
    basePrice,
    imagePath,
    isActive,
    sortOrder,
  ];
}
