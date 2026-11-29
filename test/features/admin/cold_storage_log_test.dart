import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/domain/entities/cold_storage_log.dart';

void main() {
  test('parses a cold storage reading', () {
    final log = ColdStorageLogEntity.fromMap(const {
      'id': 'log-1',
      'temperature_c': 4.5,
      'humidity_percent': 65,
      'note': 'Morning check',
      'created_at': '2026-11-29T08:00:00Z',
    });

    expect(log.id, 'log-1');
    expect(log.temperatureC, 4.5);
    expect(log.humidityPercent, 65);
    expect(log.note, 'Morning check');
    expect(log.createdAt, DateTime.utc(2026, 11, 29, 8));
  });

  test('tolerates a missing humidity reading', () {
    final log = ColdStorageLogEntity.fromMap(const {
      'id': 'log-2',
      'temperature_c': 3,
    });

    expect(log.humidityPercent, isNull);
    expect(log.note, isEmpty);
    expect(log.createdAt, isNull);
  });
}
