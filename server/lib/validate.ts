import { isStatusCode, type StatusCode } from './status.js';

/** Order IDs look like CF0003034: "CF" and seven digits. */
export const ORDER_ID_PATTERN = /^CF\d{7}$/;

/** The longest note the function accepts, counted in characters. */
export const MAX_NOTE_LENGTH = 200;

const ALLOWED_KEYS = new Set(['orderId', 'status', 'note']);

/** A request body that passed validation. The note is trimmed; absent means "". */
export interface UpdateStatusBody {
  orderId: string;
  status: StatusCode;
  note: string;
}

/** The outcome of [parseUpdateStatusBody]: the body, or one plain reason. */
export type BodyResult = { ok: true; body: UpdateStatusBody } | { ok: false; message: string };

/**
 * Validates `{ orderId, status, note? }`.
 *
 * Accepts an already parsed object or a JSON string (Vercel leaves the body
 * as a string when the Content-Type is not JSON). Unknown keys are refused so
 * a typo such as `notes` is caught instead of silently dropped.
 */
export function parseUpdateStatusBody(raw: unknown): BodyResult {
  let value = raw;
  if (typeof value === 'string') {
    try {
      value = JSON.parse(value);
    } catch {
      return fail('The body must be JSON.');
    }
  }
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    return fail('The body must be a JSON object with orderId and status.');
  }

  const body = value as Record<string, unknown>;
  const unknownKeys = Object.keys(body).filter((key) => !ALLOWED_KEYS.has(key));
  if (unknownKeys.length > 0) {
    return fail(`Unknown field: ${unknownKeys.sort().join(', ')}.`);
  }

  const { orderId, status, note } = body;
  if (typeof orderId !== 'string' || !ORDER_ID_PATTERN.test(orderId)) {
    return fail('orderId must look like CF0003034.');
  }
  if (!isStatusCode(status)) {
    return fail('status must be one of the known status codes.');
  }
  if (note !== undefined && typeof note !== 'string') {
    return fail('note must be a string.');
  }
  const trimmed = (note ?? '').trim();
  // Count characters, not UTF-16 units, so an emoji counts once.
  if (Array.from(trimmed).length > MAX_NOTE_LENGTH) {
    return fail(`note must be ${MAX_NOTE_LENGTH} characters or fewer.`);
  }

  return { ok: true, body: { orderId, status, note: trimmed } };
}

function fail(message: string): BodyResult {
  return { ok: false, message };
}
