import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/file_service.dart';
import '../../domain/export_record.dart';
import '../../domain/export_repository.dart';

part 'exports_state.dart';

/// The Exports screen: a live list of past exports; tapping one rebuilds
/// the file from its Firestore copy and opens it.
class ExportsCubit extends Cubit<ExportsState> {
  /// Creates the cubit. Call [watch] to start.
  ExportsCubit(this._repository, this._files) : super(const ExportsInitial());

  final ExportRepository _repository;
  final FileService _files;

  String? _uid;
  StreamSubscription<Result<List<ExportRecord>>>? _subscription;

  /// Follows the exports of [uid].
  Future<void> watch(String uid) async {
    _uid = uid;
    await _subscription?.cancel();
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    emit(const ExportsLoading());
    _subscription = _repository.watchExports(uid).listen((result) {
      final opening = switch (state) {
        ExportsLoaded(:final openingId) => openingId,
        _ => null,
      };
      emit(switch (result) {
        Ok(value: final records) when records.isEmpty => const ExportsEmpty(),
        Ok(value: final records) => ExportsLoaded(records, openingId: opening),
        Err(:final failure) => ExportsFailure(failure),
      });
    });
  }

  /// Listens again after the stream failed.
  Future<void> retry() async {
    final uid = _uid;
    if (uid != null) await watch(uid);
  }

  /// Rebuilds [record]'s file from base64 and opens it. Returns why it
  /// could not, for a snackbar. Ignored while another file is opening.
  Future<Failure?> open(ExportRecord record) async {
    final uid = _uid;
    final current = state;
    if (uid == null || current is! ExportsLoaded) return null;
    if (current.openingId != null) return null;
    emit(current.copyWith(openingId: record.id));

    final failure = await _rebuildAndOpen(uid, record);
    if (isClosed) return failure;
    if (state case final ExportsLoaded loaded) {
      emit(loaded.copyWith(clearOpening: true));
    }
    return failure;
  }

  Future<Failure?> _rebuildAndOpen(String uid, ExportRecord record) async {
    final List<int> bytes;
    switch (await _repository.fileBytes(uid, record.id)) {
      case Err(:final failure):
        return failure;
      case Ok(:final value):
        bytes = value;
    }
    final String path;
    switch (await _files.saveTemporary(record.fileName, bytes)) {
      case Err(:final failure):
        return failure;
      case Ok(:final value):
        path = value;
    }
    return switch (await _files.open(path, mimeType: xlsxMimeType)) {
      Ok() => null,
      Err(:final failure) => failure,
    };
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
