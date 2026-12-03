import 'package:supabase_flutter/supabase_flutter.dart';

import '../error/failures.dart';
import '../../features/auth/domain/entities/auth_exceptions.dart';

/// Converts provider-specific exceptions into domain failures so that Cubits
/// and widgets never branch on Supabase implementation details.
Failure mapError(Object error) {
  if (error is ProfileMissingException) {
    return const AuthFailure('Profile is missing', 'profile_missing');
  }
  if (error is EmailConfirmationRequiredException) {
    return AuthFailure(error.email, 'email_not_confirmed');
  }
  if (error is GoogleSignInException) {
    return AuthFailure(error.message, 'google_sign_in_failed');
  }

  // Never surface the provider wrapper (class name, SQLSTATE, hint) to users.
  // PostgrestException carries the readable message from RPC raises such as
  // 'Insufficient stock'.
  final text = error is PostgrestException
      ? error.message
      : error is AuthException
      ? error.message
      : error.toString();
  final lower = text.toLowerCase();

  if (text.contains('Supabase is not configured')) {
    return const ConfigurationFailure(
      'Supabase is not configured',
      'configuration',
    );
  }
  if (_looksLikeNetwork(text)) {
    return NetworkFailure(text, 'network');
  }
  if (lower.contains('email not confirmed') ||
      lower.contains('email_not_confirmed')) {
    return AuthFailure(text, 'email_not_confirmed');
  }
  if (lower.contains('email_address_invalid') ||
      (lower.contains('email address') && lower.contains('invalid'))) {
    return AuthFailure(text, 'email_address_invalid');
  }
  if (lower.contains('over_email_send_rate_limit') ||
      lower.contains('email rate limit') ||
      lower.contains('email_send_rate_limit')) {
    return AuthFailure(text, 'email_rate_limit');
  }
  if (lower.contains('signup_disabled') ||
      lower.contains('signups not allowed')) {
    return AuthFailure(text, 'signup_disabled');
  }
  if (lower.contains('invalid login credentials') ||
      lower.contains('invalid_credentials')) {
    return AuthFailure(text, 'invalid_credentials');
  }
  if (lower.contains('user already registered') ||
      lower.contains('email_taken') ||
      lower.contains('duplicate key value') && lower.contains('email')) {
    return AuthFailure(text, 'email_taken');
  }
  if (lower.contains('password should be at least') ||
      lower.contains('weak_password')) {
    return AuthFailure(text, 'weak_password');
  }
  if (lower.contains('same_password') ||
      lower.contains('should be different from the old')) {
    return AuthFailure(text, 'same_password');
  }
  if (lower.contains('reauthentication') ||
      lower.contains('reauthentication_needed')) {
    return AuthFailure(text, 'reauthentication_needed');
  }
  if (text.contains('AuthException')) {
    return AuthFailure(text, 'auth');
  }
  if (lower.contains('permission denied') ||
      lower.contains('row-level security') ||
      lower.contains('rls')) {
    return PermissionFailure(text, 'permission_denied');
  }
  if (text.contains('PGRST116') || lower.contains('no rows')) {
    return NotFoundFailure(text, 'not_found');
  }
  if (text.contains('PGRST') || text.contains('PostgrestException')) {
    return ServerFailure(text, 'postgrest');
  }
  return ServerFailure(text);
}

bool _looksLikeNetwork(String text) {
  final lower = text.toLowerCase();
  return lower.contains('socketexception') ||
      lower.contains('connection failed') ||
      lower.contains('network is unreachable') ||
      lower.contains('timed out') ||
      lower.contains('failed host lookup');
}
