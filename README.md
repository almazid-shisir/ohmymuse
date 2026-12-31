# Meta Muse Full-Stack + Rust Beast Kit (v3)

Production-ready, live-verified **Two-Brain Full-Stack Coding Agent Framework** for **Meta Muse (`muse.ai`, Spark 1.3 Linux VM)**.

Combines **Rust Systems Beast Mode** (`rustc 1.101.0`, `sccache`, `ohmyrust v0.5.0`, `cargo-nextest`, `cargo-mutants`, `cargo-gc`) with **Full-Stack Web, Python & Database Engineering** (`uv 0.14.0`, `ruff 0.17.8`, `bun`/`npm`, Postgres/SQLite, Playwright E2E) and **12 Battle-Tested Native Custom Skills** (zero plugin hooks, zero collisions with Muse's 59 system skills).

## 1-Command Day-0 Setup (HTTPS via `gh`, zero SSH)

```bash
gh auth status || gh auth login --git-protocol https --web
gh auth setup-git
gh repo clone almazid-shisir/muse-rust-beast-kit "$HOME/workspace/muse-rust-beast-kit"
cd "$HOME/workspace/muse-rust-beast-kit"
./scripts/bootstrap.sh
```

## 15-Second Container Restart Recovery

```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## What's Inside (v3 Full-Stack Edition)

1. **Locked Pixi Global Environment (`pixi-global/pixi.lock`, `conda-forge` `linux-64`):**
   - `rust 1.101.0` (built-in `rust-lld` + Ubuntu `/usr/bin/cc`), `sccache 0.22.0`, `beads 1.5.1` (Embedded Dolt), `cargo-audit 0.22.1`, `ripgrep 16.0.0`, `sqlite 3.55.0`, `just 1.60.0`, `uv 0.14.0`, `ruff 0.17.8`, `openssl`, `pkg-config`.
2. **Persistent Cargo CLI Tools (`~/.cargo/bin`):**
   - `ohmyrust` (CLI-only, never MCP), `cargo-nextest`, `cargo-binstall`, `cargo-deny`, `cargo-machete`, `cargo-mutants` (scoped mutation testing), `cargo-gc` (automatic `./target` compaction from `leostera/cargo-gc`).
3. **12 Native Custom Skills (`~/workspace/custom-skills/`, original bodies preserved):**
   - **Core Discipline (6 from `obra/superpowers` v7.1.0):** `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review`.
   - **Rust Beast (1 from `agnogad/ohmyrust` v0.5.0):** `ohmyrust`.
   - **Full-Stack Web / Backend / DB / E2E (5 official skills via `skills.sh`):** `frontend-design` (Anthropic), `vercel-react-best-practices` (Vercel Labs), `supabase-postgres-best-practices` (Supabase), `python-pro` (jeffallan), `e2e-testing-patterns` (wshobson).
4. **Anti-Cheat, Delta Specs & ACE Memory (`project-template/` + `prompts/`):**
   - Standardized `justfile` (`rehydrate`, `bd`, `lock`, `fast`, `verify`, `mutants`, `timings`, `py-check`, `web-check`, `stats`).
   - `SPEC.md.template` + `SPEC-delta.md.template` (`ADDED`/`MODIFIED`/`REMOVED` + `WHEN/THEN`).
   - `docs/solutions/index.yml` (ACE Delta-Counters `[id] helpful=X harmful=Y :: rule`).
   - `prompts/task-worker.md` (Ralph fresh-context `MAX_ITERS=3` + Anti-Rationalization Table) & `prompts/goldfish-qa.md` (Depth-1 Zero-History QA + scoped `cargo-mutants`).

## Quick Project Scaffolding

```bash
# Rust workspace / service / CLI / lib
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/new-rust-project.sh my-service workspace

# Full-stack / Python / Web project
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/new-fullstack-project.sh my-app fullstack
```
