# Merchant order tracker: architecture

Dec 12, 2026 · Levindu

## Overview

A Flutter app (Android first, iOS kept buildable) that lets a courier merchant log in, see order and finance statistics, browse orders by status, export them to Excel, read and add remarks, track an order on a map, and get a push notification when an order's status changes. It is the Parallax Technologies Mobile App Developer take-home, based on their Curfox merchant product, and is due **Monday 14 Dec 2026, 5:00 pm** (submit by 3:30 pm).

| Decision | Choice | Why |
| --- | --- | --- |
| Platform | Android built and demoed; iOS kept buildable (same code and iOS settings, not built) | Demo runs on Android; building iOS needs a Mac, and iOS push needs a paid Apple account |
| Pattern | MVVM, feature-first, data / domain / presentation layers | Brief asks for BLoC, MVC or MVVM with separated logic |
| State management | `flutter_bloc`: Cubits for screens, full Blocs for Auth and the order list | Matches the brief's "Bloc" keyword; Blocs only where events add value |
| Dependency injection | `get_it` | Familiar, simple, test-friendly |
| Read API | Postman Mock Server | Brief requires a mock backend linked in the README |
| Login | Firebase Authentication, email and password, no sign-up | Real JWT sessions; courier admins create merchant accounts |
| Live data | Firestore: order status, remarks, notifications, exports | Real-time updates and enforceable security rules |
| Status updates and push | Vercel serverless function called from Postman, sends FCM | Admin-only, validated, sends the push |
| Excel | Built on device, stored in Firestore as base64 | Matches the brief's "use Firestore" exactly; no paid Storage |
| Map | `flutter_map` with OpenStreetMap tiles | No API key or billing |
| Firebase plan | Spark (free), no card; Vercel Hobby (free) for the one server function | Blaze asks for a $30 prepayment here; nothing in this design needs it |
| Docker | Not used | Adds nothing to an Android app; GitHub Actions CI instead |

## System architecture

![System architecture: app, REST mock, Firebase, Vercel function, map tiles](images/system-architecture.png)

Reads go to the Postman mock with the merchant's Firebase ID token. Live status, remarks, notifications and Excel copies go through Firebase. Only the admin collection can change a status, through the status function on Vercel, which writes Firestore and sends the push.

## Tech stack and packages

Use the latest stable Flutter and the latest stable version of each package; pin them in `pubspec.lock` and commit it.

| Area | Package | Used for |
| --- | --- | --- |
| State | `flutter_bloc`, `bloc_concurrency`, `equatable` | Cubits, Blocs, `droppable` / `restartable` transformers, value equality for states |
| DI | `get_it` | Service locator registered in `core/di/injection.dart` |
| Routing | `go_router` | Declarative routes, auth redirect, deep links from notifications |
| Network | `dio` | REST client with auth, logging (debug only) and error interceptors |
| Models | `json_annotation`, `json_serializable`, `build_runner` | JSON mapping for API models |
| Firebase (Spark plan) | `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging` | Auth, live data and Excel storage, push |
| Notifications | `flutter_local_notifications` | Show pushes while the app is in the foreground |
| Excel | `excel`, `path_provider`, `share_plus`, `open_filex` | Build the .xlsx, save it, share or open it |
| Map | `flutter_map`, `latlong2` | OpenStreetMap tiles, route polyline, markers |
| UI | `shimmer`, `intl`, `flutter_svg`, `flutter_native_splash` | Loading skeletons, LKR and date formats, icons, native splash |
| Storage | `shared_preferences`, `flutter_secure_storage` | Remember Me flag; anything sensitive |
| Testing | `bloc_test`, `mocktail` | Bloc/Cubit tests, mocks for repositories and Dio |
| Server | Node 20+, TypeScript, `firebase-admin`, Vercel Hobby (free) | `update-order-status` serverless function and the seed script |
| Server tests | Vitest, `@firebase/rules-unit-testing`, Firebase Emulator Suite | Status rules tests; Firestore rules tests (stretch) |

Fonts: bundle the Figma font files as assets rather than fetching them at runtime, so the app works offline and starts fast.

## App architecture

Each feature has three layers. Dependencies point inward only: presentation knows domain, data implements domain, and domain knows nothing about Flutter, Dio or Firebase.

| Layer | MVVM role | Holds | Rules |
| --- | --- | --- | --- |
| Presentation | View + ViewModel | Pages, widgets, Cubits/Blocs, states | Widgets only render state and call Cubit methods or add Bloc events. No Dio, Firebase or business rules in widgets. |
| Domain | Model (contracts) | Entities, repository interfaces, `OrderStatus` and its transition rules | Pure Dart. Repositories return `Result<T>` (success or `Failure`), never throw. |
| Data | Model (implementation) | API and Firestore data sources, DTOs, mappers, repository implementations | Catches every exception and maps it to a `Failure`. DTOs never leave this layer. |

No separate use-case classes. For this app they would be one-line pass-throughs to a repository; say so in the README as a deliberate choice.

### Bloc or Cubit

- **Cubit** (a method call becomes `emit`) for screens that load data and show it: Dashboard, Status statistics, Order summary grid, Order details, Order history, Invoice history, Remarks, Tracking, Notifications, Export.
- **Bloc** (an event becomes a handler that emits) where events matter:
  - `AuthBloc`: app-wide session. Events `AuthStarted`, `LoginRequested` (with `droppable()` so a double tap sends one request), `LogoutRequested`, `SessionExpired` (added by the Dio interceptor when a refresh fails).
  - `OrderListBloc`: `OrderListStarted`, `OrderListRefreshed`, `OrderListNextPageRequested` (`droppable()`), `OrderSearchChanged` (debounced with `restartable()`), `OrderStatusPatched` (from the live Firestore stream).
- Every screen state is a Dart 3 `sealed` class: `Initial`, `Loading`, `Loaded`, `Empty`, `Failure`. The `switch` in the UI must cover all of them, so an error state cannot be forgotten.

### Dependency injection

`core/di/injection.dart` registers everything with `get_it` at startup:

- `registerLazySingleton`: `Dio`, `FirebaseAuth`, `FirebaseFirestore`, `FirebaseMessaging`, data sources, repositories, `NotificationService`, `AuthBloc`.
- `registerFactory`: every screen Cubit and `OrderListBloc`, so each screen gets a fresh instance through `BlocProvider(create: (_) => getIt<DashboardCubit>())`.
- Tests swap registrations for mocks with `getIt.reset()` and re-register.

### Routing

`go_router` with a `redirect` that reads `AuthBloc` state (a stream adapter as `refreshListenable`):

- Unknown session: stay on `/splash`. Signed out: `/login` or `/forgot-password` only. Signed in: anything except those.
- Routes: `/splash`, `/login`, `/forgot-password`, `/dashboard`, `/dashboard/status`, `/orders`, `/orders/status/:status`, `/orders/:id`, `/orders/:id/activity` (tabs: history, invoices, remarks), `/orders/:id/track`, `/notifications`, `/exports`.
- A notification tap opens `/orders/:id` through the same router, from foreground, background and terminated states.
- Navigation drawer (the Figma hamburger): Dashboard, My Orders, Notifications, Exports, Log out.

### Platforms

Android is built, tested and demoed. iOS is kept buildable: the same Dart code, only packages that support both platforms, and every platform setting done for `ios/` alongside `android/`. It is not built for the submission, because building needs a Mac and iOS push needs an APNs key from a paid Apple Developer account.

- Android: `minSdk = 23`, `POST_NOTIFICATIONS` permission, network security config with cleartext off, R8 in release.
- iOS: deployment target at the minimum the Firebase packages require; Push Notifications and Background Modes (Remote notifications) in `Runner.entitlements` and `Info.plist`; `DarwinInitializationSettings` for local notifications; bundle ID `com.levindu.merchantTracker`.
- Firebase for iOS is added later on a Mac with `flutterfire configure --platforms=android,ios`. Until then the generated `DefaultFirebaseOptions.currentPlatform` throws on iOS, so `bootstrap.dart` catches it and shows a clear "iOS is not configured yet" screen instead of crashing.
- No Android-only code: no platform channels, and no `Platform.isAndroid` checks in app logic.

## Folder structure

One repository holds the app, the backend and the Postman files, so reviewers clone one thing.

```
merchant_tracker/
├─ lib/
│  ├─ main.dart                  # runZonedGuarded → bootstrap()
│  ├─ bootstrap.dart             # Firebase init, DI, error hooks, runApp
│  ├─ firebase_options.dart      # generated by flutterfire configure
│  ├─ app/
│  │  ├─ app.dart                # MaterialApp.router, BlocProvider<AuthBloc>
│  │  ├─ router.dart             # go_router + auth redirect
│  │  └─ theme/                  # colors.dart, text_styles.dart, app_theme.dart, status_colors.dart
│  ├─ core/
│  │  ├─ config/env.dart         # values from --dart-define-from-file
│  │  ├─ di/injection.dart       # get_it registrations
│  │  ├─ error/                  # failures.dart, exceptions.dart, result.dart
│  │  ├─ network/                # dio_client.dart, auth_interceptor.dart, error_interceptor.dart
│  │  ├─ services/               # notification_service.dart, file_service.dart, remember_me_store.dart
│  │  ├─ utils/                  # formatters.dart (3.1k, LKR), validators.dart, date_utils.dart
│  │  └─ widgets/                # stat_card, status_chip, timeline_tile, app_error_view, empty_view, shimmer_list, app_drawer
│  └─ features/
│     ├─ auth/
│     │  ├─ data/                # auth_remote_data_source.dart, auth_repository_impl.dart, merchant_profile_dto.dart
│     │  ├─ domain/              # merchant_user.dart, auth_repository.dart
│     │  └─ presentation/        # bloc/auth_bloc.dart, cubit/forgot_password_cubit.dart, pages/splash_page.dart, login_page.dart, forgot_password_page.dart
│     ├─ dashboard/              # dashboard summary + status statistics
│     ├─ orders/                 # summary grid, list, details, activity tabs, export
│     ├─ remarks/                # remarks stream + add remark
│     ├─ tracking/               # map screen
│     └─ notifications/          # inbox + FCM token registration
├─ test/                         # mirrors lib/: unit, bloc and widget tests
├─ server/                       # deployed to Vercel (free Hobby plan)
│  ├─ api/update-order-status.ts # POST endpoint: verify admin, check transition, write, push
│  ├─ lib/status.ts              # transition rules (same table as the app)
│  ├─ lib/firebase-admin.ts      # Admin SDK from the FIREBASE_SERVICE_ACCOUNT env var
│  └─ test/                      # status rules tests, Firestore rules tests
├─ tools/seed/
│  ├─ orders.json                # the ONE dataset
│  ├─ seed_firestore.ts          # users, claims, orders, remarks
│  └─ build_postman.ts           # writes the Postman collection examples from orders.json
├─ postman/                      # merchant-api.postman_collection.json, admin-ops.postman_collection.json, environment
├─ firestore.rules · firestore.indexes.json · firebase.json
├─ env/example.json              # copy to env/dev.json (gitignored)
├─ docs/                         # images/, screenshots/, demo.gif are committed; architecture.md and design/ are local only
├─ .github/workflows/ci.yml
├─ CLAUDE.md                     # local only (gitignored)
└─ README.md
```

Every feature folder has the same `data / domain / presentation` split as `auth/`.

## Screens and their state holders

Fourteen screens: nine follow the Figma, five are designed here in the same visual language (marked *new*).

| Screen | Figma | State holder | Data from | Notes |
| --- | --- | --- | --- | --- |
| Splash | *new* | `AuthBloc` | Firebase Auth, Remember Me flag | Native splash, then the logo while the session restores. Shows the merchant's logo when a session is remembered. |
| Login | Login 12 | `AuthBloc` | Firebase Auth, `users/{uid}` | Email and password validation, show/hide password, Remember Me, generic error text, lockout message. |
| Forgot password | Forgot password card | `ForgotPasswordCubit` | Firebase Auth reset email | Always shows "If an account exists, we sent a link" so emails cannot be probed. |
| Dashboard | Dashboard 4 | `DashboardCubit` | `GET /dashboard/summary` | Orders and finance cards, pull to refresh, Status Statistics card links on. |
| Status statistics | Dashboard 6 | `StatusStatsCubit` | `GET /orders/status-summary` + live counts | Expandable rows: order count, delivery charge, ratio. "See more" reveals the rest. |
| My Orders grid | Merchant Orders 8 | `OrderSummaryCubit` | Live counts from Firestore `orders` | Eight tiles; counts change live when a status changes. |
| Order list | Merchant Orders 3 | `OrderListBloc` | `GET /orders?status=` + Firestore status | Status chips, ⋮ menu (details, activity, track), export button, search, pagination-ready. |
| Order details | View Order Details | `OrderDetailsCubit` | `GET /orders/{id}` | Timeline sheet: order, merchant, customer. |
| Order history tab | View Order Details 5 | `OrderHistoryCubit` | `GET /orders/{id}/history` + Firestore `events` | Live events appear on top. |
| Invoice history tab | View Order Details 6 | `InvoiceHistoryCubit` | `GET /orders/{id}/invoices` | Approved, Deposited, Pending timeline. |
| Remarks tab | View Order Details 7 | `RemarksCubit` | Firestore `orders/{id}/remarks` | Live list plus an *Add remark* sheet (*new*): text, tags, validation. |
| Tracking | *new* (brief allows freedom) | `TrackingCubit` | `GET /orders/{id}/tracking` | OSM map, route polyline, warehouse and customer pins, rider marker moving along the route, status timeline in a bottom sheet. |
| Notifications | *new* | `NotificationsCubit` | Firestore `users/{uid}/notifications` | Unread badge on the bell, tap opens the order, mark as read. |
| Exports | *new* | `ExportCubit` | Firestore `users/{uid}/exports` | Export progress, then open or share; list of past exports. |

Figma fixes to apply quietly and list in the README: "Frogot" and "Powerd" typos, the wrapping "3.1k" on the Draft tile, wrong icons (Failed To Deliver shows a check, Rescheduled reuses Delivered), invoice statuses shown as order statuses in the list, misaligned remark labels.

### Design reference (Figma)

Figma file: [Assignment for App Candidate (copy)](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=0-1). Claude Code saves each frame below as a PNG in `docs/design/` with the Figma MCP server (Phase 1, step 4), then reads those images while building. Frames are 375 × 812.

| Screen | Figma frame | Node ID | Image in repo |
| --- | --- | --- | --- |
| Login | [Login 12](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=240-3192) | `240:3192` | `docs/design/01-login.png` |
| Forgot password | [Group 65](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=326-2973) | `326:2973` | `docs/design/02-forgot-password.png` |
| Dashboard | [Dashboard 4](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=17-1045) | `17:1045` | `docs/design/03-dashboard.png` |
| Status statistics | [Dashboard 6](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=22-1519) | `22:1519` | `docs/design/04-status-statistics.png` |
| My Orders grid | [Merchant Orders 8](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=240-3236) | `240:3236` | `docs/design/05-my-orders-grid.png` |
| Order list | [Merchant Orders 3](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=98-1952) | `98:1952` | `docs/design/06-order-list.png` |
| Order details | [View Order Details](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=187-2729) | `187:2729` | `docs/design/07-order-details.png` |
| Order history tab | [View Order Details 5](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=187-2766) | `187:2766` | `docs/design/08-order-history-tab.png` |
| Invoice history tab | [View Order Details 6](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=187-2807) | `187:2807` | `docs/design/09-invoice-history-tab.png` |
| Remarks tab | [View Order Details 7](https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=187-2842) | `187:2842` | `docs/design/10-remarks-tab.png` |

When building a screen, give Claude Code its frame link from this table: it reads exact spacing, fonts and colours through the Figma MCP server and checks its work against the saved PNG.

## Domain model

Money is stored as whole cents (`int`), never `double`, and formatted as LKR only in the UI. Dates travel as ISO 8601 UTC and display in Asia/Colombo time.

| Entity | Fields |
| --- | --- |
| `MerchantUser` | uid, email, name, merchantId, merchantCode, logoUrl, role (`merchant` or `admin`) |
| `OrderSummary` (list row) | id (e.g. `CF0003034`), status, customerName, destinationCity, codCents, createdAt |
| `Order` (details) | id, status, codCents, deliveryChargeCents, weightKg, createdAt, merchant (name, code, pickupAddress, originCity, originWarehouse), customer (name, city, email, phone, destinationCity, destinationWarehouse) |
| `OrderEvent` | status, note, actorName, actorRole, createdAt |
| `Invoice` | status (`pending`, `approved`, `deposited`, `paid`), amountCents, actorName, actorRole, createdAt |
| `Remark` | id, text, tags, authorUid, authorName, createdAt, readByCount |
| `DashboardSummary` | ordersCount, totalDeliveryChargeCents, invoiceValueCents, pendingInvoiceCents, paidInvoiceCents, approvedInvoiceCents |
| `StatusSummary` | status, count, deliveryChargeCents, ratio |
| `Tracking` | route (list of lat/lng), origin, destination, riderProgress (0 to 1), checkpoints (status, time, lat/lng), eta |
| `AppNotification` | id, orderId, title, body, toStatus, read, createdAt |
| `ExportRecord` | id, fileName, statusFilter, orderCount, sizeBytes, createdAt |

### Order statuses

Thirteen statuses, one `OrderStatus` enum in the app and the same list in `server/lib/status.ts`. Each value has an API code, a label, a chip colour and an icon: `draft`, `confirmed`, `pickup_rider_assigned`, `picked_up`, `received_origin_warehouse`, `in_transit`, `received_destination_warehouse`, `out_for_delivery`, `delivered`, `partially_delivered`, `failed_to_deliver`, `rescheduled`, `cancelled`.

![Order status transitions](images/order-status-transitions.png)

| From | Allowed next statuses |
| --- | --- |
| `draft` | `confirmed`, `cancelled` |
| `confirmed` | `pickup_rider_assigned`, `cancelled` |
| `pickup_rider_assigned` | `picked_up`, `cancelled` |
| `picked_up` | `received_origin_warehouse` |
| `received_origin_warehouse` | `in_transit` |
| `in_transit` | `received_destination_warehouse` |
| `received_destination_warehouse` | `out_for_delivery` |
| `out_for_delivery` | `delivered`, `partially_delivered`, `failed_to_deliver`, `rescheduled` |
| `failed_to_deliver` | `rescheduled` |
| `rescheduled` | `out_for_delivery` |
| `delivered`, `partially_delivered`, `cancelled` | none (final) |

The status function rejects any change the diagram below does not allow (HTTP 409). Delivered, Partially delivered and Cancelled are final. An unknown code from the API maps to `unknown` and shows a grey chip instead of crashing.

## REST API contract (Postman Mock Server)

The mock serves read-only data, all generated from `tools/seed/orders.json`, so every count matches the lists behind it. Base URL comes from `MOCK_BASE_URL`; every request sends `Authorization: Bearer <Firebase ID token>`.

| Method and path | Returns | Mock examples |
| --- | --- | --- |
| `GET /v1/dashboard/summary` | `DashboardSummary` | 200, 401, 500 |
| `GET /v1/orders/status-summary` | list of `StatusSummary` | 200 |
| `GET /v1/orders?status={code}&page=1&limit=20` | page of `OrderSummary` | one 200 per status, plus `all`, an empty list and a 500 |
| `GET /v1/orders/{id}` | `Order` | 200 for each seeded order, 404 |
| `GET /v1/orders/{id}/history` | list of `OrderEvent`, newest first | 200 |
| `GET /v1/orders/{id}/invoices` | list of `Invoice`, newest first | 200 |
| `GET /v1/orders/{id}/tracking` | `Tracking` | 200, 404 for orders not yet picked up |

Response envelope:

```json
{ "data": { }, "meta": { "page": 1, "limit": 20, "total": 47, "hasMore": true } }
```

Error envelope (every non-2xx):

```json
{ "error": { "code": "ORDER_NOT_FOUND", "message": "Order CF0009999 was not found." } }
```

Rules for the mock:

- Postman picks the saved example whose path and query match, so each status filter needs its own example. `build_postman.ts` writes them all from the seed file.
- A debug-only setting in the app sends `x-mock-response-code: 500` (or 401, or an empty list). This proves the error, session-expired and empty states in the demo.
- The README links the public mock URL and the collection, and explains that the mock cannot check tokens; Firestore rules and the status function enforce access for real.

## Firebase design

The REST mock holds reference data; Firestore holds anything that changes or that the merchant writes. Everything runs on the free Spark plan: Auth, Firestore and FCM need no billing. The one server-side piece, the status function, runs on Vercel's free Hobby plan instead of Cloud Functions, and Excel files live in Firestore instead of Cloud Storage.

### Firestore collections

| Path | Fields | Written by |
| --- | --- | --- |
| `users/{uid}` | email, name, role, merchantId, merchantCode, logoUrl | Seed script only |
| `users/{uid}/fcmTokens/{token}` | platform, createdAt, lastSeenAt | The app, for its own user |
| `users/{uid}/notifications/{id}` | orderId, title, body, toStatus, read, createdAt | Status function; the app may only flip `read` |
| `users/{uid}/exports/{id}` | fileName, statusFilter, orderCount, sizeBytes, dataBase64, createdAt | The app, for its own user |
| `orders/{orderId}` | merchantId, status, updatedAt, updatedBy | Seed script and status function only |
| `orders/{orderId}/events/{id}` | fromStatus, toStatus, note, actorName, actorRole, createdAt | Status function only |
| `orders/{orderId}/remarks/{id}` | text, tags, authorUid, authorName, createdAt, readBy | The app, by the merchant who owns the order |

Custom claims on each account's token, set by the seed script: `role` (`merchant` or `admin`) and `merchantId`. Rules read these claims instead of extra document lookups.

### How live status reaches the screens

- `OrderRepository.watchStatuses()` listens to `orders` where `merchantId == <my merchantId>` (the filter is required, or the rules refuse the query) and emits a map of order ID to status.
- `OrderSummaryCubit` counts that map for the eight tiles, so tile numbers change the moment a status changes.
- `OrderListBloc` overlays the live status on the REST rows through an `OrderStatusPatched` event.
- `OrderHistoryCubit` merges REST history with the `events` stream, newest first.

### Status function on Vercel: `update-order-status`

A Node serverless function at `POST https://<project>.vercel.app/api/update-order-status` with body `{ "orderId", "status", "note" }`, called from the Postman *Admin ops* collection. It uses `firebase-admin` with the service-account key stored in the Vercel environment variable `FIREBASE_SERVICE_ACCOUNT` (base64 JSON), never in git. Any method other than POST gets 405.

1. Verify the `Authorization: Bearer` ID token with the Admin SDK. Missing or invalid: 401. Not `role == admin`: 403.
2. Validate the body (known order ID format, known status, note at most 200 characters): 400.
3. In one transaction: read the order (404 if missing), check the transition is allowed (409 if not), update `status`, `updatedAt` and `updatedBy`, add an `events` document, and add a `notifications` document for every user of that merchant.
4. Send FCM to that merchant's saved tokens: title `Order CF0003034 updated`, body `Out for delivery`, data `{ type: "order_status", orderId, status }`, Android channel `order_updates`, high priority. No customer name, address or phone in the payload.
5. Delete tokens FCM reports as no longer registered.
6. Return `200 { orderId, from, to }`.

### Push notifications in the app

- After login, explain why, then ask for notification permission (Android 13+ and iOS both go through `requestPermission()`). Save the FCM token to `users/{uid}/fcmTokens/{token}` and update it on `onTokenRefresh`.
- Foreground: show it with `flutter_local_notifications` (Android channel `order_updates`, `DarwinInitializationSettings` on iOS) and bump the bell badge. Background and terminated: a top-level background handler; a tap opens `/orders/:id` via `onMessageOpenedApp` and `getInitialMessage`.
- Logout: delete this device's token document, then `deleteToken()`.
- iOS without an APNs key gets no token: the app treats a missing token as "push unavailable" and keeps working, with live updates still arriving through Firestore.

### Excel export

- Build the sheet on the phone from the current list (all pages): Order ID, Status, Customer, Phone, Destination city, COD (LKR), Delivery charge (LKR), Weight (kg), Created at. Bold, frozen header row.
- Save it to the app's documents folder and offer Open and Share straight away.
- Store a copy in Firestore at `users/{uid}/exports/{id}` as base64 with its details. A document holds up to 1 MB; an export of 60 orders is tens of KB. Above 700 KB the app keeps the local file and shows "Too large to back up".
- The Exports screen lists past exports from Firestore and rebuilds the file from base64 when opened on another device.
- If the Firestore write fails, the local file still opens and the app shows a snackbar.

## Security

The server enforces every access rule; the app only makes misuse harder. Budget about 3 to 4 hours, and put this threat table in the README.

| Threat | Handled by | Status |
| --- | --- | --- |
| A merchant reads another merchant's orders, remarks or exports | Firestore rules keyed on the token's `merchantId` claim and `uid` | Must |
| Anyone changes an order status or fakes a push | Status function requires a verified ID token with `role == admin`, checks the transition, validates the body | Must |
| Forged or edited remarks | Rules: create only, `authorUid == request.auth.uid`, exact key set, text 1 to 500 characters, `createdAt == request.time`; no update or delete | Must |
| Oversized or malformed exports | Rules: owner only, exact key set, `dataBase64` under 950,000 characters, no update | Must |
| Stolen or expired session | Firebase ID tokens (signed JWT, 1-hour life, auto refresh); interceptor retries once after a forced refresh, then signs out | Must |
| Finding out which emails have accounts | One generic login error; neutral forgot-password message; Firebase email enumeration protection on | Must |
| Password guessing | Firebase Auth's built-in throttling; clear "too many attempts" message | Must |
| Secrets leaking from the repo | Service-account key only in a Vercel environment variable and your local secrets folder, never in git; env values via `--dart-define-from-file` with `env/dev.json` gitignored; Firebase API key restricted to the package name and SHA-1 | Must |
| Traffic sniffing | HTTPS only: `cleartextTrafficPermitted="false"` in the network security config | Must |
| Personal data on the lock screen | Push payload holds order ID and status only | Must |
| Another user on a shared phone | Remember Me off means sign-out on next start; logout deletes the FCM token and clears cached state | Must |
| Reverse engineering, backups | R8 shrinking, `--obfuscate --split-debug-info`, no debug logs in release, `allowBackup="false"` | Must |
| Rules regressions | Rules unit tests on the emulator | Stretch |
| Fake clients calling Firebase | App Check | Skipped: Play Integrity rejects a sideloaded demo APK |
| Man-in-the-middle with a trusted rogue CA | Certificate pinning | Skipped: fragile with Google-managed certificates |
| Rooted device | Root detection | Skipped: overkill for a merchant dashboard |

`google-services.json` is committed so reviewers can build. Firebase's client config is not a secret; access is controlled by the rules and the API key restriction. Say this in the README so it reads as a decision, not an oversight.

Firestore rules outline:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    function signedIn() { return request.auth != null; }
    function isOwner(uid) { return signedIn() && request.auth.uid == uid; }
    function myMerchant() { return request.auth.token.merchantId; }
    function ownsOrder(orderId) {
      return signedIn() &&
        get(/databases/$(db)/documents/orders/$(orderId)).data.merchantId == myMerchant();
    }

    match /users/{uid} {
      allow read: if isOwner(uid);
      allow write: if false;
      match /fcmTokens/{token} { allow read, create, delete: if isOwner(uid); }
      match /notifications/{id} {
        allow read: if isOwner(uid);
        allow update: if isOwner(uid)
          && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['read']);
      }
      match /exports/{id} {
        allow read: if isOwner(uid);
        allow create: if isOwner(uid)
          && request.resource.data.keys().hasOnly(['fileName', 'statusFilter', 'orderCount', 'sizeBytes', 'dataBase64', 'createdAt'])
          && request.resource.data.dataBase64 is string
          && request.resource.data.dataBase64.size() < 950000
          && request.resource.data.createdAt == request.time;
        allow update, delete: if false;
      }
    }

    match /orders/{orderId} {
      allow read: if signedIn() && resource.data.merchantId == myMerchant();
      allow write: if false;
      match /events/{id} { allow read: if ownsOrder(orderId); allow write: if false; }
      match /remarks/{id} {
        allow read: if ownsOrder(orderId);
        allow create: if ownsOrder(orderId)
          && request.resource.data.keys().hasOnly(['text', 'tags', 'authorUid', 'authorName', 'createdAt', 'readBy'])
          && request.resource.data.authorUid == request.auth.uid
          && request.resource.data.text is string
          && request.resource.data.text.size() > 0 && request.resource.data.text.size() <= 500
          && request.resource.data.createdAt == request.time;
        allow update, delete: if false;
      }
    }
  }
}
```

## Error handling

Errors are turned into a typed `Failure` once, in the data layer, and every screen has an error state with a retry. Nothing reaches the user as a raw exception or stack trace.

1. **Dio `ErrorInterceptor`** maps `DioException` to app exceptions: no connection, timeout, 401, 403, 404, 409, 5xx, bad JSON.
2. **Repositories** catch those, plus `FirebaseAuthException`, `FirebaseException` and `FormatException`, and return `Result.failure(Failure)`. They never throw.
3. **Cubits and Blocs** emit a `Failure` state that carries a user message and whether retry makes sense.
4. **Widgets** show `AppErrorView` (icon, message, Retry) for full-screen loads and a snackbar for actions (add remark, export).
5. **Global hooks** in `bootstrap.dart`: `FlutterError.onError`, `PlatformDispatcher.instance.onError` and `runZonedGuarded` log anything unexpected (debug: console; release: Crashlytics if added).

| Failure | Message shown | Action |
| --- | --- | --- |
| No connection | "You're offline. Check your connection and try again." | Retry |
| Timeout | "The server is taking too long. Try again." | Retry |
| Session expired (401 after refresh) | "Your session has ended. Please log in again." | Sign out to Login |
| Forbidden (403) | "You don't have access to this." | Back |
| Not found (404) | "This order could not be found." | Back |
| Server error (5xx) | "Something went wrong on our side. Try again shortly." | Retry |
| Wrong credentials | "Invalid email or password." | Edit form |
| Too many attempts | "Too many attempts. Wait a few minutes or reset your password." | Forgot password link |
| Export failed | "Couldn't create the Excel file." | Retry |
| Notification permission denied | Banner on Notifications: "Turn on notifications to hear about status changes." | Open settings |

Forms validate before any request: email format, required password, remark text 1 to 500 characters. Buttons show a spinner and ignore taps while a request runs.

## Testing and CI

Test the logic that would hurt most if it broke: session handling, status rules, data mapping and each Bloc's state sequence. About 25 to 35 focused tests is enough.

| Target | Kind | What it proves |
| --- | --- | --- |
| `AuthBloc` | `bloc_test` | Login success and failure, double tap sends one request, logout, `SessionExpired` signs out |
| `DashboardCubit`, `StatusStatsCubit` | `bloc_test` | Loading then Loaded; Loading then Failure; retry |
| `OrderListBloc` | `bloc_test` | Load, empty list, next page, live status patch moves a row's chip, search debounce |
| `RemarksCubit` | `bloc_test` | Stream updates, add success, add validation failure |
| `ExportCubit` | `bloc_test` | Builds the file, Firestore save failure still offers the local file |
| `OrderStatus` | unit | Every API code maps; unknown code becomes `unknown`; allowed transitions |
| DTO mappers | unit | JSON fixtures from the seed file parse into entities; cents and dates correct |
| `formatters.dart` | unit | 3,100 becomes "3.1k", 678,700 becomes "678.7k", cents to "LKR 250.00" |
| `AuthInterceptor` | unit | Adds the token; on 401 refreshes once and retries; second 401 raises session expired |
| Login page | widget | Validation messages, button disabled while loading |
| `server/lib/status.ts` | unit (Vitest) | Same transition table as the app |
| Firestore rules | emulator | Merchant A cannot read merchant B; remark spoofing refused (stretch) |

GitHub Actions (`.github/workflows/ci.yml`) on every push:

1. `flutter pub get`, `dart format --set-exit-if-changed .`, `flutter analyze`
2. `flutter test --coverage`
3. `flutter build apk --release` with a CI env file, uploaded as a build artifact
4. In `server/`: `npm ci`, `npm run lint`, `npm test`

Put the CI status badge at the top of the README.

## Build plan

![Build plan: five phases to Monday 3:30 pm](images/build-plan.png)

Each phase ends with the app running on the phone. If a phase overruns, drop stretch items first (rules tests, search, extra polish) and keep tests and the README.

## Phase 1 setup steps

By 12:30 am the app should launch on your phone with the theme and placeholder screens, Firestore should hold the seeded data, and the Postman mock should answer. All of it is free; no card is needed anywhere.

### 1. Accounts and tools (20 min)

1. Accounts: Firebase (Spark plan), GitHub (new **public** repo `merchant-tracker`), Postman (free), Vercel (sign up with GitHub; used in Phase 4).
2. Check tools: `flutter doctor` (stable channel, Android toolchain green), Node 20 or newer, Java 17, a real Android phone with USB debugging.
3. Install the CLIs:

```bash
npm i -g firebase-tools vercel
dart pub global activate flutterfire_cli
firebase login
```

### 2. Firebase project (20 min)

1. Console: add project `merchant-tracker`. Google Analytics can stay off.
2. Authentication: Get started, enable **Email/Password**. Under Settings, confirm email enumeration protection is on.
3. Firestore Database: create in **production mode**, location `asia-south1` (Mumbai, closest to Sri Lanka). The location cannot be changed later.
4. Cloud Messaging needs nothing; the FCM v1 API is on by default.
5. Project settings, Service accounts: **Generate new private key**. Save it outside the repo, for example `C:\secrets\merchant-tracker-sa.json` or `~/secrets/merchant-tracker-sa.json`. Never commit it.
6. Demo accounts: use Gmail plus addresses such as `yourname+merchant@gmail.com` and `yourname+admin@gmail.com`, so the forgot-password email really arrives during the demo. The seed script creates them.

### 3. Flutter project (30 min)

```bash
flutter create --org com.levindu --project-name merchant_tracker --platforms android,ios merchant_tracker
cd merchant_tracker
flutterfire configure --project=<your-firebase-project-id> --platforms=android

flutter pub add flutter_bloc bloc_concurrency equatable get_it go_router dio json_annotation firebase_core firebase_auth cloud_firestore firebase_messaging flutter_local_notifications excel path_provider share_plus open_filex flutter_map latlong2 shimmer intl flutter_svg shared_preferences flutter_secure_storage
flutter pub add -d build_runner json_serializable bloc_test mocktail flutter_native_splash
```

Already created the project for Android only? Run `flutter create --platforms ios .` in the project root. It adds `ios/` and leaves your code alone. Keep `flutterfire configure` on Android for now; iOS is added on a Mac later.

- Set `minSdk = 23` in `android/app/build.gradle.kts` (Firebase Auth needs it).
- Add to `.gitignore`:

```gitignore
# secrets and local config
env/dev.json
*sa*.json
*.jks
key.properties
server/.vercel

# AI working files: kept on your machine, never pushed
CLAUDE.md
.claude/
docs/architecture.md
docs/design/
```

- `docs/images/` (the diagrams the README shows) is not ignored, so the README still renders them on GitHub.
- If any of these files were already committed, untrack them without deleting them: `git rm --cached CLAUDE.md docs/architecture.md` and `git rm -r --cached docs/design`, then commit.

```json
{ "MOCK_BASE_URL": "https://<id>.mock.pstmn.io", "STATUS_API_URL": "" }
```

- Add `CLAUDE.md` to the project root and `architecture.md` to `docs/`. Both stay on your machine only.
- First commit and push.

### 4. Figma screens into docs/design (15 min)

Connect Figma's MCP server to Claude Code once:

```powershell
claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp
```

Start a new Claude Code session, type `/mcp`, choose **figma**, then **Authenticate** and **Allow access** in the browser. Sign in with the Figma account that holds your copy of the file. Then paste this prompt:

> Use the figma MCP server. Read the "Design reference (Figma)" table in docs/architecture.md. For every row, call get\_screenshot on that node ID in file FE8gGYYjVHBdxxYvl0ZXnH with maxDimension 1624, download the PNG and save it in docs/design/ under the name in the "Image in repo" column. Then call get\_variable\_defs on the Dashboard 4 and Login 12 frames and write the colours, fonts, font sizes and corner radii you find to docs/design/tokens.md. Finish by listing the saved files with their sizes. Do not change any code.

Open two or three of the PNGs to check they show the right screens.

### 5. Skeleton with Claude Code (60 min)

Paste this prompt:

> Read CLAUDE.md and docs/architecture.md. Build only the skeleton: the folder structure from the doc; app/theme from the Figma tokens (primary #033D8C, gradient #033D8C to #0598D1, accent #1E73BE, background #F9FCFE, white surfaces, radius 8 for inputs and buttons, 16 for cards); core/ (env.dart reading --dart-define-from-file, get\_it injection, Result and Failure, Dio client with auth and error interceptor stubs); go\_router with a placeholder page for every route in the doc and the auth redirect stubbed; shared widgets StatCard, StatusChip, AppErrorView, EmptyView. bootstrap.dart initialises Firebase. Apply every platform setting to both android/ and ios/ as the Platforms section says. No features yet. flutter analyze must be clean and the app must run.

Run it on the phone: `flutter run --dart-define-from-file=env/dev.json`. Read every file it made before moving on.

### 6. Seed data and Firestore rules (45 min)

Paste this prompt:

> Create tools/seed as a small TypeScript project (firebase-admin, tsx). (1) generate\_orders.ts writes orders.json: 60 orders for merchant MC-0002 "Iphone Store", ids like CF0003034, statuses spread across all 13 codes with realistic weight toward delivered and confirmed, Sri Lankan customers, cities, 07x phone numbers, LKR amounts in cents, each order with its history events, invoices (pending, approved, deposited, paid), and a tracking route of 20 to 40 lat/lng points between real origin and destination city coordinates. (2) seed\_firestore.ts reads orders.json and, idempotently, creates the merchant and admin Auth users from env vars, sets custom claims {role, merchantId}, writes users/{uid}, orders/{id} {merchantId, status, updatedAt}, and 2 or 3 remarks on 10 orders. It reads credentials from GOOGLE\_APPLICATION\_CREDENTIALS.

Then deploy the rules from the Security section and run the seed:

```bash
firebase init firestore        # existing project, keep firestore.rules and firestore.indexes.json
firebase deploy --only firestore:rules,firestore:indexes

# macOS / Linux
GOOGLE_APPLICATION_CREDENTIALS=~/secrets/merchant-tracker-sa.json npx tsx tools/seed/seed_firestore.ts
# Windows PowerShell
$env:GOOGLE_APPLICATION_CREDENTIALS="C:\secrets\merchant-tracker-sa.json"; npx tsx tools/seed/seed_firestore.ts
```

Check in the console: 2 users with claims, 60 `orders` documents, remarks under a few of them.

### 7. Postman mock server (30 min)

Paste this prompt:

> Create tools/seed/build\_postman.ts. From orders.json, write postman/merchant-api.postman\_collection.json (Collection v2.1) with every endpoint in the REST API contract section, a {{baseUrl}} variable, and saved examples: dashboard summary, status summary, one orders list per status plus all, details, history, invoices and tracking for every order, and the 401, 404, 500 and empty-list examples. Counts must be computed from orders.json.

1. In Postman: Import the generated collection.
2. Mock servers, Create mock server, choose the collection. Leave it **public** (do not tick "Make mock server private") so reviewers can call it.
3. Copy the mock URL into `env/dev.json` and test: `curl <mock-url>/v1/dashboard/summary`.

### Phase 1 is done when

- [ ] App runs on the phone with theme, drawer and placeholder routes; `flutter analyze` is clean
- [ ] Firestore holds 2 users with claims, 60 orders and some remarks; rules are deployed
- [ ] The mock URL returns the dashboard summary, and its counts match orders.json
- [ ] Service-account key is outside the repo; `git status` shows no secrets
- [ ] Everything is pushed to GitHub

## README and submission checklist

Reviewers read the README before any code, so it should prove the app works in under two minutes.

README sections, in this order:

1. Title, CI badge, one-line summary, demo GIF and a link to the release APK
2. Demo accounts (merchant and admin) and the 60-second demo script below
3. Requirements coverage table: every brief item marked Done, Partial or Not done, with a note (the brief asks for this explicitly)
4. Architecture: the system diagram, layers, Bloc versus Cubit choice, folder tree
5. Setup: Flutter version, `env/dev.json`, Firebase project, Vercel function, seed script, Postman mock and admin collections, how to run, how to test
6. Mock server: public URL, collection link, how the error examples work
7. Security: the threat table
8. Design decisions: Figma fixes, new screens, OpenStreetMap instead of Google Maps, no sign-up, iOS kept buildable but not built
9. Challenges faced and how they were solved
10. What I would do next with more time

Demo script (practise it until it runs in 60 seconds):

1. Open the app: splash, then log in as the merchant.
2. Dashboard, then Status statistics; expand a row.
3. My Orders, then Confirmed; open an order's details and activity tabs; add a remark.
4. Export the list to Excel and open it.
5. Track an order on the map.
6. In Postman, move that order to Out for delivery: the push arrives, the tile count and the chip change live, the history tab shows the new event.

Before sending:

- [ ] Repository is public; `env/dev.json`, keystores, service-account keys, CLAUDE.md, docs/architecture.md and docs/design/ are not in git history
- [ ] Release APK attached to a GitHub release and linked in the README
- [ ] Fresh clone builds with the README steps alone
- [ ] Postman mock is public and its URL works without your login
- [ ] Demo accounts work; admin collection updates a status and a push arrives
- [ ] CI is green
- [ ] Firebase, the Vercel function and the Postman mock left running until the hiring process ends
- [ ] Email to hr@parallax.lk with the repository link, APK link and demo accounts, before 3:30 pm Monday

## Working with Claude Code

Put this file at the repository root as `CLAUDE.md`, and this whole document at `docs/architecture.md` (export it as Markdown); both are gitignored and stay on your machine. Build one feature per session, from data to presentation, and read every Bloc and Cubit it writes, because you will be asked to explain them.

```markdown
# CLAUDE.md: Merchant Order Tracker

Read docs/architecture.md before any change. It is the source of truth.
CLAUDE.md, docs/architecture.md and docs/design/ are local working files: they are in
.gitignore and must never be committed or referenced from README.md.

## Stack
Flutter for Android and iOS (Android is built and demoed; iOS is kept buildable),
flutter_bloc, get_it, go_router, dio, Firebase on the free Spark plan (Auth, Firestore,
Messaging), one Vercel serverless function in server/, flutter_map + OpenStreetMap, excel.
No Cloud Functions, no Cloud Storage.

## Design
- Figma file: https://www.figma.com/design/FE8gGYYjVHBdxxYvl0ZXnH/Assignment-for-App-Candidate--Copy-?node-id=0-1
- Frame links, node IDs and PNG names per screen: docs/architecture.md, "Design reference (Figma)".
- Before building or changing a screen, open its PNG in docs/design/. If the PNG is missing,
  create it with the figma MCP server: get_screenshot on the frame's node ID, maxDimension 1624,
  saved under the name in the table.
- For exact spacing, fonts and colours, read the frame with the figma MCP server and use
  docs/design/tokens.md. Put every value in app/theme, never inline.
- Screens marked new in the doc (splash, tracking, notifications, exports, add remark)
  have no frame: reuse the same tokens, cards, chips and timeline style.

## Rules
- Feature-first: lib/features/<feature>/{data,domain,presentation}. Domain is pure Dart.
- Widgets never call Dio or Firebase. They render state and call Cubit methods / add Bloc events.
- Cubits for screens; Blocs only for AuthBloc and OrderListBloc.
- States are Dart 3 sealed classes: Initial, Loading, Loaded, Empty, Failure. Switch on all of them.
- Repositories return Result<T>; they never throw. Map exceptions to Failure in the data layer.
- Register everything in core/di/injection.dart (get_it). Screen Cubits are factories.
- Money is int cents. Dates are UTC in models, Asia/Colombo in the UI.
- Colours, radii and text styles come from app/theme only. No hex values in widgets.
- Strings the user sees are short and plain; errors never show raw exceptions.
- Cross-platform only: use packages that support Android and iOS, no platform channels,
  no Platform.isAndroid in app logic. Any platform setting (permissions, notification setup,
  capabilities) is made in both android/ and ios/ in the same change.
- No secrets in code. Config comes from --dart-define-from-file=env/dev.json.
- Never commit a service-account key; the server reads it from FIREBASE_SERVICE_ACCOUNT.
- No print(); use the logger, which is silent in release.
- Every public class and non-obvious method gets a short doc comment.
- Every new Bloc/Cubit gets bloc_test tests in test/ mirroring lib/.

## Commands
- Run: flutter run --dart-define-from-file=env/dev.json
- Codegen: dart run build_runner build --delete-conflicting-outputs
- Test: flutter test
- Lint: flutter analyze && dart format .
- Rules: firebase deploy --only firestore:rules,firestore:indexes
- Server: cd server && npm test && vercel deploy --prod

## Done means
analyze is clean, tests pass, the screen handles loading, empty and error states,
it has no Android-only code, and it matches its Figma frame (see Design above).
```

Suggested session order: theme and shared widgets, then auth, dashboard, orders, remarks, export, notifications and the Vercel status function, tracking, then tests and README.
