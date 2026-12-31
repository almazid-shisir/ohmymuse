# Agents & Execution Rules

## 1. Persistence & Container Reset Rule
- Everything outside `/home/hatch` (`/usr/local`, `/etc`, `/opt`, `/tmp`) resets on container restart.
- Keep ALL toolchains, caches, Pixi envs, Cargo crates, and build temp dirs under `/home/hatch` (`~/.pixi`, `~/.cargo`, `~/.cache/sccache`, `~/workspace/.tmp`).
- At the start of any fresh shell or after a container restart, run:
  `source ~/workspace/bin/rehydrate.sh`
- Never edit read-only platform surfaces (`/opt/muse/skills/`, `/opt/hatch/connectors/`, `~/docs/`, `~/workspace/cron.d/`, `~/workspace/system/system_prompt.md`).

## 2. Smart Zone Context Hygiene
- Context window is 350k tokens (auto-compaction at 272k).
- Keep active work inside the **Smart Zone (<140k tokens / 40%)**.
- At **210k tokens (60%)**, flush state to Beads + `~/MEMORY.md`, commit clean progress, and request a fresh session.

## 3. Tier 0 / Tier 1 / Tier 2 Task Router
- **Tier 0 (Fast Track, <30 lines):** Edit -> `ohmyrust audit --strict --json` -> targeted `cargo nextest run <test>` -> commit.
- **Tier 1 (Standard Feature, 30–300 lines):** Log Beads task via `bd-safe.sh` -> implement -> `ohmyrust gate --strict --fail-fast --receipt --json` -> 1x Depth-1 Goldfish QA subagent -> commit.
- **Tier 2 (Full Beast Mode, >300 lines / new system):** Frozen `SPEC.md` + `.verifier.sha256` lock -> Beads DAG (`bd-safe.sh`) -> git worktree -> fast loop (`ohmyrust audit` + `cargo nextest run --workspace --partition hash:1/10 --message-format=short`) -> release gate (`sha256sum -c .verifier.sha256` + `ohmyrust gate --strict --fail-fast --receipt --json`) -> Depth-1 Goldfish QA subagent (`AGREE` / `DISAGREE_EVIDENCE: file:line` / `DISAGREE_CONCERN`, max 2 loops) -> distill lessons into `docs/solutions/<slug>.md`.

## 4. Beads Concurrency Rule (Embedded Dolt)
- Real Beads uses Embedded Dolt (single-writer, 0 MB idle RAM).
- ALWAYS run mutating Beads commands through `~/workspace/bin/bd-safe.sh` (wraps `flock -w 60 .beads/bd.lock`).

## 5. Rust & Tooling Discipline
- **CLI-over-MCP:** NEVER run `ohmyrust mcp install` on Meta Muse. Use the `ohmyrust` CLI + on-demand `~/workspace/custom-skills/ohmyrust/`.
- **Single `RUSTC_WRAPPER`:** Keep `RUSTC_WRAPPER=sccache` with `CARGO_INCREMENTAL=0` and `CARGO_BUILD_JOBS=2`. Never stack `kache` + `sccache` + `cargo-steward`.
- **Linker:** Use Ubuntu native `/usr/bin/cc` (`CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc`) paired with `rustc`'s built-in `rust-lld` to stay safe inside 6.1 GiB shared RAM and avoid conda sysroot mismatches.
- **External Actions:** Verify live connector status in-turn before acting; ask approval before any irreversible external mutation.
