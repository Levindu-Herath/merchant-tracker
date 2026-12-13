/// The thirteen order statuses, plus [unknown] for any code the app does not
/// recognise. The same list lives in `server/lib/status.ts`.
///
/// Pure Dart: chip colours and icons are chosen in presentation.
enum OrderStatus {
  /// Created, not yet confirmed.
  draft('draft', 'Draft'),

  /// Confirmed by the merchant.
  confirmed('confirmed', 'Confirmed'),

  /// A rider is on the way to collect it.
  pickupRiderAssigned('pickup_rider_assigned', 'Pickup Rider Assigned'),

  /// Collected from the merchant.
  pickedUp('picked_up', 'Picked Up'),

  /// At the origin warehouse.
  receivedOriginWarehouse(
    'received_origin_warehouse',
    'Received at Origin Warehouse',
  ),

  /// Between warehouses.
  inTransit('in_transit', 'In Transit'),

  /// At the destination warehouse.
  receivedDestinationWarehouse(
    'received_destination_warehouse',
    'Received at Destination Warehouse',
  ),

  /// With the delivery rider.
  outForDelivery('out_for_delivery', 'Out for Delivery'),

  /// Delivered. Final.
  delivered('delivered', 'Delivered'),

  /// Part of the order was delivered. Final.
  partiallyDelivered('partially_delivered', 'Partially Delivered'),

  /// The delivery attempt failed.
  failedToDeliver('failed_to_deliver', 'Failed to Deliver'),

  /// A new delivery date was set.
  rescheduled('rescheduled', 'Rescheduled'),

  /// Cancelled. Final.
  cancelled('cancelled', 'Cancelled'),

  /// A code this app version does not know. Shown as a grey chip.
  unknown('unknown', 'Unknown');

  const OrderStatus(this.code, this.label);

  /// The API code, such as `out_for_delivery`.
  final String code;

  /// Short label for the UI, in the Title Case the Figma frames use.
  final String label;

  static final Map<String, OrderStatus> _byCode = {
    for (final status in values) status.code: status,
  };

  /// The status for an API [code], or [unknown] if the code is not known.
  static OrderStatus fromCode(String? code) =>
      _byCode[code?.trim().toLowerCase()] ?? unknown;

  /// The statuses this one may move to next. Empty for final statuses.
  Set<OrderStatus> get next => switch (this) {
    draft => const {confirmed, cancelled},
    confirmed => const {pickupRiderAssigned, cancelled},
    pickupRiderAssigned => const {pickedUp, cancelled},
    pickedUp => const {receivedOriginWarehouse},
    receivedOriginWarehouse => const {inTransit},
    inTransit => const {receivedDestinationWarehouse},
    receivedDestinationWarehouse => const {outForDelivery},
    outForDelivery => const {
      delivered,
      partiallyDelivered,
      failedToDeliver,
      rescheduled,
    },
    failedToDeliver => const {rescheduled},
    rescheduled => const {outForDelivery},
    delivered || partiallyDelivered || cancelled || unknown => const {},
  };

  /// Whether a status change from this one to [to] is allowed.
  bool canMoveTo(OrderStatus to) => next.contains(to);

  /// Whether the parcel has left the merchant, so there is a route to
  /// track. False before pickup, for cancelled orders, and for codes this
  /// app does not know.
  bool get hasLeftMerchant => switch (this) {
    draft || confirmed || pickupRiderAssigned || cancelled || unknown => false,
    _ => true,
  };

  /// Whether no further change is allowed.
  bool get isFinal =>
      this == delivered || this == partiallyDelivered || this == cancelled;
}
