/// Paths of the merchant REST API, shared by the features that call it.
abstract final class ApiPaths {
  /// The orders list.
  static const orders = '/v1/orders';

  /// One order; sub-resources such as `/history` hang off it.
  static String order(String id) => '$orders/${Uri.encodeComponent(id)}';
}
