part of 'notifications_cubit.dart';

/// What the Notifications screen shows.
sealed class NotificationsState extends Equatable {
  const NotificationsState();

  @override
  List<Object?> get props => [];
}

/// Before [NotificationsCubit.watch].
final class NotificationsInitial extends NotificationsState {
  /// Creates the state.
  const NotificationsInitial();
}

/// Waiting for the first snapshot: shimmer.
final class NotificationsLoading extends NotificationsState {
  /// Creates the state.
  const NotificationsLoading();
}

/// The newest notifications, newest first.
final class NotificationsLoaded extends NotificationsState {
  /// Creates the state.
  const NotificationsLoaded(
    this.items, {
    this.permissionDenied = false,
    this.markingAll = false,
  });

  /// The notifications.
  final List<AppNotification> items;

  /// Shows the "Turn on notifications" banner.
  final bool permissionDenied;

  /// "Mark all as read" is running.
  final bool markingAll;

  /// Whether any notification is unread, which enables "Mark all as read".
  bool get hasUnread => items.any((item) => !item.read);

  /// A copy with the given fields changed.
  NotificationsLoaded copyWith({bool? permissionDenied, bool? markingAll}) =>
      NotificationsLoaded(
        items,
        permissionDenied: permissionDenied ?? this.permissionDenied,
        markingAll: markingAll ?? this.markingAll,
      );

  @override
  List<Object?> get props => [items, permissionDenied, markingAll];
}

/// No notifications yet.
final class NotificationsEmpty extends NotificationsState {
  /// Creates the state.
  const NotificationsEmpty({this.permissionDenied = false});

  /// Shows the "Turn on notifications" banner.
  final bool permissionDenied;

  @override
  List<Object?> get props => [permissionDenied];
}

/// The inbox could not be read.
final class NotificationsFailure extends NotificationsState {
  /// Creates the state.
  const NotificationsFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
