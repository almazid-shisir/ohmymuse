# Tools & Persistent Environment

## 15-Second Recovery After Container Restart
```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## Persistent Paths (`/home/hatch` — 149 GB Persistent)
- `PIXI_HOME=/home/hatch/.pixi`
- `PIXI_CACHE_DIR=/home/hatch/.cache/pixi`
- `CARGO_HOME=/home/hatch/.cargo`
- `RUSTUP_HOME=/home/hatch/.rustup`
- `TMPDIR=/home/hatch/workspace/.tmp` (avoids 512 MB `/tmp` OOM during Rust builds)
- `SCCACHE_DIR=/home/hatch/.cache/sccache` (`SCCACHE_CACHE_SIZE=20G`, `SCCACHE_BASEDIRS=/home/hatch/workspace`)
- `RUSTC_WRAPPER=sccache` (with `CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`, `CARGO_PROFILE_DEV_DEBUG=line-tables-only`)
- `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc` + `RUSTFLAGS="-C debuginfo=1"` (`rustc` 1.101+ uses built-in `rust-lld` automatically)

## Installed Global Binaries
- **Pixi Global (`~/workspace/pixi-global/.pixi/envs/default/bin`):** `rustc`, `cargo`, `sccache`, `bd` (Real Beads), `cargo-audit`, `rg`, `sqlite3`, `just`
- **Cargo Bin (`~/.cargo/bin`):** `ohmyrust`, `cargo-nextest`, `cargo-deny`, `cargo-machete`
- **Workspace Helpers (`~/workspace/bin`):** `rehydrate.sh`, `bd-safe.sh`, `verify.sh`, `new-rust-project.sh`
- **On-Demand Skills (`~/workspace/custom-skills`):** `ohmyrust/`
- **Plugins (`~/workspace/tools/superpowers`):** `obra/superpowers` v7.1.0 (native `.muse-plugin`)
