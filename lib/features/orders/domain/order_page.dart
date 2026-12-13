import 'package:equatable/equatable.dart';

import 'order_summary.dart';

/// One page of the orders list.
class OrderPage extends Equatable {
  /// Creates a page.
  const OrderPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.hasMore,
  });

  /// The rows on this page.
  final List<OrderSummary> items;

  /// Page number, starting at 1.
  final int page;

  /// Rows asked for per page.
  final int limit;

  /// Rows across all pages for this filter.
  final int total;

  /// Whether another page follows.
  final bool hasMore;

  @override
  List<Object?> get props => [items, page, limit, total, hasMore];
}
