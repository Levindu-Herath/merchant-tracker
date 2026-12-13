import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/text_styles.dart';

/// The Figma primary button: brand gradient, radius 8, soft glow.
///
/// While [loading] it shows a spinner and ignores taps. With a null
/// [onPressed] it is dimmed and disabled.
class GradientButton extends StatelessWidget {
  /// Creates the button.
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  /// Button text.
  final String label;

  /// Called on tap. Null disables the button.
  final VoidCallback? onPressed;

  /// Shows a spinner and blocks taps.
  final bool loading;

  /// Whether a tap does anything right now.
  bool get enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.button);
    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null && !loading ? 0.6 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppGradients.button,
            borderRadius: radius,
            boxShadow: AppShadows.button,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: AppSizes.buttonHeight,
                width: double.infinity,
                child: Center(
                  child: loading
                      ? const SizedBox.square(
                          dimension: AppSizes.buttonSpinner,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Text(
                          label,
                          style: AppTextStyles.button.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
