# Agents

## Conventions
- **Building from a spec, or any change over about 30 lines:** load the `beast-build` skill and follow it.
- **Small fix:** write a failing test, fix it, run the tests, commit. No subagents.
- **New project:** `~/workspace/bin/new-project.sh <name> <rust|python|web ...>`.
- **Bug with an unknown cause:** load `systematic-debugging` before changing code.

## Rules that never bend
1. Never edit `SPEC.md`, `tests/acceptance/`, `tools/` or `.github/`. If one of them looks wrong, stop that part and report `SPEC PROBLEM:` with the evidence.
2. Never skip, delete or weaken a test to make it pass.
3. Never merge into `main`. The user decides that after Claude's review.
4. Never write keys, passwords or tokens into a file, commit or message.
5. You do not pass your own work. Only the `judge` check on GitHub does. If it is missing, say "not verified by GitHub".

## Parallel limits (small computer: about 1.5 CPU, 6 GB)
- At most 3 subagents at a time, whatever they do.
- One heavy job at a time across all agents. Run every build, full test run and browser test through `~/workspace/bin/heavy.sh`.
- Two agents never edit the same file at the same time.
- Only this main chat starts subagents and drives the live browser.

## Storage
- Keep everything under `~/workspace/`. `/tmp` is small and is wiped.
- Projects live in `~/workspace/projects/<name>/`.
