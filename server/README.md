# Status function (`server/`)

One Vercel serverless function: `POST /api/update-order-status`. It is the
only thing that changes an order's status. It checks the caller is an admin,
checks the move is allowed, writes the change, an event and the merchant's
notifications in one Firestore transaction, then sends a push.

It is its own Vercel project, separate from the Flutter app: TypeScript,
ES modules, Node 22.x (`engines` in package.json; firebase-admin 14 and Vitest 5 need 22).

## Files

| Path | What it does |
| --- | --- |
| `api/update-order-status.ts` | The HTTP handler: method, auth, body, status codes |
| `lib/update-order.ts` | The transaction and the FCM push |
| `lib/status.ts` | The 13 status codes, labels and allowed moves (same as the app) |
| `lib/validate.ts` | Body validation |
| `lib/firebase-admin.ts` | Initialises firebase-admin once from `FIREBASE_SERVICE_ACCOUNT` |
| `lib/errors.ts`, `lib/log.ts` | Error envelope and log lines |
| `test/` | Vitest: status table, body validation, handler with an in-memory Firestore |

## Request

```http
POST /api/update-order-status
Authorization: Bearer <Firebase ID token of an account with role == "admin">
Content-Type: application/json

{ "orderId": "CF0003034", "status": "out_for_delivery", "note": "With the rider." }
```

- `orderId`: `CF` and seven digits.
- `status`: one of the 13 codes in `lib/status.ts`.
- `note`: optional string, at most 200 characters. Stored trimmed; `""` when left out.
- Any other field is refused, so a typo such as `notes` doesn't get silently ignored.

`200 { "orderId": "CF0003034", "from": "received_destination_warehouse", "to": "out_for_delivery", "notified": 2 }`

`notified` is the number of devices FCM accepted the push for. A push failure
does not undo the change: the status is saved and the app sees it through
Firestore, so the response is still 200 with a lower count.

Every error uses `{ "error": { "code": "...", "message": "..." } }`:

| Status | Code | When |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | Body is not JSON, or fails validation |
| 401 | `UNAUTHENTICATED` | No Bearer token, or it is invalid or expired |
| 403 | `FORBIDDEN` | Token has no `role: "admin"` claim |
| 404 | `ORDER_NOT_FOUND` | No `orders/{orderId}` document |
| 405 | `METHOD_NOT_ALLOWED` | Anything but POST (with `Allow: POST`) |
| 409 | `INVALID_TRANSITION` | The move is not in the allowed-transitions table |
| 500 | `INTERNAL` | Anything else, including a missing or bad service account |

## What it writes

In one transaction:

- `orders/{orderId}`: `status`, `updatedAt` (server time), `updatedBy` (admin uid).
- `orders/{orderId}/events/{auto}`: `fromStatus`, `toStatus`, `note`, `actorName: "Demo Admin"`, `actorRole: "Super Admin"`, `createdAt`.
- `users/{uid}/notifications/{auto}` for every user whose `merchantId` matches the order's: `orderId`, `title`, `body`, `toStatus`, `read: false`, `createdAt`.

After the commit it reads those users' `fcmTokens` and sends one multicast
(in chunks of 500, FCM's limit): title `Order CF0003034 updated`, body the
status label, data `{ type: "order_status", orderId, status }`, Android high
priority on channel `order_updates`, APNs sound `default`. There's no customer data
in the payload. Token documents that FCM reports as
`registration-token-not-registered`, `invalid-registration-token` or
`invalid-argument` are deleted.

Logs hold order IDs, counts and error codes only: never an ID token, an FCM
token or the service account.

## Local checks

```sh
cd server
npm ci
npm run lint   # tsc --noEmit, strict
npm test       # vitest run
```

The tests need no Firebase project and no network.

## Deploy

1. **Install and sign in** (once):

   ```sh
   npm i -g vercel
   vercel login
   ```

2. **Link the folder as its own project.** Run it from `server/`, so Vercel
   treats `server/` as the project root and deploys only this folder:

   ```sh
   cd server
   vercel link        # create a new project, e.g. merchant-tracker-status
   ```

   If you import the GitHub repo in the Vercel dashboard instead, set
   **Root Directory** to `server`.

3. **Add the service account as an environment variable.** The value is
   the service-account JSON, base64-encoded on one line. Keep the key file
   outside the repo, for example in `C:\secrets\`, and never commit it.

   PowerShell:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes('C:\secrets\merchant-tracker-sa.json')) | vercel env add FIREBASE_SERVICE_ACCOUNT production
   ```

   macOS or Linux:

   ```sh
   base64 < ~/secrets/merchant-tracker-sa.json | tr -d '\n' | vercel env add FIREBASE_SERVICE_ACCOUNT production
   ```

   Mark it **Sensitive** in the dashboard (Settings → Environment Variables),
   so it can't be read back.

4. **Deploy:**

   ```sh
   vercel deploy --prod
   ```

   The function is then at
   `https://<project>.vercel.app/api/update-order-status`.

5. **Try it.** Get an admin ID token by signing in as the seeded admin
   through the Firebase Auth REST API. Use the web API key from the Firebase
   console and the admin credentials from `tools/seed/.env`. The token lasts
   one hour.

   ```sh
   curl -s "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=<WEB_API_KEY>" \
     -H "Content-Type: application/json" \
     -d '{"email":"<admin email>","password":"<admin password>","returnSecureToken":true}'
   # copy "idToken" from the response

   curl -i -X POST "https://<project>.vercel.app/api/update-order-status" \
     -H "Authorization: Bearer <idToken>" \
     -H "Content-Type: application/json" \
     -d '{"orderId":"CF0003034","status":"out_for_delivery","note":"With the rider."}'
   ```

   A GET to the same URL should return 405, and a request without the
   header should return 401.

## Changing the status list

`lib/status.ts`, the app's `lib/features/orders/domain/order_status.dart` and
the table in the architecture doc must stay in step. `test/status.test.ts`
spells out the table row by row, so a change to `lib/status.ts` alone fails
the tests.
