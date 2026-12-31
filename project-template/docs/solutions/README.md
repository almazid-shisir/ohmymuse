# Compound Engineering Solutions (ACE Delta-Counter Format)

Record only verified root causes and fixes after non-trivial bugs (Rust lifetimes/async/FFI, SQL migrations, flaky E2E tests, Python typing).

## Rules
1. Never let an LLM rewrite this entire directory from scratch (causes brevity bias & context collapse).
2. Add append-only entries in `docs/solutions/index.yml` with `[id] helpful=X harmful=Y :: rule`.
3. When a rule saves a debugging loop, increment `helpful`. When a rule misleads or becomes obsolete, increment `harmful` and prune entries where `harmful > helpful`.
4. Load only tag-matched entries into context so sessions stay inside the 140k Smart Zone.
