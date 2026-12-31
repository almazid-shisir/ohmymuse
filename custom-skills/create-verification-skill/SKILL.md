---
name: create-verification-skill
description: "Generate a Meta Muse native verification skill under ~/workspace/custom-skills/verify-<app>/ that drives the real app like a user and captures durable proof. Adapted from pstack (MIT) for Meta Muse."
---

# Create a Verification Skill (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse's persistent `~/workspace/custom-skills/` architecture.

Every serious project needs a scripted way to drive the real app and prove behavior: launch it, exercise a feature the way a user would, and capture durable evidence. This skill generates a Meta Muse native skill at **`~/workspace/custom-skills/verify-<app>/`** (`SKILL.md` + `skill.yaml` + `features/`) written for a cold future agent or Depth-1 Goldfish QA subagent.

## 1. Interview the Repo, Not the User

Inspect the codebase directly (ask only what cannot be observed):
- **Surface:** Web UI, API/service, CLI/TUI, Rust daemon, Python worker, or full-stack?
- **Run:** exact local start command (`just`, `npm`/`bun`, `uv`, `cargo run`), ports, env vars, migrations, seed data. Prefix shell commands with `source ~/workspace/bin/rehydrate.sh`.
- **Drive:** existing harnesses first (Playwright/E2E, `curl`, `tmux`/PTY). Keep browser/Playwright caches under `/home/hatch` (never `/tmp`).
- **Observe:** screenshots, terminal transcripts, HTTP responses, logs, exit codes, SQLite/Postgres DB state.
- **Isolate:** can two instances run side by side (ports, data dirs)? If not, explicitly refuse double-driving.

If the repo does not build or start cleanly as-is, fix or report that first.

## 2. Generate the Meta Muse Native Skill

Create **`~/workspace/custom-skills/verify-<app>/`**:

1. **`skill.yaml`** — valid Meta Muse custom-skill metadata (`name: verify-<app>`, `version`, `description`, `triggers`, `exclusions`, `entrypoint: SKILL.md`).
2. **`SKILL.md`** — YAML frontmatter (`name: verify-<app>`, `description`) + these grounded sections (zero placeholders):
   - **Launch:** exact command starting from an empty data dir (including migrations + seed data), exact readiness check (usable, not just open port), and `source ~/workspace/bin/rehydrate.sh`.
   - **Doctor:** one read-only health check ("is this instance worth driving?").
   - **Drive:** real selectors, routes, CLI flags, or HTTP endpoints from this repo.
   - **Evidence:** exact proof standards and durable output directory under `~/workspace/projects/<app>/.evidence/` (never `/tmp`). Capture action + resulting state + side effects (files, DB rows).
   - **Cleanup:** kill ONLY PIDs you started (never `pkill` by generic name). Cleanup removes scratch/processes, NEVER the evidence directory.
   - **Helpers:** any bundled helper script must be `chmod +x` and explicitly documented.

## 3. Seed the Feature Map

Create `~/workspace/custom-skills/verify-<app>/features/README.md` plus one file per top user-facing feature (3–5 to start), following `references/feature-map-example/`:
- Four H2 sections per feature file: `Sub-features`, `How to get to it (user POV)`, `Driving it with <harness>`, and `Gotchas`.
- Never weaken a user journey to make it pass; record missing preconditions in `Gotchas`.

## 4. Prove the Generated Skill End-to-End

Before handing over, execute the generated skill once end-to-end:
1. Launch
2. Doctor
3. Drive ONE mapped feature
4. Capture evidence into `~/workspace/projects/<app>/.evidence/`
5. Run Cleanup
6. Confirm the evidence files still exist after Cleanup!

A generated verification skill that was never executed end-to-end is a draft, not a deliverable.
