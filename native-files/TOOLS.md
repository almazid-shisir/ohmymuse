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
