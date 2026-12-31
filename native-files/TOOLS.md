<!-- ohmymuse start -->
# Tools

Scripts in `~/workspace/bin/`. Each says more with `--help`:
- `ready.sh` checks this computer and repairs it. `READY` means you can work.
- `rehydrate.sh` makes the tools known to a shell. Start every command in a subagent or a scheduled job with `source ~/workspace/bin/rehydrate.sh`.
- `new-project.sh <name> --spec <file>` makes a project from a spec, in a private GitHub repository. It also takes in a new version of the spec.
- `next.py <project>` drives a build: it does the next steps and prints which subagents to start. `next.py pause <project>` stops it, and `next.py go <project>` goes on.
- `add-tool.sh <name>` installs a program and remembers it for the next setup.
- `heavy.sh <command>` runs one heavy job and makes the others wait. Use it for builds, whole test suites and `bash tools/gate.sh`.
- `login.sh` shows the link and the code for the user to connect GitHub.
- `sync.sh status` shows when each project was last saved to GitHub. `sync.sh once` saves now.
- `screen.sh` gives a desktop app a screen, to see and use it.
- `brief.py` writes the brief of a subagent. `spec.py check <file>` checks a spec.

On this computer:
- From Muse: Python 3.12, Node 24, Bun, gcc, git, gh, rg, jq, ffmpeg, sqlite3.
- From this kit: Rust, `ohmyrust`, Blood, Clang, uv, ruff, Context7 (`ctx7`), Bloodwright, Playwright. Use `ohmyrust` as a command. Its MCP server is not installed.
- Look at a page in this order: your own browser, then `bloodwright`, then `playwright-cli`. Your own browser cannot open an address of this computer such as `127.0.0.1`, so start with `bloodwright` for an app you build here.
- Reach GitHub with `gh` and HTTPS. Direct SSH and database connections are blocked.
- Docker is not here. GitHub runs what needs it.
- `~/workspace/library/` holds pstack, Superpowers, the AI Rulebook, GSD and Ralph. Start with its `muse.md`.
<!-- ohmymuse end -->
