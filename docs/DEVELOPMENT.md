# Development

## Local Workflow

Use these commands during normal development:

```sh
flutter pub get
dart format .
flutter analyze
flutter test
```

Ask before running heavier commands such as `flutter build`, `flutter run`, code
generation, or dependency installation.

## Code Style

- Use single quotes.
- Use trailing commas for multi-line invocations and collections.
- Prefer `const` constructors where possible.
- Keep generated files untouched.
- Keep feature behavior out of widgets when practical.
- Keep changes scoped to the task being implemented.

## Adding Dependencies

- Add runtime packages only when the feature needs them.
- Prefer stable packages with clear Flutter support and active maintenance.
- Update `README.md` or `docs/` when a dependency changes setup, architecture,
  or development workflow.
- Avoid code generation until it pays for real complexity.

## Feature Workflow

1. Add or update the feature under `lib/src/features/<feature>/`.
2. Put app-wide route or theme changes under `lib/src/app/`.
3. Add focused tests for new behavior.
4. Run format, analyze, and tests.
