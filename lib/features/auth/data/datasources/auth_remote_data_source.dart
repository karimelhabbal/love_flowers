import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_exceptions.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client);

  final SupabaseClient? _client;

  SupabaseClient get _db {
    final client = _client;
    if (client == null || !AppConstants.isSupabaseConfigured) {
      throw StateError('Supabase is not configured');
    }
    return client;
  }

  Stream<AppUser?> get authStateChanges {
    final client = _client;
    if (client == null) return const Stream<AppUser?>.empty();
    return client.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      if (user == null) return null;
      return _userFromAuth(user);
    });
  }

  /// Emits when Supabase finishes exchanging a password-recovery deep link.
  Stream<bool> get passwordRecoveryEvents {
    final client = _client;
    if (client == null) return const Stream<bool>.empty();
    return client.auth.onAuthStateChange.map(
      (data) => data.event == AuthChangeEvent.passwordRecovery,
    );
  }

  AppUser? get currentUser {
    final user = _client?.auth.currentUser;
    if (user == null) return null;
    return _userFromAuth(user);
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _db.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) throw StateError('Invalid login credentials');
    return _userFromAuth(user);
  }

  /// Official Supabase Google OAuth flow (browser / custom tab).
  ///
  /// The resulting session arrives through [authStateChanges] after the
  /// provider redirects back to [AppConstants.oauthRedirectUrl].
  Future<bool> signInWithGoogle() async {
    final launched = await _db.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : AppConstants.oauthRedirectUrl,
    );
    if (!launched) throw const GoogleSignInException();
    return true;
  }

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final trimmedEmail = email.trim();
    final response = await _db.auth.signUp(
      email: trimmedEmail,
      password: password,
      emailRedirectTo: kIsWeb ? null : AppConstants.oauthRedirectUrl,
      data: <String, dynamic>{
        'full_name': fullName.trim(),
        'phone': phone?.trim(),
      },
    );
    final user = response.user;
    if (user == null) throw StateError('Could not create account');

    // Supabase project requires email confirmation (mailer_autoconfirm = false).
    // A missing session is the expected path, not an error to hide.
    if (response.session == null) {
      throw EmailConfirmationRequiredException(trimmedEmail);
    }
    return _userFromAuth(user);
  }

  /// Resends the existing sign-up confirmation email without creating another account.
  Future<void> resendConfirmation(String email) =>
      _db.auth.resend(type: OtpType.signup, email: email.trim());

  Future<void> signOut() => _db.auth.signOut();

  /// Reads the authoritative profile created by the database trigger.
  /// The client never inserts or edits a profile here.
  Future<AppUser> getProfile() async {
    final authUser = _db.auth.currentUser;
    if (authUser == null) throw StateError('Not signed in');
    var row = await _db
        .from('profiles')
        .select('id, full_name, phone, avatar_url, role, created_at')
        .eq('id', authUser.id)
        .maybeSingle();

    if (row == null) throw const ProfileMissingException();

    // The database trigger owns profile creation. Google may provide a name
    // or avatar that the trigger did not copy, so only fill empty values.
    final metadata = authUser.userMetadata ?? const <String, dynamic>{};
    final metadataName = (metadata['full_name'] ?? metadata['name'] ?? '')
        .toString()
        .trim();
    final metadataAvatar = (metadata['avatar_url'] ?? metadata['picture'] ?? '')
        .toString()
        .trim();
    final currentName = (row['full_name'] as String? ?? '').trim();
    final currentAvatar = (row['avatar_url'] as String? ?? '').trim();
    final patch = <String, dynamic>{
      if (currentName.isEmpty && metadataName.isNotEmpty)
        'full_name': metadataName,
      if (currentAvatar.isEmpty && metadataAvatar.isNotEmpty)
        'avatar_url': metadataAvatar,
    };
    if (patch.isNotEmpty) {
      final updated = await _db
          .from('profiles')
          .update(patch)
          .eq('id', authUser.id)
          .select('id, full_name, phone, avatar_url, role, created_at')
          .maybeSingle();
      if (updated != null) row = updated;
    }

    return _withEmail(Map<String, dynamic>.from(row), authUser.email ?? '');
  }

  Future<AppUser> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    final authUser = _db.auth.currentUser;
    if (authUser == null) throw StateError('Not signed in');
    final payload = <String, dynamic>{
      if (fullName != null) 'full_name': fullName.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (avatarUrl != null) 'avatar_url': avatarUrl.trim(),
    };
    if (payload.isEmpty) return getProfile();
    final row = await _db
        .from('profiles')
        .update(payload)
        .eq('id', authUser.id)
        .select('id, full_name, phone, avatar_url, role, created_at')
        .single();
    return _withEmail(Map<String, dynamic>.from(row), authUser.email ?? '');
  }

  Future<void> resetPassword(String email) => _db.auth.resetPasswordForEmail(
    email.trim(),
    // On web the mail link must come back to the site, where Supabase's
    // detectSessionInUrl exchanges it and the router opens the reset screen.
    // The custom scheme only exists on Android.
    redirectTo: kIsWeb ? null : AppConstants.authRedirectUrl,
  );

  Future<void> updatePassword(String password) =>
      _db.auth.updateUser(UserAttributes(password: password));

  AppUser _userFromAuth(User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      fullName: (metadata['full_name'] ?? metadata['name'] ?? '').toString(),
      phone: (metadata['phone'] ?? '').toString(),
      avatarUrl: (metadata['avatar_url'] ?? metadata['picture'] ?? '')
          .toString(),
    );
  }

  AppUser _withEmail(Map<String, dynamic> map, String email) =>
      AppUser.fromMap(<String, dynamic>{...map, 'email': email});
}
