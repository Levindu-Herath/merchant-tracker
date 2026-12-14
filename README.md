# merchant_tracker

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## What I would do next

These came out of a code review against the project rules. They change public APIs or tests, so I left them for a separate change:

- **Action results as state.** Opening an export, marking notifications read and the export sheet's Open and Share return a `Failure?` that the widget shows in a snackbar or keeps in `setState`. These would move into each Cubit's state and be shown from a `BlocListener`. That would also let `ExportReadySheet` become a `StatelessWidget`.
- **No cross-feature import in the activity page.** `OrderActivityPage` imports the remarks feature's tab and Cubit. The router would pass the tab in, so orders depends on remarks only through the route.
- **One card widget.** Cards still repeat the shadow, `Material` and `InkWell` setup with small differences. A single `AppCard` with an optional `onTap` would replace them.
- **Shared back header.** Status Statistics and the order list each build a back chevron with a title. A shared header needs options for padding, colour and a trailing action first.
- **Skeleton placeholder sizes.** The shimmer bars use literal widths that match their screens. They could move to named constants if the layouts change often.
