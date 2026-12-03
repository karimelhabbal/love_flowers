import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/utils/error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Postgrest failures keep the readable message, not the wrapper', () {
    final failure = mapError(
      const PostgrestException(message: 'Insufficient stock', code: 'P0001'),
    );

    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Insufficient stock');
    expect(failure.message, isNot(contains('PostgrestException')));
    expect(failure.message, isNot(contains('P0001')));
  });

  test('row level security errors map to a permission failure', () {
    final failure = mapError(
      const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      ),
    );

    expect(failure, isA<PermissionFailure>());
    expect(failure.code, 'permission_denied');
  });

  test('network errors keep their own failure type', () {
    final failure = mapError(Exception('SocketException: Failed host lookup'));

    expect(failure, isA<NetworkFailure>());
    expect(failure.code, 'network');
  });
}
