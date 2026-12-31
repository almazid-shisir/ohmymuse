# Reading these files on Muse

The folders beside this page hold other people's files, word for word. They speak of Cursor and Claude Code. Read this page once per chat, then read their files with the tables below. `<library>` is `~/workspace/library`.

The page has the same layout as pstack's own page for Claude Code, `pstack/docs/harness/claude-code.md`.

## Who is who

| In the files | On Muse |
| --- | --- |
| The operator, the owner, "your human partner" | The user. |
| The root, the lead, the parent, the coordinator | The main chat. |
| Trunk, the base | `build/<feature>` during a build. `main` for anything else. |
| The plan | `SPEC.md`. Claude and the user wrote it. The part table is the PR list, with the files each part may edit. |
| The review checklist, `REVIEW.md` | `REVIEW.md` in the project. |

## Tools

| In the files | On Muse |
| --- | --- |
| `Task`, `Agent`, "spawn a subagent", "dispatch" | `subagent.spawn`. It takes only the text of the task. Write the brief with `~/workspace/bin/brief.py` and spawn with the line it prints. |
| Open a todolist, `TodoWrite` | `PROGRESS.md` in a build. A short list in your reply for other work. |
| `AskQuestion`, "the question tool" | A plain question in the chat. Ask only about what cannot be undone, costs money or changes the spec. Decide the rest, write down why, and go on. |
| Another skill: `/name`, "the **name** skill", `superpowers:name` | Read `<library>/pstack/skills/<name>/SKILL.md` or `<library>/superpowers/<name>/SKILL.md` and follow it. |
| `/loop`, a heartbeat, a wake | One scheduled job. Remove it when the work is done. |
| `gh pr create`, `gh pr checks` | The same commands. `origin` and Graphite are not here. |

## Subagent fields

| In the files | On Muse |
| --- | --- |
| `subagent_type`, `poteto-agent`, `generalPurpose` | An ordinary subagent. Its brief names the file it reads first. |
| `readonly: true` | Say "change no files" in the brief, then look at `git status` afterwards. |
| `environment: "cloud"`, `isolation: "worktree"`, `cloud_base_branch` | Its own git worktree. `brief.py` makes it and names it in the brief. |
| `run_in_background: true` | Leave it out. Subagents already run side by side. |
| `resume` | Start a fresh subagent. Give it the first brief, the last report and the branch. |
| `model`, effort levels, `pstack-models.mdc`, `/setup-pstack` | Leave them out. Muse has one model. A panel of three models becomes three fresh subagents with the same prompt. |

## Not on Muse

Write one line, `Skipped on Muse: <step>. <reason>.`, and go on to the next step.

| In the files | Why it is missing, and what to do |
| --- | --- |
| `/deslop`, `control-ui`, `control-cli` (`cursor-team-kit`) | Not installed. Reread your diff and take out what the task did not need. Drive a command line tool or a server yourself. Screens are tested on GitHub. |
| Bugbot, Cursor Automations, cloud agents, bot accounts | Cursor and team features. |
| Hooks that refuse an action, `[guard: ...]`, the kit | Muse cannot refuse an action before it runs. Those lines hold by your own care. The project's git hooks and GitHub catch a part of them. |
| The toolbox: `pre-push`, `pr-head`, `merge-pinned`, `ci-wait` and others | Not installed. Do the step with `git` and `gh`. |

## Where they disagree, on Muse

1. **The lead merges.** pstack lets each owner merge its own PR. The rulebook gives merging to the coordinator. A Muse subagent ends with its report, so the lead does it.
2. **Merge the base in, and push normally.** pstack rebases and force-pushes its own branches. The rulebook merges the base in. Our git hook refuses a forced push.
3. **Open a PR once, when the part is finished.** pstack opens it early so CI runs beside the work. Free GitHub minutes for private projects are limited.
4. **Tests come first.** pstack's `tdd` skill writes them only when asked. Superpowers and the rulebook write them first, and so does this kit.
5. **One lead, one build method.** Superpowers has its own way to build with subagents, one at a time. It is not in this library.
6. **A stopped subagent stays stopped.** A command that Muse's own safety check stops ends that subagent's task. The others go on. The lead puts all stopped parts into one question to the user.
