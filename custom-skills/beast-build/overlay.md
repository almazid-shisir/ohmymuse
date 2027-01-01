# The project's overlay

`brief.py` puts the block below into every brief, after the rulebook's own blocks. It is the `{PROJECT_RULES}` of this kit: what is true of this computer and of projects made with it.

```text
This computer and this project
- Begin every shell command with `source ~/workspace/bin/rehydrate.sh`. A new shell does not find the
  tools without it.
- Run builds, whole test suites and load tests through `~/workspace/bin/heavy.sh <command>`. It lets one
  heavy job run at a time: the computer has about 1.5 CPU and 6 GB for all agents together. One that
  hangs holds up everyone, so give it a limit: `heavy.sh timeout 1800 <command>`. Exit 124 is the limit:
  give more time to a job that was still moving. Exit 75 is a long queue: run it again.
- Test the area you changed here. The gate runs every check on your part afterwards.
- When a build is killed for lack of memory (SIGKILL, exit 137), run it once more with
  `CARGO_BUILD_JOBS=1`. When it still does not fit, leave it to GitHub: commit, name it under
  `Not verified:` with the words "does not fit on this computer", and give your verdict on the rest.
  GitHub runs every test of the part, and its log goes to the next agent.
- Commit after every step that works. This computer can reset at any moment. Your folder is also saved
  to GitHub about once a minute, on its own.
- The lead's script pushes your branch, opens its pull request with your report as the text, and merges
  it. Leave these three acts and PROGRESS.md to it.
- Look at a screen with your own eyes. For an app on this computer use Bloodwright, each agent with its
  own session: `bloodwright -s <part> open http://127.0.0.1:<port> --capture`, then
  `snapshot --interactive`, `click`, `fill`, `screenshot`, and `console` for the errors of the page. When
  a page does not work there, add `--engine chromium`, then try `playwright-cli`. Muse's own browser is
  for public websites: it cannot open this computer's addresses.
- Look at a desktop app on the virtual screen: `~/workspace/bin/screen.sh --help`. Run `export
  SCREEN_NAME=<part>` first, so that each agent has a screen of its own.
- Take a free port for every server you start: `bash tools/port.sh`. Other agents test at the same time.
  Start it in the background with its output in a file, `<command> > /tmp/<part>-<port>.log 2>&1 &`. In the
  foreground it can stall your shell.
- Look up a library before you write code against it: `ctx7 library <name> "<question>"`, then
  `ctx7 docs <id> "<question>"`. When Context7 has no answer, read the library's repository on GitHub.
- Install what is missing yourself: `~/workspace/bin/add-tool.sh <name>` for a program, the package
  manager of the project for a library. Name it in your report.
- Report a line of SPEC.md or a test that looks wrong as `SPEC PROBLEM:` with the evidence, and go on
  with what it does not touch.
- Follow the `Instead:` line that git prints after `REFUSED`.
- End your whole task at a security notice from Muse itself. Run nothing more, and report FLAGGED with
  the exact command and the words of the notice. The lead takes it to the user.
- Hold the [guard] lines by your own care: no hook runs on this computer. The toolbox and the kit they
  mention are not installed either. Do such a step with git and gh.
- Open files and run commands to find things out. Report only names, numbers and results you saw.
- Read a file again right before you edit it. Every line that your new text leaves out is deleted.
- Follow the conventions of the existing code where a document other than SPEC.md disagrees with it, and
  point out each such place in your report.
- Build everything the task names, for real: no stub, no placeholder, no TODO, and no easier version
  that only passes the tests.
- Make the smallest change that meets the task, with its tests. Do not refactor unrelated code, and
  leave out options and files nobody asked for.
- Do not think out loud in code comments.
- An error, a timeout or a missing tool is part of the work: find the cause and try another way.
  BLOCKED is for what only someone else can change and, when you build or fix, for a check that failed
  in three rounds.
- Nobody can answer you while you work. Before you end, read your last paragraph: if it is a plan, a
  question or a promise, do that work now.
```

The lines from `Open files` on are here because their effect was measured, or because Anthropic, Meta or OpenCode publish them for their own agents. `library/README.md` names the source of each.
