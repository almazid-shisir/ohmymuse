---
name: blast-radius
description: "Find what a change could break somewhere else before it ships, beyond the diff, and prove the one fact it is safe because of by running real code. Adapted from pstack (MIT) for Meta Muse."
---

# Blast Radius (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse.

Find what a change breaks somewhere else before it ships. Listing direct callers with `rg` is not the job — the job is the breakage `rg` will NOT show you.

## Don't Trust Your Own Writeup

A convincing writeup proves nothing. Find the one or two facts the change's safety depends on and prove them by running real code.

### Proof Ladder (state which level you reached)

1. **You said so.** Worthless on its own.
2. **You pointed at the line.** A real `file:line`, or the dependency's actual source.
3. **You walked the failure path.** Showed step-by-step why the bad case cannot reach.
4. **You ran it.** A script or test importing the real code/library that fails loud if you are wrong.
5. **You reproduced it in the running app.**

## Steps

1. **Read the full change:** diff, added/changed/deleted symbols, and implicit behavior changes.
2. **Find the one fact it's safe because of:** e.g., *"this call only evicts already-expired cache entries."* If that fact holds, most downstream risks clear at once.
3. **Look where `rg` stops:** pinned library internals, lifecycle timing (async/microtasks/teardown), JSON/wire formats, DB schemas/migrations, cross-language boundaries (Rust ↔ Python ↔ TypeScript), env vars, feature flags, and callers 2–3 hops downstream.
4. **Be honest about each risk:** realistic likelihood, real cost, exact `file:line`. Separate confirmed risks from cleared items.
5. **Prove the one fact:** prefix shell commands with `source ~/workspace/bin/rehydrate.sh`, run a real test or probe script, and capture the exact output.
6. **Wide changes:** for large refactors or cross-service diffs, run this inside `arena` or `interrogate` with parallel Meta Muse subagents.

## Output Format

- **What it does:** concrete behavior change, including non-obvious effects.
- **The one fact it's safe because of:** statement + proof ladder level (1–5) + command output (or explicitly marked **UNPROVEN**).
- **Confirmed Risks:** failure mode, `file:line`, likelihood/impact, and proof/check command.
- **Cleared:** what you checked and why it is safe.
- **Before you merge:** cheapest test or repro command that catches the real bug.
