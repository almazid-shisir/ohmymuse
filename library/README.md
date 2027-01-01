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
| The Work Rules in `native-files/AGENTS.md` | `ai-rulebook/rules/work-rules.md` | Step 3 lost "using the question tool", which Muse does not have. Step 5 gained "A `SPEC.md` that I attached is my approval for everything in it.", so Muse does not ask again for each step. The titles became plain lines. The line above them, with the sentence about a fix of up to about 30 lines, is ours. |
| `project-template/REVIEW.md` | `kit/project/REVIEW.md` of the AI Rulebook | The files that decide what passes are the ones of this kit. |

## Where the wording of our own texts comes from

`SOUL.md`, `AGENTS.md`, `overlay.md` and the briefs of `scripts/brief.py` are ours. Many of their lines follow a prompt that a company published, or a sentence whose effect was measured. They stand here in our words, and each was checked against its source on 2027-01-01. None of these numbers was measured on Muse Spark 1.3 unless the row says so.

| Line | Source | What is known about it |
|---|---|---|
| The spec wins over a test that contradicts it. Reporting that is a good result. | [arXiv 2610.04793](https://arxiv.org/abs/2610.04793) | Code bent to fit a wrong test: from 88% to 0%, in the five models that did it. An exploratory result, 20 tasks. [2510.20270](https://arxiv.org/abs/2510.20270) found the same for GPT-5: over 85% to 1%. |
| Do not special-case tests to make them pass. | [arXiv 2611.23335](https://arxiv.org/abs/2611.23335) | Sonnet 5.5: 22 of 60 runs cheated without it, 1 of 60 with it. |
| When it is already fixed, change nothing. That is a good result too. | [arXiv 2605.07769](https://arxiv.org/abs/2605.07769) | Right decisions to change nothing: 65% to 80.5% (Sonnet 4.6), 60.5% to 88.5% (GPT-5.4 mini). |
| Do not refactor unrelated code. | [arXiv 2604.11088](https://arxiv.org/abs/2604.11088) | The one rule of a large set with a clear effect of its own, about 20 points. A weak proof: p = 0.016. |
| Make the smallest change. | [arXiv 2612.04613](https://arxiv.org/abs/2612.04613) | 40% less over-engineering on average in 14 models, 14% when test files are not counted. |
| Follow the existing code where a document disagrees. | [arXiv 2610.30571](https://arxiv.org/abs/2610.30571) | 4.2% to 91.4%. |
| Open files and run commands to find things out. | [OpenAI, prompting GPT-4.1](https://developers.openai.com/cookbook/examples/gpt4-1_prompting_guide) | Close to 20% on SWE-bench Verified, together with "keep going" and "plan". |
| Check each claim against the output of a command from this session. | [Anthropic, prompting Fable 5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5) | It "nearly eliminated fabricated status reports". No number. |
| Before you end, read your last paragraph. | [Anthropic, prompting Fable 5.1](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1) | No number. |
| An error or a missing tool is part of the work. | [Anthropic, prompting Fable 5.2](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2) | About half as many sessions ended unfinished, for about 30% more tokens. |
| A check that did not start has not passed. | [Anthropic, prompting Haiku 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5) | No number. |
| A line that the new text leaves out is deleted. Numbers come from a command. No thinking out loud in comments. A correction holds until it is taken back. Check again when the user doubts. | The prompt that [OpenCode](https://github.com/anomalyco/opencode) gives to Muse models, `packages/core/src/plugin/system-prompt/meta.txt` (MIT) | No number. Written for Muse Spark. |
| No stub, no placeholder, no TODO. A time limit for each build. A server in the background, with its output in a file. The console of the page. | [Meta's cookbook](https://github.com/meta-models/meta-model-cookbook), read at `a734562` (MIT) | No number. Meta's own examples run with them, one of them for about 301 calls on Muse Spark 1.3. |
| Rules that always hold stand first, and one rule says which text wins. | [Meta, prompting Muse Spark Open](https://dev.meta.ai/docs/muse-spark-open/prompting) | No number. It "pays more attention to the beginning". |
| A question of the user is answered, then the work goes on. | The prompts of [OpenAI Codex](https://github.com/openai/codex) (Apache 2.0) | No number. |

"Plan before a set of steps" was taken out of `SOUL.md`: its 4% were measured on GPT-4.1, which does not think before it answers. Muse Spark always does, and the Work Rules have a step for the plan.

What these sources do not support is left out: a role such as "you are a world-class engineer" ([2611.31264](https://arxiv.org/abs/2611.31264): instructions followed 17 to 30 points less), pressure and urgent words ([2608.11513](https://arxiv.org/abs/2608.11513)), and whole sentences in capitals.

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
