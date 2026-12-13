import 'package:flutter/material.dart';

import '../../app/assets.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/text_styles.dart';

/// The logo mark with the app name under it, as in the Login 12 header.
class AppLogo extends StatelessWidget {
  /// Creates the logo. [size] is the mark's width and height.
  const AppLogo({super.key, this.size = AppSizes.logo});

  /// Width and height of the mark.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Merchant Tracker',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(AppAssets.logo, width: size, height: size),
            const SizedBox(height: AppSpacing.sm),
            const Text('MERCHANT TRACKER', style: AppTextStyles.logo),
          ],
        ),
      ),
    );
  }
}
