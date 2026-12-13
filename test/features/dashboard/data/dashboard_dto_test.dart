import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:merchant_tracker/features/dashboard/data/dashboard_summary_dto.dart';
import 'package:merchant_tracker/features/dashboard/data/status_summary_dto.dart';
import 'package:merchant_tracker/features/dashboard/domain/dashboard_summary.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

import '../../../fixtures/fixture.dart';

Map<String, dynamic> _data(String name) =>
    fixtureJson('dashboard/$name')['data'] as Map<String, dynamic>;

List<StatusSummaryDto> _rows(String name) => [
  for (final item in fixtureJson('dashboard/$name')['data'] as List)
    StatusSummaryDto.fromJson(item as Map<String, dynamic>),
];

void main() {
  group('DashboardSummaryDto', () {
    test('parses the mock example into cents', () {
      final summary = DashboardSummaryDto.fromJson(_data('summary_200.json'))
          .toEntity();

      expect(
        summary,
        const DashboardSummary(
          ordersCount: 60,
          totalDeliveryChargeCents: 2630000,
          invoiceValueCents: 318698000,
          pendingInvoiceCents: 38954000,
          paidInvoiceCents: 254790000,
          approvedInvoiceCents: 24954000,
        ),
      );
    });

    test('a field of the wrong type is rejected with its key', () {
      expect(
        () => DashboardSummaryDto.fromJson(_data('summary_wrong_type.json')),
        throwsA(
          isA<CheckedFromJsonException>().having(
            (e) => e.key,
            'key',
            'ordersCount',
          ),
        ),
      );
    });

    test('a missing field is rejected', () {
      expect(
        () => DashboardSummaryDto.fromJson(_data('summary_missing_field.json')),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });

  group('StatusSummaryDto', () {
    test('parses every status in the mock example', () {
      final rows = [
        for (final dto in _rows('status_summary_200.json')) dto.toEntity(),
      ];

      expect(rows, hasLength(13));
      expect(
        rows.map((r) => r.status).toSet(),
        OrderStatus.values.toSet()..remove(OrderStatus.unknown),
      );

      final draft = rows.first;
      expect(draft.status, OrderStatus.draft);
      expect(draft.count, 3);
      expect(draft.deliveryChargeCents, 125000);
      expect(draft.ratio, 0.05);
    });

    test('agrees with the dashboard summary from the same seed', () {
      final rows = _rows('status_summary_200.json');
      final summary = DashboardSummaryDto.fromJson(_data('summary_200.json'));

      expect(rows.fold<int>(0, (sum, r) => sum + r.count), summary.ordersCount);
      expect(
        rows.fold<int>(0, (sum, r) => sum + r.deliveryChargeCents),
        summary.totalDeliveryChargeCents,
      );
    });

    test('an unknown status code becomes unknown; an int ratio is fine', () {
      final row = _rows('status_summary_unknown_status.json').single.toEntity();

      expect(row.status, OrderStatus.unknown);
      expect(row.ratio, 1.0);
    });

    test('a ratio outside 0 to 1 is clamped', () {
      final row = StatusSummaryDto.fromJson(const {
        'status': 'draft',
        'count': 1,
        'deliveryChargeCents': 0,
        'ratio': 1.4,
      }).toEntity();

      expect(row.ratio, 1.0);
    });

    test('a missing status is rejected', () {
      expect(
        () => StatusSummaryDto.fromJson(const {
          'count': 1,
          'deliveryChargeCents': 0,
          'ratio': 0.1,
        }),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });
}
