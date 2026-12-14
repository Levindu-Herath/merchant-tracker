import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/push_primer.dart';
import '../../domain/push_registry.dart';

part 'push_setup_state.dart';

/// After sign-in: explains notifications once, asks for permission and
/// registers this device's token.
///
/// App-wide. A listener shows the explanation while the state is
/// [PushSetupExplaining] and calls [explained] when it is closed.
class PushSetupCubit extends Cubit<PushSetupState> {
  /// Creates the cubit.
  PushSetupCubit(this._registry, this._primer) : super(const PushSetupIdle());

  final PushRegistry _registry;
  final PushPrimer _primer;

  /// Starts setup for [uid]. Ignored while setup for the same user runs.
  Future<void> start(String uid) async {
    if (state
        case PushSetupExplaining(uid: final current) ||
            PushSetupWorking(uid: final current) ||
            PushSetupDone(uid: final current)
        when current == uid) {
      return;
    }
    if (await _primer.wasShown()) {
      await _enable(uid);
    } else if (!isClosed) {
      emit(PushSetupExplaining(uid));
    }
  }

  /// The explanation was closed: remember it, then ask and register.
  Future<void> explained() async {
    final current = state;
    if (current is! PushSetupExplaining) return;
    await _primer.markShown();
    await _enable(current.uid);
  }

  /// Back to idle on sign-out, so the next sign-in sets up again.
  void reset() => emit(const PushSetupIdle());

  Future<void> _enable(String uid) async {
    if (isClosed) return;
    emit(PushSetupWorking(uid));
    final permission = await _registry.requestPermission();
    final availability = await _registry.register(uid);
    if (isClosed || state != PushSetupWorking(uid)) return;
    emit(
      PushSetupDone(uid, permission: permission, availability: availability),
    );
  }
}
