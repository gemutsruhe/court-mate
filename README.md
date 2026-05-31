# Court Mate

Court Mate is a Flutter app for managing badminton club match flow. It uses a
feature-first structure, Riverpod for state/dependency wiring, and GoRouter for
navigation.

## Current App

- Manage a live queue, rest list, and active courts.
- Maintain members by gender and customizable tier order.
- Drag players between queue, rest, and doubles court slots.
- Generate automatic match suggestions based on waiting fairness, tier balance,
  gender pairing format, and repeated partner/opponent history.
- Manually edit suggested matches before starting or completing them.
- Track completed match pairings without scores or win/loss records.
- View lightweight fairness metrics for completed matches.

## Getting Started

Install Flutter, then run:

```sh
flutter pub get
flutter test
flutter analyze
```

To format the project:

```sh
dart format .
```

## Project Structure

- `lib/main.dart` boots the app with `ProviderScope`.
- `lib/src/app/` contains app-wide routing, theming, and root widget wiring.
- `lib/src/features/` contains feature modules.
- `lib/src/shared/` is reserved for code reused by multiple features.
- `docs/` contains project guidance for architecture, development, testing, and
  Codex workflow.

## Key Docs

- `AGENTS.md` contains instructions that Codex should follow in this repo.
- `docs/ARCHITECTURE.md` describes the app architecture and folder rules.
- `docs/DEVELOPMENT.md` describes local development expectations.
- `docs/TESTING.md` describes test strategy.
- `docs/CODEX_WORKFLOW.md` describes how to delegate work to Codex.
- `PLANS.md` contains a planning template for larger changes.

## References

- Flutter architecture guide: https://docs.flutter.dev/app-architecture/guide
- Flutter architecture recommendations:
  https://docs.flutter.dev/app-architecture/recommendations
- Codex AGENTS.md guide:
  https://developers.openai.com/codex/guides/agents-md
