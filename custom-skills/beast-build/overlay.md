# The project's overlay

`brief.py` puts the block below into every brief, after the rulebook's own blocks. It is the `{PROJECT_RULES}` of this kit: what is true of this computer and of projects made with it.

```text
This computer and this project
- Begin every shell command with `source ~/workspace/bin/rehydrate.sh`. A new shell does not find the
  tools without it.
- Run builds, whole test suites and load tests through `~/workspace/bin/heavy.sh <command>`. It lets one
  heavy job run at a time: the computer has about 1.5 CPU and 6 GB for all agents together.
- Test the area you changed here. GitHub runs every check on your pull request.
- Commit after every step that works. This computer can reset at any moment. Your folder is also saved
  to GitHub about once a minute, on its own.
- Leave SPEC.md, REVIEW.md, tests/acceptance/, tools/ and .github/ exactly as they are. Report one that
  looks wrong as `SPEC PROBLEM:` with the evidence, and go on with what it does not touch.
- Follow the `Instead:` line that git prints after `REFUSED`.
- Bring your branch up to date by merging the base in, then push normally.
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
