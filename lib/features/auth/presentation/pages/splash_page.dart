import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_logo.dart';
import '../bloc/auth_bloc.dart';

/// Shown while the saved session is restored. When the session cannot be
/// checked offline it shows the message and Retry, and stays here.
class SplashPage extends StatelessWidget {
  /// Creates the splash page.
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) => switch (state) {
          AuthOffline(:final failure) => AppErrorView(
            icon: Icons.wifi_off,
            message: failure.message,
            onRetry: () => context.read<AuthBloc>().add(const AuthStarted()),
          ),
          AuthUnknown() ||
          AuthInProgress() ||
          Authenticated() ||
          Unauthenticated() => const _Loading(),
        },
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppLogo(size: AppSizes.splashLogo),
          SizedBox(height: AppSpacing.xxl),
          SizedBox.square(
            dimension: AppSizes.buttonSpinner,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      ),
    );
  }
}
