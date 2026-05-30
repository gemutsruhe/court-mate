# AGENTS.md

## Project Rules

- This is a Flutter app for Court Mate.
- Keep business logic out of widgets where practical.
- Prefer feature-first organization under `lib/src/features/`.
- Use Riverpod for app state, dependency injection, and view-model style state.
- Use GoRouter for app navigation.
- Do not edit generated files directly.
- Use single quotes, trailing commas, and `const` constructors where possible.
- Keep changes focused on the requested task.

## Architecture

- Read `docs/ARCHITECTURE.md` before changing app structure, state, routing, or data flow.
- App-level wiring belongs in `lib/src/app/`.
- Feature UI belongs under `lib/src/features/<feature>/presentation/`.
- Feature business logic belongs in providers, controllers, view models, services, or repositories outside widgets.
- Shared code belongs in `lib/src/shared/` only when at least two features need it.
- Add domain/use-case layers only when they reduce concrete complexity.

## Commands

- Safe commands:
  - `flutter analyze`
  - `flutter test`
  - `dart format .`
  - `git diff`
  - `git status`
- Ask before running heavy commands such as `flutter build`, `flutter run`, code generation, or dependency installation.
- Run `dart format .`, `flutter analyze`, and `flutter test` after code changes when practical.

## Documentation

- Keep `README.md` useful for onboarding and common commands.
- Update docs when a change alters architecture, workflow, testing expectations, or setup.
- Use `docs/CODEX_WORKFLOW.md` for Codex-specific collaboration guidance.
- Use `PLANS.md` for larger task plans before implementation.

## Git

- Do not commit without explicit approval.
- Before commit, summarize changed files and why they changed.
- Do not revert user changes unless explicitly asked.
- Keep commits focused and atomic: one logical change per commit where practical.
- Use Conventional Commit messages:
  - Format: `<type>[optional scope]: <description>`
  - Common types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `style`, `perf`, `build`, `ci`
  - Use lowercase types and concise imperative descriptions.
  - Examples:
    - `feat(auth): add sign-in view model`
    - `fix(router): guard unauthenticated profile route`
    - `test(match): cover score validation`
- Use a commit body when the reason, tradeoff, migration note, or testing context is not obvious from the subject.
- Prefer subjects around 50 characters when practical; wrap body text around 72 characters.
- Include issue or PR references in the footer when relevant, for example `Refs: #123` or `Fixes: #123`.
- Add `BREAKING CHANGE:` in the footer, or `!` after the type/scope, when a change intentionally breaks existing behavior or setup.
- Add `Co-authored-by: Name <email>` trailers only for real human co-authors who should receive attribution.
- Before committing, inspect `git status` and `git diff`; run `dart format .`, `flutter analyze`, and `flutter test` when practical after code changes.
