# Codex Workflow

## Instruction Files

- `AGENTS.md` is the primary instruction file Codex reads for this repository.
- `README.md` is onboarding context for humans and agents.
- `docs/*.md` files contain stable project guidance that should not bloat
  `AGENTS.md`.
- `PLANS.md` is a reusable template for larger task plans.

## Useful Prompts

For a focused feature:

```text
Implement <feature>. Follow AGENTS.md and docs/ARCHITECTURE.md. Keep changes
feature-first and add focused tests.
```

For planning first:

```text
Plan <feature/refactor>. Inspect the repo first, identify files to change,
include test coverage, and wait before implementation.
```

For review:

```text
Review the current changes for bugs, architecture drift, missing tests, and
Flutter/Riverpod issues. Prioritize findings with file and line references.
```

## Codex Operating Rules

- Inspect the relevant files before editing.
- Prefer existing patterns over new abstractions.
- Ask before adding dependencies, running code generation, or building release
  artifacts.
- Summarize changed files and verification results at the end of a task.

## References

- https://developers.openai.com/codex/guides/agents-md
- https://developers.openai.com/codex/learn/best-practices
