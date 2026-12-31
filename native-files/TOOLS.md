<!-- ohmymuse start -->
# Tools

Scripts in `~/workspace/bin/`:
- `ready.sh` checks this computer and repairs it. `READY` means you can work.
- `rehydrate.sh` makes the tools known to a shell. Start every command in a subagent or a scheduled job with `source ~/workspace/bin/rehydrate.sh`.
- `heavy.sh <command>` runs one heavy job and makes the others wait. Use it for builds, whole test suites and `bash tools/gate.sh`.
- `brief.py` writes the brief of a subagent. `brief.py list` shows every kind.
- `sync.sh status` shows when each project was last saved to GitHub. `sync.sh once` saves now.
- `github-login.sh` shows the link and the code for the user to connect GitHub.
- `new-project.sh`, `lock.sh` and `verify.sh` say what they do with `--help`.

On this computer:
- From Muse: Python 3.12, Node 24, Bun, gcc, git, gh, rg, jq, sqlite3.
- From this kit: Rust, `ohmyrust`, Blood, Clang, uv, ruff. Use `ohmyrust` as a command. Its MCP server is not installed.
- Not here: Docker, Playwright and a browser that opens `localhost`. GitHub runs the tests of a screen.
- Reach GitHub with `gh` and HTTPS. Direct SSH and database connections are blocked.
- `~/workspace/library/` holds pstack, Superpowers and the AI Rulebook. Start with its `muse.md`.
<!-- ohmymuse end -->
