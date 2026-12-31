#!/usr/bin/env python3
"""Checks the checker of specs: every mistake a spec can have is named, and the examples have none."""
import re
import subprocess
import sys
from pathlib import Path

KIT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(KIT / "scripts"))
import spec as specs

GOOD = (KIT / "tests/greeter/SPEC.md").read_text(encoding="utf-8")
bad = 0


def ok(what, good, more=""):
    global bad
    bad += not good
    print(f"{'ok  ' if good else 'FAIL'} {what}" + ("" if good else f"\n     {more}"))


def problems(text):
    return specs.check(specs.read(text))


def finds(what, said, *change):
    """After this change the checker must name exactly this problem."""
    text = GOOD
    for old, new in zip(change[::2], change[1::2]):
        assert old in text, old
        text = text.replace(old, new, 1)
    found = problems(text)
    ok(what, any(said in p for p in found) and len(found) <= 2, found)


ok("the example of the tests is complete", problems(GOOD) == [], problems(GOOD))
ok("so is a file with the line ends of Windows", problems(GOOD.replace("\n", "\r\n")) == [])
skill = (KIT / "claude-skill/muse-architect/SKILL.md").read_text(encoding="utf-8")
example = re.search(r"^````markdown\n(.*?)^````$", skill, re.DOTALL | re.MULTILINE)[1]
ok("so is the example in Claude's skill", problems(example) == [], problems(example))
ok("the skill names every place a dependency can go", all(f"`{p}`" in skill for p in specs.PLACES))

finds("no name", "Title:", "# SPEC: Greeter", "# SPEC:")
finds("no goal", "Goal:", "Anyone with a terminal types a name and gets a greeting or a goodbye. They can see at once whether the program is healthy.", "A tool.")
finds("no language", "Stack:", "- **Stack:** python", "- **Stack:** cobol")
ok("a wrong part name", [p[:13] for p in problems(GOOD.replace("03-bye", "bye"))] == ["Parts: `bye` "])
finds("a wave that is no number", "must be a number", "| 1 | `01-base` |", "| first | `01-base` |")
finds("a part without files", "may edit", "`python/app/bye.py`, `python/tests/test_bye.py`", "")
finds("a need that does not exist", "which is not a part", "| a goodbye with their name | `01-base` |", "| a goodbye with their name | `09-other` |")
finds("a need in the same wave", "belongs in a later wave", "| a goodbye with their name | `01-base` |", "| a goodbye with their name | `02-hello` |")
finds("two parts of a wave edit one file", "may both edit", "`python/app/bye.py`", "`python/app/hello.py`")
finds("a folder and a file inside it", "may both edit", "`python/app/bye.py`", "`python/app/`")
finds("a part without rules", "add a heading `### 03-bye`", "### 03-bye\n- When", "### other\n- When")
finds("a part without a test", "`tests/acceptance/03-bye/run.sh` is missing", "### `tests/acceptance/03-bye/run.sh`", "### `tests/acceptance/lib/x.sh`")
finds("a test of a part that is not there", "belongs to no part", "### `REVIEW.md`", "### `tests/acceptance/07-x/run.sh`\n```bash\nset -e\n```\n\n### `REVIEW.md`")
finds("a test with a syntax error", "syntax error", '[ "$(python3 -m app bye Ada)" = "Bye, Ada!" ]', 'if true; then')
finds("a test that goes on after a mistake", "set -euo pipefail", "```bash\n#!/usr/bin/env bash\nset -euo pipefail\n", "```bash\n#!/usr/bin/env bash\n")
finds("a fixed port", "fixed address", '[ "$(python3 -m app status)" = ok ]', "curl http://localhost:3000")
finds("a browser test that never runs", "never runs the browser tests", "### `REVIEW.md`", "### `tests/acceptance/01-base/a.spec.ts`\n```ts\nx\n```\n\n### `REVIEW.md`")
finds("a file without its content", "has no fenced block", "### `REVIEW.md`", "### `tests/acceptance/lib/empty.sh`\n\n### `REVIEW.md`")
finds("a file outside of the tests", "is not allowed", "### `REVIEW.md`", "### `tools/gate.sh`\n```\nx\n```\n\n### `REVIEW.md`")
finds("a path that climbs out", "is not allowed", "### `REVIEW.md`", "### `tests/acceptance/../../x`\n```\nx\n```\n\n### `REVIEW.md`")
finds("a review checklist with open brackets", "[brackets]", '"someone is greeted by a wrong name"', "[the worst thing a bug can cause]")
finds("a dependency without a place", "must say where it goes", "| idna | python |", "| idna | somewhere |")
finds("a dependency of another language", "is not in the Stack line", "| idna | python | `uv add idna`", "| idna | rust | `cargo add idna`")
finds("a program without a proof", "a command that proves", "| `jq --version` |", "| - |")
finds("a risk without an experiment", "needs a question", '| time `python -c "print(1)"` |', "| |")

parts = specs.read(GOOD).parts
ok("the part goal comes last and needs all others", parts[-1].id == "goal" and parts[-1].needs == [p.id for p in parts[:-1]] and parts[-1].wave == 3)
run = subprocess.run([sys.executable, KIT / "scripts/spec.py", "check", KIT / "README.md"], capture_output=True, text=True, check=False)
ok("a file that is no spec is refused", run.returncode == 1 and "Send this list to Claude" in run.stderr, run)

print(f"\n{'Every mistake is found.' if not bad else f'{bad} failed'}")
sys.exit(bool(bad))
