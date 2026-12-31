---
name: arena
description: "Spawn N parallel candidates on the same task in isolated git worktrees, pick a base with a fresh judge, graft the strongest parts of losers into it, and verify. Adapted from pstack (MIT) for Meta Muse."
---

# Arena (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse's native `subagent` tool and persistent `/home/hatch` workspace.

Track six phases before launching anything: **Frame → Fan out → Fresh Judge → Pick → Graft → Verify**.

## Phase A: Frame

Every candidate gets the same prompt, so the prompt is the contract.

1. State the exact artifact each candidate is producing.
2. Derive the **rubric**: 3–6 concrete, gradeable criteria for what success looks like on *this* task. The rubric is for Phase C/D judging only — candidates see only the task and grounding.
3. Choose **N** (2 on Meta Muse, 3 at most, because the VM has about 1.5 CPU and 6 GB; give each candidate a distinct architectural angle if exploring design space, or identical briefs when testing reliability).
4. Give each candidate its own isolated output location:
   - Prefer a dedicated `git worktree` under `~/workspace/projects/<project>/.worktrees/arena-<slug>-c<n>`
   - Otherwise `~/workspace/.tmp/arena-<slug>/candidate-<n>/` (NEVER ephemeral 512 MB `/tmp`).

## Phase B: Fan out

Spawn all N candidate subagents in parallel in one turn via Meta Muse's native `subagent` tool. Give each candidate:
- The exact task and path to shared grounding (`SPEC.md` / repo files)
- Its isolated worktree/output path
- Explicit instruction: `Prefix all shell commands with: source ~/workspace/bin/rehydrate.sh`
- Explicit instruction: run every build and full test run through `~/workspace/bin/heavy.sh`
- Instruction to produce the working artifact + a short rationale naming the alternatives it considered and what it rejected.

If a candidate produces no output, proceed with N-1 and note the dropout.

## Phase C: Fresh Judge

After all Phase B candidates finish, spawn one **read-only Depth-1 Fresh Judge** `subagent` (fresh context, never saw candidate creation turns). Give it:
- The Phase A rubric
- The exact candidate worktree/output paths (labeled neutrally: Candidate 1, Candidate 2, Candidate 3)
- Instruction to read every candidate end-to-end, score each criterion by criterion (with `file:line` evidence), and recommend a winning base + graftable strengths from losing candidates. Do NOT edit files.

## Phase D: Pick a Base

Read every candidate end-to-end yourself and compare your rubric scores with the Fresh Judge's verdict. Agreement confirms the pick; disagreement means either bias or an ambiguous rubric — resolve before proceeding.

Pick the base a future maintainer can extend most easily without breaking invariants. On a tie, prefer the cleaner boundary or smaller API (simplicity wins).

## Phase E: Graft

Walk each losing candidate once more for what is worth porting into the winning base (usually 1–2 concrete ideas per loser, not a patchwork). Fold each graft in cleanly so the result stays coherent under one mental model.

- If all candidates converge on one shape, ship the consensus shape (no graft needed).
- If they wildly diverge, Phase A was under-specified — reframe and re-run rather than averaging the divergence.

## Phase F: Verify

Run `~/workspace/bin/heavy.sh bash tools/gate.sh` on the synthesized artifact. Never paper over failures. Clean up losing worktrees after auditing via `~/workspace/bin/worktree-audit.sh`.

## Outputs

One synthesized artifact plus a concise synthesis note naming: winning base and why, Fresh Judge verdict, each graft with its source candidate, rejected ideas, any dropouts, and full verification proof.
