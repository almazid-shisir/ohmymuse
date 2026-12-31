---
name: beast-build
description: "Build a project or feature from SPEC.md with up to 3 parallel subagents, wave by wave, with GitHub as the judge. Use when the user hands over a SPEC.md or asks to build, continue or resume a spec."
---

# Beast build

Based on pstack's swarm, arena and interrogate (MIT, Lauren Tan), sized for the Muse computer.

The main chat is the lead. It plans, starts subagents, checks and merges. It writes code itself only for a part that is too small to hand over.

## 1. Read and check
Run `~/workspace/bin/ready.sh` first and wait for `READY`.

1. Read `SPEC.md` fully. It lists the parts, what each part depends on, and how each part is judged.
2. Read `PROGRESS.md` if it exists, and check it against git. Git wins when they differ. A worktree in `git worktree list` with no running builder was cut off by a reset. Start a new builder in that same worktree and tell it to continue from the last commit.
3. Run `~/workspace/bin/lock.sh status`. If it says `NOT LOCKED`, tell the user before you build. Nothing but your own care then keeps broken code out of `main`. Run `lock.sh test` once in a new project.
4. If the spec contradicts itself or cannot be built, report `SPEC PROBLEM:` with the evidence. Keep building the parts it does not touch.

## 2. Plan the waves
1. A wave is a set of parts that need nothing from each other and touch different files.
2. Put shared things first and alone: database tables, shared types, project setup, dependencies.
3. If two parts need the same file, put them in different waves.
4. Write the waves in `PROGRESS.md`: part, files it may edit, status.
5. Create the branch `build/<feature>` from `main`.

If a wave holds one part, use one builder. That is normal, not a failure.

## 3. Build one wave
Start up to 3 builders together. Each gets its own git worktree under `.worktrees/` (listed in `.gitignore`) and its own branch `part/<id>`. A builder does not see this chat, so its brief must hold:
- the goal, and the exact text of its part from the spec
- the files it may edit, and "edit nothing else"
- the check command: `~/workspace/bin/heavy.sh bash tools/gate.sh <build branch>`
- "Write the failing test first. Then make it pass."
- "Start shell commands with `source ~/workspace/bin/rehydrate.sh`."
- "Commit after every step that works. The computer can reset at any moment."
- "After 3 failed tries at the same problem, stop and report `BLOCKED` with the error."
- "If git answers `REFUSED`, follow its `Instead:` line. Never use `--no-verify`."
- "Report `PASS`, `ISSUES` or `BLOCKED`, then `Verified:` with the command you ran and its output, and `Not verified:` with what you did not check."

For a bug, use [bug-fixer.md](bug-fixer.md) as the brief instead.

## 4. Check the wave
1. Read each diff. Send it back if it edits a file outside its list.
2. Rerun the part's tests yourself. A report is not proof.
3. Start one fresh subagent with [reviewer.md](reviewer.md). It did not build the part and it changes nothing. Check each finding yourself, then send real ones back to the builder. For login, payment, data deletion or anything security related, use the `interrogate` skill as well.
4. If the part has a screen, open it in the browser from the main chat and use it like a customer.
5. Open a pull request from `part/<id>` into `build/<feature>`. Its text needs a `Verified:` and a `Not verified:` line, or the gate is red. Merge it only when `gate` and `judge-part` on GitHub are both green (`gh pr checks`). If a check is missing, do not merge. Tell the user what is missing.
6. If the judge was red after a builder said `PASS`, or the reviewer found a real bug, add a row to `MISTAKES.md` and the test that would have caught it.
7. Tick the part in `PROGRESS.md` as `- [x] <id>`, commit it, remove the worktree, start the next wave. The gate retests every ticked part.

## 5. Try two versions (rare)
Use this only when a choice is hard to undo and the spec leaves it open. Use the `arena` skill with two builders. Pick by running the same tests on both, not by which explanation sounds better.

## 6. Finish
1. Run the whole app from a clean copy, then `~/workspace/bin/heavy.sh bash tools/gate.sh main`.
2. Open one pull request from `build/<feature>` into `main`. Here the check is called `judge` and runs every acceptance test. List every requirement in the spec with its proof under `Verified:`, and everything that is not done or not tested under `Not verified:`.
3. Tell the user it is ready for Claude's review. Do not merge it.

## Scheduled or overnight run
A reset stops this chat and its subagents. A saved scheduled job is what the platform starts again. When the user asks for a long or overnight build, save one job that runs every hour with the text "Load beast-build and continue `<project>`", and remove it when the build is done.

1. Start from git and `PROGRESS.md`, not from chat history.
2. If the last commit on the build branch is under 30 minutes old, another run may be active. Stop.
3. Build one wave, then end. A blocked part is written in `PROGRESS.md` and the run ends normally.
4. Never merge into `main` at night.

## Stop and report
- Two parts in a row end `BLOCKED`.
- The next step costs money, deletes real data, or needs an account the user has not connected.
