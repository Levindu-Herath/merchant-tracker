import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';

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
            Icon(icon, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: 160,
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
