# Agents & Execution Rules (v4 Full-Stack + pstack Beast)

## 1. Persistence & Container Reset Rule
- Everything outside `/home/hatch` (`/usr/local`, `/etc`, `/opt`, `/tmp`) resets on container restart.
- Keep ALL toolchains, caches, Pixi envs, Cargo crates, `uv`/`ruff` caches, worktrees, and build temp dirs under `/home/hatch`.
- Non-interactive shells (`process`, `workflow`, `subagent`) do NOT read `~/.bashrc`. Prefix shell commands with:
  `source ~/workspace/bin/rehydrate.sh`
- Never edit read-only platform surfaces (`/opt/muse/skills/`, `/opt/hatch/connectors/`, `~/docs/`, `~/workspace/cron.d/`, `~/workspace/system/system_prompt.md`).

## 2. Smart Zone & Post-Compaction Hygiene
- Context window is 350k tokens (auto-compaction at 272k).
- Keep active work inside the **Smart Zone (<140k tokens / 40%)**. At **210k tokens (60%)**, flush state to Beads + `decisions.tsv` + `~/MEMORY.md`, commit clean progress, and request a fresh session.
- **Post-Compaction Skill Rule:** After any compaction event, re-read active `~/workspace/custom-skills/<name>/SKILL.md` from disk rather than trusting a compacted summary.

## 3. Tier 0 / Tier 1 / Tier 2 Task Router
- **Tier 0 (Fast Track, <30 lines):** Edit -> stack check (`ohmyrust audit` / `ruff` / `typecheck`) -> targeted test -> commit.
- **Tier 1 (Standard Feature, 30–300 lines):** `just bd` task -> implement -> `just verify` / `just py-check` / `just web-check` -> 1x Depth-1 Goldfish QA -> commit.
- **Tier 2 (Full Beast Mode, >300 lines / new system):** Frozen `SPEC.md` (or `SPEC-<change>.md` delta) + `just lock` -> Beads DAG (`just bd`) -> isolated worktree -> parallel `swarm` / `arena` / `task-worker` subagents (`MAX_ITERS=3`) -> `just verify` + `interrogate` / `blast-radius` -> Depth-1 Goldfish QA (`~/workspace/prompts/goldfish-qa.md` + scoped `just mutants <file>`) -> log trail in `decisions.tsv` (`show-me-your-work`) -> append verified lesson to `docs/solutions/index.yml`.

## 4. 20 Native Custom Skills Routing (Load On-Demand Only)
- **Engineering Discipline (6):** `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `using-git-worktrees`, `subagent-driven-development`, `requesting-code-review`.
- **Multi-Agent Beast & Rigor (8, adapted from `pstack` MIT):**
  - Fan-out parallel coverage/races -> `swarm`
  - Competing implementations + graft best parts -> `arena`
  - Adversarial bug-hunting (proven by run only) -> `interrogate`
  - Pre-ship downstream impact proof -> `blast-radius`
  - Scripted end-to-end app verifier (`verify-<app>`) -> `create-verification-skill`
  - Long-run append-only `decisions.tsv` audit trail -> `show-me-your-work`
  - Metric-driven benchmark optimization loop -> `hillclimb`
  - Clean docs/PRs/commits/logs -> `unslop`
- **Full-Stack Domain (6):** `ohmyrust` (CLI-only; NEVER `ohmyrust mcp install`), `frontend-design`, `vercel-react-best-practices`, `supabase-postgres-best-practices`, `python-pro`, `e2e-testing-patterns`.

## 5. Concurrency, Linker & Network Discipline
- Real Beads (`bd 1.5.1`) uses Embedded Dolt (single-writer). ALWAYS run mutating Beads commands via `~/workspace/bin/bd-safe.sh` (or `just bd`).
- Keep `RUSTC_WRAPPER=sccache` (`CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`), `/opt/hatch/bin` first in `PATH`, `/usr/bin/cc` + built-in `rust-lld`, and no global `RUSTFLAGS`.
- Use `gh` over HTTPS (SSH/DB/SMTP direct protocols are Deny by default). Emit `UNSATISFIABLE_SPEC` if a spec is impossible—never weaken tests.
