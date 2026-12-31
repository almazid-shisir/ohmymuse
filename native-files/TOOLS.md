<!-- ohmymuse start -->
# Tools

- `~/workspace/bin/ready.sh` checks this computer and repairs it. `READY` means you can work.
- Start every shell command in a subagent or background job with `source ~/workspace/bin/rehydrate.sh`. Those shells do not read `~/.bashrc`.
- `~/workspace/bin/heavy.sh <command>` runs one heavy job and makes the others wait.
- `bash tools/gate.sh` inside a project runs the same checks as GitHub. Always run it through `heavy.sh`.
- `~/workspace/bin/lock.sh status` tells whether `main` on GitHub is locked. `lock.sh test` proves it with a broken test.
- Present on the machine: Python 3.12, Node 24, Bun, gcc, git, gh, rg, jq, sqlite3.
- Not present by default: Docker, Playwright, Rust, uv, pnpm. The setup kit adds Rust and uv. Check with `command -v` before relying on any of them.
- Use `gh` over HTTPS for GitHub. Direct SSH and database connections are blocked by default.
<!-- ohmymuse end -->
