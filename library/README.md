# Whose work this is

Everything in this folder was written by other people. The files are copied word for word from the versions below. `scripts/update-library.sh` makes the copies, and `tests/library-test.sh` checks on every change that they still match the originals.

| Folder | Author | Licence | Version | What Muse uses it for |
|---|---|---|---|---|
| `pstack/` | Lauren Tan (poteto), in [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) | MIT | `6806285` | How to lead many agents, check their work and finish. `beast-build` runs its Autopilot-full playbook. |
| `ai-rulebook/` | [AI Rulebook by Ahmed Nefzaoui](https://github.com/anefzaoui/ai-rulebook) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | `7744663` | The Work Rules in `AGENTS.md`, and the brief of every subagent. Made from about 1,070 agent runs. |
| `superpowers/` | Jesse Vincent, [obra/superpowers](https://github.com/obra/superpowers) | MIT | `522986d` | Tests first, finding the cause of a bug, proof before "done", and how Claude discusses an idea. |

These skills are in `custom-skills/`. Only the small `skill.yaml` beside each one is ours, because Muse needs it to know when to load the skill.

| Skill | Author | Licence | Version |
|---|---|---|---|
| `ohmyrust` | [agnogad/ohmyrust](https://github.com/agnogad/ohmyrust) | MIT | `2b9630b` (v0.5.0). Setup replaces it with the copy inside the newest tool. |
| `blood` | Anomaly, [anomalyco/blood](https://github.com/anomalyco/blood) | MIT | Not stored here. Setup takes it from the newest Blood release. |
| `frontend-design` | [anthropics/skills](https://github.com/anthropics/skills) | Apache 2.0 | `719bc4d` |
| `vercel-react-best-practices` | [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | MIT, as its `SKILL.md` says | `18e8440` |
| `supabase-postgres-best-practices` | [supabase/agent-skills](https://github.com/supabase/agent-skills) | MIT | `c9be0e9` |
| `e2e-testing-patterns` | Seth Hobson, [wshobson/agents](https://github.com/wshobson/agents) | MIT | `6bd8827` |
| `python-pro` | [Jeffallan/claude-skills](https://github.com/Jeffallan/claude-skills) | MIT | `2a77592` |

## What was left out

- **pstack:** pictures, the test files of `statechart` (4 MB), and `setup-pstack`, `make-bot-ui`, `ketchup-video` and `automations`, which need Cursor.
- **AI Rulebook:** pictures, `kit/` (hooks for Claude Code, which Muse cannot run), `toolbox/` (scripts for the author's own merge line) and `prompts.md` (a page of old links).
- **Superpowers:** every skill but the four here. Its way of building with subagents allows only one builder at a time.

## What was changed

- **AI Rulebook:** the "Secrets" section in `agents/common.md`, and the `security-reviewer` role with its row in `agents/README.md`, were taken out. The owner of this kit wants no security rules on top of the agent's own.
- Nothing else. How these files are read on Muse is in [muse.md](muse.md), which is ours.
- `native-files/AGENTS.md` holds the Work Rules with one step changed: a `SPEC.md` that the user merged counts as the approval, so Muse does not ask again for each step.
