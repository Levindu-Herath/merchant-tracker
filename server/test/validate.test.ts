import { describe, expect, it } from 'vitest';
import { parseUpdateStatusBody } from '../lib/validate.js';

const valid = { orderId: 'CF0003034', status: 'out_for_delivery' };

function rejects(raw: unknown): string {
  const result = parseUpdateStatusBody(raw);
  if (result.ok) throw new Error(`expected a rejection for ${JSON.stringify(raw)}`);
  return result.message;
}

describe('parseUpdateStatusBody', () => {
  it('accepts orderId and status without a note', () => {
    expect(parseUpdateStatusBody(valid)).toEqual({
      ok: true,
      body: { orderId: 'CF0003034', status: 'out_for_delivery', note: '' },
    });
  });

  it('accepts and trims a note', () => {
    expect(parseUpdateStatusBody({ ...valid, note: '  Rider left the hub.  ' })).toEqual({
      ok: true,
      body: { orderId: 'CF0003034', status: 'out_for_delivery', note: 'Rider left the hub.' },
    });
  });

  it('accepts a JSON string body', () => {
    expect(parseUpdateStatusBody(JSON.stringify(valid)).ok).toBe(true);
  });

  it('accepts a note of exactly 200 characters, counting an emoji once', () => {
    expect(parseUpdateStatusBody({ ...valid, note: 'a'.repeat(200) }).ok).toBe(true);
    expect(parseUpdateStatusBody({ ...valid, note: '📦'.repeat(200) }).ok).toBe(true);
  });

  it('refuses a note over 200 characters', () => {
    expect(rejects({ ...valid, note: 'a'.repeat(201) })).toMatch(/200 characters/);
  });

  it('refuses a note that is not a string', () => {
    for (const note of [null, 42, ['a'], { text: 'a' }, true]) {
      expect(rejects({ ...valid, note })).toMatch(/note must be a string/);
    }
  });

  it.each([
    undefined,
    'CF003034',
    'CF00030345',
    'cf0003034',
    'XX0003034',
    'CF000303A',
    ' CF0003034',
    'CF0003034\n',
    3034,
    null,
  ])('refuses orderId %j', (orderId) => {
    expect(rejects({ ...valid, orderId })).toMatch(/orderId/);
  });

  it.each([undefined, 'unknown', 'Delivered', 'out-for-delivery', '', 7, null])(
    'refuses status %j',
    (status) => {
      expect(rejects({ ...valid, status })).toMatch(/status/);
    },
  );

  it('refuses unknown fields', () => {
    expect(rejects({ ...valid, notes: 'typo' })).toBe('Unknown field: notes.');
    expect(rejects({ ...valid, merchantId: 'M1', actorName: 'x' })).toBe(
      'Unknown field: actorName, merchantId.',
    );
  });

  it.each([undefined, null, '', 'not json', '[1]', [], 42, true])('refuses body %j', (raw) => {
    expect(rejects(raw)).toMatch(/JSON/);
  });
});
