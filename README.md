# Meta Muse Rust Beast Kit (`muse-rust-beast-kit`)

Complete, live-verified, 1-command **Rust Beast Mode** template & bootstrap repository for **Meta Muse (Spark 1.3)** running on persistent `/home/hatch` (149 GB). Designed for the **Two-Brain Super-Controller** workflow (Brain 1 = Gemini with `muse-forge` Mode 5 ↔ Brain 2 = Meta Muse Spark 1.3).

## What Is Included (Live-Verified, Pre-Locked)

- **`native-files/`** — Lean 6-file Meta Muse core (`IDENTITY.md`, `SOUL.md`, `USER.md`, `AGENTS.md`, `TOOLS.md`, `MEMORY.md`) totaling ~800 words (~1,040 est. tokens, ~95% prompt caching, Smart Zone `<140k` / reset `210k`, Tier 0/1/2 router, `UNSATISFIABLE_SPEC` escape hatch).
- **`pixi-global/pixi.toml` + `pixi.lock`** — Live-verified `conda-forge` (`linux-64`) lockfile pinning:
  - `rust` `1.101.0` (with built-in `rust-lld`), `sccache` `0.22.0`, `beads` `1.5.1` (Embedded Dolt, 0 MB idle RAM), `cargo-audit` `0.22.1`, `ripgrep` `16.0.0`, `sqlite` `3.55.0`, `just` `1.60.0`, `openssl`, `pkg-config`.
- **`plugins/superpowers/`** — Vendored **`obra/superpowers` v7.1.0** with native `.muse-plugin/plugin.json` (zero external clone friction).
- **`custom-skills/ohmyrust/`** — Vendored **`agnogad/ohmyrust` v0.5.0** on-demand custom skill + Meta Muse `skill.yaml` (**CLI-over-MCP** — zero per-turn MCP schema bloat).
- **`scripts/`**:
  - `bootstrap.sh` — Idempotent 1-command installer (backs up existing native files first, installs Pixi + locked env + `cargo-nextest` + `ohmyrust` + `cargo-deny` + `cargo-machete` + vendored skills/plugins inside `/home/hatch`).
  - `rehydrate.sh` — **15-second container-reset recovery** (`PIXI_HOME`, `PIXI_CACHE_DIR`, `CARGO_HOME`, `TMPDIR=~/workspace/.tmp`, `RUSTC_WRAPPER=sccache`, `CARGO_INCREMENTAL=0`, `CARGO_BUILD_JOBS=2`, `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=/usr/bin/cc`, `RUSTFLAGS="-C debuginfo=1"`, `PKG_CONFIG_PATH`).
  - `bd-safe.sh` — Atomic `flock -w 60 .beads/bd.lock` wrapper for Real Beads Embedded Dolt.
  - `new-rust-project.sh` — Phase 3 project scaffolder (`ohmyrust new` + `pixi.toml`/`pixi.lock` + `bd init` + `SPEC.md` + `.verifier.sha256`).
  - `verify.sh` — Full health, `RUSTC_WRAPPER` conflict, token budget, and `ohmyrust doctor --json` verifier.
- **`project-template/`** — Starter `pixi.toml`/`pixi.lock`, `SPEC.md.template`, `docs/solutions/README.md`, and `tests/acceptance_smoke.rs`.

## 1-Command Setup on Meta Muse

Paste into Meta Muse (or run inside Muse's terminal after authenticating `gh` / git):

```bash
git clone https://github.com/almazid-shisir/muse-rust-beast-kit.git ~/workspace/muse-rust-beast-kit
cd ~/workspace/muse-rust-beast-kit
./scripts/bootstrap.sh
```

> **Note:** After `./scripts/bootstrap.sh` finishes, approve the `superpowers` plugin if prompted (`muse plugins approve superpowers`).

## 15-Second Recovery After Container Restart

Everything inside `/home/hatch` survives restarts; only `/tmp`, `/usr/local`, `/opt`, and ephemeral shell state reset. Run:

```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## Starting a New Rust Project (Phase 3)

```bash
~/workspace/bin/new-rust-project.sh nibir-core workspace
```

Then paste your frozen `SPEC.md` from Gemini (Brain 1), write acceptance tests in `tests/`, lock them (`sha256sum SPEC.md tests/**/*.rs > .verifier.sha256`), and launch Phase 4 tasks via `~/workspace/bin/bd-safe.sh`.
