part of 'invoice_history_cubit.dart';

/// What the Invoice History tab shows.
sealed class InvoiceHistoryState extends Equatable {
  const InvoiceHistoryState();

  @override
  List<Object?> get props => [];
}

/// Before [InvoiceHistoryCubit.load].
final class InvoiceHistoryInitial extends InvoiceHistoryState {
  /// Creates the state.
  const InvoiceHistoryInitial();
}

/// Fetching: shimmer.
final class InvoiceHistoryLoading extends InvoiceHistoryState {
  /// Creates the state.
  const InvoiceHistoryLoading();
}

/// Invoice steps, newest first.
final class InvoiceHistoryLoaded extends InvoiceHistoryState {
  /// Creates the state.
  const InvoiceHistoryLoaded(this.invoices);

  /// The steps.
  final List<Invoice> invoices;

  @override
  List<Object?> get props => [invoices];
}

/// The order has no invoice yet.
final class InvoiceHistoryEmpty extends InvoiceHistoryState {
  /// Creates the state.
  const InvoiceHistoryEmpty();
}

/// The invoices could not be fetched.
final class InvoiceHistoryFailure extends InvoiceHistoryState {
  /// Creates the state.
  const InvoiceHistoryFailure(this.failure);

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
