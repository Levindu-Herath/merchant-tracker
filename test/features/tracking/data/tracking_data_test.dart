import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/tracking/data/tracking_dto.dart';
import 'package:merchant_tracker/features/tracking/data/tracking_remote_data_source.dart';
import 'package:merchant_tracker/features/tracking/data/tracking_repository_impl.dart';
import 'package:merchant_tracker/features/tracking/domain/tracking.dart';
import 'package:mocktail/mocktail.dart';

import '../tracking_fixtures.dart';

class _MockRemote extends Mock implements TrackingRemoteDataSource {}

void main() {
  test('parses the mock body, checkpoints newest first', () {
    expect(TrackingDto.fromJson(trackingJson()).toEntity(), testTracking());
  });

  test('a delivered order has no ETA', () {
    final json = trackingJson()..['eta'] = null;
    expect(TrackingDto.fromJson(json).toEntity().eta, isNull);
  });

  test('a missing field fails with its key', () {
    final json = trackingJson()..remove('route');
    expect(
      () => TrackingDto.fromJson(json),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('route'),
        ),
      ),
    );
  });

  group('repository', () {
    late _MockRemote remote;
    late TrackingRepositoryImpl repo;

    setUp(() {
      remote = _MockRemote();
      repo = TrackingRepositoryImpl(remote);
    });

    test('returns the tracking', () async {
      when(() => remote.fetchTracking('CF0004214'))
          .thenAnswer((_) async => TrackingDto.fromJson(trackingJson()));
      final result = await repo.getTracking('CF0004214');
      expect((result as Ok<Tracking?>).value, testTracking());
    });

    test('a 404 means not tracked yet', () async {
      when(() => remote.fetchTracking(any()))
          .thenThrow(const NotFoundException());
      final result = await repo.getTracking('CF0003034');
      expect(
        result,
        isA<Ok<Tracking?>>().having((r) => r.value, 'value', isNull),
      );
    });

    test('other errors are failures', () async {
      when(() => remote.fetchTracking(any()))
          .thenThrow(const NoConnectionException());
      final result = await repo.getTracking('CF0004214');
      expect(
        result,
        isA<Err<Tracking?>>().having(
          (r) => r.failure,
          'failure',
          const NoConnectionFailure(),
        ),
      );
    });
  });
}
