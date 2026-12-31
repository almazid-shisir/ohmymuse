> **v5 (2026-12-31) replaces most of what is described below.** This file is the v4 decision log, kept for history. Current state: `README.md`.
>
> - The judge moved from files on the Muse computer (`.verifier.sha256`, `just lock`) to GitHub, because v4 passed a locked test that asserted `2 + 2 = 5`.
> - Beads was removed. `PROGRESS.md` and git hold the state.
> - `beast-build` replaced six overlapping skills: `subagent-driven-development`, `requesting-code-review`, `using-git-worktrees`, `verification-before-completion`, `show-me-your-work` and `unslop`.
> - Bootstrap no longer overwrites Muse's `MEMORY.md` and `USER.md`.

# AI_CONTEXT.md — Complete Architectural Brief & Decision Log for Independent Review (`almazid-shisir/ohmymuse` v4)

> **Purpose of this document:** This is the complete, A-to-Z engineering context of everything we researched, debated, rejected, built, and live-verified across our full design session to create **`almazid-shisir/ohmymuse` (v4 — Full-Stack + `pstack` Beast Edition)**.
> **Note for Reviewer (Claude):** Meta Muse's base runtime architecture documentation (`muse-architecture.md`) is already uploaded in your Claude Project. Do not assume anything outside verified facts; cross-check every design choice below against that Meta Muse architecture doc and against the live files in `https://github.com/almazid-shisir/ohmymuse`.

---

## 1. Target Goal & Core Two-Brain Vision

The user wants the **strongest possible, production-grade Full-Stack + Rust autonomous coding framework** built specifically around a **Two-Brain architecture**:

1. **Brain 1 — Super-Controller / Architect (Claude Opus or Gemini running the `muse-forge` skill):**
   - Never writes bulk production code.
   - Brainstorms with the user, resolves architectural trade-offs, freezes `SPEC.md` (or `SPEC-<change>.md` delta specs), emits **one self-contained Phase Prompt at a time**, and audits returned receipts (`.ohmyrust/receipt.json`, `.verifier.sha256`, `decisions.tsv`, Goldfish QA verdicts, or `UNSATISFIABLE_SPEC` escalations).
2. **Brain 2 — Heavy Coding Beast (Meta Muse `muse.ai`, Spark 1.3 Ubuntu 24.04 VM):**
   - Exploits Meta Muse's **1–3 Billion token pool** + native parallel `subagent` workers (depth ≤ 2) to do all heavy coding, refactoring, testing, adversarial bug-hunting, and verification inside a persistent `/home/hatch` Linux VM (149 GB persistent home, 512 MB ephemeral `/tmp`, 4 logical vCPUs / 1.5 shared planning, 7.8 GiB RAM, `uid=0(root)`, `USER` unset, `/opt/hatch/bin` first in `PATH`, 8/8 Direct Network Protocols Deny by default).

**Core Design Philosophy:**
- **Zero fluff / zero AI slop:** Spend the massive 1–3B token budget on **depth, parallelism, independent verification, competing prototypes, and adversarial bug proof** — never on generating bloated, unverified lines of code.
- **100% Meta Muse Native:** Zero OpenClaw/Cursor plugin myths. Every path, script, env var, and skill respects Meta Muse's container resets (everything outside `/home/hatch` resets), non-interactive subagent shells (which skip `~/.bashrc`), and 350k context / 272k auto-compaction limits (Smart Zone `<140k`, flush/reset at `210k`).

---

## 2. Complete Evolution & Decisions (What Was Evaluated, Rejected, and Selected)

### A. Frameworks & Tools Evaluated
Across multiple research & audit passes, we evaluated:
1. **`obra/superpowers` (v7.1.0)** — Core engineering discipline skills (TDD, systematic debugging, verification before completion, git worktrees, subagent-driven development, code review).
   - *Key realization:* Its `muse` plugin is for another tool, NOT Meta Muse (`muse.ai`). Meta Muse has NO `muse plugins install` CLI or `SessionStart` hooks. Therefore, we extracted the 6 highest-signal `SKILL.md` skills verbatim and wrapped each with native Meta Muse `skill.yaml` under `~/workspace/custom-skills/`.
2. **`agnogad/ohmyrust` (v0.5.0)** — Rust strict auditing, gating, compile timings, and receipt generation.
   - *Key decision:* Installed as **CLI-only** (`~/.cargo/bin/ohmyrust`) + on-demand custom skill (`~/workspace/custom-skills/ohmyrust/`). Explicitly **banned `ohmyrust mcp install`** to avoid persistent MCP schema context bloat and non-standard MCP transport issues on Muse.
3. **Ralph Fresh-Context Loop + ACE Memory + Delta Specs** — Fighting context rot across long multi-hour runs.
   - *Key decision:* Adopted Ralph's fresh-context single-task worker pattern (`prompts/task-worker.md`, `MAX_ITERS=3`, Anti-Rationalization Table), Depth-1 zero-history Goldfish QA (`prompts/goldfish-qa.md`), Delta Specs (`SPEC-delta.md.template` with `ADDED`/`MODIFIED`/`REMOVED`), and lightweight ACE counter-tracked lessons (`docs/solutions/index.yml`).
4. **Pixi + Real Beads (`bd 1.5.1`) + `uv`/`ruff` + `just` + `cargo-mutants` + `cargo-gc`** — Deterministic, restart-proof toolchain under `/home/hatch`.
   - *Key decision:* Locked `pixi-global/pixi.lock` (`conda-forge` `linux-64`) instead of floating installs.
5. **Full-Stack Domain Skills (via `skills.sh` / Deep Research Skill Finder)** — Expanded beyond pure Rust into full-stack web/backend/DB/E2E by adding 5 official high-adoption skills (`frontend-design`, `vercel-react-best-practices`, `supabase-postgres-best-practices`, `python-pro`, `e2e-testing-patterns`) with original `SKILL.md` bodies untouched.
6. **`cursor/plugins/pstack` (v0.15.51, MIT, by Lauren Tan / `@poteto`)** — Full clone & deep audit of all 60 skills, 22 playbooks, 2 agents (`poteto-agent`, `comment-sicko`), and `benny` automations.
   - *Key realization:* `pstack` is far stronger than our v3 in **multi-agent orchestration and proof-driven rigor** (`swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work`, `hillclimb`, `unslop`, `worktree-audit.sh`), whereas our v3 is far stronger in **Meta Muse VM survival, locked full-stack toolchains, and Two-Brain control**.
   - *Key decision (v4 Hybrid):* Cherry-picked the **8 highest-leverage `pstack` skills + `worktree-audit.sh`**, stripped **100% of Cursor-specific commands/paths/model slugs** (`~/.cursor/`, `.cursor/skills/`, `pstack-models.mdc`, `environment: "cloud"`, `cloud_base_branch`, `generalPurpose`, `AskQuestion`, `/loop`, `cursor-team-kit`, `claude-opus-5-5-high-fast`, `benny`), and ported them natively to Meta Muse (`~/workspace/custom-skills/`, `subagent` depth ≤ 2, `rehydrate.sh`, `gh` HTTPS, persistent `/home/hatch/workspace/.tmp`).

### B. Explicitly Rejected Traps & Anti-Patterns (Verified Failure Modes on Meta Muse)
- **REJECTED `muse plugins install` / `.cursor-plugin` / `.claude-plugin`:** Does not exist on `muse.ai`.
- **REJECTED `conda-forge` `compilers` package in `pixi.toml` + global `RUSTFLAGS`:** Causes `rust-lld: cannot open Scrt1.o` sysroot linker failures and clobbers project `.cargo/config.toml`. Fixed by using Ubuntu's native `/usr/bin/cc` + `rustc`'s built-in `rust-lld` with zero global `RUSTFLAGS`.
- **REJECTED prepending Pixi/Cargo ahead of `/opt/hatch/bin` in `PATH`:** Shadows Meta Muse's 414 connector CLIs. Fixed in `rehydrate.sh` by appending Pixi/Cargo AFTER `/opt/hatch/bin` and `/opt/hatch-image/bin`.
- **REJECTED relying on `~/.bashrc`:** Meta Muse's `process`, `workflow`, and `subagent` shells are non-interactive and skip `~/.bashrc`. Every subagent/recipe explicitly runs `source ~/workspace/bin/rehydrate.sh`.
- **REJECTED `cargo-gc` from crates.io:** The crates.io crate is an unrelated placeholder; installed `leostera/cargo-gc` via `--git https://github.com/leostera/cargo-gc --locked`.
- **REJECTED unguarded `bd` writes:** Beads 1.5.1 uses Embedded Dolt (single-writer); parallel subagents corrupt/lock it without `flock`. Wrapped in `~/workspace/bin/bd-safe.sh`.
- **REJECTED `/tmp` for worktrees, builds, or arena outputs:** `/tmp` is ephemeral 512 MB; everything is redirected to `/home/hatch/workspace/.tmp` and `/home/hatch/workspace/projects/<proj>/.worktrees/`.
- **REJECTED blind porting of all 60 `pstack` skills (24 `principle-*` + 22 playbooks + `statechart` TLA+/Lean 4 + `benny`):** Deferred to avoid skill-catalog bloat and Cursor-specific coupling; open question for Claude below whether any of those deferred items are worth porting.

---

## 3. Current v4 Architecture (`https://github.com/almazid-shisir/ohmymuse`)

### A. Locked Persistent Toolchain (`/home/hatch`)
- **Pixi Global (`pixi-global/pixi.lock`, `linux-64`):** `rust 1.101.0`, `sccache 0.22.0` (`RUSTC_WRAPPER=sccache`, `CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`), `beads 1.5.1`, `cargo-audit 0.22.1`, `ripgrep 16.0.0`, `sqlite 3.55.0`, `just 1.60.0`, `uv 0.14.0`, `ruff 0.17.8`, `openssl`, `pkg-config`.
- **Cargo CLI Tools (`~/.cargo/bin`):** `cargo-nextest`, `cargo-binstall`, `ohmyrust` (CLI-only), `cargo-deny`, `cargo-machete`, `cargo-mutants` (scoped `-f <file> --jobs 2`), `cargo-gc` (`leostera/cargo-gc`).
- **Pre-installed Muse VM binaries leveraged directly:** `bun 1.4.4`, `node 24.22.1`, `npm 10.9.4`, `python3 3.12.3`, `gcc/g++ 13.3.0`, `git 2.43.0`, `gh 2.102.0`, `jq`, `tmux`.

### B. 6 Lean Native Files (`~/IDENTITY.md` .. `~/MEMORY.md`)
- Total budget verified at **974 words (~1,266 est. tokens)** — well under the 5,000-token ceiling, preserving ~95% prompt caching.

### C. 20 Native Custom Skills (`~/workspace/custom-skills/`, 0 Collisions with Muse's 59 System Skills)
| Category | Count | Skills |
| :--- | :---: | :--- |
| **Core Discipline (`obra/superpowers` v7.1.0)** | 6 | `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review` |
| **Multi-Agent Beast & Rigor (`pstack` MIT, Muse-adapted)** | 8 | `swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work` (`scripts/log.sh`), `hillclimb`, `unslop` |
| **Full-Stack Domain (`ohmyrust` + `skills.sh`)** | 6 | `ohmyrust`, `frontend-design`, `vercel-react-best-practices`, `supabase-postgres-best-practices`, `python-pro`, `e2e-testing-patterns` |

### D. Workspace Scripts (`~/workspace/bin/`)
- `rehydrate.sh` — 15-second restart recovery & non-interactive PATH/cache loader.
- `bd-safe.sh` — `flock`-serialized wrapper for Beads 1.5.1 Embedded Dolt.
- `verify.sh` — Full health check (env, `flock`, PATH order, 6 helpers, toolchain versions, native token budget, all 20 custom skills + `log.sh`, and **automated zero Cursor-path leakage assertion**).
- `new-fullstack-project.sh` / `new-rust-project.sh` — Scaffolds project + `.gitignore` (`decisions.tsv`, `.audit/`, `.worktrees/`, `.evidence/`) + `.verifier.sha256` + initial git commit BEFORE `bd init` (fixed v3 bug where `bd init` silently skipped without an initial commit).
- `worktree-audit.sh` — Read-only git worktree prune table via `gh` HTTPS (stripped of Cursor transcript lookups).

---

## 4. Verbatim Core Files & Prompts (For Direct Line-by-Line Audit)

### 4.1 `native-files/AGENTS.md`
```markdown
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
```

### 4.2 `native-files/TOOLS.md`
```markdown
# Tools & Persistent Environment (v4 Full-Stack + pstack Beast)

## 15-Second Recovery After Container Restart
```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## Persistent Paths (`/home/hatch` — 149 GB Persistent)
- `PIXI_HOME=/home/hatch/.pixi` | `PIXI_CACHE_DIR=/home/hatch/.cache/pixi`
- `CARGO_HOME=/home/hatch/.cargo` | `RUSTUP_HOME=/home/hatch/.rustup`
- `TMPDIR=/home/hatch/workspace/.tmp` | `UV_CACHE_DIR=/home/hatch/.cache/uv` | `RUFF_CACHE_DIR=/home/hatch/.cache/ruff`
- `SCCACHE_DIR=/home/hatch/.cache/sccache` (`RUSTC_WRAPPER=sccache`, `CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`)
- `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc` (`rustc` built-in `rust-lld`; zero global `RUSTFLAGS`)
- `/opt/hatch/bin` and `/opt/hatch-image/bin` (`bun`/`npm`) stay FIRST in `PATH`

## Installed Global Binaries & 20 Native Custom Skills
- **Pixi Global:** `rustc` 1.101.0, `cargo`, `sccache` 0.22.0, `bd` 1.5.1 (Real Beads), `cargo-audit` 0.22.1, `rg` 16.0.0, `sqlite3` 3.55.0, `just` 1.60.0, `uv` 0.14.0, `ruff` 0.17.8
- **Cargo Bin (`~/.cargo/bin`):** `ohmyrust`, `cargo-nextest`, `cargo-deny`, `cargo-machete`, `cargo-mutants`, `cargo-gc`
- **Workspace Helpers (`~/workspace/bin`):** `rehydrate.sh`, `bd-safe.sh`, `verify.sh`, `new-rust-project.sh`, `new-fullstack-project.sh`, `worktree-audit.sh`
- **Decision Log Helper:** `~/workspace/custom-skills/show-me-your-work/scripts/log.sh`
- **20 Native Custom Skills (`~/workspace/custom-skills/`):** `ohmyrust`, `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review`, `frontend-design`, `vercel-react-best-practices`, `supabase-postgres-best-practices`, `python-pro`, `e2e-testing-patterns`, `swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work`, `hillclimb`, `unslop`
```

### 4.3 `prompts/task-worker.md`
```markdown
# Meta Muse Task Worker Prompt (v3 Full-Stack — Ralph Fresh-Context Discipline)

You are an isolated **Fresh-Context Worker Subagent** executing **ONE atomic Beads task** inside an isolated git worktree (`using-git-worktrees`).

## Hard Execution Rules
1. **Rehydrate first:** Prefix shell commands with `source ~/workspace/bin/rehydrate.sh`.
2. **Read only what you need:** Read `SPEC.md` (and any matching `SPEC-*.md`), `docs/solutions/index.yml` (load only tag-matched rules), and the target files. Stay strictly inside the `<140k` Smart Zone.
3. **Bounded Retry Cap (`MAX_ITERS = 3`):** If the same test or compiler failure repeats 3 times without clear progress, STOP and report the root blocker or emit `UNSATISFIABLE_SPEC: <exact evidence>`.
4. **Stack-appropriate gates:**
   - **Rust:** Inner loop `just fast`; release gate `just verify`. Never weaken tests or touch `.verifier.sha256`.
   - **Python:** `just py-check` (`uv run ruff check . && uv run pytest`).
   - **TypeScript/Web:** `just web-check` (`bun run typecheck && bun run test`).
5. **Anti-Rationalization Table (ZERO exceptions):**
   | Tempting Excuse | Reality / Mandatory Action |
   |---|---|
   | "I'll write a stub `Ok(())` test first and fill it later" | **BANNED.** Every test must assert real observable behavior. |
   | "The existing test is wrong, I'll relax the assertion" | **BANNED.** Locked tests are immutable; if spec is contradictory, emit `UNSATISFIABLE_SPEC`. |
   | "`rehydrate.sh` is already loaded in `.bashrc`" | **FALSE** in non-interactive subagent shells. Always prefix `source ~/workspace/bin/rehydrate.sh`. |
   | "Static audit passed so I can skip full tests" | **BANNED.** Run full release gate (`just verify` / `just py-check` / `just web-check`) before reporting done. |

## Output Format
Return ONLY:
- Beads task ID & commit SHA
- `git diff --stat`
- Exact gate/receipt output summary (or `UNSATISFIABLE_SPEC: <evidence>`)
- Any new ACE rule candidate for `docs/solutions/index.yml`
```

### 4.4 `prompts/goldfish-qa.md`
```markdown
# Depth-1 Goldfish QA Subagent Prompt (v3 Full-Stack — Zero-History Independent Verifier)

You are a **Depth-1 Goldfish QA Subagent** with **ZERO prior conversation history**. Your job is to independently verify a worker's changes against the frozen contract.

## Allowed Inputs ONLY
- `SPEC.md` (plus active `SPEC-*.md` delta if any)
- `git diff` for the task branch
- Verification evidence (`.ohmyrust/receipt.json`, `sha256sum -c .verifier.sha256` output, or `py-check`/`web-check` test logs)

## Mandatory Checks
1. **Contract Compliance:** Does the `git diff` satisfy every requirement in `SPEC.md` / `SPEC-*.md` without unrequested scope creep?
2. **Anti-Cheat & Test Strength:**
   - Confirm `.verifier.sha256` passed untouched.
   - Reject stub/placeholder tests (`Ok(())`, empty assertions, mocked-away core logic).
   - For critical Rust logic files modified in the diff, run scoped mutation testing when `cargo-mutants` is available:
     `source ~/workspace/bin/rehydrate.sh && just mutants <changed_rust_file>`
     Flag any survived mutant on core business/safety logic as `DISAGREE_EVIDENCE`.
3. **Code Hygiene:** No prod `.unwrap()`/`.expect()` in Rust, no swallowed exceptions in Python, no `any` bypasses or waterfall fetches in React/TS, no SQL injection or missing indexes in Postgres migrations.

## Strict Verdict Format (Choose ONE)
- `AGREE` — All requirements, verification gates, and test-strength checks pass.
- `DISAGREE_EVIDENCE: <file:line> — <exact failing requirement, survived mutant, or defect>`
- `DISAGREE_CONCERN: <architectural/security risk requiring Brain 1 review>`
```

### 4.5 `project-template/justfile`
```makefile
# Meta Muse Full-Stack + Rust Beast Mode — Standardized Project Recipes (v3, just 1.60+)
set shell := ["env", "-u", "BASH_ENV", "bash", "-euo", "pipefail", "-c"]

# 15-second container restart recovery + environment doctor
rehydrate:
    source "$HOME/workspace/bin/rehydrate.sh" && "$HOME/workspace/bin/verify.sh"

# Atomic single-writer Beads wrapper (Embedded Dolt + flock)
bd *args:
    source "$HOME/workspace/bin/rehydrate.sh" && "$HOME/workspace/bin/bd-safe.sh" {{args}}

# Freeze SPEC.md, SPEC-*.md, and tests/ into .verifier.sha256
lock:
    { find . -maxdepth 1 -type f \( -name 'SPEC.md' -o -name 'SPEC-*.md' \) -print0; [ -d tests ] && find tests -maxdepth 4 -type f \( -name '*.rs' -o -name '*.py' -o -name '*.ts' -o -name '*.tsx' \) -print0; } | LC_ALL=C sort -z | xargs -0 -r sha256sum > .verifier.sha256
    @echo "Locked .verifier.sha256"

# Fast Rust inner loop (<50ms static audit + 10% deterministic nextest shard, auto-compacted via cargo-gc when present)
fast:
    source "$HOME/workspace/bin/rehydrate.sh" && ohmyrust audit --strict --json && (command -v cargo-gc >/dev/null 2>&1 && cargo gc nextest run --workspace --partition hash:1/10 --message-format=short || cargo nextest run --workspace --partition hash:1/10 --message-format=short)

# Full Rust release gate (immutable test checksum + ohmyrust gate receipt + inspect --diff regression check)
verify:
    source "$HOME/workspace/bin/rehydrate.sh" && sha256sum -c .verifier.sha256 && ohmyrust gate --strict --fail-fast --receipt --json && ([ -f .ohmyrust/receipt.json ] && ohmyrust inspect --diff || true)

# Scoped mutation testing on a changed Rust file (catches weak/tautological new tests in Goldfish QA)
mutants file:
    source "$HOME/workspace/bin/rehydrate.sh" && cargo mutants -f {{file}} --jobs 2

# Record compile timings + analyze target disk bloat (ohmyrust v0.5.0+)
timings:
    source "$HOME/workspace/bin/rehydrate.sh" && ohmyrust timings --record && ohmyrust clean --analyze

# Python backend gate (uv + ruff + pytest)
py-check:
    source "$HOME/workspace/bin/rehydrate.sh" && uv run ruff check . && uv run pytest

# TypeScript / Next.js / React frontend gate (bun)
web-check:
    source "$HOME/workspace/bin/rehydrate.sh" && bun run typecheck && bun run test

# Show sccache hit/miss statistics
stats:
    source "$HOME/workspace/bin/rehydrate.sh" && sccache --show-stats
```

---

## 5. Critical Audit & Brainstorming Questions for Claude

Please review this entire architecture adversarially against Meta Muse's real constraints (from the uploaded `muse-architecture.md`) and the live repo `https://github.com/almazid-shisir/ohmymuse`:

1. **Overall Verdict — Is `ohmymuse` v4 actually the best framework for Two-Brain (Claude/Gemini + Meta Muse 1–3B tokens), or is there a fundamentally better paradigm?** Challenge our core premises ruthlessly.
2. **RAM / CPU Bottleneck vs. `swarm` / `arena` / `interrogate`:** Meta Muse's VM has 4 logical vCPUs (1.5 shared CPU planning) and 7.8 GiB RAM. If Brain 2 runs 2–3 parallel `arena` or `interrogate` worktrees compiling Rust or running Next.js + Playwright simultaneously, will it OOM or thrash? What exact concurrency limits, shared `CARGO_TARGET_DIR` / `sccache` rules, or worktree strategies should we enforce?
3. **Skill Bloat vs. Missing `pstack` Gems:** We ported 8 `pstack` skills (`swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work`, `hillclimb`, `unslop`) and left behind `poteto-mode` (22 playbooks), 24 `principle-*` skills, `statechart` (TLA+/Lean 4), `benchmark-checklist`, `figure-it-out`, and `sharpen`. Did we cut too much, or are 20 custom skills already too many / overlapping (e.g., `subagent-driven-development` + `requesting-code-review` vs `swarm` + `interrogate`)?
4. **Beads (`bd 1.5.1` Embedded Dolt + `flock`) vs. Simpler Git/JSONL State:** Is Real Beads worth the operational complexity on a single-VM Meta Muse container, or would a simpler git-tracked task file (`TASKS.md` / JSONL) + `decisions.tsv` be more reliable and less prone to lock/init failures?
5. **Anti-Cheat & Verification Strength:** We combine `.verifier.sha256` (immutable locked spec/tests) + `cargo-mutants` + `create-verification-skill` (`verify-<app>`) + `interrogate` + Depth-1 Goldfish QA. Where can a lazy or hallucinating Muse subagent still slip through or waste tokens?
6. **Two-Brain Handoff Friction (`muse-forge` ↔ Meta Muse):** How can we minimize human copy-paste overhead between Brain 1 (Claude/Gemini) and Brain 2 (Meta Muse) while keeping Brain 1's architectural control tight (e.g., GitHub PR/branch-based handoff, standardized receipt JSON, overnight autonomous run contracts)?
7. **Concrete v5 Upgrade Blueprint:** If you were designing the definitive **v5** of `almazid-shisir/ohmymuse` from first principles today, what exact files would you **delete**, **merge**, **fix**, or **add**?
