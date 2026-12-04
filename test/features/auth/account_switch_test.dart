import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/auth/domain/entities/app_user.dart';
import 'package:love_flowers/features/auth/domain/repositories/auth_repository.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:love_flowers/features/auth/presentation/cubit/auth_state.dart';
import 'package:love_flowers/features/cart/domain/entities/cart_item.dart';
import 'package:love_flowers/features/cart/domain/repositories/cart_repository.dart';
import 'package:love_flowers/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class FakeCartRepository implements CartRepository {
  int addCalls = 0;
  final Completer<void> gate = Completer<void>();

  @override
  Future<Result<List<CartItemEntity>>> getCart() async =>
      const Ok<List<CartItemEntity>>([]);

  @override
  Future<Result<CartItemEntity>> addToCart({
    required String productId,
    int quantity = 1,
    String giftMessage = '',
    bool giftWrap = false,
    String? variantId,
    List<String>? optionIds,
    Map<String, int>? flowers,
    Map<String, int>? addons,
  }) async {
    addCalls++;
    await gate.future;
    return Ok(
      CartItemEntity(id: 'line-1', productId: productId, quantity: quantity),
    );
  }

  @override
  Future<Result<void>> updateItem({
    required String itemId,
    int? quantity,
    String? giftMessage,
    bool? giftWrap,
  }) => throw UnimplementedError();

  @override
  Future<Result<void>> removeItem(String itemId) => throw UnimplementedError();

  @override
  Future<Result<void>> clearCart() => throw UnimplementedError();
}

void main() {
  setUpAll(() => registerFallbackValue(''));

  test('rapid add-to-cart taps create only one server write', () async {
    final repository = FakeCartRepository();
    final cubit = CartCubit(repository);

    final first = cubit.add(productId: 'product-1');
    final second = cubit.add(productId: 'product-1');

    expect(await second, isFalse);
    repository.gate.complete();
    expect(await first, isTrue);
    expect(repository.addCalls, 1);

    await cubit.close();
  });

  group('account switching', () {
    const admin = AppUser(
      id: 'user-1',
      email: 'owner@example.com',
      fullName: 'Owner',
      role: 'admin',
    );
    const customer = AppUser(
      id: 'user-1',
      email: 'owner@example.com',
      fullName: 'Owner',
      role: 'customer',
    );

    late MockAuthRepository repository;
    late StreamController<AppUser?> authController;
    late AuthCubit cubit;

    setUp(() {
      repository = MockAuthRepository();
      authController = StreamController<AppUser?>.broadcast();
      when(() => repository.authStateChanges)
          .thenAnswer((_) => authController.stream);
      when(() => repository.passwordRecoveryEvents)
          .thenAnswer((_) => const Stream<bool>.empty());
      when(() => repository.currentUser).thenReturn(admin);
      when(() => repository.getProfile())
          .thenAnswer((_) async => const Ok(admin));
      when(() => repository.signOut()).thenAnswer((_) async {
        authController.add(null);
        return const Ok<void>(null);
      });
    });

    tearDown(() async {
      await cubit.close();
      await authController.close();
    });

    test('signing out clears data owned by the previous account', () async {
      var resets = 0;
      cubit = AuthCubit(repository, onAccountChanged: () => resets++);
      await cubit.refreshProfile();

      await cubit.signOut();

      expect(resets, 1);
      expect(cubit.state.status, AuthStatus.unauthenticated);
    });

    test('a server-side demotion is applied on token refresh', () async {
      cubit = AuthCubit(repository);
      await cubit.refreshProfile();
      expect(cubit.state.user?.isAdmin, isTrue);

      when(() => repository.getProfile())
          .thenAnswer((_) async => const Ok(customer));
      // Supabase emits metadata-only user data on token refresh.
      authController.add(customer);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.user?.isAdmin, isFalse);
      expect(cubit.state.status, AuthStatus.authenticated);
    });
  });
}
