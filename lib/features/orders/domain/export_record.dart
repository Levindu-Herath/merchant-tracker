import 'package:equatable/equatable.dart';

import '../../../core/utils/formatters.dart';
import 'order_status.dart';

/// A past Excel export, backed up in Firestore at `users/{uid}/exports`.
class ExportRecord extends Equatable {
  /// Creates a record.
  const ExportRecord({
    required this.id,
    required this.fileName,
    required this.statusFilter,
    required this.orderCount,
    required this.sizeBytes,
    required this.createdAt,
  });

  /// Firestore document ID.
  final String id;

  /// e.g. `orders_delivered_20261213_1845.xlsx`.
  final String fileName;

  /// The status code exported, or `all`.
  final String statusFilter;

  /// Rows in the sheet.
  final int orderCount;

  /// Size of the .xlsx.
  final int sizeBytes;

  /// When the server stored it (UTC), or null while still being sent.
  final DateTime? createdAt;

  /// "All Orders" or the status label, for the list.
  String get filterLabel => statusFilter == exportAllStatuses
      ? 'All Orders'
      : OrderStatus.fromCode(statusFilter).label;

  @override
  List<Object?> get props => [
    id,
    fileName,
    statusFilter,
    orderCount,
    sizeBytes,
    createdAt,
  ];
}

/// The `statusFilter` of an export of every status.
const exportAllStatuses = 'all';

/// What happened to the Firestore copy of a new export.
enum BackupOutcome {
  /// Stored in Firestore.
  saved,

  /// Offline: Firestore will send it when back online.
  queued,

  /// The file is too big for a Firestore document; only the local file.
  tooLarge,

  /// The write failed; only the local file.
  failed,
}

/// Largest base64 copy kept in Firestore: 700 KB. A document holds 1 MB
/// and the rules refuse 950,000 characters or more, so this leaves room.
const maxBackupBase64Length = 700 * 1024;

/// `orders_<status>_<yyyyMMdd_HHmm>.xlsx`, stamped in Colombo time, e.g.
/// `orders_delivered_20261213_1845.xlsx`.
String exportFileName(OrderStatus? status, DateTime now) =>
    'orders_${status?.code ?? exportAllStatuses}_'
    '${Formatters.colomboFileStamp(now)}.xlsx';
