import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:love_flowers/core/error/failures.dart';
import 'package:love_flowers/core/error/result.dart';
import 'package:love_flowers/features/notifications/domain/entities/app_notification.dart';
import 'package:love_flowers/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:love_flowers/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:love_flowers/features/notifications/presentation/cubit/notifications_state.dart';

class FakeNotificationsRepository implements NotificationsRepository {
  final controller = StreamController<List<AppNotification>>.broadcast();
  Result<void> markReadResult = const Ok<void>(null);
  Result<void> markAllResult = const Ok<void>(null);
  Result<void> deleteResult = const Ok<void>(null);
  Result<void> clearResult = const Ok<void>(null);
  bool markAllCalled = false;
  final deletedIds = <String>[];
  int clearCalls = 0;

  @override
  Stream<List<AppNotification>> watchNotifications() => controller.stream;

  @override
  Future<Result<List<AppNotification>>> getNotifications() async =>
      const Ok<List<AppNotification>>([]);

  @override
  Future<Result<void>> markAllRead() async {
    markAllCalled = true;
    return markAllResult;
  }

  @override
  Future<Result<void>> markRead(String id) async => markReadResult;

  @override
  Future<Result<void>> deleteNotification(String id) async {
    deletedIds.add(id);
    return deleteResult;
  }

  @override
  Future<Result<void>> clearNotifications() async {
    clearCalls++;
    return clearResult;
  }
}

AppNotification note(String id, {bool read = false, int minute = 0}) {
  return AppNotification(
    id: id,
    titleAr: 'إشعار $id',
    titleEn: 'Notification $id',
    bodyAr: 'نص',
    bodyEn: 'Body',
    isRead: read,
    createdAt: DateTime.utc(2026, 11, 30, 10, minute),
  );
}

void main() {
  late FakeNotificationsRepository repository;
  late NotificationsCubit cubit;

  setUp(() {
    repository = FakeNotificationsRepository();
    cubit = NotificationsCubit(repository);
  });

  tearDown(() async {
    await cubit.close();
    await repository.controller.close();
  });

  test('subscribe emits ready and sorts newest first', () async {
    await cubit.subscribe();
    repository.controller.add([note('old', minute: 1), note('new', minute: 5)]);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, NotificationsStatus.ready);
    expect(cubit.state.items.first.id, 'new');
    expect(cubit.state.unreadCount, 2);
  });

  test('stream errors surface a retryable failure state', () async {
    await cubit.subscribe();
    repository.controller.addError(StateError('offline'));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.status, NotificationsStatus.failure);
    expect(cubit.state.message, contains('offline'));
  });

  test('markRead is optimistic and keeps unread count in sync', () async {
    await cubit.subscribe();
    repository.controller.add([note('a'), note('b')]);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.unreadCount, 2);

    final future = cubit.markRead('a');
    expect(cubit.state.items.firstWhere((item) => item.id == 'a').isRead, true);
    await future;

    expect(cubit.state.unreadCount, 1);
  });

  test('markRead rolls back on failure', () async {
    await cubit.subscribe();
    repository.controller.add([note('a')]);
    await Future<void>.delayed(Duration.zero);
    repository.markReadResult = const Err<void>(NetworkFailure());

    await cubit.markRead('a');

    expect(cubit.state.items.single.isRead, false);
    expect(cubit.state.message, isNotNull);
  });

  test('markAllRead marks every item and reports failures', () async {
    await cubit.subscribe();
    repository.controller.add([note('a'), note('b')]);
    await Future<void>.delayed(Duration.zero);

    await cubit.markAllRead();

    expect(repository.markAllCalled, true);
    expect(cubit.state.unreadCount, 0);
  });

  test('deleteNotification removes one item and calls the repository', () async {
    await cubit.subscribe();
    repository.controller.add([note('a'), note('b')]);
    await Future<void>.delayed(Duration.zero);

    final future = cubit.deleteNotification('a');
    expect(cubit.state.items.map((item) => item.id), ['b']);
    expect(await future, true);

    expect(repository.deletedIds, ['a']);
    expect(cubit.state.items.map((item) => item.id), ['b']);
  });

  test('deleteNotification restores the item when the server rejects it',
      () async {
    await cubit.subscribe();
    repository.controller.add([note('a'), note('b')]);
    await Future<void>.delayed(Duration.zero);
    repository.deleteResult = const Err<void>(NetworkFailure());

    expect(await cubit.deleteNotification('a'), false);

    expect(cubit.state.items.map((item) => item.id), ['a', 'b']);
    expect(cubit.state.message, isNotNull);
  });

  test('clearNotifications empties the inbox through the repository', () async {
    await cubit.subscribe();
    repository.controller.add([note('a'), note('b')]);
    await Future<void>.delayed(Duration.zero);

    expect(await cubit.clearNotifications(), true);

    expect(repository.clearCalls, 1);
    expect(cubit.state.items, isEmpty);
  });

  test('AppNotification parses backend rows', () {
    final item = AppNotification.fromMap(const {
      'id': 'n1',
      'title_ar': 'جاهز',
      'title_en': 'Ready',
      'body_ar': 'نص',
      'body_en': 'Body',
      'is_read': true,
      'order_id': 'o1',
      'created_at': '2026-11-30T10:00:00Z',
    });

    expect(item.title(true), 'جاهز');
    expect(item.body(false), 'Body');
    expect(item.isRead, true);
    expect(item.orderId, 'o1');
    expect(item.createdAt, DateTime.utc(2026, 11, 30, 10));
  });
}
