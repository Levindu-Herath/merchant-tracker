/// Paths of bundled image assets.
abstract final class AppAssets {
  /// App logo mark (placeholder until a real logo is supplied).
  static const logo = 'assets/images/logo.png';

  /// Animated delivery rider from the Login 12 frame.
  static const deliveryIllustration = 'assets/images/delivery_boy.gif';

  /// Orders Count (Figma icons8 money bag).
  static const ordersCount = 'assets/images/dashboard/money_bag.png';

  /// Total Delivery Charge (Figma icons8 money exchange).
  static const deliveryCharge = 'assets/images/dashboard/money_exchange.png';

  /// Invoice value (Figma icons8 tax).
  static const invoiceValue = 'assets/images/dashboard/tax.png';

  /// Pending Invoice (Figma icons8 analytics).
  static const pendingInvoice = 'assets/images/dashboard/analytics.png';

  /// Paid Invoice value (Figma icons8 coins).
  static const paidInvoice = 'assets/images/dashboard/coins.png';

  /// Approved Invoice (Figma icons8 approval).
  static const approvedInvoice = 'assets/images/dashboard/approval.png';

  /// Status Statistics card (Figma icons8 purchase order).
  static const statusStatistics = 'assets/images/dashboard/purchase_order.png';

  /// "No of Orders" tile on an expanded status row (Figma icons8 sign in).
  static const statusOrders = 'assets/images/dashboard/sign_in.png';

  /// "Delivery Charge" tile on an expanded status row (Figma icons8 cash).
  static const statusCharge = 'assets/images/dashboard/cash.png';

  /// Receipt beside the order ID on the details sheet. The Figma's own
  /// receipt-and-printer art is not exported; this is the closest asset.
  static const orderReceipt = statusStatistics;
}
