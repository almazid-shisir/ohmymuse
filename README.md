# Meta Muse Rust Beast Kit (`muse-rust-beast-kit` v2)

Complete, live-verified, 1-command **Rust Beast Mode** template & bootstrap repository for **Meta Muse (`muse.ai`, Spark 1.3)** running on persistent `/home/hatch` (149 GB). Designed for the **Two-Brain Super-Controller** workflow (Brain 1 = Gemini with `muse-forge` Mode 5 ↔ Brain 2 = Meta Muse Spark 1.3).

## What Is Included (v2 — Audited Against `muse-architecture.md`)

- **`native-files/`** — Lean 6-file Meta Muse core (`IDENTITY.md`, `SOUL.md`, `USER.md`, `AGENTS.md`, `TOOLS.md`, `MEMORY.md`) totaling ~830 words (~1,080 est. tokens, Smart Zone `<140k` / reset `210k`, post-compaction skill re-read rule, Tier 0/1/2 router, `UNSATISFIABLE_SPEC` escape hatch).
- **`pixi-global/pixi.toml` + `pixi.lock`** — Live-verified `conda-forge` (`linux-64`) lockfile pinning:
  - `rust` `1.101.0` (built-in `rust-lld`), `sccache` `0.22.0`, `beads` `1.5.1` (Embedded Dolt), `cargo-audit` `0.22.1`, `ripgrep` `16.0.0`, `sqlite` `3.55.0`, `just` `1.60.0`, `openssl`, `pkg-config`.
- **`custom-skills/` (7 Native Meta Muse Skills)** — Installed directly into `~/workspace/custom-skills/` with sharp `skill.yaml` descriptors (zero collisions with Muse's 59 system skills, zero dead `.muse-plugin` commands):
  - `ohmyrust` (v0.5.0 CLI-only override — zero MCP schema bloat)
  - 6 curated `obra/superpowers` v7.1.0 skills with `MUSE.AI RUNTIME BRIDGE` headers: `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review`.
- **`scripts/`**:
  - `bootstrap.sh` — Idempotent 1-command installer with pre-flight disk/linker/HTTPS egress checks, `flock`, `gh auth token` reuse for `cargo-binstall`, backup-first native file install, locked Pixi install, and 7 native custom skills.
  - `rehydrate.sh` — **15-second container-reset recovery** (appends after `/opt/hatch/bin` so 414 connector CLIs are never shadowed, normalizes empty `USER`, guards `RUSTC_WRAPPER=sccache`, sets `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc`, no global `RUSTFLAGS`).
  - `bd-safe.sh` — Atomic `flock -w 60 .beads/bd.lock` wrapper with parent-directory `.beads/` discovery.
  - `new-rust-project.sh` — Phase 3 project scaffolder (`ohmyrust new` + `pixi.toml`/`pixi.lock` + `justfile` + `bd init` + `SPEC.md` + `.verifier.sha256`).
  - `verify.sh` — Full health, PATH-shadowing, `flock`, 7-skill, token budget, and `ohmyrust doctor --json` verifier.
- **`project-template/` & `prompts/`** — Starter `pixi.toml`/`pixi.lock`, `justfile`, `SPEC.md.template`, `docs/solutions/README.md`, `tests/acceptance_smoke.rs`, `prompts/goldfish-qa.md`, and `prompts/task-worker.md`.

## 1-Command Setup on Meta Muse (HTTPS via `gh` — Never SSH)

> **Important:** SSH (`git@github.com:...`) is **Deny** by default on `muse.ai`. Authenticate via pre-installed `gh` over HTTPS:

```bash
gh auth status || gh auth login --git-protocol https --web
gh auth setup-git
gh repo clone almazid-shisir/muse-rust-beast-kit "$HOME/workspace/muse-rust-beast-kit"
cd "$HOME/workspace/muse-rust-beast-kit"
./scripts/bootstrap.sh
```

## 15-Second Recovery After Container Restart

Non-interactive shells (`process`, `workflow`, `subagent`) do not read `~/.bashrc`. Run:

```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## Starting a New Rust Project (Phase 3)

```bash
source ~/workspace/bin/rehydrate.sh
~/workspace/bin/new-rust-project.sh nibir-core workspace
```

Inside the project, use standardized `just` recipes: `just fast`, `just verify`, `just lock`, `just bd ready`, `just stats`.
