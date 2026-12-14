import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/notification_repository.dart';

/// The unread count on the bell in every app bar, live from Firestore.
///
/// App-wide rather than a screen Cubit, so its state is a plain count:
/// 0 while signed out or before the first snapshot.
class UnreadCountCubit extends Cubit<int> {
  /// Creates the cubit. Call [watch] after sign-in.
  UnreadCountCubit(this._repository) : super(0);

  final NotificationRepository _repository;
  StreamSubscription<int>? _subscription;
  String? _uid;

  /// Follows the unread count of [uid].
  Future<void> watch(String uid) async {
    if (uid == _uid && _subscription != null) return;
    _uid = uid;
    await _subscription?.cancel();
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    _subscription = _repository.watchUnreadCount(uid).listen(emit);
  }

  /// Stops following and clears the badge, e.g. on sign-out.
  Future<void> stop() async {
    _uid = null;
    await _subscription?.cancel();
    _subscription = null;
    if (!isClosed) emit(0);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
