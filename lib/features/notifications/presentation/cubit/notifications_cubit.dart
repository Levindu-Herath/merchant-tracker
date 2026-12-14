import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/system_settings.dart';
import '../../domain/app_notification.dart';
import '../../domain/notification_repository.dart';
import '../../domain/push_registry.dart';

part 'notifications_state.dart';

/// The Notifications screen: the live inbox, marking read, and the banner
/// shown when notifications are turned off.
class NotificationsCubit extends Cubit<NotificationsState> {
  /// Creates the cubit. Call [watch] to start.
  NotificationsCubit(this._repository, this._push, this._settings)
    : super(const NotificationsInitial());

  final NotificationRepository _repository;
  final PushRegistry _push;
  final SystemSettings _settings;

  String? _uid;
  bool _permissionDenied = false;
  StreamSubscription<Result<List<AppNotification>>>? _subscription;

  /// Follows the inbox of [uid] and checks the permission for the banner.
  Future<void> watch(String uid) async {
    _uid = uid;
    await _subscription?.cancel();
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    emit(const NotificationsLoading());
    unawaited(refreshPermission());
    _subscription = _repository.watchInbox(uid).listen((result) {
      final markingAll = switch (state) {
        NotificationsLoaded(:final markingAll) => markingAll,
        _ => false,
      };
      emit(switch (result) {
        Ok(value: final items) when items.isEmpty => NotificationsEmpty(
          permissionDenied: _permissionDenied,
        ),
        Ok(value: final items) => NotificationsLoaded(
          items,
          permissionDenied: _permissionDenied,
          markingAll: markingAll,
        ),
        Err(:final failure) => NotificationsFailure(failure),
      });
    });
  }

  /// Listens again after the stream failed.
  Future<void> retry() async {
    final uid = _uid;
    if (uid != null) await watch(uid);
  }

  /// Re-reads the permission, e.g. when the user comes back from the
  /// system settings, and shows or hides the banner.
  Future<void> refreshPermission() async {
    final denied = await _push.permission() == PushPermission.denied;
    if (isClosed || denied == _permissionDenied) return;
    _permissionDenied = denied;
    final current = state;
    switch (current) {
      case NotificationsLoaded():
        emit(current.copyWith(permissionDenied: denied));
      case NotificationsEmpty():
        emit(NotificationsEmpty(permissionDenied: denied));
      case NotificationsInitial() ||
          NotificationsLoading() ||
          NotificationsFailure():
        break;
    }
  }

  /// Marks [notification] read, if it is not already. The live list shows
  /// the change. Returns why it failed, for a snackbar.
  Future<Failure?> markRead(AppNotification notification) async {
    final uid = _uid;
    if (uid == null || notification.read) return null;
    return switch (await _repository.markRead(uid, notification.id)) {
      Ok() => null,
      Err(:final failure) => failure,
    };
  }

  /// Marks every notification read. Ignored while already running or when
  /// nothing is unread. Returns why it failed, for a snackbar.
  Future<Failure?> markAllRead() async {
    final uid = _uid;
    final current = state;
    if (uid == null || current is! NotificationsLoaded) return null;
    if (current.markingAll || !current.hasUnread) return null;
    emit(current.copyWith(markingAll: true));

    final result = await _repository.markAllRead(uid);
    if (isClosed) return null;
    if (state case final NotificationsLoaded loaded) {
      emit(loaded.copyWith(markingAll: false));
    }
    return switch (result) {
      Ok() => null,
      Err(:final failure) => failure,
    };
  }

  /// Opens this app's notification settings.
  Future<void> openSettings() => _settings.openNotificationSettings();

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
