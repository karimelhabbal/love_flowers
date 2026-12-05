import 'package:equatable/equatable.dart';

class StoreSettingsEntity extends Equatable {
  const StoreSettingsEntity({
    this.deliverySlots = const ['18:00-21:00', '20:30-23:30', '09:00-12:00'],
    this.codNoteAr = '',
    this.codNoteEn = '',
    this.freshnessGuaranteeDays = 7,
  });

  final List<String> deliverySlots;
  final String codNoteAr;
  final String codNoteEn;
  final int freshnessGuaranteeDays;

  String codNote(bool isArabic) => isArabic ? codNoteAr : codNoteEn;

  factory StoreSettingsEntity.fromMap(Map<String, dynamic> map) {
    final raw = map['delivery_slots'];
    return StoreSettingsEntity(
      deliverySlots: raw is List
          ? raw.map((slot) => slot.toString()).toList()
          : const ['18:00-21:00', '20:30-23:30', '09:00-12:00'],
      codNoteAr: map['cod_note_ar'] as String? ?? '',
      codNoteEn: map['cod_note_en'] as String? ?? '',
      freshnessGuaranteeDays:
          (map['freshness_guarantee_days'] as num?)?.toInt() ?? 7,
    );
  }

  @override
  List<Object?> get props => [
    deliverySlots,
    codNoteAr,
    codNoteEn,
    freshnessGuaranteeDays,
  ];
}
