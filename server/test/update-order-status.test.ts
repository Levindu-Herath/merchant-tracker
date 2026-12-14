import type { VercelRequest, VercelResponse } from '@vercel/node';
import type { BatchResponse } from 'firebase-admin/messaging';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { FakeDb } from './fake-firestore.js';

const verifyIdToken = vi.fn();
const sendEachForMulticast = vi.fn();
let db: FakeDb;

vi.mock('../lib/firebase-admin.js', async (importOriginal) => ({
  ...(await importOriginal<typeof import('../lib/firebase-admin.js')>()),
  getAdmin: () => ({ auth: { verifyIdToken }, db, messaging: { sendEachForMulticast } }),
}));

const { default: handler } = await import('../api/update-order-status.js');

const ID_TOKEN = 'id-token-secret-value';
const ADMIN = { uid: 'admin-uid', role: 'admin' };
const ORDER = 'orders/CF0003034';

interface FakeResponse {
  statusCode: number;
  body: unknown;
  headers: Record<string, string>;
}

async function call(init: {
  method?: string;
  authorization?: string | undefined;
  body?: unknown;
}): Promise<FakeResponse> {
  const out: FakeResponse = { statusCode: 0, body: undefined, headers: {} };
  const res = {
    status(code: number) {
      out.statusCode = code;
      return res;
    },
    json(body: unknown) {
      out.body = body;
      return res;
    },
    setHeader(name: string, value: string) {
      out.headers[name] = value;
      return res;
    },
  };
  const req = {
    method: init.method ?? 'POST',
    headers: { authorization: 'authorization' in init ? init.authorization : `Bearer ${ID_TOKEN}` },
    body: 'body' in init ? init.body : { orderId: 'CF0003034', status: 'out_for_delivery', note: 'With rider.' },
  };
  await handler(req as unknown as VercelRequest, res as unknown as VercelResponse);
  return out;
}

/** A multicast response where the listed tokens fail with the given code. */
function fcmResult(failures: Record<string, string> = {}) {
  return async ({ tokens }: { tokens: string[] }): Promise<BatchResponse> => {
    const responses = tokens.map((token) =>
      failures[token]
        ? { success: false, error: { code: failures[token] } }
        : { success: true, messageId: `m-${token}` },
    );
    const successCount = responses.filter((r) => r.success).length;
    return { responses, successCount, failureCount: tokens.length - successCount } as BatchResponse;
  };
}

function errorOf(response: FakeResponse) {
  return (response.body as { error: { code: string; message: string } }).error;
}

let logs: string[];

beforeEach(() => {
  db = new FakeDb();
  db.docs.set(ORDER, { merchantId: 'M001', status: 'received_destination_warehouse' });
  db.docs.set('orders/CF0000001', { merchantId: 'M002', status: 'draft' });
  db.docs.set('users/merchant-a', { merchantId: 'M001', role: 'merchant' });
  db.docs.set('users/merchant-b', { merchantId: 'M001', role: 'merchant' });
  db.docs.set('users/other', { merchantId: 'M002', role: 'merchant' });
  db.docs.set('users/admin-uid', { merchantId: null, role: 'admin' });
  db.docs.set('users/merchant-a/fcmTokens/token-a1', { platform: 'android' });
  db.docs.set('users/merchant-a/fcmTokens/token-a2', { platform: 'ios' });
  db.docs.set('users/merchant-b/fcmTokens/token-b1', { platform: 'android' });
  db.docs.set('users/other/fcmTokens/token-other', { platform: 'android' });

  verifyIdToken.mockReset().mockResolvedValue(ADMIN);
  sendEachForMulticast.mockReset().mockImplementation(fcmResult());

  logs = [];
  const record = (...args: unknown[]) => logs.push(args.map(String).join(' '));
  vi.spyOn(console, 'log').mockImplementation(record);
  vi.spyOn(console, 'error').mockImplementation(record);
});

afterEach(() => {
  vi.restoreAllMocks();
  // Nothing secret may reach the logs, whatever the outcome.
  for (const line of logs) {
    expect(line).not.toContain(ID_TOKEN);
    expect(line).not.toMatch(/token-(a1|a2|b1|other)/);
  }
});

describe('method', () => {
  it.each(['GET', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'])('%s gets 405 with Allow: POST', async (method) => {
    const response = await call({ method });
    expect(response.statusCode).toBe(405);
    expect(response.headers.Allow).toBe('POST');
    expect(errorOf(response).code).toBe('METHOD_NOT_ALLOWED');
    expect(verifyIdToken).not.toHaveBeenCalled();
  });
});

describe('auth', () => {
  it.each([undefined, '', 'Basic abc', 'Bearer', 'Bearer  ', `Token ${ID_TOKEN}`])(
    'missing or malformed header %j gets 401',
    async (authorization) => {
      const response = await call({ authorization });
      expect(response.statusCode).toBe(401);
      expect(errorOf(response).code).toBe('UNAUTHENTICATED');
      expect(verifyIdToken).not.toHaveBeenCalled();
    },
  );

  it('an invalid token gets 401 without echoing the SDK message', async () => {
    verifyIdToken.mockRejectedValue(Object.assign(new Error(`bad sig for ${ID_TOKEN}`), { code: 'auth/argument-error' }));
    const response = await call({});
    expect(response.statusCode).toBe(401);
    expect(errorOf(response).message).not.toContain(ID_TOKEN);
    expect(verifyIdToken).toHaveBeenCalledWith(ID_TOKEN);
  });

  it.each([{ uid: 'm', role: 'merchant' }, { uid: 'm' }, { uid: 'm', role: 'Admin' }])(
    'a caller without role admin gets 403 (%j)',
    async (claims) => {
      verifyIdToken.mockResolvedValue(claims);
      const response = await call({});
      expect(response.statusCode).toBe(403);
      expect(errorOf(response).code).toBe('FORBIDDEN');
      expect(db.transactions).toBe(0);
    },
  );

  it('checks auth before the body', async () => {
    verifyIdToken.mockResolvedValue({ uid: 'm', role: 'merchant' });
    expect((await call({ body: 'nonsense' })).statusCode).toBe(403);
  });
});

describe('body', () => {
  it.each([
    { orderId: 'CF3034', status: 'delivered' },
    { orderId: 'CF0003034', status: 'shipped' },
    { orderId: 'CF0003034', status: 'delivered', note: 'x'.repeat(201) },
    { orderId: 'CF0003034', status: 'delivered', extra: true },
    'not json',
  ])('an invalid body gets 400 (%j)', async (body) => {
    const response = await call({ body });
    expect(response.statusCode).toBe(400);
    expect(errorOf(response).code).toBe('INVALID_REQUEST');
    expect(db.transactions).toBe(0);
  });
});

describe('transaction', () => {
  it('a missing order gets 404 in the error envelope', async () => {
    const response = await call({ body: { orderId: 'CF0009999', status: 'confirmed' } });
    expect(response).toMatchObject({
      statusCode: 404,
      body: { error: { code: 'ORDER_NOT_FOUND', message: 'Order CF0009999 was not found.' } },
    });
  });

  it('a refused move gets 409 INVALID_TRANSITION and writes nothing', async () => {
    const before = new Map(db.docs);
    const response = await call({ body: { orderId: 'CF0003034', status: 'delivered' } });
    expect(response.statusCode).toBe(409);
    expect(errorOf(response)).toEqual({
      code: 'INVALID_TRANSITION',
      message: "Order CF0003034 can't move from Received at Destination Warehouse to Delivered.",
    });
    expect(db.docs).toEqual(before);
    expect(sendEachForMulticast).not.toHaveBeenCalled();
  });

  it('an order with an unknown stored status refuses every move', async () => {
    db.docs.set(ORDER, { merchantId: 'M001', status: 'lost' });
    expect((await call({})).statusCode).toBe(409);
  });

  it('updates the order and adds one event and one notification per merchant user', async () => {
    const response = await call({});

    expect(response).toEqual({
      statusCode: 200,
      headers: {},
      body: { orderId: 'CF0003034', from: 'received_destination_warehouse', to: 'out_for_delivery', notified: 3 },
    });

    const order = db.docs.get(ORDER)!;
    expect(order).toMatchObject({ merchantId: 'M001', status: 'out_for_delivery', updatedBy: 'admin-uid' });
    expect(order.updatedAt).toBeDefined();

    const events = db.children(`${ORDER}/events`).map(([, data]) => data);
    expect(events).toHaveLength(1);
    expect(Object.keys(events[0]!).sort()).toEqual(
      ['actorName', 'actorRole', 'createdAt', 'fromStatus', 'note', 'toStatus'].sort(),
    );
    expect(events[0]).toMatchObject({
      fromStatus: 'received_destination_warehouse',
      toStatus: 'out_for_delivery',
      note: 'With rider.',
      actorName: 'Demo Admin',
      actorRole: 'Super Admin',
    });

    for (const uid of ['merchant-a', 'merchant-b']) {
      const notes = db.children(`users/${uid}/notifications`).map(([, data]) => data);
      expect(notes).toHaveLength(1);
      expect(Object.keys(notes[0]!).sort()).toEqual(
        ['body', 'createdAt', 'orderId', 'read', 'title', 'toStatus'].sort(),
      );
      expect(notes[0]).toMatchObject({
        orderId: 'CF0003034',
        title: 'Order CF0003034 updated',
        body: 'Out for Delivery',
        toStatus: 'out_for_delivery',
        read: false,
      });
    }
    expect(db.children('users/other/notifications')).toHaveLength(0);
    expect(db.children('users/admin-uid/notifications')).toHaveLength(0);
  });

  it('stores an empty note when none is sent', async () => {
    await call({ body: { orderId: 'CF0003034', status: 'out_for_delivery' } });
    const [[, event]] = db.children(`${ORDER}/events`) as [[string, Record<string, unknown>]];
    expect(event.note).toBe('');
  });
});

describe('push', () => {
  it("sends one multicast to the merchant's tokens with an ID-and-status-only payload", async () => {
    await call({});

    expect(sendEachForMulticast).toHaveBeenCalledTimes(1);
    const message = sendEachForMulticast.mock.calls[0]![0];
    expect([...message.tokens].sort()).toEqual(['token-a1', 'token-a2', 'token-b1']);
    expect(message).toEqual({
      tokens: message.tokens,
      notification: { title: 'Order CF0003034 updated', body: 'Out for Delivery' },
      data: { type: 'order_status', orderId: 'CF0003034', status: 'out_for_delivery' },
      android: { priority: 'high', notification: { channelId: 'order_updates' } },
      apns: { payload: { aps: { sound: 'default' } } },
    });
  });

  it('deletes token documents FCM reports as dead and keeps the rest', async () => {
    sendEachForMulticast.mockImplementation(
      fcmResult({
        'token-a1': 'messaging/registration-token-not-registered',
        'token-a2': 'messaging/invalid-argument',
        'token-b1': 'messaging/internal-error',
      }),
    );

    const response = await call({});

    expect((response.body as { notified: number }).notified).toBe(0);
    expect(db.docs.has('users/merchant-a/fcmTokens/token-a1')).toBe(false);
    expect(db.docs.has('users/merchant-a/fcmTokens/token-a2')).toBe(false);
    expect(db.docs.has('users/merchant-b/fcmTokens/token-b1')).toBe(true);
    expect(db.docs.has('users/other/fcmTokens/token-other')).toBe(true);
  });

  it('sends a token shared by two users once and deletes both documents when dead', async () => {
    db.docs.delete('users/merchant-b/fcmTokens/token-b1');
    db.docs.set('users/merchant-b/fcmTokens/token-a1', { platform: 'android' });
    sendEachForMulticast.mockImplementation(fcmResult({ 'token-a1': 'messaging/registration-token-not-registered' }));

    const response = await call({});

    expect(sendEachForMulticast.mock.calls[0]![0].tokens.sort()).toEqual(['token-a1', 'token-a2']);
    expect((response.body as { notified: number }).notified).toBe(1);
    expect(db.docs.has('users/merchant-a/fcmTokens/token-a1')).toBe(false);
    expect(db.docs.has('users/merchant-b/fcmTokens/token-a1')).toBe(false);
  });

  it('skips FCM when no tokens are saved', async () => {
    for (const path of [...db.docs.keys()]) if (path.includes('/fcmTokens/')) db.docs.delete(path);
    const response = await call({});
    expect(sendEachForMulticast).not.toHaveBeenCalled();
    expect((response.body as { notified: number }).notified).toBe(0);
  });

  it('still returns 200 with notified 0 when FCM fails, because the status is saved', async () => {
    sendEachForMulticast.mockRejectedValue(Object.assign(new Error('boom'), { code: 'app/invalid-credential' }));
    const response = await call({});
    expect(response.statusCode).toBe(200);
    expect((response.body as { notified: number }).notified).toBe(0);
    expect(db.docs.get(ORDER)!.status).toBe('out_for_delivery');
    expect(logs.some((line) => line.includes('app/invalid-credential'))).toBe(true);
  });
});

describe('unexpected errors', () => {
  it('a Firestore failure gets a plain 500', async () => {
    db.runTransaction = () => Promise.reject(new Error('deadline exceeded'));
    const response = await call({});
    expect(response).toMatchObject({
      statusCode: 500,
      body: { error: { code: 'INTERNAL', message: 'Something went wrong on our side. Try again shortly.' } },
    });
  });
});
