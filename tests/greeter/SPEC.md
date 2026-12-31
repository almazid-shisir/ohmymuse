# SPEC: Greeter

A very small product. The tests of this kit build it from start to end.

## Goal
Anyone with a terminal types a name and gets a greeting or a goodbye. They can see at once whether the program is healthy.

## Not included
- Other languages than English.

## Decisions
- **Stack:** python
- **Data:** none
- **Interfaces:** `python -m app status`, `python -m app hello <name>`, `python -m app bye <name>`
- **Limits:** each command ends within a second

## Dependencies

| Name | Where | Install | Proof | What for |
|---|---|---|---|---|
| idna | python | `uv add idna` | - | nothing yet. It shows that a library can be installed |
| jq | computer | `true` | `jq --version` | reading JSON in the tests |

## Risks

| Risk | Question | Smallest trial | Passes when |
|---|---|---|---|
| Speed | Given a cold start, when a command runs, then does it end within a second? | time `python -c "print(1)"` | it takes less than a second |

## Parts

| Wave | Part | What the user gets | Needs | Files it may edit |
|---|---|---|---|---|
| 1 | `01-base` | the program starts and says it is healthy | nothing | `python/app/__main__.py`, `python/tests/test_main.py` |
| 2 | `02-hello` | a greeting with their name | `01-base` | `python/app/hello.py`, `python/tests/test_hello.py` |
| 2 | `03-bye` | a goodbye with their name | `01-base` | `python/app/bye.py`, `python/tests/test_bye.py` |

## How each part is judged

### 01-base
- When someone runs `python -m app status`, then it prints `ok`.

### 02-hello
- When someone runs `python -m app hello Ada`, then it prints `Hello, Ada!`.
- When the name is missing, then it prints `usage` and ends with 2.

### 03-bye
- When someone runs `python -m app bye Ada`, then it prints `Bye, Ada!`.

### goal
- When someone runs the three commands one after the other, then each one works.
- When someone reads `README.md`, then they find the command that starts the program.

## Open choices Muse may make
- The words of the usage line.

## Files

### `REVIEW.md`
```markdown
# Review instructions

Failure in this repository means "someone is greeted by a wrong name". A bug that can cause it is always important.

- A claim about behaviour needs a file and a line as evidence.
```

### `tests/acceptance/01-base/run.sh`
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)/python"
[ "$(python3 -m app status)" = ok ]
```

### `tests/acceptance/02-hello/run.sh`
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)/python"
[ "$(python3 -m app hello Ada)" = "Hello, Ada!" ]
# a missing name is a mistake of the user, not a crash
rc=0; out="$(python3 -m app hello 2>&1)" || rc=$?
[ "$rc" = 2 ] && [[ "$out" == *usage* ]]
```

### `tests/acceptance/03-bye/run.sh`
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)/python"
[ "$(python3 -m app bye Ada)" = "Bye, Ada!" ]
```

### `tests/acceptance/goal/run.sh`
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
grep -q "python -m app" README.md
cd python
[ "$(python3 -m app status; python3 -m app hello Ada; python3 -m app bye Ada)" = $'ok\nHello, Ada!\nBye, Ada!' ]
```
