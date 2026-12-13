import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/app.dart';
import 'package:merchant_tracker/app/session_cubit.dart';
import 'package:merchant_tracker/core/di/injection.dart';

void main() {
  setUp(() async {
    await getIt.reset();
    getIt.registerLazySingleton<SessionCubit>(SessionCubit.new);
  });

  testWidgets('signed out lands on login, sign in opens the dashboard, '
      'drawer navigates and logs out', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('Sign in (placeholder)'));
    await tester.pumpAndSettle();
    expect(find.text('/dashboard'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Orders'));
    await tester.pumpAndSettle();
    expect(find.text('/orders'), findsOneWidget);

    await tester.tap(find.text('Delivered orders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order CF0003034'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remarks'));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('/orders/CF0003034'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
  });
}
