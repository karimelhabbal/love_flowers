import 'package:equatable/equatable.dart';

class StoreContentEntity extends Equatable {
  const StoreContentEntity({
    required this.key,
    this.imagePath = '',
    this.titleAr = '',
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.ctaLabelAr = '',
    this.ctaLabelEn = '',
    this.ctaRoute = '',
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String key;
  final String imagePath;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String ctaLabelAr;
  final String ctaLabelEn;
  final String ctaRoute;
  final bool isActive;
  final int sortOrder;

  StoreContentEntity copyWith({
    String? key,
    String? imagePath,
    String? titleAr,
    String? titleEn,
    String? bodyAr,
    String? bodyEn,
    String? ctaLabelAr,
    String? ctaLabelEn,
    String? ctaRoute,
    bool? isActive,
    int? sortOrder,
  }) {
    return StoreContentEntity(
      key: key ?? this.key,
      imagePath: imagePath ?? this.imagePath,
      titleAr: titleAr ?? this.titleAr,
      titleEn: titleEn ?? this.titleEn,
      bodyAr: bodyAr ?? this.bodyAr,
      bodyEn: bodyEn ?? this.bodyEn,
      ctaLabelAr: ctaLabelAr ?? this.ctaLabelAr,
      ctaLabelEn: ctaLabelEn ?? this.ctaLabelEn,
      ctaRoute: ctaRoute ?? this.ctaRoute,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String body(bool isArabic) => isArabic ? bodyAr : bodyEn;
  String ctaLabel(bool isArabic) => isArabic ? ctaLabelAr : ctaLabelEn;

  factory StoreContentEntity.fromMap(Map<String, dynamic> map) {
    return StoreContentEntity(
      key: map['key'] as String? ?? '',
      imagePath: map['image_path'] as String? ?? '',
      titleAr: map['title_ar'] as String? ?? '',
      titleEn: map['title_en'] as String? ?? '',
      bodyAr: map['body_ar'] as String? ?? '',
      bodyEn: map['body_en'] as String? ?? '',
      ctaLabelAr: map['cta_label_ar'] as String? ?? '',
      ctaLabelEn: map['cta_label_en'] as String? ?? '',
      ctaRoute: map['cta_route'] as String? ?? '',
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    key,
    imagePath,
    titleAr,
    titleEn,
    bodyAr,
    bodyEn,
    ctaLabelAr,
    ctaLabelEn,
    ctaRoute,
    isActive,
    sortOrder,
  ];
}
