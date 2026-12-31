# Phase 4 Parallel Beast Task Worker Prompt

Execute assigned Beads task(s) in `~/workspace/projects/<PROJECT_NAME>`.

1. Prefix shell work with `source ~/workspace/bin/rehydrate.sh` (non-interactive shells do not read `~/.bashrc`).
2. Claim task atomically: `just bd update <TASK_ID> --status in_progress`.
3. Work inside an isolated git worktree (`using-git-worktrees` custom skill). Never modify `SPEC.md` or locked acceptance tests.
4. Fast inner loop: `just fast` (`ohmyrust audit --strict --json` + `cargo nextest run --workspace --partition hash:1/10`).
5. Release gate: `just verify` (`sha256sum -c .verifier.sha256` + `ohmyrust gate --strict --fail-fast --receipt --json`).
6. Dispatch a Depth-1 Goldfish QA `subagent` using `~/workspace/prompts/goldfish-qa.md` with ONLY `SPEC.md`, `git diff`, and `.ohmyrust/receipt.json` (max 2 fix loops).
7. If any requirement is impossible or contradictory, STOP immediately and emit `UNSATISFIABLE_SPEC: <exact evidence>`.
8. On `AGREE`: merge commit, close Beads task via `just bd close <TASK_ID>`, record non-trivial lessons in `docs/solutions/<slug>.md`, and return ONLY: Commit SHA, `git diff --stat`, `.ohmyrust/receipt.json` summary, Goldfish QA verdict, and next ready Beads tasks.
