import '../../../../core/error/result.dart';
import '../../../../core/utils/repository_guard.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_data_source.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._remote);

  final NotificationsRemoteDataSource _remote;

  @override
  Future<Result<List<AppNotification>>> getNotifications() =>
      runSafe(_remote.getNotifications);

  @override
  Stream<List<AppNotification>> watchNotifications() =>
      _remote.watchNotifications();

  @override
  Future<Result<void>> markAllRead() => runSafe(_remote.markAllRead);

  @override
  Future<Result<void>> markRead(String id) =>
      runSafe(() => _remote.markRead(id));

  @override
  Future<Result<void>> deleteNotification(String id) =>
      runSafe(() => _remote.deleteNotification(id));

  @override
  Future<Result<void>> clearNotifications() =>
      runSafe(_remote.clearNotifications);
}
