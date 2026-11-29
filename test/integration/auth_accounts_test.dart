import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/constants/app_constants.dart';

/// Live login checks for the seeded staging accounts.
///
/// Credentials are read from the environment so no secrets live in the repo:
/// LF_TEST_CUSTOMER_EMAIL / LF_TEST_CUSTOMER_PASSWORD
/// LF_TEST_ADMIN_EMAIL / LF_TEST_ADMIN_PASSWORD
void main() {
  final customerEmail = Platform.environment['LF_TEST_CUSTOMER_EMAIL'];
  final customerPassword = Platform.environment['LF_TEST_CUSTOMER_PASSWORD'];
  final adminEmail = Platform.environment['LF_TEST_ADMIN_EMAIL'];
  final adminPassword = Platform.environment['LF_TEST_ADMIN_PASSWORD'];
  final configured =
      customerEmail != null &&
      customerPassword != null &&
      adminEmail != null &&
      adminPassword != null;

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final client = HttpClient();
    try {
      final request = await client.postUrl(
        Uri.parse(
          '${AppConstants.supabaseUrl}/auth/v1/token?grant_type=password',
        ),
      );
      request.headers
        ..contentType = ContentType.json
        ..set('apikey', AppConstants.supabasePublishableKey);
      request.write(jsonEncode({'email': email, 'password': password}));
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      expect(response.statusCode, 200, reason: body);
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> roleFor(String accessToken, String userId) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(
        Uri.parse(
          '${AppConstants.supabaseUrl}/rest/v1/profiles'
          '?select=role&id=eq.$userId',
        ),
      );
      request.headers
        ..set('apikey', AppConstants.supabasePublishableKey)
        ..set('Authorization', 'Bearer $accessToken');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      expect(response.statusCode, 200, reason: body);
      final rows = jsonDecode(body) as List<dynamic>;
      expect(rows, isNotEmpty);
      return (rows.first as Map<String, dynamic>)['role'] as String;
    } finally {
      client.close(force: true);
    }
  }

  test('customer account can sign in with the customer role', () async {
    final session = await signIn(customerEmail!, customerPassword!);
    final user = session['user'] as Map<String, dynamic>;
    final role = await roleFor(
      session['access_token'] as String,
      user['id'] as String,
    );
    expect(role, 'customer');
  }, skip: configured ? false : 'Live account credentials are not configured');

  test('admin account can sign in with the admin role', () async {
    final session = await signIn(adminEmail!, adminPassword!);
    final user = session['user'] as Map<String, dynamic>;
    final role = await roleFor(
      session['access_token'] as String,
      user['id'] as String,
    );
    expect(role, 'admin');
  }, skip: configured ? false : 'Live account credentials are not configured');
}
