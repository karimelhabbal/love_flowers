import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/error_mapper.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsState());

  final NotificationsRepository _repository;
  StreamSubscription<List<AppNotification>>? _subscription;

  List<AppNotification> _sorted(List<AppNotification> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final left = a.createdAt;
      final right = b.createdAt;
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return right.compareTo(left);
    });
    return sorted;
  }

  Future<void> subscribe() async {
    await _subscription?.cancel();
    emit(
      state.copyWith(
        status: state.items.isEmpty
            ? NotificationsStatus.loading
            : NotificationsStatus.ready,
        clearMessage: true,
      ),
    );
    try {
      _subscription = _repository.watchNotifications().listen(
        (items) {
          emit(
            NotificationsState(
              status: NotificationsStatus.ready,
              items: _sorted(items),
            ),
          );
        },
        onError: (Object error) {
          emit(
            state.copyWith(
              status: NotificationsStatus.failure,
              message: mapError(error).message,
            ),
          );
        },
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: NotificationsStatus.failure,
          message: mapError(error).message,
        ),
      );
    }
  }

  /// Clears user-scoped data when the signed-in account changes. Without this,
  /// a second user on the same device could briefly see the previous user's
  /// notifications and unread badge.
  Future<void> reset() async {
    await _subscription?.cancel();
    _subscription = null;
    if (!isClosed) emit(const NotificationsState());
  }

  Future<void> load() async {
    final result = await _repository.getNotifications();
    result.fold(
      (items) => emit(
        NotificationsState(
          status: NotificationsStatus.ready,
          items: _sorted(items),
        ),
      ),
      (failure) => emit(
        state.copyWith(
          status: NotificationsStatus.failure,
          message: failure.message,
        ),
      ),
    );
  }

  Future<void> retry() => subscribe();

  Future<void> markAllRead() async {
    if (state.items.isEmpty) return;
    final previous = state.items;
    emit(
      state.copyWith(
        items: state.items.map((item) => item.copyWith(isRead: true)).toList(),
      ),
    );
    final result = await _repository.markAllRead();
    result.fold(
      (_) {},
      (failure) =>
          emit(state.copyWith(items: previous, message: failure.message)),
    );
  }

  Future<void> markRead(String id) async {
    final previous = state.items;
    emit(
      state.copyWith(
        items: state.items
            .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
            .toList(),
      ),
    );
    final result = await _repository.markRead(id);
    result.fold(
      (_) {},
      (failure) =>
          emit(state.copyWith(items: previous, message: failure.message)),
    );
  }

  /// Removes the row from the UI first: a deletion that waits for the network
  /// feels broken, and the realtime stream would refresh the list anyway.
  /// On failure the previous list is restored and the error is surfaced.
  Future<bool> deleteNotification(String id) async {
    final previous = state.items;
    emit(state.copyWith(items: state.items.where((item) => item.id != id).toList()));
    final result = await _repository.deleteNotification(id);
    return result.fold(
      (_) => true,
      (failure) {
        if (!isClosed) {
          emit(state.copyWith(items: previous, message: failure.message));
        }
        return false;
      },
    );
  }

  Future<bool> clearNotifications() async {
    if (state.items.isEmpty) return true;
    final previous = state.items;
    emit(state.copyWith(items: const []));
    final result = await _repository.clearNotifications();
    return result.fold(
      (_) => true,
      (failure) {
        if (!isClosed) {
          emit(state.copyWith(items: previous, message: failure.message));
        }
        return false;
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
