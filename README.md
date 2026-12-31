# ohmymuse v5

Claude স্পেক লেখে, Muse বানায়, GitHub পরীক্ষা করে। একসাথে কাজ করার নিয়মগুলো [pstack](https://github.com/cursor/plugins/tree/main/pstack) থেকে নেওয়া, Muse-এর ছোট কম্পিউটারের মাপে।

## ১. নতুন Muse সেটআপ (একবারই)

Muse-কে এই লেখাটা দিন:

> Clone https://github.com/almazid-shisir/ohmymuse into ~/workspace/ohmymuse and run ./scripts/bootstrap.sh. When it prints READY, ask me my name and what to call me, and write both in ~/USER.md. If it does not print READY, show me the last 20 lines.

আবার চালালেও সমস্যা নেই। Muse-এর মনে রাখা জিনিস (`MEMORY.md`, `USER.md`) মোছে না। বদলানো বাকি ফাইলের কপি `~/workspace/backups/`-এ থাকে।

## ২. প্রতিটা প্রজেক্টে

| ধাপ | কে | কী হয় |
|---|---|---|
| আলোচনা | আপনি + Claude | `spec-forge` স্কিল বেছে আইডিয়া বলুন, Claude প্রশ্ন করবে |
| স্পেক | Claude | `SPEC.md`, কাজের ভাগ আর পরীক্ষা লিখবে |
| শুরু | Muse | `new-project.sh` দিয়ে প্রজেক্ট খুলবে, স্পেক `main`-এ রাখবে |
| বিল্ড | Muse | `beast-build` স্কিল দিয়ে একসাথে ৩টা পর্যন্ত এজেন্ট চালাবে |
| বিচার | GitHub | প্রতিটা ভাগে `gate` আর `judge` চলবে |
| শেষ দেখা | Claude | স্পেকের সাথে মেলাবে, লুকানো পরীক্ষা চালাবে |
| অনুমতি | আপনি | `main`-এ ঢুকবে কি না ঠিক করবেন |

**প্রতি প্রজেক্টে একটা সেটিং আপনাকে করতে হবে:** GitHub-এ Settings → Branches → `main`-এর জন্য rule → "Require status checks" → `judge` বেছে নিন, আর source হিসেবে GitHub Actions দিন। প্রথম pull request-এর পর নামটা তালিকায় আসবে। এটা না করলে লাল অবস্থাতেও merge করা যায়।

## ৩. ভেতরে কী আছে

| ফোল্ডার | কাজ |
|---|---|
| `native-files/` | Muse-এর পরিচয়, স্বভাব আর কড়া নিয়ম |
| `custom-skills/` | ১৫টা স্কিল। `beast-build` মূল, বাকিগুলো দরকারে |
| `project-template/` | নতুন প্রজেক্টের ছাঁচ, পরীক্ষকসহ |
| `brain1/spec-forge/` | Claude-এর জন্য স্পেক লেখার স্কিল |
| `scripts/` | সেটআপ আর সাহায্যকারী স্ক্রিপ্ট |
| `tests/` | কিট নিজে ঠিক আছে কি না তার পরীক্ষা |

## What the judge catches, and what it does not

`tests/kit-test.sh` tries to cheat the judge on every change to this kit. It stops edited specs and tests, skipped or deleted tests, removed assertions, broken older parts, unbuilt parts, and changes to the judge itself.

It does **not** catch:
- a unit test kept in name only, such as `assert True`
- a `package.json` script replaced with one that only prints
- answers written by hand to fit an acceptance test

The acceptance tests, the held-back checks and Claude's final review are there for those.

`gate.yml` runs the tests from the pull request. `judge.yml` always comes from `main`, never runs code from the pull request, and reports red when a protected file changed. The usual one-file version of this needs `pull_request_target`, which [GitHub now blocks by default in public repositories](https://blog.github.com/changelog/2026-12-02-github-actions-will-block-pull-request-target-by-default-in-affected-public-repo/).

## Limits that are estimates

At most 3 subagents and one heavy job at a time. This is a starting value for about 1.5 CPU and 6 GB. Measure it on the real Muse and adjust `native-files/AGENTS.md`.

## Credits

`swarm`, `arena`, `interrogate`, `blast-radius`, `create-verification-skill`, `hillclimb` and `worktree-audit.sh` are adapted from pstack (MIT, Lauren Tan). `test-driven-development` and `systematic-debugging` come from [Superpowers](https://github.com/obra/superpowers).
