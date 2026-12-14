import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/services/deep_links.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../cubit/push_setup_cubit.dart';
import '../cubit/unread_count_cubit.dart';
import 'push_primer_dialog.dart';

/// Ties notifications to the session, above every screen:
///
/// - on sign-in, starts the unread badge and push setup (the one-time
///   explanation, the permission prompt, the token);
/// - on sign-out, stops them;
/// - opens a pending order deep link once the user is signed in and setup
///   is done, so a tap that arrived before login opens right after it.
///
/// Expects [AuthBloc], [PushSetupCubit] and [UnreadCountCubit] above it.
class PushSession extends StatefulWidget {
  /// Creates the session listener.
  const PushSession({
    super.key,
    required this.router,
    required this.links,
    required this.child,
  });

  /// The app router, for opening orders and for its navigator.
  final GoRouter router;

  /// Pending order deep links.
  final DeepLinks links;

  /// The app.
  final Widget child;

  @override
  State<PushSession> createState() => _PushSessionState();
}

class _PushSessionState extends State<PushSession> {
  @override
  void initState() {
    super.initState();
    widget.links.addListener(_openPendingLink);
    // The session may already be signed in when this is first built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onAuth(context.read<AuthBloc>().state);
    });
  }

  @override
  void dispose() {
    widget.links.removeListener(_openPendingLink);
    super.dispose();
  }

  void _onAuth(AuthState state) {
    final setup = context.read<PushSetupCubit>();
    final unread = context.read<UnreadCountCubit>();
    switch (state) {
      case Authenticated(:final user):
        unread.watch(user.uid);
        setup.start(user.uid);
      case Unauthenticated():
        unread.stop();
        setup.reset();
      case AuthUnknown() || AuthInProgress() || AuthOffline():
        break;
    }
  }

  Future<void> _explain() async {
    final setup = context.read<PushSetupCubit>();
    // Sign-in also moves the router off the login page; wait for that, so
    // the dialog is not attached to a page that is about to be removed.
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final navigatorContext =
        widget.router.routerDelegate.navigatorKey.currentContext;
    if (!mounted || navigatorContext == null || !navigatorContext.mounted) {
      await setup.explained();
      return;
    }
    await PushPrimerDialog.show(navigatorContext);
    await setup.explained();
  }

  void _openPendingLink() {
    if (!mounted || widget.links.pending == null) return;
    final signedIn = context.read<AuthBloc>().state is Authenticated;
    final ready = context.read<PushSetupCubit>().state is PushSetupDone;
    if (!signedIn || !ready) return;
    final orderId = widget.links.take();
    if (orderId != null) widget.router.go(AppRoutes.order(orderId));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listener: (context, state) => _onAuth(state),
        ),
        BlocListener<PushSetupCubit, PushSetupState>(
          listener: (context, state) {
            if (state is PushSetupExplaining) _explain();
            if (state is PushSetupDone) _openPendingLink();
          },
        ),
      ],
      child: widget.child,
    );
  }
}
