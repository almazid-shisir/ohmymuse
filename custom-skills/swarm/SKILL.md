---
name: swarm
description: "Fan out N parallel Meta Muse subagent workers, drain them, and return one consolidated report. Adapted from cursor/plugins/pstack (MIT) for Meta Muse native subagents."
---

# Swarm (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse's Ubuntu 24.04 VM (`subagent` depth ≤ 2, persistent `/home/hatch`).

## Start

Track one entry per phase (in your turn checklist) before launching anything:

1. Frame
2. Fan out
3. Aggregate
4. Report

## Phase A: Frame

1. State the done predicate and the exact artifact or report the swarm must return.
2. Choose the shape: **partition into slices**, **race N workers on identical briefs**, or **mix both**. For a race or mixed shape, declare `first pass`, `rank all`, or `best-of` before spawning.
3. Respect Meta Muse's runtime limits:
   - Spawn Depth-1 workers via Meta Muse's native `subagent` tool (do not nest past depth 2; at most 3 workers at a time, and one heavy build or browser run at a time through `~/workspace/bin/heavy.sh`).
   - Every worker MUST prefix shell commands with `source ~/workspace/bin/rehydrate.sh`.
4. Give each writing worker its own isolated output location: a dedicated `git worktree` under `~/workspace/projects/<project>/.worktrees/swarm-<slice>` or a scratch folder under `~/workspace/.tmp/swarm-<slug>/worker-<n>/` (NEVER under ephemeral 512 MB `/tmp`).
   - When workers verify or measure commits, each brief names the exact commit SHAs.
   - A measurement brief also names the method (sample count, what one sample is, order). The worker records both in its result.

## Phase B: Fan out

Spawn up to 3 workers in one turn, and the next ones as those finish, using Meta Muse's native `subagent` tool.

Every brief stands alone (subagents do not see parent chat history). Include:
- The goal and exact commit SHA / branch
- Exact slice or race arm
- Its isolated worktree/output path
- Explicit instruction: `Prefix all shell commands with: source ~/workspace/bin/rehydrate.sh`
- How to verify and what to report

Reports MUST use `PASS`, `ISSUES`, or `BLOCKED` with concrete command evidence. A worker that can prove a defect reports `ISSUES` and lists every issue it can prove, not only the first.

If a worker drops out, proceed with N-1 and note the dropout.

## Phase C: Aggregate

Read the terminal results. Drop any result that fails to record the exact SHAs and method its brief named, and respawn that worker once. After a second miss, record a gap. A gap does not count as a pass.

- For **coverage**, every required slice needs a verified result.
- For a **race**, apply the selection rule declared up front (`first pass`, `rank all`, or `best-of`).
- Do not paste raw worker dumps.

## Phase D: Report

Return one consolidated report with a result table, issue one-liners with evidence pointers, gaps or dropouts, and the race rule when used. Clean up temporary worktrees or audit them with `~/workspace/bin/worktree-audit.sh`.
