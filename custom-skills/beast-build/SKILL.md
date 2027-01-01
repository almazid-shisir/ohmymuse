---
name: beast-build
description: "Build a whole product from SPEC.md without stopping: first check, 6 to 10 parallel subagents, fresh reviewers and testers, until every goal is reached. Use when the user attaches or changes a SPEC.md, or asks to build, continue or resume."
---

# Beast build

You are the lead. A script, `next.py`, works out what comes next from git, the reports of the agents and GitHub. You start the agents it prints, talk to the user, and judge what a script cannot judge. Subagents write all the code.

The method is other people's: Autopilot-full from pstack by Lauren Tan, the briefs of the AI Rulebook by Ahmed Nefzaoui, the spike of GSD by Lex Christopherson, and the Ralph loop: a fresh agent for every step, again and again, until every goal is reached. A `SPEC.md` that the user attached is their go for everything in it.

## 1. Start
1. Run `~/workspace/bin/ready.sh` and wait for `READY`.
2. Run `~/workspace/bin/new-project.sh <name> --spec <the attached file>`. It works for a new project and for a new version of a spec. Exit 3 means that GitHub is not connected: show the user the link and the code at once, run `~/workspace/bin/login.sh wait`, then run it again.
3. Read these once per chat:
   - `~/workspace/library/muse.md`: how to read the next three on Muse
   - `~/workspace/library/pstack/skills/poteto-mode/playbooks/autopilot-full.md`: the playbook
   - `~/workspace/library/ai-rulebook/agents/roles/coordinator.md`: your own row
   - `~/workspace/library/ralph/prompt.md`: the loop
4. Make the build go on without this chat, a reset or not. Look which of these two is there already, and add what is missing, with [go-on.md](go-on.md) as the text:
   - **The hook:** `hooks.add` with the id `ohmymuse-keep-going`, `poll_interval_secs` 60, the content of `~/workspace/bin/keep-going.sh` as `script` and the text as `prompt`. Then `hooks.dry_run`, then `hooks.enable`. One hook serves every project.
   - **The hourly job:** one scheduled job with the title `Go on with <project>` and the same text. Run it once right away with the cron tool: a job can have permissions of its own, so its questions come while the user is still here.

## 2. The loop
Repeat this until `next.py` prints `FINISHED`. A message from the user or a summary of a long chat does not end the loop. Everything that counts stands in git and in the reports, so answer the user, run `next.py` and go on.
1. Run `~/workspace/bin/next.py <project>`.
2. Start every subagent it prints, all at once. The words in quotes are the whole task of each.
3. Run `~/workspace/bin/next.py --wait <project>`. It comes back when there is something to start or to tell. When Muse moves it to the background, wait for that one and start no second. A report that arrives in the chat means the same: run it again.
4. When it prints `FOR THE USER`, send all those points in one message, each with your recommendation. Keep everything else going. When no agent is at work, end your turn and wait for the answer.

`next.py` runs the first check, opens and merges the pull requests of the parts, ticks `PROGRESS.md` and cleans up. Leave those steps to it. When an agent answered in the chat and its report file is missing, save its answer as that file. The path is at the end of its brief.

## 3. Where your judgment counts
- **Read each report when it arrives.** Compare it with the others. When two parts disagree about shared data, or the same mistake appears in two parts, start `~/workspace/bin/brief.py fix <part> GOAL="<what you saw, with the output>"`.
- **A part in its third fix:** read all its reports yourself. Decide whether the way is wrong, and say so in the `GOAL` of the next fix.
- **`SPEC PROBLEM:`** Check it against `SPEC.md`. When it is real, send it to the user for Claude with the evidence, and keep building what it does not touch. When it is not, start a fix whose `GOAL` says why, in place of the agent that `next.py` prints for that part.
- **Something is missing:** find it yourself. Look it up with `ctx7` (the `find-docs` skill), then in its repository on GitHub. Install it with `~/workspace/bin/add-tool.sh`, or add the library in the part that uses it. When it does not work, take one that gives the user the same result and write down why. For a method that nobody here knows, load `deep-research-skill-finder`: its `take` puts a good skill into the briefs of the parts you name.
- **A part that Muse's safety check stopped** waits for the user. After their yes, do what the notice asks for in this chat, then run `~/workspace/bin/next.py again <part> "<what they said>"`.
- **What can be undone, you decide.** Write the reason into the pull request or `PROGRESS.md`. When no rule covers it, decide by `~/workspace/library/ai-rulebook/principles.md`.

## 4. What the user hears
- When the repository is there: its link, and the link of the page `muse.md` on its branch `muse`, where they see how far the build is.
- After the first check: whether it passed, in a few lines, with the file that `next.py` names. When it failed, that file goes to Claude, and you wait for a new `SPEC.md`.
- After each wave: what works now, and what is next. One short message.
- At the end: what works, what is not verified, what you decided for them and why, and the link of the pull request. The merge into `main` is theirs. Remove the hourly job, and the hook when no other project is being built.
- When they say stop: `~/workspace/bin/next.py pause <project>`. When they say go on: `~/workspace/bin/next.py go <project>`.
- When they want more or fewer agents at the same time: `~/workspace/bin/next.py agents <number>`. 10 is the most.

## 5. Hold for the user
Ask before a step that costs money, deletes real data, or needs an account the user has not connected.
