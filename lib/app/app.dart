import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/di/injection.dart';
import '../core/network/mock_response.dart';
import '../core/services/deep_links.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/notifications/presentation/cubit/push_setup_cubit.dart';
import '../features/notifications/presentation/cubit/unread_count_cubit.dart';
import '../features/notifications/presentation/widgets/push_session.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root widget: provides the app-wide session, the unread badge and push
/// setup, and builds the router.
class App extends StatefulWidget {
  /// Creates the app.
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthBloc _authBloc = getIt<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = createRouter(_authBloc);
  late final DeepLinks _links = getIt<DeepLinks>();

  /// The debug "Simulate response" switch for the drawer; null in release.
  late final MockResponseScope _mockResponses = MockResponseScope(
    kDebugMode && getIt.isRegistered<MockResponseSettings>()
        ? getIt<MockResponseSettings>()
        : null,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        RepositoryProvider<MockResponseScope>.value(value: _mockResponses),
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider(create: (_) => getIt<UnreadCountCubit>()),
        BlocProvider(create: (_) => getIt<PushSetupCubit>()),
      ],
      child: MaterialApp.router(
        title: 'Merchant Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
        builder: (context, child) => PushSession(
          router: _router,
          links: _links,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
