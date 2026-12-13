import { describe, expect, it } from 'vitest';
import {
  ALLOWED_TRANSITIONS,
  STATUS_CODES,
  STATUS_LABELS,
  canTransition,
  isFinal,
  isStatusCode,
  statusLabel,
  type StatusCode,
} from '../lib/status.js';

/** The doc's "Allowed next statuses" table, written out row by row. */
const DOC_TABLE: ReadonlyArray<[StatusCode, StatusCode[]]> = [
  ['draft', ['confirmed', 'cancelled']],
  ['confirmed', ['pickup_rider_assigned', 'cancelled']],
  ['pickup_rider_assigned', ['picked_up', 'cancelled']],
  ['picked_up', ['received_origin_warehouse']],
  ['received_origin_warehouse', ['in_transit']],
  ['in_transit', ['received_destination_warehouse']],
  ['received_destination_warehouse', ['out_for_delivery']],
  ['out_for_delivery', ['delivered', 'partially_delivered', 'failed_to_deliver', 'rescheduled']],
  ['failed_to_deliver', ['rescheduled']],
  ['rescheduled', ['out_for_delivery']],
  ['delivered', []],
  ['partially_delivered', []],
  ['cancelled', []],
];

describe('status codes', () => {
  it('has the thirteen codes, each with a label', () => {
    expect(STATUS_CODES).toHaveLength(13);
    expect(new Set(STATUS_CODES).size).toBe(13);
    for (const code of STATUS_CODES) expect(STATUS_LABELS[code]).toMatch(/\S/);
  });

  it('has a table row for every code and only those', () => {
    expect(Object.keys(ALLOWED_TRANSITIONS).sort()).toEqual([...STATUS_CODES].sort());
    expect(DOC_TABLE.map(([from]) => from).sort()).toEqual([...STATUS_CODES].sort());
  });

  it('recognises codes and refuses anything else', () => {
    expect(isStatusCode('out_for_delivery')).toBe(true);
    for (const value of ['unknown', 'Delivered', 'DELIVERED', '', ' draft', null, undefined, 3]) {
      expect(isStatusCode(value)).toBe(false);
    }
  });

  it('labels codes the way the app does', () => {
    expect(statusLabel('out_for_delivery')).toBe('Out for Delivery');
    expect(statusLabel('received_origin_warehouse')).toBe('Received at Origin Warehouse');
    expect(statusLabel('something_new')).toBe('something_new');
  });
});

describe('canTransition', () => {
  describe.each(DOC_TABLE)('from %s', (from, allowed) => {
    it(`matches the doc table exactly (${allowed.join(', ') || 'final'})`, () => {
      expect([...ALLOWED_TRANSITIONS[from]].sort()).toEqual([...allowed].sort());
    });

    it('allows exactly the listed moves out of all thirteen', () => {
      for (const to of STATUS_CODES) {
        expect(canTransition(from, to), `${from} -> ${to}`).toBe(allowed.includes(to));
      }
    });

    it(allowed.length === 0 ? 'is final' : 'is not final', () => {
      expect(isFinal(from)).toBe(allowed.length === 0);
    });
  });

  it.each<[string, string]>([
    ['draft', 'delivered'],
    ['draft', 'draft'],
    ['picked_up', 'cancelled'],
    ['in_transit', 'out_for_delivery'],
    ['out_for_delivery', 'cancelled'],
    ['failed_to_deliver', 'delivered'],
    ['delivered', 'out_for_delivery'],
    ['cancelled', 'confirmed'],
    ['partially_delivered', 'delivered'],
  ])('refuses %s -> %s', (from, to) => {
    expect(canTransition(from, to)).toBe(false);
  });

  it('refuses unknown or missing codes on either side', () => {
    expect(canTransition('unknown', 'confirmed')).toBe(false);
    expect(canTransition(undefined, 'confirmed')).toBe(false);
    expect(canTransition('draft', 'shipped')).toBe(false);
    expect(canTransition('draft', undefined)).toBe(false);
  });
});
