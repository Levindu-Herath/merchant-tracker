part of 'remarks_cubit.dart';

/// Where adding a remark has got to.
sealed class RemarkSubmission extends Equatable {
  const RemarkSubmission();

  @override
  List<Object?> get props => [];
}

/// Nothing being added.
final class RemarkIdle extends RemarkSubmission {
  /// Creates the status.
  const RemarkIdle();
}

/// Saving: the Save button shows a spinner.
final class RemarkSaving extends RemarkSubmission {
  /// Creates the status.
  const RemarkSaving();
}

/// Saved, on the server or queued offline.
final class RemarkSaved extends RemarkSubmission {
  /// Creates the status.
  const RemarkSaved(this.write);

  /// Whether the server has it yet.
  final RemarkWrite write;

  @override
  List<Object?> get props => [write];
}

/// The text cannot be saved; nothing was sent.
final class RemarkInvalid extends RemarkSubmission {
  /// Creates the status.
  const RemarkInvalid(this.message);

  /// Shown under the text field.
  final String message;

  @override
  List<Object?> get props => [message];
}

/// The save failed; shown in a snackbar.
final class RemarkSaveFailed extends RemarkSubmission {
  /// Creates the status.
  const RemarkSaveFailed(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// What the General Remark tab shows, and how adding a remark is going.
sealed class RemarksState extends Equatable {
  const RemarksState({this.submission = const RemarkIdle()});

  /// The add-remark sheet's status, kept whatever the list shows.
  final RemarkSubmission submission;

  /// This state with [submission] replaced.
  RemarksState withSubmission(RemarkSubmission submission) => switch (this) {
    RemarksInitial() => RemarksInitial(submission: submission),
    RemarksLoading() => RemarksLoading(submission: submission),
    RemarksLoaded(:final remarks) => RemarksLoaded(
      remarks,
      submission: submission,
    ),
    RemarksEmpty() => RemarksEmpty(submission: submission),
    RemarksFailure(:final failure) => RemarksFailure(
      failure,
      submission: submission,
    ),
  };

  @override
  List<Object?> get props => [submission];
}

/// Before [RemarksCubit.watch].
final class RemarksInitial extends RemarksState {
  /// Creates the state.
  const RemarksInitial({super.submission});
}

/// Waiting for the first snapshot: shimmer.
final class RemarksLoading extends RemarksState {
  /// Creates the state.
  const RemarksLoading({super.submission});
}

/// Remarks, newest first.
final class RemarksLoaded extends RemarksState {
  /// Creates the state.
  const RemarksLoaded(this.remarks, {super.submission});

  /// The remarks.
  final List<Remark> remarks;

  @override
  List<Object?> get props => [...super.props, remarks];
}

/// No remarks on this order yet.
final class RemarksEmpty extends RemarksState {
  /// Creates the state.
  const RemarksEmpty({super.submission});
}

/// The remarks could not be read.
final class RemarksFailure extends RemarksState {
  /// Creates the state.
  const RemarksFailure(this.failure, {super.submission});

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
