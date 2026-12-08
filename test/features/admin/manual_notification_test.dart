import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/admin/domain/entities/notification_audience.dart';
import 'package:love_flowers/admin/domain/repositories/admin_repository.dart';
import 'package:love_flowers/admin/presentation/cubit/admin_cubit.dart';
import 'package:love_flowers/admin/presentation/cubit/admin_state.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/auth/domain/entities/app_user.dart';
import 'package:mocktail/mocktail.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  late MockAdminRepository repository;
  late AdminCubit cubit;

  setUp(() {
    repository = MockAdminRepository();
    cubit = AdminCubit(repository);
  });

  tearDown(() => cubit.close());

  test('sends to an explicit group of user ids', () async {
    when(
      () => repository.sendBroadcastNotification(
        titleAr: 'عرض',
        titleEn: 'Offer',
        bodyAr: 'نص',
        bodyEn: 'Body',
        audience: NotificationAudience.selected,
        userIds: ['user-1', 'user-2'],
      ),
    ).thenAnswer((_) async => const Ok(2));

    final count = await cubit.sendManualNotification(
      titleAr: 'عرض',
      titleEn: 'Offer',
      bodyAr: 'نص',
      bodyEn: 'Body',
      audience: NotificationAudience.selected,
      userIds: ['user-1', 'user-2'],
    );

    expect(count, 2);
    expect(cubit.state.status, AdminStatus.ready);
    verify(
      () => repository.sendBroadcastNotification(
        titleAr: 'عرض',
        titleEn: 'Offer',
        bodyAr: 'نص',
        bodyEn: 'Body',
        audience: NotificationAudience.selected,
        userIds: ['user-1', 'user-2'],
      ),
    ).called(1);
  });

  test('surfaces a server failure instead of reporting a send', () async {
    when(
      () => repository.sendBroadcastNotification(
        titleAr: 'عرض',
        titleEn: 'Offer',
        bodyAr: 'نص',
        bodyEn: 'Body',
        audience: NotificationAudience.admins,
      ),
    ).thenAnswer(
      (_) async => const Err<int>(ServerFailure('No recipients matched')),
    );

    final count = await cubit.sendManualNotification(
      titleAr: 'عرض',
      titleEn: 'Offer',
      bodyAr: 'نص',
      bodyEn: 'Body',
      audience: NotificationAudience.admins,
    );

    expect(count, isNull);
    expect(cubit.state.message, 'No recipients matched');
  });

  test('loads recipients without replacing the composer with a spinner',
      () async {
    when(() => repository.getCustomers()).thenAnswer(
      (_) async => const Ok([
        AppUser(id: 'admin-1', email: '', role: 'admin'),
        AppUser(id: 'customer-1', email: '', role: 'customer'),
      ]),
    );

    await cubit.loadNotificationRecipients();

    expect(cubit.state.customers.length, 2);
    expect(cubit.state.status, AdminStatus.initial);
  });
}
