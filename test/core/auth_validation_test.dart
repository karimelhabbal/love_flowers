import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/utils/error_mapper.dart';
import 'package:love_flowers/core/utils/validators.dart';

void main() {
  group('email validation', () {
    const message = 'invalid';
    const domainMessage = 'use a real email';

    test('accepts plus tags and long TLDs', () {
      expect(
        Validators.email(
          'sara+flowers@example.store',
          message: message,
          domainMessage: domainMessage,
        ),
        isNull,
      );
      expect(Validators.email('sara@outlook.com', message: message), isNull);
    });

    test('rejects malformed emails', () {
      expect(Validators.email('not-an-email', message: message), message);
    });

    test('rejects reserved test domains with a clear message', () {
      expect(
        Validators.email(
          'test1@test.com',
          message: message,
          domainMessage: domainMessage,
        ),
        domainMessage,
      );
      expect(
        Validators.email(
          'user@example.com',
          message: message,
          domainMessage: domainMessage,
        ),
        domainMessage,
      );
      expect(
        Validators.email(
          'user@demo.test',
          message: message,
          domainMessage: domainMessage,
        ),
        domainMessage,
      );
    });
  });

  group('auth error mapping', () {
    test('maps Supabase invalid email errors', () {
      final failure = mapError(
        Exception(
          'AuthException 400: Email address "test1@test.com" is invalid',
        ),
      );
      expect(failure.code, 'email_address_invalid');
    });

    test('maps confirmation email rate limits', () {
      final failure = mapError(
        Exception('AuthException 429: over_email_send_rate_limit'),
      );
      expect(failure.code, 'email_rate_limit');
      expect(failure, isA<AuthFailure>());
    });

    test('maps disabled signups', () {
      final failure = mapError(Exception('AuthException 422: signup_disabled'));
      expect(failure.code, 'signup_disabled');
    });

    test('maps a rejected reuse of the old password', () {
      final failure = mapError(
        Exception(
          'AuthException 422: New password should be different from the old password.',
        ),
      );
      expect(failure.code, 'same_password');
    });

    test('maps the reauthentication requirement', () {
      final failure = mapError(
        Exception('AuthException 400: Password update requires reauthentication'),
      );
      expect(failure.code, 'reauthentication_needed');
    });
  });
}
