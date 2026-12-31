# The project's overlay

`brief.py` puts the block below into every brief, after the rulebook's own blocks. It is the `{PROJECT_RULES}` of this kit: what is true of this computer and of projects made with it.

```text
This computer and this project
- Begin every shell command with `source ~/workspace/bin/rehydrate.sh`. A new shell does not find the
  tools without it.
- Run builds, whole test suites and load tests through `~/workspace/bin/heavy.sh <command>`. It lets one
  heavy job run at a time: the computer has about 1.5 CPU and 6 GB for all agents together.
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
  own session: `bloodwright -s <part> open http://127.0.0.1:<port>`, then `snapshot --interactive`,
  `click`, `fill`, `screenshot`. When a page does not work there, add `--engine chromium`, then try
  `playwright-cli`. Muse's own browser is for public websites: it cannot open this computer's addresses.
- Look at a desktop app on the virtual screen: `~/workspace/bin/screen.sh --help`.
- Take a free port for every server you start: `bash tools/port.sh`. Other agents test at the same time.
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
- Follow the conventions of the existing code where a document disagrees with it, and point out each
  such place in your report.
- Make the smallest change that meets the task, with its tests. Leave out refactoring, extra options and
  files nobody asked for.
- Keep going until the task is done, or until you can say exactly what blocks it.
```

`Make the smallest change`, `Follow the conventions of the existing code` and `Open files and run commands` are here because their effect was measured. The papers are in the README.
