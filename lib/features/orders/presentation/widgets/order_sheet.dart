import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../core/widgets/main_app_bar.dart';

/// The rounded white sheet of View Order Details 4 to 7, below the app bar
/// of the dimmed screen underneath, with a close button at the top right.
class OrderSheet extends StatelessWidget {
  /// Creates the sheet frame around [child].
  const OrderSheet({super.key, required this.child, this.closeKey});

  /// Everything under the close button.
  final Widget child;

  /// Key of the close button, for tests.
  final Key? closeKey;

  /// The route page for a sheet: see-through, so the screen it was opened
  /// from stays visible, dimmed, behind it.
  static Page<void> page({
    required LocalKey key,
    required Widget child,
    String barrierLabel = 'Close',
  }) => CustomTransitionPage<void>(
    key: key,
    opaque: false,
    barrierDismissible: true,
    barrierColor: AppColors.scrim,
    barrierLabel: barrierLabel,
    child: child,
    transitionsBuilder: (context, animation, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: FadeTransition(opacity: animation, child: child),
    ),
  );

  /// Pops this sheet; opened directly with nothing to pop, goes to My
  /// Orders.
  static void close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRoutes.orders);

  @override
  Widget build(BuildContext context) {
    // Taps around the card close the sheet, as the route barrier does;
    // needed when a Scaffold above the sheet hides that barrier.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => close(context),
      child: SafeArea(
        child: Padding(
          // Below the app bar of the screen underneath, as in the frames.
          padding: AppSizes.detailsSheetMargin.add(
            const EdgeInsets.only(top: MainAppBar.height),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.maxContentWidth,
              ),
              child: GestureDetector(
                // Swallows taps on the card so they do not close it.
                onTap: () {},
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          key: closeKey,
                          tooltip: 'Close',
                          icon: const Icon(
                            Icons.close,
                            size: AppSizes.inlineIcon,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => close(context),
                        ),
                      ),
                      Expanded(child: child),
                    ],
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
