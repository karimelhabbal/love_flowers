import '../../../../core/error/result.dart';
import '../entities/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<Result<List<AppNotification>>> getNotifications();

  Stream<List<AppNotification>> watchNotifications();

  Future<Result<void>> markAllRead();

  Future<Result<void>> markRead(String id);

  Future<Result<void>> deleteNotification(String id);

  Future<Result<void>> clearNotifications();
}
