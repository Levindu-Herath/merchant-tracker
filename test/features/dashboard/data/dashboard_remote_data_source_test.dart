import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/error/exceptions.dart';
import 'package:merchant_tracker/core/network/error_interceptor.dart';
import 'package:merchant_tracker/features/dashboard/data/dashboard_remote_data_source.dart';

import '../../../fixtures/fixture.dart';
import '../../../helpers/fake_http_adapter.dart';

void main() {
  const summary = DioDashboardRemoteDataSource.summaryPath;
  const statuses = DioDashboardRemoteDataSource.statusSummaryPath;

  DioDashboardRemoteDataSource source(Map<String, FakeReply> routes) {
    final dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))
      ..httpClientAdapter = FakeHttpAdapter(routes)
      ..interceptors.add(ErrorInterceptor());
    return DioDashboardRemoteDataSource(dio);
  }

  FakeReply file(String name, {int status = 200}) =>
      FakeHttpAdapter.json(fixture('dashboard/$name'), status: status);

  test('reads the summary from the data envelope', () async {
    final dto = await source({summary: file('summary_200.json')})
        .fetchSummary();

    expect(dto.ordersCount, 60);
    expect(dto.invoiceValueCents, 318698000);
  });

  test('reads the status summary list', () async {
    final rows = await source({statuses: file('status_summary_200.json')})
        .fetchStatusSummary();

    expect(rows, hasLength(13));
    expect(rows.last.status, 'cancelled');
  });

  test('401 example becomes Unauthorized with the API code', () async {
    await expectLater(
      source({summary: file('summary_401.json', status: 401)}).fetchSummary(),
      throwsA(
        isA<UnauthorizedException>().having(
          (e) => e.code,
          'code',
          'UNAUTHORIZED',
        ),
      ),
    );
  });

  test('500 example becomes a server error', () async {
    await expectLater(
      source({summary: file('summary_500.json', status: 500)}).fetchSummary(),
      throwsA(
        isA<ServerException>().having((e) => e.code, 'code', 'INTERNAL_ERROR'),
      ),
    );
  });

  group('bad JSON becomes BadResponseException', () {
    final cases = <String, (String path, String file)>{
      'truncated body': (summary, 'summary_truncated.json'),
      'field of the wrong type': (summary, 'summary_wrong_type.json'),
      'missing field': (summary, 'summary_missing_field.json'),
      'object where a list is expected': (
        statuses,
        'status_summary_not_a_list.json',
      ),
    };
    cases.forEach((name, c) {
      test(name, () async {
        final ds = source({c.$1: file(c.$2)});
        final call = c.$1 == summary
            ? ds.fetchSummary()
            : ds.fetchStatusSummary();
        await expectLater(call, throwsA(isA<BadResponseException>()));
      });
    });

    test('no data envelope', () async {
      await expectLater(
        source({summary: FakeHttpAdapter.json('{"ordersCount": 60}')})
            .fetchSummary(),
        throwsA(isA<BadResponseException>()),
      );
    });

    test('a list item that is not an object', () async {
      await expectLater(
        source({statuses: FakeHttpAdapter.json('{"data": [42]}')})
            .fetchStatusSummary(),
        throwsA(isA<BadResponseException>()),
      );
    });
  });
}
