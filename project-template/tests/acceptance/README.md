# Acceptance tests

Claude writes these with the spec. Muse runs them as they are.

- One folder per part: `tests/acceptance/<part>/run.sh`.
- `run.sh` starts the app, uses it from outside (HTTP, command line or browser), stops it, and exits 0 only when the part works.
- It fails before the part is built.
- A part with a screen has Playwright tests, `<name>.spec.ts`, beside `run.sh`. `run.sh` starts the app and calls `bash tools/browser.sh tests/acceptance/<part> http://127.0.0.1:<port>`.
- Exit 77 means "this computer has no browser". It counts as "not tested here" on Muse and as red on GitHub, which has one.
