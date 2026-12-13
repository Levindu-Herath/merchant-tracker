part of 'exports_cubit.dart';

/// What the Exports screen shows.
sealed class ExportsState extends Equatable {
  const ExportsState();

  @override
  List<Object?> get props => [];
}

/// Before [ExportsCubit.watch].
final class ExportsInitial extends ExportsState {
  /// Creates the state.
  const ExportsInitial();
}

/// Waiting for the first snapshot: shimmer.
final class ExportsLoading extends ExportsState {
  /// Creates the state.
  const ExportsLoading();
}

/// Past exports, newest first.
final class ExportsLoaded extends ExportsState {
  /// Creates the state.
  const ExportsLoaded(this.records, {this.openingId});

  /// The exports.
  final List<ExportRecord> records;

  /// The export being rebuilt and opened, which shows a spinner.
  final String? openingId;

  /// A copy with [openingId] set, or cleared with [clearOpening].
  ExportsLoaded copyWith({String? openingId, bool clearOpening = false}) =>
      ExportsLoaded(
        records,
        openingId: clearOpening ? null : openingId ?? this.openingId,
      );

  @override
  List<Object?> get props => [records, openingId];
}

/// No exports yet.
final class ExportsEmpty extends ExportsState {
  /// Creates the state.
  const ExportsEmpty();
}

/// The exports could not be read.
final class ExportsFailure extends ExportsState {
  /// Creates the state.
  const ExportsFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
