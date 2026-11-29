import 'package:equatable/equatable.dart';

/// One admin-entered cold room reading from public.cold_storage_logs.
class ColdStorageLogEntity extends Equatable {
  const ColdStorageLogEntity({
    required this.id,
    required this.temperatureC,
    this.humidityPercent,
    this.note = '',
    this.createdAt,
  });

  final String id;
  final double temperatureC;
  final int? humidityPercent;
  final String note;
  final DateTime? createdAt;

  factory ColdStorageLogEntity.fromMap(Map<String, dynamic> map) {
    return ColdStorageLogEntity(
      id: map['id'] as String? ?? '',
      temperatureC: (map['temperature_c'] as num?)?.toDouble() ?? 0,
      humidityPercent: (map['humidity_percent'] as num?)?.toInt(),
      note: map['note'] as String? ?? '',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
    id,
    temperatureC,
    humidityPercent,
    note,
    createdAt,
  ];
}
