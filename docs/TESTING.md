# Testing

## Baseline

Every code change should pass:

```sh
dart format .
flutter analyze
flutter test
```

## Test Types

- Unit tests: provider, controller, service, repository, and pure business logic.
- Widget tests: screens, routing expectations, visible states, and user
  interactions.
- Integration tests: add only when a real end-to-end flow needs device-level
  validation.

## Riverpod Testing

- Wrap app or screen tests in `ProviderScope`.
- Override providers instead of relying on live services.
- Prefer fakes for deterministic behavior.

## Expectations For New Features

- Add tests for success, loading, empty, and error states when those states
  exist.
- Test route entry points when a feature adds a new route.
- Keep test fixtures close to the tests unless multiple test files reuse them.
