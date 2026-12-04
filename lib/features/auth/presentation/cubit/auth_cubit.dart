import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository, {this._onAccountChanged})
    : super(const AuthState()) {
    _subscription = _repository.authStateChanges.listen(_onAuthChanged);
    // The recovery deep link can be exchanged by Supabase before the app widget
    // subscribes to its own stream. Remember it here, at composition time, so
    // the router can still open the reset screen after the first frame.
    _recoverySubscription = _repository.passwordRecoveryEvents.listen((
      recovering,
    ) {
      if (recovering) sawPasswordRecovery = true;
    });
  }

  final AuthRepository _repository;
  final void Function()? _onAccountChanged;
  StreamSubscription<AppUser?>? _subscription;
  StreamSubscription<bool>? _recoverySubscription;
  bool _started = false;
  String? _knownUserId;

  /// True once a password-recovery session has been observed.
  bool sawPasswordRecovery = false;

  /// Restores the session and the authoritative role on cold start.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await refreshProfile();
  }

  void _clearPreviousAccount() {
    if (_knownUserId == null) return;
    _knownUserId = null;
    sawPasswordRecovery = false;
    _onAccountChanged?.call();
  }

  void _onAuthChanged(AppUser? user) {
    if (isClosed) return;
    // A different account (including sign-out) must not inherit the previous
    // user's cart, favorites, orders, notifications or admin data in memory.
    if (user?.id != _knownUserId) _clearPreviousAccount();
    if (user == null) {
      emit(const AuthState(status: AuthStatus.unauthenticated));
      return;
    }
    _knownUserId = user.id;
    // Supabase also emits on token refresh. Do not replace a resolved profile
    // with metadata-only user data (which would briefly drop admin role), but
    // re-read the authoritative profile so a server-side demotion is honored.
    if (state.status == AuthStatus.authenticated && state.user?.id == user.id) {
      unawaited(_refreshRoleSilently());
      return;
    }
    unawaited(refreshProfile());
  }

  Future<void> _refreshRoleSilently() async {
    final result = await _repository.getProfile();
    if (isClosed || result.isFailure) return;
    final profile = result.valueOrNull;
    if (profile == null || profile.role == state.user?.role) return;
    emit(AuthState(status: AuthStatus.authenticated, user: profile));
  }

  Future<void> refreshProfile() async {
    if (_repository.currentUser == null) {
      emit(const AuthState(status: AuthStatus.unauthenticated));
      return;
    }
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.getProfile();
    if (isClosed) return;
    result.fold<void>(
      (user) {
        _knownUserId = user.id;
        emit(AuthState(status: AuthStatus.authenticated, user: user));
      },
      (failure) => _emitFailure(failure, fallbackUser: _repository.currentUser),
    );
  }

  Future<bool> signIn({required String email, required String password}) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.signIn(email: email, password: password);
    if (isClosed) return false;
    return result.fold<Future<bool>>((authUser) => _finishSignIn(authUser), (
      failure,
    ) async {
      _emitFailure(failure);
      return false;
    });
  }

  Future<bool> signInWithGoogle() async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.signInWithGoogle();
    if (isClosed) return false;
    return result.fold<Future<bool>>(
      (launched) async {
        if (!launched) {
          _emitFailure(
            const AuthFailure('Google sign-in failed', 'google_sign_in_failed'),
          );
          return false;
        }
        // On mobile the session arrives via the deep link listener. On web the
        // redirect completes the flow and the listener refreshes the profile.
        if (_repository.currentUser != null) {
          await refreshProfile();
        } else {
          emit(const AuthState(status: AuthStatus.unauthenticated));
        }
        return true;
      },
      (failure) async {
        _emitFailure(failure);
        return false;
      },
    );
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.signUp(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
    );
    if (isClosed) return false;
    return result.fold<Future<bool>>((authUser) => _finishSignIn(authUser), (
      failure,
    ) async {
      if (failure.code == 'email_not_confirmed') {
        emit(
          AuthState(
            status: AuthStatus.emailConfirmationRequired,
            pendingEmail: failure.message,
            errorCode: failure.code,
          ),
        );
      } else {
        _emitFailure(failure);
      }
      return false;
    });
  }

  Future<bool> resendConfirmation(String email) async {
    final result = await _repository.resendConfirmation(email);
    return result.isSuccess;
  }

  Future<bool> _finishSignIn(AppUser authUser) async {
    final profile = await _repository.getProfile();
    if (isClosed) return false;
    return profile.fold<Future<bool>>(
      (user) async {
        _knownUserId = user.id;
        emit(AuthState(status: AuthStatus.authenticated, user: user));
        return true;
      },
      (failure) async {
        _emitFailure(failure, fallbackUser: authUser);
        return false;
      },
    );
  }

  void _emitFailure(Failure failure, {AppUser? fallbackUser}) {
    if (failure.code == 'profile_missing') {
      emit(
        AuthState(
          status: AuthStatus.profileMissing,
          user: fallbackUser ?? _repository.currentUser,
          errorCode: failure.code,
          message: failure.message,
        ),
      );
      return;
    }
    emit(
      AuthState(
        status: AuthStatus.failure,
        errorCode: failure.code,
        message: failure.message,
      ),
    );
  }

  Future<void> signOut() async {
    _clearPreviousAccount();
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await _repository.signOut();
    if (isClosed) return;
    // Local session is cleared even if the network call fails.
    emit(
      AuthState(
        status: AuthStatus.unauthenticated,
        errorCode: result.errorOrNull?.code,
        message: result.errorOrNull?.message,
      ),
    );
  }

  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.updateProfile(
      fullName: fullName,
      phone: phone,
      avatarUrl: avatarUrl,
    );
    if (isClosed) return false;
    return result.fold<Future<bool>>(
      (user) async {
        emit(AuthState(status: AuthStatus.authenticated, user: user));
        return true;
      },
      (failure) async {
        _emitFailure(failure, fallbackUser: state.user);
        return false;
      },
    );
  }

  Future<bool> resetPassword(String email) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.resetPassword(email);
    if (isClosed) return false;
    return result.fold<Future<bool>>(
      (_) async {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            clearMessage: true,
            clearErrorCode: true,
          ),
        );
        return true;
      },
      (failure) async {
        _emitFailure(failure);
        return false;
      },
    );
  }

  Future<bool> updatePassword(String password) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearMessage: true,
        clearErrorCode: true,
      ),
    );
    final result = await _repository.updatePassword(password);
    if (isClosed) return false;
    return result.fold<Future<bool>>(
      (_) async {
        if (_repository.currentUser == null) {
          emit(const AuthState(status: AuthStatus.unauthenticated));
        } else {
          await refreshProfile();
        }
        return true;
      },
      (failure) async {
        _emitFailure(failure);
        return false;
      },
    );
  }

  void clearMessage() =>
      emit(state.copyWith(clearMessage: true, clearErrorCode: true));

  @override
  Future<void> close() {
    _subscription?.cancel();
    _recoverySubscription?.cancel();
    return super.close();
  }
}
