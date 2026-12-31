# muse-rust-beast-kit (v4 Full-Stack + pstack Beast Edition)

Production-ready, restart-proof **Brain 2 (Meta Muse Spark 1.3 VM)** Full-Stack & Rust coding kit engineered to pair with **Brain 1 (Gemini / Claude Opus running `muse-forge`)**.

## Quickstart (Meta Muse VM — 1 Command)

```bash
gh repo clone almazid-shisir/muse-rust-beast-kit ~/workspace/muse-rust-beast-kit   && cd ~/workspace/muse-rust-beast-kit   && ./scripts/bootstrap.sh
```

After any container restart (15-second rehydration):
```bash
source ~/workspace/bin/rehydrate.sh && ~/workspace/bin/verify.sh
```

## What's Inside (v4)

- **Locked Pixi Global Stack (`/home/hatch/workspace/pixi-global`):** `rust 1.101.0` (`/usr/bin/cc` + built-in `rust-lld`), `sccache 0.22.0`, `beads 1.5.1` (Embedded Dolt via `flock`-guarded `bd-safe.sh`), `cargo-audit`, `ripgrep`, `sqlite`, `just`, `uv`, `ruff`.
- **Rust CLI Tools (`~/.cargo/bin`):** `ohmyrust` (CLI-only), `cargo-nextest`, `cargo-binstall`, `cargo-deny`, `cargo-machete`, `cargo-mutants`, `cargo-gc`.
- **6 Lean Native Files (`~/IDENTITY.md` .. `~/MEMORY.md`):** ~1,300 est. tokens total for ~95% prompt caching.
- **20 Native Custom Skills (`~/workspace/custom-skills/`, zero collisions with Muse's 59 system skills):**
  - **6 Superpowers v7.1.0:** `systematic-debugging`, `test-driven-development`, `verification-before-completion`, `subagent-driven-development`, `using-git-worktrees`, `requesting-code-review`.
  - **8 Multi-Agent Beast & Rigor Skills (adapted from `cursor/plugins/pstack`, MIT):** `swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work` (with `scripts/log.sh`), `hillclimb`, `unslop` — 100% stripped of Cursor paths/commands and mapped to Meta Muse's native `subagent`, `rehydrate.sh`, `gh`, and persistent `/home/hatch`.
  - **6 Full-Stack Domain Skills:** `ohmyrust`, `frontend-design`, `vercel-react-best-practices`, `supabase-postgres-best-practices`, `python-pro`, `e2e-testing-patterns`.
- **Workspace Helpers (`~/workspace/bin/`):** `rehydrate.sh`, `bd-safe.sh`, `verify.sh`, `new-rust-project.sh`, `new-fullstack-project.sh`, `worktree-audit.sh`.

## Scaffolding New Projects

```bash
source ~/workspace/bin/rehydrate.sh
~/workspace/bin/new-fullstack-project.sh my-app fullstack   # rust | python | web | fullstack
cd ~/workspace/projects/my-app
just bd ready
```

## Attribution

Multi-agent orchestration and rigor skills (`swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `show-me-your-work`, `hillclimb`, `unslop`) and `worktree-audit.sh` are adapted for Meta Muse from [`cursor/plugins/pstack`](https://github.com/cursor/plugins/tree/main/pstack) (MIT License, by Lauren Tan / `@poteto`).
