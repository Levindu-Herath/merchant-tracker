import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/error/failures.dart';
import 'package:merchant_tracker/core/error/result.dart';
import 'package:merchant_tracker/features/dashboard/data/dashboard_remote_data_source.dart';
import 'package:merchant_tracker/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:merchant_tracker/features/dashboard/data/dashboard_summary_dto.dart';
import 'package:merchant_tracker/features/dashboard/data/status_summary_dto.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements DashboardRemoteDataSource {}

void main() {
  late _MockRemote remote;
  late DashboardRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = DashboardRepositoryImpl(remote);
  });

  const dto = DashboardSummaryDto(
    ordersCount: 60,
    totalDeliveryChargeCents: 2630000,
    invoiceValueCents: 318698000,
    pendingInvoiceCents: 38954000,
    paidInvoiceCents: 254790000,
    approvedInvoiceCents: 24954000,
  );

  test('summary maps to the entity', () async {
    when(() => remote.fetchSummary()).thenAnswer((_) async => dto);

    final result = await repo.getSummary();

    expect(result, isA<Ok<dynamic>>());
    expect((result as Ok).value, dto.toEntity());
  });

  test('status rows map to entities in API order', () async {
    when(() => remote.fetchStatusSummary()).thenAnswer(
      (_) async => const [
        StatusSummaryDto(
          status: 'in_transit',
          count: 5,
          deliveryChargeCents: 225000,
          ratio: 0.0833,
        ),
        StatusSummaryDto(
          status: 'draft',
          count: 3,
          deliveryChargeCents: 125000,
          ratio: 0.05,
        ),
      ],
    );

    final result = await repo.getStatusSummary();

    final rows = (result as Ok).value as List;
    expect(rows.map((r) => r.status), [
      OrderStatus.inTransit,
      OrderStatus.draft,
    ]);
  });

  final cases = <Object, Failure>{
    const NoConnectionException(): const NoConnectionFailure(),
    const RequestTimeoutException(): const TimeoutFailure(),
    const UnauthorizedException(): const SessionExpiredFailure(),
    const ServerException(): const ServerFailure(),
    const BadResponseException(): const ServerFailure(),
    StateError('surprise'): const UnexpectedFailure(),
  };
  cases.forEach((error, failure) {
    test('${error.runtimeType} returns ${failure.runtimeType}', () async {
      when(() => remote.fetchSummary()).thenThrow(error);
      when(() => remote.fetchStatusSummary()).thenThrow(error);

      expect(await repo.getSummary(), _isErr(failure));
      expect(await repo.getStatusSummary(), _isErr(failure));
    });
  });
}

/// Matches an [Err] carrying [failure], whatever its type argument.
Matcher _isErr(Failure failure) =>
    isA<Err<dynamic>>().having((e) => e.failure, 'failure', failure);
