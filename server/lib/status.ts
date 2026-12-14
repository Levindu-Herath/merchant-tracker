/**
 * The thirteen order statuses and the moves allowed between them.
 *
 * This mirrors `OrderStatus` in the Flutter app
 * (lib/features/orders/domain/order_status.dart) and the
 * "Allowed next statuses" table in docs/architecture.md. Change all three
 * together.
 */

/** Every status code, in lifecycle order. */
export const STATUS_CODES = [
  'draft',
  'confirmed',
  'pickup_rider_assigned',
  'picked_up',
  'received_origin_warehouse',
  'in_transit',
  'received_destination_warehouse',
  'out_for_delivery',
  'delivered',
  'partially_delivered',
  'failed_to_deliver',
  'rescheduled',
  'cancelled',
] as const;

/** One of the thirteen status codes. */
export type StatusCode = (typeof STATUS_CODES)[number];

/** Label per status, the same wording the app shows on its chips. */
export const STATUS_LABELS: Readonly<Record<StatusCode, string>> = {
  draft: 'Draft',
  confirmed: 'Confirmed',
  pickup_rider_assigned: 'Pickup Rider Assigned',
  picked_up: 'Picked Up',
  received_origin_warehouse: 'Received at Origin Warehouse',
  in_transit: 'In Transit',
  received_destination_warehouse: 'Received at Destination Warehouse',
  out_for_delivery: 'Out for Delivery',
  delivered: 'Delivered',
  partially_delivered: 'Partially Delivered',
  failed_to_deliver: 'Failed to Deliver',
  rescheduled: 'Rescheduled',
  cancelled: 'Cancelled',
};

/** The allowed-transitions table. An empty list marks a final status. */
export const ALLOWED_TRANSITIONS: Readonly<Record<StatusCode, readonly StatusCode[]>> = {
  draft: ['confirmed', 'cancelled'],
  confirmed: ['pickup_rider_assigned', 'cancelled'],
  pickup_rider_assigned: ['picked_up', 'cancelled'],
  picked_up: ['received_origin_warehouse'],
  received_origin_warehouse: ['in_transit'],
  in_transit: ['received_destination_warehouse'],
  received_destination_warehouse: ['out_for_delivery'],
  out_for_delivery: ['delivered', 'partially_delivered', 'failed_to_deliver', 'rescheduled'],
  failed_to_deliver: ['rescheduled'],
  rescheduled: ['out_for_delivery'],
  delivered: [],
  partially_delivered: [],
  cancelled: [],
};

/** True when [value] is one of the thirteen codes. */
export function isStatusCode(value: unknown): value is StatusCode {
  return typeof value === 'string' && (STATUS_CODES as readonly string[]).includes(value);
}

/**
 * True when an order may move from [from] to [to]. An unknown or missing
 * current status refuses every move, and so does staying on the same status.
 */
export function canTransition(from: unknown, to: unknown): boolean {
  if (!isStatusCode(from) || !isStatusCode(to)) return false;
  return ALLOWED_TRANSITIONS[from].includes(to);
}

/** The label for [code], or the raw value when it is not a known code. */
export function statusLabel(code: string): string {
  return isStatusCode(code) ? STATUS_LABELS[code] : code;
}

/** True when nothing may follow [code]. */
export function isFinal(code: StatusCode): boolean {
  return ALLOWED_TRANSITIONS[code].length === 0;
}
