part of 'order_list_bloc.dart';

/// What the orders list shows.
sealed class OrderListState extends Equatable {
  const OrderListState({this.filter});

  /// The status filter, or null for all orders.
  final OrderStatus? filter;

  /// Heading for the filter: "All Orders" or the status label.
  String get title => filter?.label ?? 'All Orders';

  @override
  List<Object?> get props => [filter];
}

/// Before [OrderListStarted].
final class OrderListInitial extends OrderListState {
  /// Creates the state.
  const OrderListInitial();
}

/// First page loading: shimmer.
final class OrderListLoading extends OrderListState {
  /// Creates the state.
  const OrderListLoading({super.filter});
}

/// Rows ready.
final class OrderListLoaded extends OrderListState {
  /// Creates the state.
  const OrderListLoaded({
    required this.items,
    required this.page,
    required this.hasMore,
    super.filter,
    this.query = '',
    this.loadingMore = false,
    this.loadMoreFailure,
  });

  /// Every row loaded so far, in API order.
  final List<OrderSummary> items;

  /// Last page loaded.
  final int page;

  /// Whether the API has more pages.
  final bool hasMore;

  /// Search text, already trimmed. Empty shows every row.
  final String query;

  /// Whether the next page is loading.
  final bool loadingMore;

  /// Why the last "load more" failed, shown with Retry under the list.
  final Failure? loadMoreFailure;

  /// Rows matching [query] by order ID or customer name, ignoring case.
  List<OrderSummary> get visibleItems {
    if (query.isEmpty) return items;
    final needle = query.toLowerCase();
    return [
      for (final order in items)
        if (order.id.toLowerCase().contains(needle) ||
            order.customerName.toLowerCase().contains(needle))
          order,
    ];
  }

  /// A copy with the given fields replaced.
  OrderListLoaded copyWith({
    List<OrderSummary>? items,
    int? page,
    bool? hasMore,
    String? query,
    bool? loadingMore,
    Failure? loadMoreFailure,
    bool clearLoadMoreFailure = false,
  }) => OrderListLoaded(
    filter: filter,
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    query: query ?? this.query,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailure: clearLoadMoreFailure
        ? null
        : loadMoreFailure ?? this.loadMoreFailure,
  );

  @override
  List<Object?> get props => [
    ...super.props,
    items,
    page,
    hasMore,
    query,
    loadingMore,
    loadMoreFailure,
  ];
}

/// No orders for this filter.
final class OrderListEmpty extends OrderListState {
  /// Creates the state.
  const OrderListEmpty({super.filter});
}

/// The first page failed.
final class OrderListFailure extends OrderListState {
  /// Creates the state.
  const OrderListFailure(this.failure, {super.filter});

  /// What went wrong, with a message safe to show.
  final Failure failure;

  @override
  List<Object?> get props => [...super.props, failure];
}
