import 'package:equatable/equatable.dart';

import '../../domain/entities/app_user.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  failure,
  profileMissing,
  emailConfirmationRequired,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.message,
    this.errorCode,
    this.pendingEmail,
  });

  final AuthStatus status;
  final AppUser? user;
  final String? message;

  /// Stable machine code mapped to bilingual copy in AppStrings.
  final String? errorCode;
  final String? pendingEmail;

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;

  /// A Supabase session may exist while the profile row is missing.
  /// Such a session must not unlock customer or admin screens.
  bool get hasSession =>
      user != null &&
      (status == AuthStatus.authenticated ||
          status == AuthStatus.profileMissing);
  bool get isAdmin => isAuthenticated && (user?.isAdmin ?? false);
  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    bool clearUser = false,
    String? message,
    bool clearMessage = false,
    String? errorCode,
    bool clearErrorCode = false,
    String? pendingEmail,
    bool clearPendingEmail = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      message: clearMessage ? null : (message ?? this.message),
      errorCode: clearErrorCode ? null : (errorCode ?? this.errorCode),
      pendingEmail:
          clearPendingEmail ? null : (pendingEmail ?? this.pendingEmail),
    );
  }

  @override
  List<Object?> get props => [status, user, message, errorCode, pendingEmail];
}
