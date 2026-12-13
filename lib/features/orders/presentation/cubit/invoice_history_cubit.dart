import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/invoice.dart';
import '../../domain/order_repository.dart';

part 'invoice_history_state.dart';

/// The Invoice History tab: the order's invoice steps (pending, approved,
/// deposited, paid), newest first.
class InvoiceHistoryCubit extends Cubit<InvoiceHistoryState> {
  /// Creates the cubit. Call [load] to fetch.
  InvoiceHistoryCubit(this._repository) : super(const InvoiceHistoryInitial());

  final OrderRepository _repository;

  String? _id;

  /// Fetches the invoices of order [id].
  Future<void> load(String id) async {
    _id = id;
    emit(const InvoiceHistoryLoading());
    final result = await _repository.getInvoices(id);
    if (isClosed || id != _id) return;
    emit(switch (result) {
      Ok(value: final invoices) when invoices.isEmpty =>
        const InvoiceHistoryEmpty(),
      Ok(value: final invoices) => InvoiceHistoryLoaded(invoices),
      Err(:final failure) => InvoiceHistoryFailure(failure),
    });
  }

  /// Fetches again after a failure.
  Future<void> retry() async {
    final id = _id;
    if (id != null) await load(id);
  }
}
