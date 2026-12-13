import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/app/theme/status_colors.dart';
import 'package:merchant_tracker/core/widgets/app_error_view.dart';
import 'package:merchant_tracker/core/widgets/empty_view.dart';
import 'package:merchant_tracker/core/widgets/stat_card.dart';
import 'package:merchant_tracker/core/widgets/status_chip.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('StatCard shows label and value', (tester) async {
    await tester.pumpWidget(
      _wrap(const StatCard(label: 'Total orders', value: '3.1k')),
    );
    expect(find.text('Total orders'), findsOneWidget);
    expect(find.text('3.1k'), findsOneWidget);
  });

  testWidgets('StatusChip shows its label', (tester) async {
    await tester.pumpWidget(
      _wrap(const StatusChip(label: 'Delivered', tone: StatusTone.success)),
    );
    expect(find.text('Delivered'), findsOneWidget);
  });

  testWidgets('AppErrorView calls retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(AppErrorView(message: 'Offline', onRetry: () => retried = true)),
    );
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('AppErrorView hides retry without a callback', (tester) async {
    await tester.pumpWidget(_wrap(const AppErrorView(message: 'Nope')));
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('EmptyView shows its message', (tester) async {
    await tester.pumpWidget(_wrap(const EmptyView(message: 'No orders yet')));
    expect(find.text('No orders yet'), findsOneWidget);
  });
}
