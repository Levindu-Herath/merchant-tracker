import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';
import '../error/failures.dart';

/// Full-screen error state: icon, a plain message and an optional Retry.
///
/// Pass a `Failure.message`, never an exception's text.
class AppErrorView extends StatelessWidget {
  /// Creates an error view.
  const AppErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.error_outline,
    this.actionLabel = 'Retry',
  });

  /// The view for [failure]: its plain message, a wifi icon when offline,
  /// and Retry when [onRetry] is set.
  AppErrorView.failure(Failure failure, {Key? key, VoidCallback? onRetry})
    : this(
        key: key,
        message: failure.message,
        icon: failure.icon,
        onRetry: onRetry,
      );

  /// Text of the button, e.g. "Back" when retrying cannot help.
  final String actionLabel;

  /// What went wrong, in plain words.
  final String message;

  /// Shows the [actionLabel] button when not null.
  final VoidCallback? onRetry;

  /// The icon above the message.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: AppSizes.stateIcon,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: AppSizes.stateButtonWidth,
                child: FilledButton(
                  onPressed: onRetry,
                  child: Text(actionLabel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The icon that goes with a [Failure].
extension FailureIcon on Failure {
  /// A wifi-off icon when offline, otherwise a generic error icon.
  IconData get icon =>
      this is NoConnectionFailure ? Icons.wifi_off : Icons.error_outline;
}
