---
name: show-me-your-work
description: "Keep an append-only decisions.tsv audit trail for long-running or multi-phase Meta Muse runs, verified by a fresh Depth-1 Goldfish reviewer. Adapted from pstack (MIT) for Meta Muse."
---

# Show Me Your Work (Meta Muse Edition)

> Adapted from `pstack` (MIT, Lauren Tan) for Meta Muse.

Keep one canonical append-only TSV log so Brain 1 (Gemini/Opus) or a human can audit hours of autonomous Meta Muse work in 60 seconds.

## Format

One row per decision (`ts`, `phase`, `decision`, `why`, `evidence`, `result`). Cells stay single-line. Evidence is a concrete pointer (commit SHA, `file:line`, test output path, `.ohmyrust/receipt.json`, or screenshot path) — never a paragraph.

Use the bundled formula-safe helper script:
```bash
~/workspace/custom-skills/show-me-your-work/scripts/log.sh   decisions.tsv "<phase>" "<decision>" "<why>" "<evidence>" "<result>"
```

It automatically stamps UTC ISO-8601 `ts`, writes the header on first use, strips tabs/newlines, and escapes leading `=`, `+`, `-`, `@` characters.

## What to Log

Log real decision points and checkpoints (not trivial edits):
- A fork or architectural choice
- A completed Beads unit with its verification result
- A pivot or `git revert` with its trigger
- A blocker (`UNSATISFIABLE_SPEC`) or gate fix
- One row per iteration in `hillclimb` or autonomous loops
- When a new session/run resumes an existing log, write a `start` row noting the prior `ts` range and current session/commit head.

## Where It Lives

Default: `decisions.tsv` in the project root (or `.audit/<task-slug>.tsv` for parallel workstreams), gitignored by default. Commit it when Brain 1 or a reviewer needs the full trail in git history.

## Rules

- **Append-only:** Never edit or delete prior rows. A wrong call gets a new superseding row explaining what actually happened.
- Apply `unslop` to log text — plain, factual language only.

## End-of-Run Audit (Goldfish Reviewer)

Before handing back to Brain 1 / the user:
1. Verify every row in this run's stretch against actual `git log`, test outputs, and files on disk (supersede any inaccurate row; add any missing pivot).
2. Spawn a fresh **Depth-1 Goldfish Auditor** `subagent` (read-only) to inspect `decisions.tsv` + `git log --stat` + recent verification outputs and flag:
   - Decisions with weak or missing evidence
   - Skipped verification steps
   - Risky or scope-creeping shortcuts
   - Blind spots a quick skim would miss
3. End your handoff reply with an **`Attention`** section listing every flag with its row timestamp/phase (or `"No flags"`). Render locally via `column -s$'	' -t decisions.tsv`.
