# Reading these files on Muse

The folders beside this page hold other people's files, word for word. They speak of Cursor, Claude Code and Amp. Read this page once per chat, then read their files with the tables below. `<library>` is `~/workspace/library`.

The page has the same layout as pstack's own page for Claude Code, `pstack/docs/harness/claude-code.md`.

## Who is who

| In the files | On Muse |
| --- | --- |
| The operator, the owner, "your human partner" | The user. |
| The root, the lead, the parent, the coordinator | The main chat. |
| Trunk, the base | `build/<project>` during a build. `main` for anything else. |
| The plan, the PRD, `prd.json` | `SPEC.md`. Claude and the user wrote it. The table `Parts` is the list of pull requests and of user stories, with the files each part may edit. |
| `passes: true` | The tick in `PROGRESS.md`. `next.py` sets it. |
| `progress.txt`, the decision trail | The reports in `~/workspace/briefs/<project>/`, and `MISTAKES.md` for what later agents must know. |
| The review checklist, `REVIEW.md` | `REVIEW.md` in the project. |
| `.planning/spikes/` | `~/workspace/trials/<project>/`. |

## Tools

| In the files | On Muse |
| --- | --- |
| `Task`, `Agent`, "spawn a subagent", "dispatch" | `subagent.spawn`. It takes only the text of the task. Use the line that `next.py` or `brief.py` prints. |
| "Run the loop again", `/loop`, a heartbeat, a wake, a tick | `~/workspace/bin/next.py --wait <project>`. When the chat is gone, the hook and the hourly job of `beast-build` do it. |
| Open a todolist, `TodoWrite` | `PROGRESS.md` in a build. A short list in your reply for other work. |
| `AskQuestion`, "the question tool", a checkpoint | A plain question in the chat. Ask only about what cannot be undone, costs money or changes the spec. Decide the rest, write down why, and go on. |
| Another skill: `/name`, "the **name** skill", `superpowers:name` | Read `<library>/pstack/skills/<name>/SKILL.md` or `<library>/superpowers/<name>/SKILL.md` and follow it. |
| `gh pr create`, `gh pr checks`, merging | In a build `next.py` does it. For other work use the same commands. `origin` and Graphite are not here. |
| `control-ui`, `dev-browser`, "the browser" | Muse's own browser for public websites, Bloodwright for an app on this computer, then `playwright-cli`. `screen.sh` for a desktop app. |
| `control-cli` | Run the program in a shell and read what it prints. |

## Subagent fields

| In the files | On Muse |
| --- | --- |
| `subagent_type`, `poteto-agent`, `generalPurpose` | An ordinary subagent. Its brief names the file it reads first. |
| `readonly: true` | The brief says "Change no files that git tracks." Look at `git status` afterwards. |
| `environment: "cloud"`, `isolation: "worktree"`, `cloud_base_branch` | Its own git worktree. `brief.py` makes it and names it in the brief. |
| `run_in_background: true` | Leave it out. Subagents already run side by side. |
| `resume` | A fresh subagent. Its brief names every earlier report. |
| `model`, effort levels, `pstack-models.mdc`, `/setup-pstack` | Leave them out. Muse has one model. A panel of three models becomes three fresh subagents with the same prompt. |

## Not on Muse

Write one line, `Skipped on Muse: <step>. <reason>.`, and go on to the next step.

| In the files | Why it is missing, and what to do |
| --- | --- |
| `/deslop` (`cursor-team-kit`) | Not installed. Reread your diff and take out what the task did not need. |
| Bugbot, Cursor Automations, cloud agents, bot accounts | Cursor and team features. |
| Hooks that refuse an action, `[guard: ...]`, the kit | Muse cannot refuse an action before it runs. Those lines hold by your own care. The project's git hooks and GitHub catch a part of them. |
| The toolbox: `pre-push`, `pr-head`, `merge-pinned`, `ci-wait` and others | Not installed. `next.py` does these steps in a build. Elsewhere use `git` and `gh`. |

## Where they disagree, on Muse

1. **The lead's script merges.** pstack lets each owner merge its own PR. The rulebook gives merging to the coordinator. A Muse subagent ends with its report, so `next.py` does it, and only after the checks of the exact commit are green.
2. **Merge the base in, and push normally.** pstack rebases and force-pushes its own branches. The rulebook merges the base in. Our git hook refuses a forced push.
3. **Open a PR once, when the part is finished.** pstack opens it early so CI runs beside the work. Free GitHub minutes for private projects are limited.
4. **Tests come first.** pstack's `tdd` skill writes them only when asked. Superpowers and the rulebook write them first, and so does this kit.
5. **Many parts at once, one agent for each.** Ralph runs one agent after the other. pstack and GSD run what does not depend on each other side by side. So a fresh agent takes one part, as in Ralph, and all parts of a wave run together, as in pstack.
6. **One lead, one build method.** Superpowers has its own way to build with subagents, one at a time. It is not in this library.
7. **A stopped subagent stays stopped.** A command that Muse's own safety check stops ends that subagent's task. The others go on. The lead puts all stopped parts into one question to the user.
