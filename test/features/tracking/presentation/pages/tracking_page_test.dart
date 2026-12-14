import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/app/theme/app_theme.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:merchant_tracker/features/tracking/presentation/cubit/tracking_cubit.dart';
import 'package:merchant_tracker/features/tracking/presentation/pages/tracking_page.dart';
import 'package:merchant_tracker/features/tracking/presentation/widgets/tracking_map.dart';
import 'package:merchant_tracker/features/tracking/presentation/widgets/tracking_sheet.dart';
import 'package:mocktail/mocktail.dart';

import '../../tracking_fixtures.dart';

class _MockCubit extends MockCubit<TrackingState> implements TrackingCubit {}

/// A 1x1 transparent PNG, so the map needs no network in tests.
final _transparentPng = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x60,
  0x60,
  0x60,
  0x60,
  0x00,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0xA5,
  0xF6,
  0x45,
  0x40,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _OfflineTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPng);
}

void main() {
  late _MockCubit cubit;

  setUp(() {
    cubit = _MockCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, TrackingState state) async {
    tester.view
      ..physicalSize = const Size(1125, 2436)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(cubit, const Stream<TrackingState>.empty(), initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<TrackingCubit>.value(
          value: cubit,
          child: TrackingPage(
            orderId: 'CF0004214',
            tileProvider: _OfflineTiles(),
            // 03:00 UTC on the 13th: the ETA is the same Colombo day.
            clock: () => DateTime.utc(2026, 12, 13, 3),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Offset rider(WidgetTester tester) =>
      tester.getCenter(find.byKey(TrackingMap.riderKey));

  testWidgets('loading shows a spinner', (tester) async {
    await pump(tester, const TrackingLoading());
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });

  testWidgets('not picked up yet says so', (tester) async {
    await pump(tester, const TrackingNotStarted());
    expect(
      find.text('Tracking starts once the parcel is picked up.'),
      findsOneWidget,
    );
  });

  testWidgets('failure shows a plain message and Retry', (tester) async {
    await pump(tester, const TrackingFailure(NoConnectionFailure()));
    await tester.tap(find.text('Retry'));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets('in transit: sheet details, attribution and a drifting rider', (
    tester,
  ) async {
    await pump(
      tester,
      TrackingLoaded(testTracking(), status: OrderStatus.inTransit),
    );

    expect(find.text('Track CF0004214'), findsOneWidget);
    expect(find.text('In Transit'), findsOneWidget);
    expect(find.text('Rider: Rifkhan Ahamed'), findsOneWidget);
    // 06:38 UTC is 12:08 pm in Colombo.
    expect(find.text('Arrives around 12:08 pm'), findsOneWidget);
    // On the map and in the sheet.
    expect(find.text('Position simulated for the demo'), findsNWidgets(2));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);

    final start = rider(tester);
    await tester.pump(const Duration(seconds: 30));
    final middle = rider(tester);
    await tester.pump(const Duration(seconds: 40));
    final end = rider(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(middle, isNot(start));
    expect(end, isNot(middle));
    // Stops after about a minute.
    expect(rider(tester), end);

    // Drag the sheet up: checkpoints, newest first.
    await tester.drag(
      find.text('Rider: Rifkhan Ahamed'),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    // Checkpoints, newest first.
    final labels = ['In transit', 'At origin warehouse', 'Picked up'];
    final ys = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
    expect(ys, orderedEquals([...ys]..sort()));
  });

  testWidgets('delivered: rider at the customer, still, no ETA', (
    tester,
  ) async {
    await pump(
      tester,
      TrackingLoaded(
        testTracking(riderProgress: 1, withEta: false),
        status: OrderStatus.delivered,
      ),
    );
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.byKey(TrackingSheet.etaKey), findsNothing);
    expect(find.text('Position simulated for the demo'), findsNothing);

    final start = rider(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(rider(tester), start);
  });

  testWidgets('failed delivery holds still', (tester) async {
    await pump(
      tester,
      TrackingLoaded(
        testTracking(riderProgress: 0.97, withEta: false),
        status: OrderStatus.failedToDeliver,
      ),
    );
    expect(find.text('Position simulated for the demo'), findsNothing);
    final start = rider(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(rider(tester), start);
  });
}
