part of 'export_cubit.dart';

/// The .xlsx saved on the phone.
class ExportedFile extends Equatable {
  /// Creates the description.
  const ExportedFile({
    required this.path,
    required this.fileName,
    required this.orderCount,
    required this.sizeBytes,
  });

  /// Full path in the app's documents folder.
  final String path;

  /// e.g. `orders_all_20261213_1845.xlsx`.
  final String fileName;

  /// Rows in the sheet.
  final int orderCount;

  /// File size.
  final int sizeBytes;

  @override
  List<Object?> get props => [path, fileName, orderCount, sizeBytes];
}

/// Where an export has got to.
sealed class ExportState extends Equatable {
  const ExportState();

  @override
  List<Object?> get props => [];
}

/// Nothing running: the download icon is ready.
final class ExportIdle extends ExportState {
  /// Creates the state.
  const ExportIdle();
}

/// Fetching orders: [done] of [total], or counting when [total] is null.
final class ExportInProgress extends ExportState {
  /// Creates the state.
  const ExportInProgress({this.done = 0, this.total});

  /// Orders fetched so far.
  final int done;

  /// Orders to fetch, once the list has been read.
  final int? total;

  /// 0 to 1, or null while counting.
  double? get progress {
    final total = this.total;
    return total == null || total == 0 ? null : done / total;
  }

  @override
  List<Object?> get props => [done, total];
}

/// The file is saved; Open and Share are offered.
final class ExportReady extends ExportState {
  /// Creates the state.
  const ExportReady(this.file, {required this.backup, this.backupFailure});

  /// The saved file.
  final ExportedFile file;

  /// What happened to the Firestore copy.
  final BackupOutcome backup;

  /// Why the backup failed, when [backup] is [BackupOutcome.failed].
  final Failure? backupFailure;

  @override
  List<Object?> get props => [file, backup, backupFailure];
}

/// No orders match the filter, so there is nothing to export.
final class ExportEmpty extends ExportState {
  /// Creates the state.
  const ExportEmpty();
}

/// The orders could not be fetched or the file could not be made.
final class ExportFailed extends ExportState {
  /// Creates the state.
  const ExportFailed(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
