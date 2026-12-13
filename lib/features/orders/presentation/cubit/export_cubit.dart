import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/file_service.dart';
import '../../domain/export_orders.dart';
import '../../domain/export_record.dart';
import '../../domain/export_repository.dart';
import '../../domain/order.dart';
import '../../domain/order_repository.dart';
import '../../domain/order_status.dart';

part 'export_state.dart';

/// Builds the .xlsx bytes for some orders.
typedef BuildOrdersWorkbook = List<int> Function(List<Order> orders);

/// The Excel export started from the order list's download icon: fetch
/// every order for the filter, build the sheet, save it on the phone, back
/// it up to Firestore, then offer Open and Share.
class ExportCubit extends Cubit<ExportState> {
  /// Creates the cubit for the signed-in user [uid]; without one the file
  /// is still made, but not backed up.
  ExportCubit({
    required this._orders,
    required this._exports,
    required this._files,
    required this._buildWorkbook,
    required this._uid,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const ExportIdle());

  final OrderRepository _orders;
  final ExportRepository _exports;
  final FileService _files;
  final BuildOrdersWorkbook _buildWorkbook;
  final String? _uid;
  final DateTime Function() _clock;

  /// Exports every order with [status] (null for all). Ignored while an
  /// export is running.
  Future<void> exportOrders({OrderStatus? status}) async {
    if (state is ExportInProgress) return;
    emit(const ExportInProgress());

    final fetched = await fetchOrdersForExport(
      _orders,
      status: status,
      onProgress: (done, total) {
        if (!isClosed) emit(ExportInProgress(done: done, total: total));
      },
    );
    if (isClosed) return;
    final List<Order> orders;
    switch (fetched) {
      case Err(:final failure):
        emit(ExportFailed(failure));
        return;
      case Ok(:final value) when value.isEmpty:
        emit(const ExportEmpty());
        return;
      case Ok(:final value):
        orders = value;
    }

    final List<int> bytes;
    try {
      bytes = _buildWorkbook(orders);
    } catch (_) {
      emit(const ExportFailed(ExportFailure()));
      return;
    }
    final fileName = exportFileName(status, _clock());
    final saved = await _files.saveDocument(fileName, bytes);
    if (isClosed) return;
    final String path;
    switch (saved) {
      case Err(:final failure):
        emit(ExportFailed(failure));
        return;
      case Ok(:final value):
        path = value;
    }

    final file = ExportedFile(
      path: path,
      fileName: fileName,
      orderCount: orders.length,
      sizeBytes: bytes.length,
    );
    final uid = _uid;
    if (uid == null) {
      emit(
        ExportReady(
          file,
          backup: BackupOutcome.failed,
          backupFailure: const SessionExpiredFailure(),
        ),
      );
      return;
    }
    final backup = await _exports.backUp(
      uid,
      fileName: fileName,
      statusFilter: status?.code ?? exportAllStatuses,
      orderCount: orders.length,
      bytes: bytes,
    );
    if (isClosed) return;
    // The local file is ready whatever happened to the backup.
    emit(switch (backup) {
      Ok(:final value) => ExportReady(file, backup: value),
      Err(:final failure) => ExportReady(
        file,
        backup: BackupOutcome.failed,
        backupFailure: failure,
      ),
    });
  }

  /// Opens the ready file. Returns why it could not, for a snackbar.
  Future<Failure?> open() async {
    if (state case ExportReady(:final file)) {
      return _failureOf(await _files.open(file.path, mimeType: xlsxMimeType));
    }
    return null;
  }

  /// Shares the ready file; on iPad the sheet points at [origin]. Returns
  /// why it could not, for a snackbar.
  Future<Failure?> share({Rect? origin}) async {
    if (state case ExportReady(:final file)) {
      return _failureOf(
        await _files.share(file.path, mimeType: xlsxMimeType, origin: origin),
      );
    }
    return null;
  }

  /// Back to idle once the result has been seen.
  void dismiss() {
    if (state is! ExportInProgress) emit(const ExportIdle());
  }

  static Failure? _failureOf(Result<void> result) => switch (result) {
    Ok() => null,
    Err(:final failure) => failure,
  };
}
