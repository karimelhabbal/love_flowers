import 'package:equatable/equatable.dart';

class NotificationTemplateEntity extends Equatable {
  const NotificationTemplateEntity({
    required this.status,
    this.titleAr = '',
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.isActive = true,
  });

  final String status;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final bool isActive;

  factory NotificationTemplateEntity.fromMap(Map<String, dynamic> map) {
    return NotificationTemplateEntity(
      status: map['status'] as String? ?? '',
      titleAr: map['title_ar'] as String? ?? '',
      titleEn: map['title_en'] as String? ?? '',
      bodyAr: map['body_ar'] as String? ?? '',
      bodyEn: map['body_en'] as String? ?? '',
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [
    status,
    titleAr,
    titleEn,
    bodyAr,
    bodyEn,
    isActive,
  ];
}
