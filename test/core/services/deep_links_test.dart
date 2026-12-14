import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/services/deep_links.dart';

void main() {
  test('keeps an order until it is taken', () {
    final links = DeepLinks();
    var notified = 0;
    links
      ..addListener(() => notified++)
      ..openOrder('CF0003034');

    expect(notified, 1);
    expect(links.pending, 'CF0003034');
    expect(links.take(), 'CF0003034');
    expect(links.pending, isNull);
    expect(links.take(), isNull);
  });

  test('ignores anything that is not an order ID', () {
    final links = DeepLinks();
    for (final value in [null, '', 'CF3034', '/settings', 'cf0003034']) {
      links.openOrder(value);
    }
    expect(links.pending, isNull);
  });
}
