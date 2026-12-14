import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'main_app_bar.dart';

/// A centred, width-limited list that always scrolls (so pull to refresh
/// works) and ends with the "Powered by" footer.
class FooterListView extends StatelessWidget {
  /// Creates the list.
  const FooterListView({
    super.key,
    required this.children,
    required this.padding,
  });

  /// The content, above the footer.
  final List<Widget> children;

  /// Space around the list.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: [...children, const PoweredByFooter()],
        ),
      ),
    );
  }
}

/// One view (an empty or error state) centred in the space, with the
/// footer at the bottom. Always scrolls, so pull to refresh works.
class FooterFill extends StatelessWidget {
  /// Creates the fill.
  const FooterFill({super.key, required this.child});

  /// The centred view.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            children: [
              Expanded(child: Center(child: child)),
              const PoweredByFooter(),
            ],
          ),
        ),
      ],
    );
  }
}
