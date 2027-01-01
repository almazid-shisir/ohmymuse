# ohmymuse

**English** · [বাংলা](README.bn.md) · [User guide (in Bangla)](docs/guide.bn.md)

You and Claude decide what to build. Muse builds and tests it on its own. GitHub has the last word on every part.

Muse is the agent of Meta's [muse.ai](https://muse.ai). This kit sets up its computer, and then drives it from one file, `SPEC.md`, until the whole product is finished.

> **Status:** the kit is tested on GitHub's computers. It has not run on a real Muse yet. Details are [below](#what-is-tested-and-what-is-not).

You need an account at Claude, at muse.ai and at GitHub.

## How to use it

1. **Add the skill to Claude, once.** Download [muse-architect.zip](claude-skill/muse-architect.zip). Then open [claude.ai/plugins](https://claude.ai/plugins) → Add → Upload plugin. If your sidebar shows Customize instead of Plugins: Skills → + → Create skill → Upload a skill. Under Settings → Capabilities, "Code execution and file creation" must be on. The newer layout calls it "Create and edit files".
2. **Talk your idea through with Claude.** It asks questions, researches the libraries you need, and writes `SPEC.md`. The tests are in the same file.
3. **Give Muse `SPEC.md` and the prompt below.** Claude fills in the places in `< >`: the name of your project, its websites, programs and libraries. The name becomes the name of a private repository on your GitHub.
4. **The first time, open the GitHub link and enter the code.** Muse shows both at the start.
5. **Read the result of the first check.** If it passes, Muse goes on and builds. If it fails, give the report file to Claude, which corrects the spec.
6. **Merge into `main` yourself at the end.** Let Claude look at everything one last time before you do.

### The one prompt for Muse

```text
Build the product in the attached SPEC.md. I approve everything in it. Work on your own until it is finished: decide what can be undone, install what is missing, and ask me only when nothing can go on without me. Talk to me in easy Bangla, in Bangla script.

1. Get the kit: git clone --depth 1 https://github.com/almazid-shisir/ohmymuse ~/workspace/ohmymuse
   If that folder is already there, run git -C ~/workspace/ohmymuse pull instead.
2. Get all website permissions now, while I am here. Tell me first that several cards may come and that I should choose the lasting Allow on each. Then run this in the shell, not in your browser:
   ~/workspace/ohmymuse/scripts/websites.sh <websites of this project>
   It knocks once at each website of the kit and of this project. If it says NOT OPEN, name those websites to me and run it again after my answer.
3. Run ~/workspace/ohmymuse/scripts/login.sh and show me its links and codes at once. Go on with the next step while I open them.
4. Set up the environment: run ~/workspace/ohmymuse/scripts/bootstrap.sh. It installs Pixi and all tools of the kit in a few minutes and ends with READY. Show me each new link it prints. If it stops with an error, fix the cause and run it again.
5. Then install what this project needs on top: ~/workspace/bin/add-tool.sh <programs of this project>
   The first check installs and tries the libraries of the project: <libraries of this project>.
6. Read ~/AGENTS.md and ~/workspace/custom-skills/beast-build/SKILL.md. Follow the skill from its part 1 for the project <name> with my SPEC.md: the private repository, the hook, the hourly job, the first check, then the build.
7. After the first check tell me in a few lines whether it passed, and give me its file. If it passed, go on building without waiting for me. If it failed, wait for my new SPEC.md.
8. Go on until ~/workspace/bin/next.py <name> says FINISHED.
```

The kit is set up for its owner, who speaks Bangla. For another language, change the last sentence of the first paragraph, and after the setup the line about Bangla in `~/SOUL.md` on your Muse. `~/USER.md` describes how the owner works, so put in how you do. The setup keeps your changes.

### What to change once in Muse's settings

Muse cannot change these itself. With them it should ask you less often.

- **Settings → Browser:** set "Visit websites" and "Download files" to Allow.
- **Settings → Permissions:** keep web access and connectors on "Ask for some actions". Of the two choices, this one asks less.
- **Websites cannot be added to the list by hand.** So in step 2 of the prompt Muse knocks once at each of them. Choose the lasting Allow on every card that comes. The websites of the kit: `github.com`, `api.github.com`, `release-assets.githubusercontent.com`, `raw.githubusercontent.com`, `conda.anaconda.org`, `registry.npmjs.org`, `cdn.playwright.dev`, `storage.googleapis.com`, `playwright.download.prss.microsoft.com`, `index.crates.io`, `static.crates.io`, `pypi.org`, `files.pythonhosted.org`, `blood-lang.org`, `context7.com`, `www.skills.sh`.
- **The hourly job runs once right at the start.** If it asks for permissions of its own, choose the lasting Allow there too.
- **Muse's own safety check has no switch.** So now and then it can still ask something. Then only that agent stops, and the others go on.

## What happens by itself

| Step | What happens |
|---|---|
| Setup | All tools go into the home folder of your Muse, in their newest versions. They stay when the computer is reset. |
| First check | Each library is really installed, in an empty project. For each risk in the spec an agent runs a small experiment. Another agent looks for good skills that other people wrote for this kind of work, and hands them to the agents that will build. |
| Build | 6 agents work at the same time. The more parts are finished, the more agents, up to 10. Fewer start when memory is short. Each part has its own folder. |
| Judge | Two more fresh agents look at each part: one reads the code, one uses the product. At the same time GitHub runs all tests of the code, and the acceptance tests of this part and of every finished part. |
| Fix | A fresh agent fixes what was found, and the part is judged again. If six rounds do not settle it, that part stops and you are asked. |
| Finish | The whole product is used once from start to end. Then a pull request into `main` waits for you. |

- **Your code is saved.** About once a minute the whole project goes to your private repository, unfinished files too. Only files named in `.gitignore` and files over 95 MB are left out. Everything else goes up as it is, `.env` files included.
- **How far is it?** See `muse.md` on the branch `muse` of your project's repository. It is renewed within about a minute when something changed.
- **It should go on without you.** When the work stands still, a hook and an hourly job wake Muse up again.
- **You can ask something in between.** Muse answers and goes on. Only "stop" ends its work.
- **To stop it,** tell Muse: `next.py pause <name>`. To go on: `next.py go <name>`. Agents that are at work finish their task first.

## What came from whom

We did not invent the way of working. It is other people's, copied word for word. Versions, licences, and everything that was left out or changed are listed in [`library/README.md`](library/README.md).

| What | By | What it does here |
|---|---|---|
| [pstack](https://github.com/cursor/plugins/tree/main/pstack) | Lauren Tan | Running many agents at once, checking their work, and finishing (Autopilot-full) |
| [AI Rulebook](https://github.com/anefzaoui/ai-rulebook) | Ahmed Nefzaoui | The Work Rules in `AGENTS.md`, and the brief of every agent. Learned from about 1,070 agent runs. |
| [Superpowers](https://github.com/obra/superpowers) | Jesse Vincent | Writing the test first, finding the real cause of a bug, and the way Claude discusses an idea |
| [GSD](https://github.com/gsd-build/get-shit-done) | Lex Christopherson | The first check, and building in waves |
| [Ralph](https://github.com/snarktank/ralph) | snarktank, after the idea of [Geoffrey Huntley](https://ghuntley.com/ralph/) | A fresh agent again and again, until it is finished |
| [ohmyrust](https://github.com/agnogad/ohmyrust) | agnogad | The Rust skill and the check of Rust code |
| [Blood](https://github.com/anomalyco/blood) | Anomaly | The Blood language and its full skill |
| [Bloodwright](https://github.com/raihankhan-rk/bloodwright) | raihankhan-rk | Seeing and testing your own app in a browser |
| [Context7](https://github.com/upstash/context7) | Upstash | Reading today's documentation of a library |
| `deep-research-skill-finder` | The owner of this kit | Finds a skill on [skills.sh](https://www.skills.sh) when none here covers the work. The idea and the name are theirs. The script was written again for Muse. |
| Five skills for design, React, Postgres, browser tests and Python | Anthropic, Vercel, Supabase, Seth Hobson, Jeffallan | Muse reads them when it needs them |
| [SkillSpector](https://github.com/NVIDIA/SkillSpector) | NVIDIA | The idea of scanning skills. Here is a small version, written again: each skill is scanned before it is shown. It cannot catch every trick, so an agent also reads the skill. |

Only these are our own: the scripts that tie everything together on Muse (`scripts/`), the checker for GitHub (`project-template/`), the two skills for Muse and for Claude, Muse's identity files, `library/muse.md` and `tests/`. Each copied part keeps the licence of its author. Our own files have no licence yet.

### Where each page of the AI Rulebook is at work

| Page | Where |
|---|---|
| `rules/work-rules.md` | `native-files/AGENTS.md`. Muse reads it in every chat. |
| `rules/session-controls.md` | Muse follows this page when you say "progress check", "away mode", "self-audit" or "polish rounds". "Hand over a big task" is in the prompt above. |
| `agents/roles/` | The briefs of the agents that build, judge, fix and merge are made from these. The other roles run with `brief.py <row>`. |
| `agents/common.md`, `agents/voice.md` | Inside the brief of every agent |
| `agents/roles/coordinator.md` | The main Muse reads it and leads the others by it |
| `checks.md` | The rules for writing tests in the Claude skill, and the checker on GitHub |
| `enforcement.md` | The git hooks and the checker on GitHub |
| `principles.md`, `beyond-code.md` | Muse reads them when no rule fits, or when the work is not code |

**What does not work on Muse:** the `kit/` of the rulebook stops a wrong command before it runs. Muse's hooks cannot stop anything, they only look every now and then. So on Muse's computer those rules are only written instructions. The real barrier is on GitHub.

## Which kind of wording agents follow

`AGENTS.md`, `SOUL.md` and the briefs of the agents were written with these studies in mind:

| What was found | What was done here |
|---|---|
| A rule repeated right before the action is broken 1.7% of the time. Standing only in `AGENTS.md`, it is broken 38.1% of the time ([2612.09551](https://arxiv.org/abs/2612.09551)). | The most important rules stand again at the end of each brief, right before the task |
| Conditional wording is followed less often than direct orders ([2611.04367](https://arxiv.org/abs/2611.04367)) | The rules say directly: "do this" |
| Agents follow only 38% to 53% of the rules about how to work step by step ([2612.12229](https://arxiv.org/abs/2612.12229)) | Scripts run the steps. No agent has to remember them. |
| A short request for the smallest change lowered a score for needless code by 40%, or by 14% without the test files ([2612.04613](https://arxiv.org/abs/2612.04613)) | This line is in `SOUL.md` and in every brief |
| One sentence that puts the code above a document that disagrees with it raised the right choices from 4.2% to 91.4% ([2610.30571](https://arxiv.org/abs/2610.30571)) | This line is there too |
| With a tool to call for help when stuck, runs that burned their whole budget fell from 34% to 6.7% ([2610.31895](https://arxiv.org/abs/2610.31895)) | `BLOCKED`, `FLAGGED` and `SPEC PROBLEM:` |
| Told that the spec wins over a wrong test, and that saying so is a good result, agents stopped bending their code to fit that test: from 88% to 0%. A first result, from 20 tasks ([2610.04793](https://arxiv.org/abs/2610.04793)). | A rule in `AGENTS.md`, in the briefs, and in what git says when it refuses a changed test |
| "Do not special-case tests to make them pass": 22 of 60 runs cheated without this sentence, and 1 of 60 with it ([2611.23335](https://arxiv.org/abs/2611.23335)) | This sentence is there word for word |
| "Keep going until it is solved" and "look instead of guessing" work ([OpenAI](https://developers.openai.com/cookbook/examples/gpt4-1_prompting_guide)) | Two lines in `SOUL.md` |
| Muse Spark pays more attention to the beginning of a text ([Meta](https://dev.meta.ai/docs/muse-spark-open/prompting)) | The rules that always hold stand first in `AGENTS.md` |
| "You are a world-class engineer" makes agents follow instructions 17 to 30 points less ([2611.31264](https://arxiv.org/abs/2611.31264)). Threats and the promise of a tip do not help either ([Wharton](https://gail.wharton.upenn.edu/research-and-insights/techreport-threaten-or-tip/)). | Nothing of the kind is in here |
| Instruction files such as `AGENTS.md` do not raise the success rate just by being there, and in one study they raised the cost by more than 20% ([2602.11988](https://arxiv.org/abs/2602.11988), [2607.27250](https://arxiv.org/abs/2607.27250)) | Everything that Muse reads in every chat stays under 2,500 words together |
| Small skills with one focus beat large ones ([2602.12670](https://arxiv.org/abs/2602.12670)) | All the rest is in `library/` and is read when needed |
| With the right skill at hand 55.4% of the tasks succeed, without any skill 35.4%. When the agent has to search among 34,000 skills itself it is 40.1%, and with unfitting skills some models do worse than with none ([2604.04323](https://arxiv.org/abs/2604.04323)). | Before the build one agent searches, reads and chooses. The others find the choice in their own briefs. When nothing good fits, nothing is taken. |
| Agents fit their code to the tests they can see ([2605.21384](https://arxiv.org/abs/2605.21384)) | Claude keeps a few checks back and runs them at the end |

[`library/README.md`](library/README.md#where-the-wording-of-our-own-texts-comes-from) names the source of each borrowed line.

More agents are not always better. In parallel they use 1.4 to 3.3 times as many tokens, and mostly very long tasks gain from it ([2610.10263](https://arxiv.org/abs/2610.10263)). So the kit starts with 6, and work that depends on other work never runs beside it.

## What is enforced, and what only helps

| Where | What it does | Can it be bypassed? |
|---|---|---|
| The checker on GitHub | Catches a changed spec or test, a skipped or deleted test, broken code, and a pull request without the lines `Verified:` and `Not verified:`. When it is red, Muse's script does not merge. | Without a lock, a person or Muse can still merge by hand |
| git hooks | Stop code that goes straight to `main`, changes to the spec, files that are too big for GitHub, and forced pushes | Yes, with `--no-verify` |
| Written instructions | Everything else | Yes |

- **A real lock on `main`, if you want one:** inside the project run `~/workspace/bin/lock.sh on`, then `lock.sh test`. It works in a public repository, or with GitHub Pro. After that a new spec also has to come in through a pull request. A Muse that uses your own GitHub login can take the lock off again.
- **With a free GitHub account, a private repository gets [$12 of checks each month](https://docs.github.com/en/billing/concepts/product-billing/github-actions), about 2,000 minutes.** When they are used up, the same checks run on Muse's computer and the work goes on. The save every minute uses none of them. If your GitHub account has a payment card, GitHub can charge for more minutes. To rule that out, set a budget of $0 for Actions under Billing → Budgets and alerts, with "Stop usage when budget limit is reached".

What the checker cannot catch: a test in name only (`assert True`), an answer written by hand to fit a test, and a test command that only prints words. For these there are the two agents that judge, the checks that Claude keeps back, and the last review.

## What is in here

| Folder | What |
|---|---|
| `claude-skill/` | The skill for Claude: all of Muse's architecture, the discussion, the spec, the prompt, the last review |
| `native-files/` | Muse's identity, character, memory and rules |
| `custom-skills/` | Muse's skills. The main one is `beast-build`. |
| `library/` | Other people's methods, word for word |
| `scripts/` | Setup, driving the build (`next.py`), the live save (`sync.sh`), login and other help |
| `project-template/` | The mould for a new project, and the checker for GitHub |
| `pixi-global/`, `node-tools/` | Which tools are installed, and the versions that were tested |
| `tests/` | The tests of this kit itself |
| `docs/` | The user guide |

**Versions of the tools:** a new setup always takes the newest. If the newest does not run, it takes the tested version. Later, `scripts/bootstrap.sh --update` renews them, and `--tested-versions` goes back to the tested ones. Each project remembers its own versions of Rust and Blood.

## What is tested, and what is not

**Tested**, again on GitHub after every change:
- The whole setup on an empty computer, switched off in the middle, reset, and run without internet.
- The whole way from a spec to the last pull request. Here GitHub, the agents and the check of the computer are stand-ins. The scripts, git and the checker are real.
- On the same way, ten kinds of trouble, such as a setup that is cut off, a branch that you delete, a spec that changes during a review, and a test that never ends.
- Attempts to cheat the checker in Python, Rust, web and Blood.
- A whole web app in Rust from the example of the Claude skill, with browser tests. Its code was written beforehand, not by agents.
- Finding and reading skills from the real skills.sh and the real GitHub.

**Not tested:**
- **This kit has not run on a real Muse yet.** All tests ran on GitHub's computers, set up like a Muse.
- Whether the cards for all websites really come together at the start, and whether none come later.
- Whether a Muse that was woken by the hook or the hourly job can start new agents. If it cannot, it writes one line into the main chat to say so.
- Many agents at once on large work. In a test by the owner on a real Muse, 10 started together, but on small jobs, and Muse's safety check stopped 4 of them.
- The GitHub login by link and code, and `gate.yml`, `judge.yml` and `lock.sh` in a real private project.
- How much better Muse really works with the skills it finds. The study above used other models.
- Getting answers from Context7. Without a login it said "quota exceeded". The login is free, and Muse shows its link too.

So start with a small app.
