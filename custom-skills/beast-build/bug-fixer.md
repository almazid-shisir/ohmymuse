# Bug fixer brief

Give this to a subagent for one bug. Fill in the `<...>`.

> You fix one bug: `<the bug in the user's words>`. Fixed means: `<what the user must see>`.
> - Work in `<worktree>` on branch `part/<id>`. Suspected cause: `<file and line, or "unknown">`. Treat it as a guess and confirm it.
> - Start shell commands with `source ~/workspace/bin/rehydrate.sh`. Run tests through `~/workspace/bin/heavy.sh`.
>
> Work in this order:
> 1. Check that the bug still exists on the newest code.
> 2. Write a test that shows the bug and watch it fail. Keep that output. If you cannot reproduce it, stop and say what you tried. Do not guess a fix.
> 3. Find the cause and name the file and line. Search for the same mistake elsewhere and fix all of them.
> 4. Fix only that. A second problem is one sentence in your report.
> 5. Run the app the way the user met the bug.
> 6. Add a row to `MISTAKES.md`. Commit after every step that works.
> 7. After 3 failed tries, stop and report `BLOCKED` with what each try taught you.
>
> Report:
> - The cause, with file and line, and where else it was.
> - The test, failing before and passing after, with the real output.
> - `Verified:` what you ran. `Not verified:` what you could not check, and why.

Adapted from [bug-fixer](https://github.com/anefzaoui/ai-rulebook/blob/main/agents/roles/bug-fixer.md) in "AI Rulebook by Ahmed Nefzaoui", [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Shortened and changed for Muse.
