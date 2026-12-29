# AGENTS.md

Project-specific guidance for AI coding agents working on Driftline.

## Project Overview

Driftline is a personal thought repository, inference engine, and interactive 1-month mindspace visualizer:

- Capture unstructured thoughts with zero friction.
- Map inferred connections and trajectories between thoughts.
- Trace how fragments crystallize into decisions.
- View emotional regulation patterns when the mind feels foggy.

**Status:** Greenfield. The repository currently contains only documentation and Python-oriented ignore rules. Confirm the stack, architecture, and commands in a spec before writing code, then update this file with the real values.

## Guiding Principles

These principles apply to all work on Driftline. This list will grow over time.

1. **Ask when in doubt.** If requirements, scope, or an approach are unclear, stop and ask clarifying questions instead of guessing.
2. **Confirm before committing.** Never create a git commit without explicit user confirmation.

## Installed Skills

Skills are installed under `.opencode/skills/<skill-name>/SKILL.md` and discovered natively by OpenCode:

- `spec-driven-development` — define what to build; produce `SPEC.md` before writing code for non-trivial work.
- `test-driven-development` — prove behavior with tests; red-green-refactor.
- `code-review-and-quality` — review changes before merge.

More skills can be added later on demand. Do not install or preload every skill at once.

## Core Rules

- If a task matches an installed skill, invoke it with the `skill` tool before acting, and follow the full workflow — do not partially apply it.
- Do not skip steps a skill requires, such as spec, plan, tests, or verification.
- Update this file as the project evolves: stack, commands, conventions, and boundaries.

## Working Across Sessions

- If `SPEC.md`, `tasks/plan.md`, or `tasks/todo.md` exist, treat them as living documents and update them when scope or decisions change.
- At the start of a new session, read the relevant artifacts and check `git status` before acting.
- Treat recorded test results as a claim about a specific baseline: re-run checks if the code has moved since, or if the recorded baseline is unclear.

## Commands

Not defined yet. When scaffolding is added, document the real build, test, lint, type-check, and dev commands here. Do not assume commands that do not exist.

## Conventions

Not established yet. Follow the spec once written, and record conventions here as they emerge.

## Boundaries

- Never commit `.env`, credentials, or other secrets (see `.gitignore`).
- Thoughts are sensitive personal data: do not log raw thought content or send it to external services unless the spec explicitly allows it.
- Keep changes small and verifiable; do not add dependencies without a clear need.
- Do not create implementation files before the spec defines what they should do, except throwaway spikes the user explicitly requests.
