# Merchant Order Tracker

[![CI](https://github.com/Levindu-Herath/merchant-tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/Levindu-Herath/merchant-tracker/actions/workflows/ci.yml)

A Flutter app for courier merchants. Merchants sign in and see order and finance statistics. They can browse orders by status, export them to Excel, read and add remarks, follow a parcel on a map, and get a push notification the moment an order's status changes.

| Login | Dashboard | Status statistics | My Orders |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01-login.png" width="180"> | <img src="docs/screenshots/02-dashboard.png" width="180"> | <img src="docs/screenshots/03-status-statistics.png" width="180"> | <img src="docs/screenshots/04-my-orders.png" width="180"> |
| **Order list** | **Order details** | **Remarks** | **Tracking** |
| <img src="docs/screenshots/05-order-list.png" width="180"> | <img src="docs/screenshots/06-order-details.png" width="180"> | <img src="docs/screenshots/07-remarks.png" width="180"> | <img src="docs/screenshots/08-tracking.png" width="180"> |

## Try it

| | |
| --- | --- |
| Android APK and demo video | [Latest release](https://github.com/Levindu-Herath/merchant-tracker/releases/latest) (allow installs from unknown sources) |
| Merchant login | `<merchant email>` / `<password>` |
| Admin login (status changes from Postman) | Shared privately with the reviewers |
| Mock server (read API) | https://0997237e-e9e7-4d3f-8b06-0f813d6469be.mock.pstmn.io |
| Status API | `POST https://merchant-tracker-api.vercel.app/api/update-order-status` (admin token required) |

## Requirements coverage

| Requirement | Status | How |
| --- | :---: | --- |
| Loading page with logo | ✅ | Native splash plus a Flutter splash while the session restores |
| Email and password login | ✅ | Firebase Auth, Remember Me, forgot password by email |
| Dashboard: order, finance and status widgets | ✅ | Stat cards from the REST API; status counts live from Firestore |
| Orders by status | ✅ | Tile grid with live counts, filtered lists, search, paging |
| Download orders as Excel (Firestore) | ✅ | `.xlsx` built on the phone; a base64 copy and the export history are kept in Firestore |
| View and add remarks | ✅ | Live list from Firestore, add-remark sheet with tags |
| Order location tracking | ✅ | OpenStreetMap route, checkpoints, ETA; the rider's movement is simulated |
| Push notification on status change | ✅ | FCM via the status function (Android; iOS needs an APNs key) |
| Update status from Postman | ✅ | Admin collection in [`postman/`](postman) calls the Vercel function |
| Postman mock server | ✅ | Collection and examples generated from [`tools/seed/orders.json`](tools/seed) |
| Figma alignment | ✅ | Every Figma frame built; 5 extra screens in the same style ([decisions](#decisions-and-challenges)) |
| BLoC / MVVM, separation of concerns | ✅ | Feature-first layers; Cubits and Blocs as ViewModels |
| Error handling | ✅ | Typed failures, loading, empty and error states on every screen |
| Comments and tests | ✅ | Doc comments on public APIs; 509 Flutter tests and 117 server tests |

Anything not covered is listed under [Known limits](#known-limits).

## Architecture

```mermaid
flowchart LR
  subgraph App["Flutter app"]
    direction TB
    V["Pages and widgets"] --> VM["Cubits and Blocs"]
    VM --> R["Repositories"]
  end
  R -- "REST + Firebase ID token" --> Mock[("Postman mock server<br/>dashboard, orders, history, tracking")]
  R -- "sign-in, live status,<br/>remarks, exports" --> FB[("Firebase (Spark plan)<br/>Auth, Firestore, FCM")]
  V -- "map tiles" --> OSM[("OpenStreetMap")]
  Admin["Postman admin collection"] -- "POST + admin token" --> Fn["Vercel function<br/>update-order-status"]
  Fn -- "transaction + push" --> FB
```

The REST mock serves reference data. Firestore holds what changes or what the merchant writes: order status, remarks, notifications and exports. The app lays the live Firestore status over the REST rows, so counts, chips and lists update without a refresh.

| Layer | Holds | Rule |
| --- | --- | --- |
| Presentation | Pages, widgets, Cubits and Blocs | Widgets render state and call the Cubit; no Dio or Firebase in widgets |
| Domain | Entities, repository interfaces, `OrderStatus` | Pure Dart |
| Data | Dio and Firestore sources, DTOs, repository implementations | Catches every exception and returns `Result<T>` (success or a typed `Failure`) |

- **State:** each screen has a sealed state (`Loading`, `Loaded`, `Empty`, `Failure`), so the UI must handle every case. Screens use **Cubits**. **Blocs** are used only where events matter: `AuthBloc` (double-tap-safe login, session expiry from the token interceptor) and `OrderListBloc` (debounced search, paging, live status patches).
- **Dependency injection:** `get_it`, registered in `core/di/injection.dart`; screen Cubits are factories.
- **Navigation:** `go_router` with an auth guard; a notification tap opens `/orders/:id` even from a cold start.

### How a status change reaches the merchant

```mermaid
sequenceDiagram
  participant A as Admin (Postman)
  participant F as Vercel function
  participant DB as Firestore
  participant M as FCM
  participant P as Merchant app
  A->>F: POST update-order-status (Bearer admin token)
  F->>F: verify token, role = admin, validate body
  F->>DB: transaction: check transition, update status, add event and notification
  F->>M: send to the merchant's device tokens
  M-->>P: push "Order CF0003111 updated"
  DB-->>P: live update: chip, counts, history
  F-->>A: 200 { from, to, notified }
```

Orders only move forward, and three statuses are final. Any other move is refused with `409`:

<img src="docs/images/order-status-transitions.webp" width="640" alt="Order status transitions">

### Project structure

```
lib/
  app/            router, theme, root widget
  core/           DI, network (Dio + interceptors), errors, services, shared widgets
  features/
    auth/  dashboard/  orders/  remarks/  tracking/  notifications/
      data/  domain/  presentation/
server/           Vercel function (TypeScript, Node 22) + tests
tools/seed/       demo data, Firestore seed script, Postman collection builder
postman/          mock API collection, admin collection
firestore.rules   security rules
```

## Security

| Threat | Handled by |
| --- | --- |
| A merchant reading another merchant's data | Firestore rules keyed on the token's `merchantId` claim and the user's `uid` |
| Anyone changing a status or faking a push | The function requires a verified ID token with `role = admin`, validates the body and checks the transition |
| Forged remarks or exports | Rules: create only, exact fields and types, author must be the caller with their own profile name, server timestamp |
| Stolen or expired session | Firebase ID tokens (1-hour JWTs); the interceptor refreshes once on 401, then signs out |
| Finding out which emails have accounts | One generic login error, a neutral reset message, Firebase email enumeration protection |
| Password guessing | Firebase Auth throttling, with a clear "too many attempts" message |
| Secrets in the repo | Service-account key only in a Vercel environment variable; env files and keys gitignored |
| Traffic sniffing | HTTPS only (`cleartextTrafficPermitted="false"`) |
| Personal data on the lock screen | Push payload holds the order ID and status only |
| Reverse engineering, backups | R8 shrinking, `--obfuscate`, silent logger in release, `allowBackup="false"` |

`google-services.json` and `firebase_options.dart` are committed on purpose. Firebase client config is not a secret; access is controlled by the rules and the API key restrictions.

## Decisions and challenges

| Challenge | Decision |
| --- | --- |
| Firebase Blaze needed a $30 prepayment | Stayed on the free Spark plan: a Vercel function instead of Cloud Functions, and the Excel copy stored as base64 in Firestore instead of Cloud Storage |
| Google Maps needs billing | OpenStreetMap through `flutter_map`, with attribution and a user agent as its tile policy asks |
| `firebase-admin` 14 crashed on Vercel (ESM-only `jose`) | Pinned the function to Node 22 |
| Static mock vs live statuses | Lists reconcile with Firestore: moved orders are added or dropped, and counts come from Firestore |
| Starting offline logged the merchant out | Restore uses the cached token claims and profile; with no cache, an offline screen with Retry |
| No sign-up in the Figma | Courier admins create merchant accounts, so there is no sign-up screen |
| Figma issues | Fixed typos ("Frogot", "Powerd"), a wrapping count, mismatched icons and invoice statuses shown as order statuses |
| Screens missing from the Figma | Splash, tracking, notifications, exports and add remark, designed in the same style |

## Testing and CI

- **509 Flutter tests:** bloc tests for every Cubit and Bloc, unit tests (repositories, DTO parsing, error mapping, interceptors, formatters, route helpers, Excel builder) and widget tests.
- **117 server tests (Vitest):** the transition table, body validation, and the function against a fake Firestore.
- **GitHub Actions** on every push and pull request: format, analyze, test with coverage, release APK build, server tests and lint.

```bash
flutter test
cd server && npm test
```

<details>
<summary><b>Setup</b></summary>

**Run the app against the live backend**

Needs Flutter 3.47.7. The committed Firebase config and the public mock are enough.

```bash
cp env/example.json env/dev.json
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

**Run your own backend**

1. Create a Firebase project (Spark), enable Email/Password auth and Firestore, then run `flutterfire configure --platforms=android`.
2. Deploy the rules: `firebase deploy --only firestore:rules,firestore:indexes`.
3. Seed accounts, claims and orders: see [`tools/seed/README.md`](tools/seed/README.md) (`npm run seed`).
4. Postman: import `postman/merchant-api.postman_collection.json`, create a **public** mock server from it, and put its URL in `env/dev.json`.
5. Deploy the function from `server/` with `vercel deploy --prod`, after setting `FIREBASE_SERVICE_ACCOUNT` (the base64 service-account JSON) on Node 22. See [`server/README.md`](server/README.md).
6. Import `postman/admin-ops.postman_collection.json`, set the variables' **current values**, run **Admin sign-in**, then **Update order status**.

</details>

## Known limits

- iOS is kept buildable but was not built or tested (no Mac, no APNs key), so push is verified on Android only.
- The rider's position on the map is simulated; the route and checkpoints come from the API.
- The mock is static: list contents come from the seed data plus live Firestore statuses.
- The release APK is signed with the debug key.
- Firestore's offline cache is not cleared on logout.
- 403 and 404 error views offer Retry where Back would fit better (order details already shows Back for 404).
- There are no emulator tests for the Firestore rules yet.
- Public OpenStreetMap tiles suit a demo; production would use a tile provider.

## What I would do next

- Firestore rules tests on the emulator (spoofed author, extra fields, cross-merchant reads).
- A release signing key and App Check once the app ships through the Play Store.
- Move action results (export open and share, mark as read) into Cubit state, shown from `BlocListener`.
- One shared `AppCard` and back header; let the router pass the remarks tab into the activity page.
- Clear the Firestore cache on logout, and use Back instead of Retry for 403 and 404.
