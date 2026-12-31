# ohmymuse v5

Claude স্পেক লেখে, Muse বানায়, GitHub পরীক্ষা করে। একসাথে কাজ করার নিয়মগুলো [pstack](https://github.com/cursor/plugins/tree/main/pstack) থেকে নেওয়া, Muse-এর ছোট কম্পিউটারের মাপে।

## ১. নতুন Muse সেটআপ (একবারই)

Muse-কে এই লেখাটা দিন:

> Clone https://github.com/almazid-shisir/ohmymuse into ~/workspace/ohmymuse and run ./scripts/bootstrap.sh. If this computer resets before it finishes, run ~/workspace/bin/ready.sh, or the same command again. When it prints READY, ask me my name and what to call me, and write both in ~/USER.md. If it does not print READY, show me the last 20 lines.

**আগে এনভায়রনমেন্ট বসে, সব `/home/hatch`-এর ভেতরে।** তাই Muse রিসেট হলেও কিছু আবার নামাতে হয় না। সেটআপের মাঝখানে রিসেট হলে যেখানে থেমেছিল সেখান থেকে চলে।

প্রতিটা চ্যাটের শুরুতে Muse নিজে `~/workspace/bin/ready.sh` চালায়। কিছু হারিয়ে গেলে ঠিক করে, আর অসমাপ্ত কাজ থাকলে জানায়।

আবার চালালেও সমস্যা নেই। Muse-এর মনে রাখা জিনিস (`MEMORY.md`, `USER.md`) মোছে না। বদলানো বাকি ফাইলের কপি `~/workspace/backups/`-এ থাকে।

## ২. প্রতিটা প্রজেক্টে

| ধাপ | কে | কী হয় |
|---|---|---|
| আলোচনা | আপনি + Claude | `spec-forge` স্কিল বেছে আইডিয়া বলুন, Claude প্রশ্ন করবে |
| স্পেক | Claude | `SPEC.md`, কাজের ভাগ আর পরীক্ষা লিখবে |
| শুরু | Muse | `new-project.sh` দিয়ে প্রজেক্ট খুলবে, GitHub-এ তুলবে |
| তালা | আপনি বললে Muse | `main`-এ তালা দেবে, তারপর ইচ্ছা করে টেস্ট ভেঙে তালা পরীক্ষা করবে |
| বিল্ড | Muse | `beast-build` স্কিল দিয়ে একসাথে ৩টা পর্যন্ত এজেন্ট চালাবে |
| বিচার | GitHub | প্রতিটা ভাগে পরীক্ষা চলবে, স্পেক বদলেছে কি না দেখবে |
| শেষ দেখা | Claude | স্পেকের সাথে মেলাবে, লুকানো পরীক্ষা চালাবে |
| অনুমতি | আপনি | `main`-এ ঢুকবে কি না ঠিক করবেন |

**প্রতি প্রজেক্টে একবার `main`-এ তালা দিন।** Muse-কে লিখুন:

> Lock main of <owner/repo> with ~/workspace/bin/lock.sh on, then run lock.sh test inside the project and show me the last line.

`LOCK WORKS` দেখালে তালা কাজ করছে। তালা না দিলে লাল অবস্থাতেও merge করা যায়।

- **Private রিপো আর ফ্রি GitHub একসাথে হলে তালা বসে না।** [GitHub-এর নিয়ম](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets) এটাই। রিপো public করুন, নাহলে GitHub Pro লাগবে।
- **Muse আপনার নিজের GitHub অ্যাকাউন্ট ব্যবহার করলে সে তালা খুলতেও পারে।** সবচেয়ে শক্ত উপায় হলো Muse-এর আলাদা অ্যাকাউন্ট, যেটা রিপোতে শুধু collaborator। তখন তালা দেবেন আপনি, `lock.sh on --approval` দিয়ে, আর আপনার অনুমতি ছাড়া `main`-এ কিছু ঢুকবে না।

## কোনটা আটকায়, কোনটা শুধু সাহায্য করে

Muse-এর নিজের hook কিছু আটকাতে পারে না, শুধু কিছুক্ষণ পরপর দেখে। তাই নিয়মগুলো তিন জায়গায় ভাগ করা:

| কোথায় | কী করে | ফাঁকি দেওয়া যায়? |
|---|---|---|
| GitHub-এর তালা | লাল কাজ, সরাসরি push আর ইতিহাস মোছা `main`-এ ঢুকতে দেয় না | Muse admin না হলে না |
| git-এর hook | `main`-এ commit, স্পেক বদলানো, জোর করে push আর গোপন চাবি আগেই থামায় | যায়, `--no-verify` দিয়ে। তাই এটা সাহায্য, তালা নয় |
| লেখা নিয়ম | বাকি সব: কম্পিউটারে ফাইল মোছা, একসাথে কতজন কাজ করবে | যায়। তাই ঘনঘন push করতে বলা আছে |

## ৩. ভেতরে কী আছে

| ফোল্ডার | কাজ |
|---|---|
| `native-files/` | Muse-এর পরিচয়, স্বভাব আর কড়া নিয়ম |
| `custom-skills/` | ১৫টা স্কিল। `beast-build` মূল, বাকিগুলো দরকারে |
| `project-template/` | নতুন প্রজেক্টের ছাঁচ, পরীক্ষক, git hook আর ভুলের খাতাসহ |
| `brain1/spec-forge/` | Claude-এর জন্য স্পেক লেখার স্কিল |
| `scripts/` | সেটআপ আর সাহায্যকারী স্ক্রিপ্ট |
| `tests/` | কিট নিজে ঠিক আছে কি না তার পরীক্ষা |

## What the judge catches, and what it does not

`tests/kit-test.sh` tries to cheat the judge on every change to this kit. It stops edited specs and tests, skipped or deleted tests, removed assertions, broken older parts, unbuilt parts, common kinds of keys and passwords, a pull request without a `Verified:` and a `Not verified:` line, and changes to the judge itself.

It does **not** catch:
- a unit test kept in name only, such as `assert True`
- a `package.json` script replaced with one that only prints
- answers written by hand to fit an acceptance test
- a plain password, or a key in a format it does not know
- a branch with its own workflow that reports a fake `judge`. The real judge reports red for that branch as well, so look at the history of the check if a branch touches `.github/`

The acceptance tests, the held-back checks and Claude's final review are there for those.

`gate.yml` runs the tests from the pull request. `judge.yml` always comes from `main`, never runs code from the pull request, and reports red when a protected file changed. It reports `judge` for a pull request into `main`, where every acceptance test runs, and `judge-part` for one into a build branch, so a part that passed its own tests cannot open `main`. The usual one-file version of this needs `pull_request_target`, which [GitHub now blocks by default in public repositories](https://blog.github.com/changelog/2026-12-02-github-actions-will-block-pull-request-target-by-default-in-affected-public-repo/).

## What a reset does

`tests/reset-test.sh` cuts the setup off in the middle, then starts a new machine with only the home folder kept. It checks that `ready.sh` finishes the setup, that the next reset needs no download, that Rust still builds offline, and that a deleted tool or skill comes back.

Running commands and subagents do stop at a reset. Builders commit after every step that works, so `beast-build` continues from the last commit.

## Limits that are estimates

At most 3 subagents and one heavy job at a time. This is a starting value for about 1.5 CPU and 6 GB. Measure it on the real Muse and adjust `native-files/AGENTS.md`.

## What was not tested

`tests/hooks-test.sh` uses a stand-in for GitHub. `gate.yml`, `judge.yml` and `lock.sh` have not run in a real project yet, and the setup has not run on a real Muse. `lock.sh test` in the first project is the first real proof.

## Credits

`swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `hillclimb` and `worktree-audit.sh` are adapted from pstack (MIT, Lauren Tan). `test-driven-development` and `systematic-debugging` come from [Superpowers](https://github.com/obra/superpowers). The reviewer and bug fixer briefs, and the split between what is blocked, checked and written down, are adapted from [AI Rulebook by Ahmed Nefzaoui](https://github.com/anefzaoui/ai-rulebook) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
