# Tools & Persistent Environment

## 15-Second Recovery After Container Restart
```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## Persistent Paths (`/home/hatch` — 149 GB Persistent)
- `PIXI_HOME=/home/hatch/.pixi` | `PIXI_CACHE_DIR=/home/hatch/.cache/pixi`
- `CARGO_HOME=/home/hatch/.cargo` | `RUSTUP_HOME=/home/hatch/.rustup`
- `TMPDIR=/home/hatch/workspace/.tmp` (avoids 512 MB `/tmp` OOM)
- `SCCACHE_DIR=/home/hatch/.cache/sccache` (`SCCACHE_CACHE_SIZE=20G`, `SCCACHE_IDLE_TIMEOUT=0`, `SCCACHE_IGNORE_SERVER_IO_ERROR=1`)
- `RUSTC_WRAPPER=sccache` (`CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`, `CARGO_PROFILE_DEV_DEBUG=line-tables-only`, `CARGO_PROFILE_RELEASE_DEBUG=none`)
- `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc` (`rustc` 1.101+ uses built-in `rust-lld`; no global `RUSTFLAGS`)
- `/opt/hatch/bin` and `/opt/hatch-image/bin` remain FIRST in `PATH` (zero connector CLI shadowing)

## Installed Global Binaries & Native Skills
- **Pixi Global (`~/workspace/pixi-global/.pixi/envs/default/bin`):** `rustc` 1.101.0, `cargo`, `sccache` 0.22.0, `bd` 1.5.1 (Real Beads), `cargo-audit` 0.22.1, `rg` 16.0.0, `sqlite3` 3.55.0, `just` 1.60.0
- **Cargo Bin (`~/.cargo/bin`):** `ohmyrust`, `cargo-nextest`, `cargo-deny`, `cargo-machete`
- **Workspace Helpers (`~/workspace/bin`):** `rehydrate.sh`, `bd-safe.sh`, `verify.sh`, `new-rust-project.sh`
- **Native Custom Skills (`~/workspace/custom-skills/`, 7 skills):** `ohmyrust`, `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review`
- **QA & Worker Prompts (`~/workspace/prompts/`):** `goldfish-qa.md`, `task-worker.md`
