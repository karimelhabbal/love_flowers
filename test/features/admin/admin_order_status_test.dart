import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/domain/repositories/admin_repository.dart';
import 'package:love_flowers/admin/presentation/cubit/admin_cubit.dart';
import 'package:love_flowers/admin/presentation/cubit/admin_state.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/catalog/domain/entities/product.dart';
import 'package:love_flowers/features/orders/domain/entities/order.dart';
import 'package:mocktail/mocktail.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

OrderEntity order({OrderStatus status = OrderStatus.pending}) => OrderEntity(
  id: 'order-1',
  status: status,
  subtotal: 250,
  deliveryFee: 0,
  total: 250,
  orderNumber: 'LF-1001',
);

void main() {
  setUpAll(() => registerFallbackValue(OrderStatus.pending));

  late MockAdminRepository repository;
  late AdminCubit cubit;

  setUp(() async {
    repository = MockAdminRepository();
    when(() => repository.getDashboardStats())
        .thenAnswer((_) async => const Ok<Map<String, num>>({'lowStock': 0}));
    when(() => repository.getOrders()).thenAnswer((_) async => Ok([order()]));
    when(() => repository.getProducts())
        .thenAnswer((_) async => const Ok<List<ProductEntity>>([]));
    cubit = AdminCubit(repository);
    await cubit.loadDashboard();
  });

  tearDown(() => cubit.close());

  test('reports success and replaces the updated order', () async {
    when(() => repository.setOrderStatus('order-1', OrderStatus.preparing))
        .thenAnswer((_) async => Ok(order(status: OrderStatus.preparing)));

    final ok = await cubit.setOrderStatus('order-1', OrderStatus.preparing);

    expect(ok, isTrue);
    expect(cubit.state.status, AdminStatus.ready);
    expect(cubit.state.orders.single.status, OrderStatus.preparing);
  });

  test('reports failure so the owner can retry', () async {
    when(
      () => repository.setOrderStatus('order-1', OrderStatus.cancelled),
    ).thenAnswer(
      (_) async =>
          const Err<OrderEntity>(ServerFailure('status transition rejected')),
    );

    final ok = await cubit.setOrderStatus('order-1', OrderStatus.cancelled);

    expect(ok, isFalse);
    expect(cubit.state.status, AdminStatus.failure);
    expect(cubit.state.message, 'status transition rejected');
  });
}
