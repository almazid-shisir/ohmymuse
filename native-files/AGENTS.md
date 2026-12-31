# Agents & Execution Rules (v3 Full-Stack)

## 1. Persistence & Container Reset Rule
- Everything outside `/home/hatch` (`/usr/local`, `/etc`, `/opt`, `/tmp`) resets on container restart.
- Keep ALL toolchains, caches, Pixi envs, Cargo crates, `uv`/`ruff` caches, and build temp dirs under `/home/hatch`.
- Non-interactive shells (`process`, `workflow`, `subagent`) do NOT read `~/.bashrc`. Prefix shell commands with:
  `source ~/workspace/bin/rehydrate.sh`
- Never edit read-only platform surfaces (`/opt/muse/skills/`, `/opt/hatch/connectors/`, `~/docs/`, `~/workspace/cron.d/`, `~/workspace/system/system_prompt.md`).

## 2. Smart Zone & Post-Compaction Hygiene
- Context window is 350k tokens (auto-compaction at 272k).
- Keep active work inside the **Smart Zone (<140k tokens / 40%)**. At **210k tokens (60%)**, flush state to Beads + `~/MEMORY.md`, commit clean progress, and request a fresh session.
- **Post-Compaction Skill Rule:** After any compaction event, re-read active `~/workspace/custom-skills/<name>/SKILL.md` from disk rather than trusting a compacted summary.

## 3. Tier 0 / Tier 1 / Tier 2 Task Router
- **Tier 0 (Fast Track, <30 lines):** Edit -> stack check (`ohmyrust audit` / `ruff` / `typecheck`) -> targeted test -> commit.
- **Tier 1 (Standard Feature, 30–300 lines):** `just bd` task -> implement -> `just verify` / `just py-check` / `just web-check` -> 1x Depth-1 Goldfish QA -> commit.
- **Tier 2 (Full Beast Mode, >300 lines / new system):** Frozen `SPEC.md` (or `SPEC-<change>.md` delta) + `just lock` -> Beads DAG (`just bd`) -> isolated worktree -> Fresh Worker Subagent (`~/workspace/prompts/task-worker.md`, `MAX_ITERS=3`) -> `just verify` -> Depth-1 Goldfish QA (`~/workspace/prompts/goldfish-qa.md` + scoped `just mutants <file>`) -> append verified lesson to `docs/solutions/index.yml`.

## 4. Full-Stack Skill Routing (Load On-Demand Only)
- **Always Discipline:** `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `using-git-worktrees`, `subagent-driven-development`, `requesting-code-review`.
- **Rust:** `ohmyrust` (CLI-only; NEVER run `ohmyrust mcp install`).
- **Frontend/UI:** `frontend-design` + `vercel-react-best-practices` + `e2e-testing-patterns`.
- **Backend/DB:** `python-pro` + `supabase-postgres-best-practices`.

## 5. Concurrency, Linker & Network Discipline
- Real Beads (`bd 1.5.1`) uses Embedded Dolt (single-writer). ALWAYS run mutating Beads commands via `~/workspace/bin/bd-safe.sh` (or `just bd`).
- Keep `RUSTC_WRAPPER=sccache` (`CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`), `/opt/hatch/bin` first in `PATH`, `/usr/bin/cc` + built-in `rust-lld`, and no global `RUSTFLAGS`.
- Use `gh` over HTTPS (SSH/DB/SMTP direct protocols are Deny by default). Emit `UNSATISFIABLE_SPEC` if a spec is impossible—never weaken tests.
