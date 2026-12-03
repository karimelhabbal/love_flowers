import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/core/utils/auth_navigation.dart';
import 'package:love_flowers/features/auth/domain/entities/app_user.dart';
import 'package:love_flowers/features/auth/domain/repositories/auth_repository.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_state.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const user = AppUser(
  id: 'user-1',
  email: 'sara@example.com',
  fullName: 'Sara',
  role: 'customer',
);

void main() {
  setUpAll(() => registerFallbackValue(''));
  late MockAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    repository = MockAuthRepository();
    when(() => repository.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.passwordRecoveryEvents)
        .thenAnswer((_) => const Stream<bool>.empty());
    when(() => repository.currentUser).thenReturn(null);
    cubit = AuthCubit(repository);
  });

  tearDown(() => cubit.close());

  test('starts Google OAuth and waits for the deep-link session', () async {
    when(() => repository.signInWithGoogle())
        .thenAnswer((_) async => const Ok<bool>(true));

    final launched = await cubit.signInWithGoogle();

    expect(launched, true);
    expect(cubit.state.status, AuthStatus.unauthenticated);
  });

  test('Google launch failure is surfaced with a stable error code', () async {
    when(() => repository.signInWithGoogle()).thenAnswer(
      (_) async => const Err<bool>(
        AuthFailure('provider disabled', 'google_sign_in_failed'),
      ),
    );

    final launched = await cubit.signInWithGoogle();

    expect(launched, false);
    expect(cubit.state.status, AuthStatus.failure);
    expect(cubit.state.errorCode, 'google_sign_in_failed');
  });

  test('restores a Google session and profile on cold start', () async {
    when(() => repository.currentUser).thenReturn(user);
    when(() => repository.getProfile())
        .thenAnswer((_) async => const Ok<AppUser>(user));

    await cubit.start();

    expect(cubit.state.status, AuthStatus.authenticated);
    expect(cubit.state.user?.email, 'sara@example.com');
  });

  test('Google account can fill its phone number without OTP', () async {
    final withPhone = user.copyWithPhone('01001234567');
    when(
      () => repository.updateProfile(
        fullName: any(named: 'fullName'),
        phone: any(named: 'phone'),
        avatarUrl: any(named: 'avatarUrl'),
      ),
    ).thenAnswer((_) async => Ok<AppUser>(withPhone));

    final saved = await cubit.updateProfile(phone: '01001234567');

    expect(saved, true);
    expect(cubit.state.user?.phone, '01001234567');
  });

  test('admins land in the control room, customers in the store', () {
    expect(
      landingPathForRole(isAdmin: true, returnPath: '/checkout'),
      '/admin',
    );
    expect(
      landingPathForRole(isAdmin: false, returnPath: '/checkout'),
      '/checkout',
    );
    expect(landingPathForRole(isAdmin: false), '/home');
    expect(
      landingPathForRole(isAdmin: false, returnPath: '//evil.example'),
      '/home',
    );
  });

  test('signing out clears the session locally', () async {
    when(() => repository.signOut())
        .thenAnswer((_) async => const Ok<void>(null));

    await cubit.signOut();

    expect(cubit.state.status, AuthStatus.unauthenticated);
  });
}

extension on AppUser {
  AppUser copyWithPhone(String phone) => AppUser(
    id: id,
    email: email,
    fullName: fullName,
    phone: phone,
    avatarUrl: avatarUrl,
    role: role,
    createdAt: createdAt,
  );
}
