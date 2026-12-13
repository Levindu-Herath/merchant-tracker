import 'package:merchant_tracker/features/dashboard/data/status_summary_dto.dart';
import 'package:merchant_tracker/features/dashboard/domain/dashboard_repository.dart';
import 'package:merchant_tracker/features/dashboard/domain/dashboard_summary.dart';
import 'package:merchant_tracker/features/dashboard/domain/status_summary.dart';
import 'package:mocktail/mocktail.dart';

import '../../fixtures/fixture.dart';

/// Mock repository for Dashboard tests.
class MockDashboardRepository extends Mock implements DashboardRepository {}

/// The mock's dashboard summary example.
const testSummary = DashboardSummary(
  ordersCount: 60,
  totalDeliveryChargeCents: 2630000,
  invoiceValueCents: 318698000,
  pendingInvoiceCents: 38954000,
  paidInvoiceCents: 254790000,
  approvedInvoiceCents: 24954000,
);

/// The 13 rows from the mock's status summary example.
List<StatusSummary> testStatusRows() => [
  for (final item
      in fixtureJson('dashboard/status_summary_200.json')['data'] as List)
    StatusSummaryDto.fromJson(item as Map<String, dynamic>).toEntity(),
];
