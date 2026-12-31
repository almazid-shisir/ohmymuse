# Acceptance tests

Claude writes these with the spec. Muse runs them and never edits them.

- One folder per part: `tests/acceptance/<part>/run.sh`.
- `run.sh` starts the app, uses it from outside (HTTP, command line or browser), stops it, and exits 0 only when the part works.
- It must fail before the part is built.
