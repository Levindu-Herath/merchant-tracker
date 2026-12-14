import 'package:flutter/foundation.dart';

/// Order deep links from notification taps, waiting to be opened.
///
/// A tap can arrive before the user is signed in (a cold start, or a
/// session that ended). The link is kept here until the app is
/// [Authenticated] and opens it, so it survives the login screen.
class DeepLinks extends ChangeNotifier {
  /// Order IDs look like CF0003034.
  static final orderIdPattern = RegExp(r'^CF\d{7}$');

  String? _pending;

  /// The order waiting to be opened, if any.
  String? get pending => _pending;

  /// Queues [orderId] and notifies listeners. Anything that is not an order
  /// ID is ignored, so a stray payload cannot open an arbitrary route.
  void openOrder(String? orderId) {
    if (orderId == null || !orderIdPattern.hasMatch(orderId)) return;
    _pending = orderId;
    notifyListeners();
  }

  /// Returns the pending order and clears it.
  String? take() {
    final orderId = _pending;
    _pending = null;
    return orderId;
  }
}
