import 'order_event.dart';

/// Joins the REST history of an order with its live Firestore events.
///
/// The same status change can be in both: the status function writes the
/// event to Firestore and the API reports it too. Two events are the same
/// when they have the same status at the same second; the live copy wins.
/// The result is newest first, and stable, so events at the same time keep
/// the order they arrived in (live first, then REST).
List<OrderEvent> mergeHistory(List<OrderEvent> rest, List<OrderEvent> live) {
  final byKey = <(Object, int), OrderEvent>{};
  for (final event in [...live, ...rest]) {
    byKey.putIfAbsent(_key(event), () => event);
  }
  final indexed = byKey.values.indexed.toList()
    ..sort((a, b) {
      final byTime = b.$2.createdAt.compareTo(a.$2.createdAt);
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });
  return [for (final (_, event) in indexed) event];
}

(Object, int) _key(OrderEvent event) =>
    (event.status, event.createdAt.millisecondsSinceEpoch ~/ 1000);
