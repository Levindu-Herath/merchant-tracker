Read docs/architecture.md before any change. It is the source of truth.

## Stack
Flutter for Android and iOS (Android is built and demoed; iOS is kept buildable),
flutter_bloc, get_it, go_router, dio, Firebase on the free Spark plan (Auth, Firestore,
Messaging), one Vercel serverless function in server/, flutter_map + OpenStreetMap, excel.
No Cloud Functions, no Cloud Storage.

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
it has no Android-only code, and it matches the Figma
(Login 12, Dashboard 4/6, Merchant Orders 3/8, View Order Details 5-7).
