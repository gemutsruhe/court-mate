# Architecture

Court Mate follows Flutter's current app architecture guidance: feature-first
organization, UI and data responsibilities kept separate, and extra layers added
only when the app needs them.

## Layers

- UI layer: screens, widgets, and Riverpod-backed presentation state.
- Data layer: repositories, services, clients, local storage, and remote APIs.
- Domain layer: optional use cases or domain models when business rules become
  complex enough to justify a separate layer.

## Folder Rules

```text
lib/
  main.dart
  src/
    app/
      app_router.dart
      app_theme.dart
      court_mate_app.dart
    features/
      home/
        presentation/
          home_screen.dart
      session/
        domain/
          matchmaking_service.dart
          session_models.dart
        presentation/
          operations_dashboard.dart
          session_controller.dart
    shared/
```

- `lib/src/app/` owns app-wide composition: app widget, router, theme, and
  cross-feature wiring.
- `lib/src/features/<feature>/presentation/` owns screens and feature widgets.
- Put feature-specific providers, controllers, view models, repositories, and
  services under the same feature folder as they are introduced.
- Use `lib/src/shared/` for reusable code only after a second feature needs it.

## State And Dependency Rules

- Use `flutter_riverpod` providers for dependency wiring and state ownership.
- Widgets should read state and dispatch intents; they should not own business
  workflows.
- Prefer small provider/controller/view-model APIs over passing many callbacks
  through widget trees.
- Keep generated/provider code out of the project until a real feature needs
  code generation.

## Current Features

- `home` owns the root route and delegates to the active product surface.
- `session` owns badminton operations: members, tiers, next-queue/rest state,
  court assignments, manual drag-and-drop placement, automatic suggestions,
  match records, and fairness summaries. The queue represents next-match
  availability, so players on active courts can remain available for upcoming
  draft matches. The operations dashboard separates next-match drafting from
  active courts, and groups queue display by tier with current court/draft
  labels. A dedicated next-match draft slot remains available when every
  physical court is playing.
- The current implementation uses Riverpod state in memory. Cloud persistence
  should be added behind feature repositories before introducing Firebase
  wiring into UI widgets.

## Navigation

- Use `GoRouter` through `routerProvider`.
- Define app-level route wiring in `lib/src/app/app_router.dart`.
- Keep route builders thin; delegate feature UI and behavior to feature modules.

## References

- https://docs.flutter.dev/app-architecture/guide
- https://docs.flutter.dev/app-architecture/recommendations
