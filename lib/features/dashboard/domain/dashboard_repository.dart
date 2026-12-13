import '../../../core/error/result.dart';
import 'dashboard_summary.dart';
import 'status_summary.dart';

/// Reads the Dashboard and Status Statistics data. Never throws.
abstract interface class DashboardRepository {
  /// Totals for the Dashboard cards.
  Future<Result<DashboardSummary>> getSummary();

  /// One row per status, in the order the API returns them.
  Future<Result<List<StatusSummary>>> getStatusSummary();
}
