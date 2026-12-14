import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/remark.dart';
import '../../domain/remark_repository.dart';

part 'remarks_state.dart';

/// The General Remark tab: a live list of the order's remarks, and adding
/// one.
class RemarksCubit extends Cubit<RemarksState> {
  /// Creates the cubit. Call [watch] to start.
  RemarksCubit(this._repository) : super(const RemarksInitial());

  final RemarkRepository _repository;

  String? _orderId;
  RemarkAuthor? _author;
  StreamSubscription<Result<List<Remark>>>? _subscription;

  /// Follows the remarks of [orderId]. [author] is the signed-in merchant,
  /// who new remarks are saved as; without one, adding is refused.
  Future<void> watch(String orderId, {RemarkAuthor? author}) async {
    _orderId = orderId;
    _author = author;
    await _subscription?.cancel();
    // Closed while cancelling: emitting or listening now would fail or leak.
    if (isClosed) return;
    emit(RemarksLoading(submission: state.submission));
    _subscription = _repository.watchRemarks(orderId).listen((result) {
      final submission = state.submission;
      emit(switch (result) {
        Ok(value: final remarks) when remarks.isEmpty => RemarksEmpty(
          submission: submission,
        ),
        Ok(value: final remarks) => RemarksLoaded(
          remarks,
          submission: submission,
        ),
        Err(:final failure) => RemarksFailure(failure, submission: submission),
      });
    });
  }

  /// Listens again after the stream failed.
  Future<void> retry() async {
    final id = _orderId;
    if (id != null) await watch(id, author: _author);
  }

  /// Validates and saves a remark. Ignored while a save is running.
  Future<void> addRemark(String text, {Set<RemarkTag> tags = const {}}) async {
    if (state.submission is RemarkSaving) return;
    final orderId = _orderId;
    final author = _author;
    if (orderId == null || author == null) {
      emit(
        state.withSubmission(const RemarkSaveFailed(SessionExpiredFailure())),
      );
      return;
    }
    final invalid = RemarkText.validate(text);
    if (invalid != null) {
      emit(state.withSubmission(RemarkInvalid(invalid)));
      return;
    }

    emit(state.withSubmission(const RemarkSaving()));
    final result = await _repository.addRemark(
      orderId,
      text: text,
      // Fixed order, whatever order the chips were tapped in.
      tags: [
        for (final tag in RemarkTag.values)
          if (tags.contains(tag)) tag,
      ],
      author: author,
    );
    if (isClosed) return;
    emit(
      state.withSubmission(switch (result) {
        Ok(:final value) => RemarkSaved(value),
        Err(:final failure) => RemarkSaveFailed(failure),
      }),
    );
  }

  /// Back to idle, e.g. when the add-remark sheet opens or the text
  /// changes after a validation message.
  void resetSubmission() {
    if (state.submission is! RemarkSaving && state.submission is! RemarkIdle) {
      emit(state.withSubmission(const RemarkIdle()));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
