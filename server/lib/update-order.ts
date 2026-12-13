import {
  FieldValue,
  type DocumentReference,
  type Firestore,
} from 'firebase-admin/firestore';
import type { Messaging, MulticastMessage } from 'firebase-admin/messaging';
import { ApiError } from './errors.js';
import { errorCode, type Logger } from './log.js';
import { canTransition, statusLabel, type StatusCode } from './status.js';

/** Who the event is attributed to. The demo has one admin persona. */
export const ACTOR_NAME = 'Demo Admin';
export const ACTOR_ROLE = 'Super Admin';

/** The Android channel the app creates for status pushes. */
export const ANDROID_CHANNEL_ID = 'order_updates';

/** FCM can address at most this many tokens per multicast. */
const MULTICAST_LIMIT = 500;

/**
 * FCM error codes that mean the token will never work again, so its
 * document is deleted. `invalid-registration-token` is the malformed-token
 * case; `invalid-argument` is included as asked, which is safe here because
 * the payload is fixed and known to be valid.
 */
export const STALE_TOKEN_CODES: ReadonlySet<string> = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/** A validated status change made by a verified admin. */
export interface StatusChange {
  orderId: string;
  status: StatusCode;
  note: string;
  adminUid: string;
}

/** The 200 response body. */
export interface StatusChangeResult {
  orderId: string;
  from: StatusCode;
  to: StatusCode;
  notified: number;
}

/** The services [updateOrderStatus] needs. */
export interface UpdateDeps {
  db: Firestore;
  messaging: Messaging;
  log: Logger;
}

/**
 * Applies [change] in one transaction (order, event, a notification per
 * merchant user), then pushes to those users' devices.
 *
 * Throws [ApiError] 404 when the order is missing and 409 when the move is
 * not allowed. A push failure does not undo the change: the status is
 * already saved and the app sees it through Firestore, so the result just
 * reports fewer devices notified.
 */
export async function updateOrderStatus(
  deps: UpdateDeps,
  change: StatusChange,
): Promise<StatusChangeResult> {
  const { db } = deps;
  const { orderId, status, note, adminUid } = change;
  const orderRef = db.collection('orders').doc(orderId);
  const title = notificationTitle(orderId);
  const body = statusLabel(status);

  const { from, userIds } = await db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (!order.exists) {
      throw new ApiError(404, 'ORDER_NOT_FOUND', `Order ${orderId} was not found.`);
    }
    const current: unknown = order.get('status');
    if (!canTransition(current, status)) {
      throw new ApiError(
        409,
        'INVALID_TRANSITION',
        `Order ${orderId} can't move from ${describe(current)} to ${body}.`,
      );
    }

    // Firestore wants every read before the first write.
    const merchantId: unknown = order.get('merchantId');
    const users =
      typeof merchantId === 'string' && merchantId.length > 0
        ? (await tx.get(db.collection('users').where('merchantId', '==', merchantId))).docs
        : [];

    const now = FieldValue.serverTimestamp();
    tx.update(orderRef, { status, updatedAt: now, updatedBy: adminUid });
    tx.create(orderRef.collection('events').doc(), {
      fromStatus: current,
      toStatus: status,
      note,
      actorName: ACTOR_NAME,
      actorRole: ACTOR_ROLE,
      createdAt: now,
    });
    for (const user of users) {
      tx.create(user.ref.collection('notifications').doc(), {
        orderId,
        title,
        body,
        toStatus: status,
        read: false,
        createdAt: now,
      });
    }
    return { from: current as StatusCode, userIds: users.map((user) => user.id) };
  });

  let notified = 0;
  try {
    notified = await pushToUsers(deps, userIds, statusMessage(orderId, status));
  } catch (error) {
    deps.log.error('push failed after the status was saved', { orderId, code: errorCode(error) });
  }

  deps.log.info('order status updated', { orderId, from, to: status, users: userIds.length, notified });
  return { orderId, from, to: status, notified };
}

/** "Order CF0003034 updated". */
export function notificationTitle(orderId: string): string {
  return `Order ${orderId} updated`;
}

/**
 * The FCM payload, without tokens. It carries the order ID and status only:
 * no customer name, address or phone, because it can show on a lock screen.
 */
export function statusMessage(orderId: string, status: StatusCode): Omit<MulticastMessage, 'tokens'> {
  return {
    notification: { title: notificationTitle(orderId), body: statusLabel(status) },
    data: { type: 'order_status', orderId, status },
    android: { priority: 'high', notification: { channelId: ANDROID_CHANNEL_ID } },
    apns: { payload: { aps: { sound: 'default' } } },
  };
}

/**
 * Sends [message] to every saved token of [userIds] and deletes the token
 * documents FCM reports as dead. Returns how many devices accepted it.
 */
async function pushToUsers(
  deps: UpdateDeps,
  userIds: readonly string[],
  message: Omit<MulticastMessage, 'tokens'>,
): Promise<number> {
  const { db, messaging, log } = deps;

  // The token is the document ID. One token can sit under two users when
  // they share a phone, so send once and remember every document.
  const refsByToken = new Map<string, DocumentReference[]>();
  const snapshots = await Promise.all(
    userIds.map((uid) => db.collection('users').doc(uid).collection('fcmTokens').get()),
  );
  for (const snapshot of snapshots) {
    for (const doc of snapshot.docs) {
      const refs = refsByToken.get(doc.id) ?? [];
      refs.push(doc.ref);
      refsByToken.set(doc.id, refs);
    }
  }
  if (refsByToken.size === 0) return 0;

  const tokens = [...refsByToken.keys()];
  const stale: DocumentReference[] = [];
  let delivered = 0;
  for (let start = 0; start < tokens.length; start += MULTICAST_LIMIT) {
    const batch = tokens.slice(start, start + MULTICAST_LIMIT);
    const response = await messaging.sendEachForMulticast({ ...message, tokens: batch });
    delivered += response.successCount;
    response.responses.forEach((result, index) => {
      const code = result.error?.code;
      if (!result.success && code && STALE_TOKEN_CODES.has(code)) {
        stale.push(...(refsByToken.get(batch[index]!) ?? []));
      }
    });
  }

  if (stale.length > 0) {
    const deleted = await Promise.allSettled(stale.map((ref) => ref.delete()));
    const failed = deleted.filter((outcome) => outcome.status === 'rejected').length;
    log.info('removed dead FCM tokens', { removed: stale.length - failed, failed });
  }
  return delivered;
}

function describe(status: unknown): string {
  return typeof status === 'string' && status.length > 0 ? statusLabel(status) : 'no status';
}
