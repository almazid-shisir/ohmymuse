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
3. Check that the project has a GitHub check for pull requests. If it has none, tell the user before you build, because nothing can be merged without it.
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
- "Report `PASS`, `ISSUES` or `BLOCKED` with the command you ran and its output."

## 4. Check the wave
1. Read each diff. Send it back if it edits a file outside its list.
2. Rerun the part's tests yourself. A report is not proof.
3. For login, payment, data deletion or anything security related, start one fresh subagent to break it. Use the `interrogate` skill. Give it the spec and the diff, not the builder's explanation.
4. If the part has a screen, open it in the browser from the main chat and use it like a customer.
5. Open a pull request from `part/<id>` into `build/<feature>`. Merge it only when the `gate` and `judge` checks on GitHub are both green (`gh pr checks`). If a check is missing, do not merge. Tell the user what is missing.
6. Tick the part in `PROGRESS.md` as `- [x] <id>`, commit it, remove the worktree, start the next wave. The gate retests every ticked part.

## 5. Try two versions (rare)
Use this only when a choice is hard to undo and the spec leaves it open. Use the `arena` skill with two builders. Pick by running the same tests on both, not by which explanation sounds better.

## 6. Finish
1. Run the whole app from a clean copy, then `~/workspace/bin/heavy.sh bash tools/gate.sh main`.
2. Open one pull request from `build/<feature>` into `main`. List every requirement in the spec with its proof, then everything that is not done or not tested.
3. Tell the user it is ready for Claude's review. Do not merge it.

## Scheduled or overnight run
1. Start from git and `PROGRESS.md`, not from chat history.
2. If the last commit on the build branch is under 30 minutes old, another run may be active. Stop.
3. Build one wave, then end. A blocked part is written in `PROGRESS.md` and the run ends normally.
4. Never merge into `main` at night.

## Stop and report
- Two parts in a row end `BLOCKED`.
- The next step costs money, deletes real data, or needs an account the user has not connected.
