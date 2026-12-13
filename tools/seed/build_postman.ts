/**
 * Builds postman/merchant-api.postman_collection.json (Collection v2.1) from
 * orders.json, so every number the mock serves matches the seeded data.
 *
 *   npm run postman
 *
 * Output is deterministic: rerunning on the same orders.json gives the same file.
 */
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

// ---------------------------------------------------------------------------
// Seed file shape (only the fields used here)

interface SeedEvent {
  status: string;
  note: string;
  actorName: string;
  actorRole: string;
  createdAt: string;
}

interface SeedInvoice {
  status: string;
  amountCents: number;
  actorName: string;
  actorRole: string;
  createdAt: string;
}

interface SeedOrder {
  id: string;
  status: string;
  createdAt: string;
  codCents: number;
  deliveryChargeCents: number;
  weightKg: number;
  merchant: {
    name: string;
    code: string;
    pickupAddress: string;
    originCity: string;
    originWarehouse: string;
  };
  customer: {
    name: string;
    city: string;
    email: string;
    phone: string;
    destinationCity: string;
    destinationWarehouse: string;
  };
  history: SeedEvent[];
  invoices: SeedInvoice[];
  tracking: Record<string, unknown> | null;
}

interface SeedFile {
  orders: SeedOrder[];
}

// ---------------------------------------------------------------------------
// Constants

/** The 13 order statuses, in lifecycle order (same list as the app and server). */
const STATUSES = [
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

const PAGE_LIMIT = 20;
const MISSING_ORDER_ID = 'CF0009999';
const EMPTY_SEARCH = 'no-match';

const here = dirname(fileURLToPath(import.meta.url));
const seedPath = join(here, 'orders.json');
const outPath = join(here, '..', '..', 'postman', 'merchant-api.postman_collection.json');

// ---------------------------------------------------------------------------
// Postman v2.1 types and builders

interface PmHeader {
  key: string;
  value: string;
  description?: string;
  disabled?: boolean;
}

interface PmQuery {
  key: string;
  value: string;
}

interface PmUrl {
  raw: string;
  host: string[];
  path: string[];
  query?: PmQuery[];
  variable?: { key: string; value: string; description?: string }[];
}

interface PmRequest {
  method: 'GET';
  header: PmHeader[];
  url: PmUrl;
  description?: string;
}

interface PmResponse {
  name: string;
  originalRequest: PmRequest;
  status: string;
  code: number;
  _postman_previewlanguage: 'json';
  header: PmHeader[];
  body: string;
}

interface PmItem {
  name: string;
  request: PmRequest;
  response: PmResponse[];
}

interface PmFolder {
  name: string;
  description?: string;
  item: PmItem[];
}

const STATUS_TEXT: Record<number, string> = {
  200: 'OK',
  401: 'Unauthorized',
  404: 'Not Found',
  500: 'Internal Server Error',
};

/** Builds a URL object. Path segments starting with ':' become path variables. */
function url(segments: string[], query: PmQuery[] = []): PmUrl {
  const path = ['v1', ...segments];
  const qs = query.length ? '?' + query.map((q) => `${q.key}=${q.value}`).join('&') : '';
  const u: PmUrl = {
    raw: `{{baseUrl}}/${path.join('/')}${qs}`,
    host: ['{{baseUrl}}'],
    path,
  };
  if (query.length) u.query = query;
  return u;
}

/** A plain GET request. [mockHeaders] are the headers that pick an error example. */
function get(u: PmUrl, mockHeaders: PmHeader[] = []): PmRequest {
  return { method: 'GET', header: mockHeaders, url: u };
}

/** A saved example. */
function example(name: string, request: PmRequest, code: number, body: unknown): PmResponse {
  return {
    name,
    originalRequest: request,
    status: STATUS_TEXT[code] ?? 'OK',
    code,
    _postman_previewlanguage: 'json',
    header: [{ key: 'Content-Type', value: 'application/json' }],
    body: JSON.stringify(body, null, 2),
  };
}

/** Header that makes the mock return the example with this status code. */
const codeHeader = (code: number): PmHeader => ({ key: 'x-mock-response-code', value: String(code) });

/** Header that makes the mock return the example with this name. */
const nameHeader = (name: string): PmHeader => ({ key: 'x-mock-response-name', value: name });

const errorBody = (code: string, message: string) => ({ error: { code, message } });

const UNAUTHORIZED = errorBody('UNAUTHORIZED', 'Missing or expired ID token.');
const SERVER_ERROR = errorBody('INTERNAL_ERROR', 'Something went wrong. Try again shortly.');

// ---------------------------------------------------------------------------
// Mapping seed data to the API contract

const byNewest = <T extends { createdAt: string }>(a: T, b: T) => b.createdAt.localeCompare(a.createdAt);

/** The invoice's current status: the newest entry in its timeline. */
const currentInvoice = (o: SeedOrder): SeedInvoice | undefined => [...o.invoices].sort(byNewest)[0];

const toOrderSummary = (o: SeedOrder) => ({
  id: o.id,
  status: o.status,
  customerName: o.customer.name,
  destinationCity: o.customer.destinationCity,
  codCents: o.codCents,
  createdAt: o.createdAt,
});

const toOrder = (o: SeedOrder) => ({
  id: o.id,
  status: o.status,
  codCents: o.codCents,
  deliveryChargeCents: o.deliveryChargeCents,
  weightKg: o.weightKg,
  createdAt: o.createdAt,
  merchant: { ...o.merchant },
  customer: {
    name: o.customer.name,
    city: o.customer.city,
    email: o.customer.email,
    phone: o.customer.phone,
    destinationCity: o.customer.destinationCity,
    destinationWarehouse: o.customer.destinationWarehouse,
  },
});

const toEvent = (e: SeedEvent) => ({
  status: e.status,
  note: e.note,
  actorName: e.actorName,
  actorRole: e.actorRole,
  createdAt: e.createdAt,
});

const toInvoice = (i: SeedInvoice) => ({
  status: i.status,
  amountCents: i.amountCents,
  actorName: i.actorName,
  actorRole: i.actorRole,
  createdAt: i.createdAt,
});

const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0);

/** Dashboard totals. Invoice sums use each order's current invoice status. */
function dashboardSummary(orders: SeedOrder[]) {
  const invoices = orders.map(currentInvoice).filter((i): i is SeedInvoice => !!i);
  const invoiceSum = (status: string) => sum(invoices.filter((i) => i.status === status).map((i) => i.amountCents));
  return {
    ordersCount: orders.length,
    totalDeliveryChargeCents: sum(orders.map((o) => o.deliveryChargeCents)),
    invoiceValueCents: sum(invoices.map((i) => i.amountCents)),
    pendingInvoiceCents: invoiceSum('pending'),
    paidInvoiceCents: invoiceSum('paid'),
    approvedInvoiceCents: invoiceSum('approved'),
  };
}

/** One row per status, all 13 included even at zero. Ratio is count / total, 4 decimals. */
function statusSummary(orders: SeedOrder[]) {
  return STATUSES.map((status) => {
    const matching = orders.filter((o) => o.status === status);
    return {
      status,
      count: matching.length,
      deliveryChargeCents: sum(matching.map((o) => o.deliveryChargeCents)),
      ratio: orders.length ? Math.round((matching.length / orders.length) * 10000) / 10000 : 0,
    };
  });
}

/** A page of order summaries in the list envelope. */
function page(orders: SeedOrder[], pageNo: number) {
  const start = (pageNo - 1) * PAGE_LIMIT;
  const slice = orders.slice(start, start + PAGE_LIMIT);
  return {
    data: slice.map(toOrderSummary),
    meta: { page: pageNo, limit: PAGE_LIMIT, total: orders.length, hasMore: start + slice.length < orders.length },
  };
}

// ---------------------------------------------------------------------------
// Collection

function build(seed: SeedFile) {
  const orders = [...seed.orders].sort(byNewest);
  const missingIdCheck = orders.find((o) => o.id === MISSING_ORDER_ID);
  if (missingIdCheck) throw new Error(`${MISSING_ORDER_ID} exists in orders.json; pick another id for the 404 example.`);

  // Dashboard summary: 200, 401, 500
  const dashUrl = url(['dashboard', 'summary']);
  const dashboardItem: PmItem = {
    name: 'Dashboard summary',
    request: get(dashUrl),
    response: [
      example('200 - summary', get(dashUrl), 200, { data: dashboardSummary(orders) }),
      example('401 - unauthorized', get(dashUrl, [codeHeader(401)]), 401, UNAUTHORIZED),
      example('500 - server error', get(dashUrl, [codeHeader(500)]), 500, SERVER_ERROR),
    ],
  };

  const statusUrl = url(['orders', 'status-summary']);
  const statusItem: PmItem = {
    name: 'Status summary',
    request: get(statusUrl),
    response: [example('200 - status summary', get(statusUrl), 200, { data: statusSummary(orders) })],
  };

  // Orders list: every page of `all`, page 1 of each status, empty, 401, 500
  const listQuery = (status: string, pageNo: number, extra: PmQuery[] = []) => [
    { key: 'status', value: status },
    { key: 'page', value: String(pageNo) },
    { key: 'limit', value: String(PAGE_LIMIT) },
    ...extra,
  ];
  const listUrl = (status: string, pageNo = 1, extra: PmQuery[] = []) => url(['orders'], listQuery(status, pageNo, extra));

  const listExamples: PmResponse[] = [];
  const allPages = Math.max(1, Math.ceil(orders.length / PAGE_LIMIT));
  for (let p = 1; p <= allPages; p++) {
    listExamples.push(example(`200 - all, page ${p}`, get(listUrl('all', p)), 200, page(orders, p)));
  }
  for (const status of STATUSES) {
    const matching = orders.filter((o) => o.status === status);
    const pages = Math.max(1, Math.ceil(matching.length / PAGE_LIMIT));
    for (let p = 1; p <= pages; p++) {
      const name = pages > 1 ? `200 - ${status}, page ${p}` : `200 - ${status}`;
      listExamples.push(example(name, get(listUrl(status, p)), 200, page(matching, p)));
    }
  }
  const emptyName = '200 - empty list';
  listExamples.push(
    example(
      emptyName,
      get(listUrl('all', 1, [{ key: 'search', value: EMPTY_SEARCH }]), [nameHeader(emptyName)]),
      200,
      { data: [], meta: { page: 1, limit: PAGE_LIMIT, total: 0, hasMore: false } },
    ),
    example('401 - unauthorized', get(listUrl('all'), [codeHeader(401)]), 401, UNAUTHORIZED),
    example('500 - server error', get(listUrl('all'), [codeHeader(500)]), 500, SERVER_ERROR),
  );

  const listItem: PmItem = { name: 'Orders list', request: get(listUrl('all')), response: listExamples };

  // Per-order endpoints
  const idVar = (id: string) => [{ key: 'id', value: id, description: 'Order ID, e.g. CF0003034' }];
  const templ = (suffix: string[]): PmRequest => {
    const r = get(url(['orders', ':id', ...suffix]));
    r.url.variable = idVar(orders[0]?.id ?? 'CF0003034');
    return r;
  };
  const concrete = (id: string, suffix: string[] = []) => url(['orders', id, ...suffix]);

  const detailsItem: PmItem = {
    name: 'Order details',
    request: templ([]),
    response: [
      ...orders.map((o) => example(`200 - ${o.id}`, get(concrete(o.id)), 200, { data: toOrder(o) })),
      example(
        `404 - ${MISSING_ORDER_ID}`,
        get(concrete(MISSING_ORDER_ID)),
        404,
        errorBody('ORDER_NOT_FOUND', `Order ${MISSING_ORDER_ID} was not found.`),
      ),
    ],
  };

  const historyItem: PmItem = {
    name: 'Order history',
    request: templ(['history']),
    response: orders.map((o) =>
      example(`200 - ${o.id}`, get(concrete(o.id, ['history'])), 200, {
        data: [...o.history].sort(byNewest).map(toEvent),
      }),
    ),
  };

  const invoicesItem: PmItem = {
    name: 'Order invoices',
    request: templ(['invoices']),
    response: orders.map((o) =>
      example(`200 - ${o.id}`, get(concrete(o.id, ['invoices'])), 200, {
        data: [...o.invoices].sort(byNewest).map(toInvoice),
      }),
    ),
  };

  const trackingItem: PmItem = {
    name: 'Order tracking',
    request: templ(['tracking']),
    response: orders.map((o) =>
      o.tracking
        ? example(`200 - ${o.id}`, get(concrete(o.id, ['tracking'])), 200, { data: o.tracking })
        : example(
            `404 - ${o.id} (not picked up)`,
            get(concrete(o.id, ['tracking'])),
            404,
            errorBody('TRACKING_NOT_AVAILABLE', `Tracking for ${o.id} starts once it is picked up.`),
          ),
    ),
  };

  const description = [
    'Read API for the Merchant Tracker app, served by a Postman Mock Server.',
    'Generated by tools/seed/build_postman.ts from tools/seed/orders.json: do not edit by hand.',
    '',
    'Set {{baseUrl}} to the mock URL. Every request sends `Authorization: Bearer <Firebase ID token>`;',
    'the mock cannot verify it, so access is enforced by Firestore rules and the status function.',
    '',
    'Error and empty examples are picked with headers:',
    '- `x-mock-response-code: 401` or `500` on Dashboard summary and Orders list',
    `- \`x-mock-response-name: ${emptyName}\` on Orders list`,
    `- Order details for ${MISSING_ORDER_ID} returns 404`,
    '- Tracking for an order not yet picked up returns 404',
  ].join('\n');

  const folders: PmFolder[] = [
    { name: 'Dashboard', item: [dashboardItem, statusItem] },
    { name: 'Orders', item: [listItem, detailsItem, historyItem, invoicesItem, trackingItem] },
  ];

  return {
    info: {
      name: 'Merchant Tracker API',
      description,
      schema: 'https://schema.getpostman.com/json/collection/v2.1.0/collection.json',
    },
    auth: { type: 'bearer', bearer: [{ key: 'token', value: '{{idToken}}', type: 'string' }] },
    variable: [
      { key: 'baseUrl', value: 'https://<id>.mock.pstmn.io', type: 'string' },
      { key: 'idToken', value: '', type: 'string' },
    ],
    item: folders,
  };
}

// ---------------------------------------------------------------------------

const seed = JSON.parse(readFileSync(seedPath, 'utf8')) as SeedFile;
const collection = build(seed);
mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, JSON.stringify(collection, null, 2) + '\n');

const exampleCount = collection.item.flatMap((f) => f.item).reduce((n, i) => n + i.response.length, 0);
console.log(`Wrote ${outPath}`);
console.log(`${seed.orders.length} orders, ${exampleCount} saved examples.`);
