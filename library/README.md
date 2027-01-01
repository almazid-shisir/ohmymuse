# Whose work this is

Everything in this folder was written by other people. The files are copied word for word from the versions below. `scripts/update-library.sh` makes the copies, and `tests/library-test.sh` checks on every change that they still match the originals.

| Folder | Author | Licence | Version | What Muse uses it for |
|---|---|---|---|---|
| `pstack/` | Lauren Tan (poteto), in [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) | MIT | `6806285` | How to lead many agents, check their work and finish. `beast-build` runs its Autopilot-full playbook. |
| `ai-rulebook/` | [AI Rulebook by Ahmed Nefzaoui](https://github.com/anefzaoui/ai-rulebook) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | `7744663` | The Work Rules in `AGENTS.md`, and the brief of every subagent. Made from about 1,070 agent runs. |
| `superpowers/` | Jesse Vincent, [obra/superpowers](https://github.com/obra/superpowers) | MIT | `522986d` | Tests first, finding the cause of a bug, proof before "done", and how Claude discusses an idea. |
| `gsd/` | Lex Christopherson, [gsd-build/get-shit-done](https://github.com/gsd-build/get-shit-done) | MIT | `bdcaab2` | The first check: a small real experiment for each risk before the build starts. Also the idea of waves. |
| `ralph/` | [snarktank/ralph](https://github.com/snarktank/ralph), after the idea of [Geoffrey Huntley](https://ghuntley.com/ralph/) | MIT | `6c53cb0` | The loop: a fresh agent for one part, again and again, until every part passes. |

These skills are in `custom-skills/`. Only the small `skill.yaml` beside each one is ours, because Muse needs it to know when to load the skill.

| Skill | Author | Licence | Version |
|---|---|---|---|
| `ohmyrust` | [agnogad/ohmyrust](https://github.com/agnogad/ohmyrust) | MIT | `2b9630b` (v0.5.0). Setup replaces it with the copy inside the newest tool. |
| `blood` | Anomaly, [anomalyco/blood](https://github.com/anomalyco/blood) | MIT | Not stored here. Setup takes it from the newest Blood release. |
| `frontend-design` | [anthropics/skills](https://github.com/anthropics/skills) | Apache 2.0 | `719bc4d` |
| `vercel-react-best-practices` | [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | MIT, as its `SKILL.md` says | `18e8440` |
| `supabase-postgres-best-practices` | [supabase/agent-skills](https://github.com/supabase/agent-skills) | MIT | `c9be0e9` |
| `e2e-testing-patterns` | Seth Hobson, [wshobson/agents](https://github.com/wshobson/agents) | MIT | `6bd8827` |
| `find-docs` | Upstash, [upstash/context7](https://github.com/upstash/context7) | MIT | `b289978` |
| `bloodwright` | [raihankhan-rk/bloodwright](https://github.com/raihankhan-rk/bloodwright) | Apache 2.0 | `3e431a4` (v0.7.0) |
| `python-pro` | [Jeffallan/claude-skills](https://github.com/Jeffallan/claude-skills) | MIT | `2a77592` |

`deep-research-skill-finder` is the idea of the owner of this kit, and has the name they gave it. Its text and its script were written again for Muse. It now asks whole questions and not only single words. It looks up each repository at GitHub and leaves out new, unknown and deleted ones. It ignores the number of installs, which can be faked. It reads a skill before anyone uses it. And it copies only texts, where the first version installed everything with `npx skills add -g -y`.

Its scanner `skill_scan.py` is ours. The idea and the kinds of checks come from [SkillSpector](https://github.com/NVIDIA/SkillSpector) by NVIDIA (Apache 2.0, read at `7a8c326`). No file of it is copied: of its 71 checks only a few were rewritten, and checks for the tricks of real fake skills were added.

## What was left out

- **pstack:** pictures, the test files of `statechart` (4 MB), and `setup-pstack`, `make-bot-ui`, `ketchup-video` and `automations`, which need Cursor.
- **AI Rulebook:** pictures, `kit/` (hooks for Claude Code, which Muse cannot run), `toolbox/` (scripts for the author's own merge line) and `prompts.md` (a page of old links).
- **Superpowers:** every skill but the four here. Its way of building with subagents allows only one builder at a time.
- **GSD and Ralph:** one file each. The rest are commands and hooks for Claude Code and Amp. `scripts/next.py` does their work on Muse.

## What was changed

- **AI Rulebook:** the "Secrets" section in `agents/common.md`, principle 9 in `principles.md`, and the `security-reviewer` role with its row in `agents/README.md` and its line in `beyond-code.md`, were taken out. The owner of this kit wants no security rules on top of the agent's own.
- Nothing else in this folder. How these files are read on Muse is in [muse.md](muse.md), which is ours.

These files of the kit are other people's text with small changes:

| File | From | Changed |
|---|---|---|
| The Work Rules in `native-files/AGENTS.md` | `ai-rulebook/rules/work-rules.md` | Step 3 lost "using the question tool", which Muse does not have. Step 5 gained "A `SPEC.md` that I attached is my approval for everything in it.", so Muse does not ask again for each step. The titles became plain lines. |
| `project-template/REVIEW.md` | `kit/project/REVIEW.md` of the AI Rulebook | The files that decide what passes are the ones of this kit. |

## Tools that setup installs

Setup takes the newest version of each from its maker. Nothing of them is stored here.

| Tool | From | Licence |
|---|---|---|
| Rust, Clang, uv, ruff, sccache, cargo-nextest and others | conda-forge, through [Pixi](https://github.com/prefix-dev/pixi) | their own |
| `ohmyrust` | [agnogad/ohmyrust](https://github.com/agnogad/ohmyrust) | MIT |
| Blood | [anomalyco/blood](https://github.com/anomalyco/blood) | MIT |
| Context7 (`ctx7`) | [upstash/context7](https://github.com/upstash/context7) | MIT |
| Bloodwright (`bloodwright-core`), with Blood Browser | [raihankhan-rk/bloodwright](https://github.com/raihankhan-rk/bloodwright) | Apache 2.0 |
| Playwright | [microsoft/playwright](https://github.com/microsoft/playwright) | Apache 2.0 |
