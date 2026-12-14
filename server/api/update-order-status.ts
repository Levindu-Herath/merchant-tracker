import type { VercelRequest, VercelResponse } from '@vercel/node';
import type { Auth, DecodedIdToken } from 'firebase-admin/auth';
import { ApiError, internalError, sendError } from '../lib/errors.js';
import { ConfigError, getAdmin } from '../lib/firebase-admin.js';
import { consoleLogger, errorCode } from '../lib/log.js';
import { updateOrderStatus } from '../lib/update-order.js';
import { parseUpdateStatusBody } from '../lib/validate.js';

/**
 * POST /api/update-order-status
 *
 * Body `{ orderId, status, note? }`, with `Authorization: Bearer <Firebase ID
 * token>` from an account whose `role` claim is `admin`. Changes the order's
 * status if the move is allowed, records an event, notifies the merchant's
 * users, and pushes to their devices.
 *
 * 200 `{ orderId, from, to, notified }`. Errors use
 * `{ error: { code, message } }`: 400, 401, 403, 404, 405, 409 or 500.
 */
export default async function handler(req: VercelRequest, res: VercelResponse): Promise<void> {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    sendError(res, new ApiError(405, 'METHOD_NOT_ALLOWED', 'Use POST.'));
    return;
  }

  try {
    const admin = getAdmin();
    const caller = await authenticate(admin.auth, req.headers.authorization);
    if (caller.role !== 'admin') {
      throw new ApiError(403, 'FORBIDDEN', 'Only admins can change an order status.');
    }

    const parsed = parseUpdateStatusBody(readBody(req));
    if (!parsed.ok) throw new ApiError(400, 'INVALID_REQUEST', parsed.message);

    const result = await updateOrderStatus(
      { db: admin.db, messaging: admin.messaging, log: consoleLogger },
      { ...parsed.body, adminUid: caller.uid },
    );
    res.status(200).json(result);
  } catch (error) {
    if (error instanceof ApiError) {
      sendError(res, error);
      return;
    }
    consoleLogger.error(
      error instanceof ConfigError ? error.message : 'unexpected error',
      error instanceof ConfigError ? undefined : { code: errorCode(error) },
    );
    sendError(res, internalError());
  }
}

/**
 * Verifies the Bearer ID token. Any failure is a 401 with a fixed message:
 * the SDK's own message is not echoed, and the token is never logged.
 */
async function authenticate(auth: Auth, header: string | undefined): Promise<DecodedIdToken> {
  const match = /^Bearer\s+(\S+)\s*$/i.exec(header ?? '');
  if (!match) {
    throw new ApiError(401, 'UNAUTHENTICATED', 'Send a Firebase ID token as "Authorization: Bearer <token>".');
  }
  try {
    return await auth.verifyIdToken(match[1]!);
  } catch {
    throw new ApiError(401, 'UNAUTHENTICATED', 'The ID token is invalid or has expired. Sign in again.');
  }
}

/** Vercel parses JSON lazily and throws on malformed JSON when read. */
function readBody(req: VercelRequest): unknown {
  try {
    return req.body;
  } catch {
    throw new ApiError(400, 'INVALID_REQUEST', 'The body must be JSON.');
  }
}
