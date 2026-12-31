---
name: interrogate
description: "Adversarial review: parallel Meta Muse subagents try to break a change or design, and only findings proven by an actual run survive. Adapted from pstack (MIT) for Meta Muse."
---

# Interrogate (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse's native `subagent` tool.

Adversaries try to break a change or design. A finding survives **only** when an actual run proves it. Report the verified findings; do not silently apply fixes during interrogation.

## 1. Frame

- Scope is what the user/Brain 1 names; otherwise it is the branch diff from its merge base with the base branch, including uncommitted working-tree changes.
- Restate the exact **Intent** in plain words from `SPEC.md`, commits, and the request. If intent is unclear, clarify before launching adversaries.

## 2. Fan out Adversaries

Create 2–3 isolated `git worktree` copies under `~/workspace/projects/<project>/.worktrees/interrogate-<n>` (copying any uncommitted diff into each worktree so every adversary tests the exact live state).

Spawn 1–3 parallel Depth-1 adversary `subagent` workers in one turn (one is enough for a small change) (give each a distinct attack surface when helpful: e.g., Edge Cases/Inputs, Concurrency/State/DB, Security/Error Paths). Give each adversary the scope, the Intent, its worktree path, `source ~/workspace/bin/rehydrate.sh`, `~/workspace/bin/heavy.sh` for builds, and this exact brief:

> Break this change. Prove each finding with a real run against the actual code: a failing test, a repro script, or command output showing wrong behavior. For a design or plan, run a prototype or probe the current tree. Keep repros inside your own worktree. Report each finding with: (1) title, (2) exact command run, (3) actual output printed, and (4) the output the Intent requires. Leave out anything you did not run (no style nits, naming opinions, or hypothetical future risks). "No findings" is a valid result.

## 3. Verify Every Claim

Rerun every reported finding's exact command yourself (or in a clean verification step):
- **Keep** a finding only when the output reproduces the failure AND that failure violates the Intent.
- **Drop** everything else (record why it was dropped).
- Merge findings that share a single root cause.
- Keep every verified finding across all adversaries (different adversaries find different real bugs).

## 4. Cleanup & Output

Remove temporary `interrogate-*` worktrees once verified, then return:
- **Intent:** the plain-language restatement.
- **Verified Findings:** for each surviving finding — title, exact command, observed output, how it violates Intent, and which adversary found it (or `"No verified findings"`).
- **Dropped:** count of dropped findings per adversary and why.
