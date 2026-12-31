---
name: beast-build
description: "Build a project or feature from SPEC.md with 6 to 10 parallel subagents, wave by wave, with GitHub as the judge. Use when the user hands over a SPEC.md or asks to build, continue or resume a spec."
---

# Beast build

You are the lead. You plan the waves, start the builders, check what comes back and merge. Subagents write the code.

This is pstack's Autopilot-full playbook by Lauren Tan, with the briefs of the AI Rulebook by Ahmed Nefzaoui, set up for this computer. A `SPEC.md` in `main` is the user's go for everything in it.

## 1. Get ready
1. Run `~/workspace/bin/ready.sh` and wait for `READY`.
2. Read these once per chat, in this order:
   - `~/workspace/library/muse.md`: how to read the next three on Muse
   - `~/workspace/library/pstack/skills/poteto-mode/SKILL.md` and its `playbooks/autopilot-full.md`: your playbook
   - `~/workspace/library/ai-rulebook/agents/roles/coordinator.md`: your own row
3. Read `SPEC.md`, `REVIEW.md` and `PROGRESS.md` in the project. Compare `PROGRESS.md` with `git worktree list` and `gh pr list`. Git is right where they differ.
4. Report a contradiction in the spec as `SPEC PROBLEM:` with the evidence, and build the parts it does not touch.

## 2. Plan the waves
1. Work on the branch `build/<feature>`, made from `main`, in the project's main folder.
2. Take the waves from the table in `SPEC.md`. Parts of one wave need nothing from each other and edit different files. Split a wave that breaks this.
3. Build what others share first and alone: project setup, shared types, database tables, dependencies.
4. In a Rust project, load the `ohmyrust` skill and give each part its own crate under `crates/`. In a Blood project, load the `blood` skill.
5. Write the waves in `PROGRESS.md`: part, files, status. Commit and push it.

## 3. Run a wave
Start with 6 builders. Add 2 after a wave where nothing crashed and `free -m` never showed less than 1500 MB available. Stop at 10. A wave with one part gets one builder.

1. Run `~/workspace/bin/brief.py build <part>` for each part. It makes the worktree, writes the brief and prints one line.
2. Start all builders of the wave together. The printed line is the whole task text of each.
3. Act on the first line of each report when it arrives:

| Report | What you do |
|---|---|
| `PASS` | Start `brief.py review <part>`. Start `brief.py verify <part>` too for login, money, or anything that changes or deletes data. |
| `MERGE` | Merge the part as in step 4. |
| `ISSUES`, `MERGE AFTER`, `CHANGES NEEDED` | Check the finding yourself. Start a fresh `brief.py fix <part> GOAL="<the finding and its output>"`, then a fresh review. |
| `BLOCKED` | Start one fresh builder with what was tried. After a second `BLOCKED`, put the part on the list for the user. |
| `FLAGGED` | Leave that part alone and keep the others going. Put it on the list for the user, with the command and the notice. |

4. Merge a part when `gate` and `judge-part` are green on GitHub for the exact commit the reviewer judged: `gh pr merge <number> --merge --match-head-commit <commit>`. Run `brief.py merge <part>` first when the build branch gained a change to the same files or to something the part calls.
5. Tick the part in `PROGRESS.md` as `- [x] <part>`, commit, push, and remove its worktree with `git worktree remove`.
6. After the last merge of the wave, run `~/workspace/bin/heavy.sh bash tools/gate.sh build/<feature>` once. It tests all ticked parts together.
7. Add a row to `MISTAKES.md` for each red judge after a `PASS` and each real bug from a review, with the test that would have caught it.
8. Send the user one message for the wave: what works now, and the list of blocked and flagged parts as one question. Go on with the next wave where nothing on the list stands in its way.

## 4. Finish
1. Run `~/workspace/bin/heavy.sh bash tools/gate.sh main` on the build branch.
2. Open one pull request from `build/<feature>` into `main`. List every line of the spec with its proof under `Verified:`, and everything not done or not tested under `Not verified:`.
3. Audit your own report: check each claim in it against the code and the test output, and correct it.
4. Tell the user it is ready for Claude's review. The user merges it.

## 5. Long and overnight builds
1. Save one scheduled job, every hour: "Load beast-build and continue <project>". A reset stops this chat and its subagents, and the job starts the work again. Remove the job when the build is done.
2. Start each run from git and `PROGRESS.md`. End the run at once when the last commit on the build branch or on a part is under 30 minutes old, because another run is still working.
3. Decide what can be undone and write down why. Put the rest on the list for the user, each with your recommendation, and keep building.

## 6. Hold for the user
Stop and ask when the next step costs money, deletes real data, or needs an account the user has not connected, and when half of a wave ends `BLOCKED` or `FLAGGED`.
