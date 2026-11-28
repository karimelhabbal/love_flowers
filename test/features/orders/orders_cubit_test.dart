import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/orders/domain/entities/order.dart';
import 'package:love_flowers/features/orders/domain/repositories/orders_repository.dart';
import 'package:love_flowers/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:love_flowers/features/orders/presentation/cubit/orders_state.dart';
import 'package:mocktail/mocktail.dart';

class MockOrdersRepository extends Mock implements OrdersRepository {}

OrderEntity order({
  String id = 'order-1',
  OrderStatus status = OrderStatus.pending,
  double total = 250,
  String orderNumber = 'LF-1001',
}) {
  return OrderEntity(
    id: id,
    status: status,
    subtotal: total,
    deliveryFee: 0,
    total: total,
    orderNumber: orderNumber,
  );
}

void main() {
  late OrdersRepository repository;

  setUpAll(() => registerFallbackValue(''));

  setUp(() {
    repository = MockOrdersRepository();
  });

  group('load', () {
    blocTest<OrdersCubit, OrdersState>(
      'emits loading then ready with the repository orders',
      setUp: () {
        when(() => repository.getOrders())
            .thenAnswer((_) async => Ok([order()]));
      },
      build: () => OrdersCubit(repository),
      act: (cubit) => cubit.load(),
      expect: () => [
        const OrdersState(status: OrdersStatus.loading),
        OrdersState(status: OrdersStatus.ready, orders: [order()]),
      ],
    );

    blocTest<OrdersCubit, OrdersState>(
      'emits failure with the repository message',
      setUp: () {
        when(() => repository.getOrders()).thenAnswer(
          (_) async =>
              Err<List<OrderEntity>>(const ServerFailure('orders unavailable')),
        );
      },
      build: () => OrdersCubit(repository),
      act: (cubit) => cubit.load(),
      expect: () => [
        const OrdersState(status: OrdersStatus.loading),
        const OrdersState(
          status: OrdersStatus.failure,
          message: 'orders unavailable',
        ),
      ],
    );
  });

  group('createOrder', () {
    blocTest<OrdersCubit, OrdersState>(
      'emits creating then created and prepends the new order',
      setUp: () {
        when(
          () => repository.createOrder(
            addressId: any(named: 'addressId'),
            checkoutKey: any(named: 'checkoutKey'),
            deliveryDate: any(named: 'deliveryDate'),
            deliveryTimeSlot: any(named: 'deliveryTimeSlot'),
            customerNotes: any(named: 'customerNotes'),
          ),
        ).thenAnswer((_) async => Ok(order()));
      },
      build: () => OrdersCubit(repository),
      act: (cubit) => cubit.createOrder(
        addressId: 'address-1',
        deliveryDate: '2026-12-01',
        deliveryTimeSlot: '18:00-20:00',
        customerNotes: 'Leave with the doorman',
      ),
      expect: () => [
        const OrdersState(status: OrdersStatus.creating),
        OrdersState(
          status: OrdersStatus.created,
          orders: [order()],
          lastCreatedOrder: order(),
        ),
      ],
      verify: (_) {
        verify(
          () => repository.createOrder(
            addressId: 'address-1',
            checkoutKey: any(named: 'checkoutKey'),
            deliveryDate: '2026-12-01',
            deliveryTimeSlot: '18:00-20:00',
            customerNotes: 'Leave with the doorman',
          ),
        ).called(1);
      },
    );

    test('reuses the same idempotency key when a checkout fails', () async {
      final keys = <String>[];
      when(
        () => repository.createOrder(
          addressId: any(named: 'addressId'),
          checkoutKey: any(named: 'checkoutKey'),
          deliveryDate: any(named: 'deliveryDate'),
          deliveryTimeSlot: any(named: 'deliveryTimeSlot'),
          customerNotes: any(named: 'customerNotes'),
        ),
      ).thenAnswer((invocation) async {
        keys.add(invocation.namedArguments[#checkoutKey]! as String);
        return Err<OrderEntity>(const ValidationFailure('out of stock'));
      });

      final cubit = OrdersCubit(repository);
      expect(await cubit.createOrder(addressId: 'address-1'), isNull);
      expect(cubit.state.status, OrdersStatus.failure);
      expect(await cubit.createOrder(addressId: 'address-1'), isNull);

      expect(keys, hasLength(2));
      expect(keys.first, isNotEmpty);
      expect(keys.first, keys.last);
    });

    test('rotates the idempotency key after a successful checkout', () async {
      final keys = <String>[];
      when(
        () => repository.createOrder(
          addressId: any(named: 'addressId'),
          checkoutKey: any(named: 'checkoutKey'),
          deliveryDate: any(named: 'deliveryDate'),
          deliveryTimeSlot: any(named: 'deliveryTimeSlot'),
          customerNotes: any(named: 'customerNotes'),
        ),
      ).thenAnswer((invocation) async {
        keys.add(invocation.namedArguments[#checkoutKey]! as String);
        return Ok(order());
      });

      final cubit = OrdersCubit(repository);
      await cubit.createOrder(addressId: 'address-1');
      await cubit.createOrder(addressId: 'address-1');

      expect(keys, hasLength(2));
      expect(keys.first, isNot(keys.last));
    });

    test(
      'startNewCheckoutAttempt forces a fresh key on the next retry',
      () async {
        final keys = <String>[];
        when(
          () => repository.createOrder(
            addressId: any(named: 'addressId'),
            checkoutKey: any(named: 'checkoutKey'),
            deliveryDate: any(named: 'deliveryDate'),
            deliveryTimeSlot: any(named: 'deliveryTimeSlot'),
            customerNotes: any(named: 'customerNotes'),
          ),
        ).thenAnswer((invocation) async {
          keys.add(invocation.namedArguments[#checkoutKey]! as String);
          return Err<OrderEntity>(const NetworkFailure());
        });

        final cubit = OrdersCubit(repository);
        await cubit.createOrder(addressId: 'address-1');
        cubit.startNewCheckoutAttempt();
        await cubit.createOrder(addressId: 'address-1');

        expect(keys, hasLength(2));
        expect(keys.first, isNot(keys.last));
      },
    );
  });

  test('clearCreatedOrder resets the last order and message', () async {
    when(
      () => repository.createOrder(
        addressId: any(named: 'addressId'),
        checkoutKey: any(named: 'checkoutKey'),
        deliveryDate: any(named: 'deliveryDate'),
        deliveryTimeSlot: any(named: 'deliveryTimeSlot'),
        customerNotes: any(named: 'customerNotes'),
      ),
    ).thenAnswer((_) async => Ok(order()));

    final cubit = OrdersCubit(repository);
    await cubit.createOrder(addressId: 'address-1');
    expect(cubit.state.lastCreatedOrder, order());

    cubit.clearCreatedOrder();

    expect(cubit.state.status, OrdersStatus.created);
    expect(cubit.state.lastCreatedOrder, isNull);
    expect(cubit.state.message, isNull);
  });
}
