---
name: hillclimb
description: "Sustained, metric-driven optimization loop on Meta Muse: one hypothesis, one frozen measurement, keep or revert, logged to decisions.tsv. Adapted from pstack (MIT) for Meta Muse."
---

# Hillclimb (Meta Muse Edition)

> Adapted from `pstack`'s `playbooks/hillclimb.md` (MIT, Lauren Tan) for Meta Muse's `subagent` tool, `rehydrate.sh`, and `decisions.tsv`.

**You own the metric and the experiment's integrity. Supervise and review. Delegate attempts to subagents.**

Core discipline: **one change, one measurement, keep or revert.** Never stack untested changes, and never claim a win from code inspection alone.

## 1. Ground the Workload & Target

- Trace the target and pick a realistic workload reproducing the real bottleneck.
- Fix **one metric**, the direction that counts as better, and a **checkable stop predicate** pairing a target with a minimum attempt floor (e.g., `>= 40% faster than baseline AND >= 6 iterations`).

## 2. Freeze the Measurement Harness

- Build a repeatable benchmark command (median of N runs, printing error count + work done) and prove it separates slow vs fast cases.
- Freeze the harness before optimizing (hash it into `.verifier.sha256` if needed so attempts cannot game the benchmark).
- Record the baseline metric AND a green regression gate (`just verify` / stack checks).

## 3. Open the Decision Log

Use `show-me-your-work` (`~/workspace/custom-skills/show-me-your-work/scripts/log.sh`) to log every attempt to `decisions.tsv` (gitignored): hypothesis, change, before → after delta, regression status, and verdict (`kept` or `reverted`).

## 4. Run the Loop (One Hypothesis per Iteration)

1. Form a concrete mechanism-grounded hypothesis (not vague guesses).
2. Delegate implementation to a Meta Muse `subagent` (prefixing shell commands with `source ~/workspace/bin/rehydrate.sh`). When testing 2–3 independent hypotheses in parallel, give each subagent its own `git worktree` under `~/workspace/projects/<project>/.worktrees/hc-<id>`.
3. Measure before and after using the frozen harness + run the full regression gate.
4. **Accept** ONLY if the metric beats noise AND the regression gate stays 100% green. Otherwise **revert in full** (`git checkout --` / remove worktree). Never keep a tweak that "might help".
5. One clean commit per accepted win (`git add <files>`, never `git add -A`). Log the row either way (`kept` or `reverted`).

## 5. Push Past Plateaus & Stop Cleanly

- On consecutive rejects, pivot mechanism category, re-read the hot path, or combine near-misses.
- Correctness and simplicity outrank raw numbers: revert any win that breaks behavior; keep any simplification that holds the number.
- Stop when the predicate is met or remaining ideas are marginal. Never relax the predicate to declare victory.

## Output

Report: metric & target, baseline → final (% delta), total iterations (kept vs reverted), 1-line summary of each accepted commit, `decisions.tsv` path, and the next best hypothesis if pushed further.
