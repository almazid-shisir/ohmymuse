#!/usr/bin/env python3
"""Writes the brief of one subagent, from the AI Rulebook's own prompts, and prints how to start it.

Usage (inside the project, or with --project NAME):
  brief.py build  <part>                    build one part of SPEC.md in its own worktree
  brief.py review <part>                    judge that part's pull request, changing nothing
  brief.py verify <part>                    try to prove the part's claims wrong by running it
  brief.py fix    <part> GOAL="the bug"     fix a bug or a review finding, on the part's own branch
  brief.py merge  <part>                    bring the part's branch up to date with the build branch
  brief.py <row>  KEY="value" ...           any other row of the rulebook, such as perf-measurer
  brief.py list                             every row, and the slots it needs

KEY="value" fills or replaces a slot, on any row. A brief is the row's prompt, the rulebook's common and
voice blocks, pstack's worker rules, this kit's overlay, the part of the spec, and last the rules that
matter most, right before the task.
"""
import datetime
import os
import re
import subprocess
import sys
from pathlib import Path

SHORT = {"build": "feature-builder", "review": "code-reviewer", "verify": "claim-verifier",
         "fix": "bug-fixer", "merge": "merge-integrator"}
WRITES = {"feature-builder", "bug-fixer", "merge-integrator"}
HOME = Path(os.environ.get("HOME", "/home/hatch"))
WORK = HOME / "workspace"
KIT = Path(os.environ.get("OHMYMUSE_KIT", WORK))   # tests point this at the repository


def stop(text):
    sys.exit(f"brief.py: {text}")


def git(where, *args, check=True):
    run = subprocess.run(["git", "-C", str(where), *args], capture_output=True, text=True, check=False)
    if check and run.returncode:
        stop(f"git {' '.join(args)}: {run.stderr.strip()}")
    return run.stdout.strip()


def block(path, heading=None):
    """The ```text block of a rulebook page, after the heading when one is given."""
    text = path.read_text(encoding="utf-8")
    if heading:
        text = text[text.index(heading):]
    return re.search(r"```text\n(.*?)\n```", text, re.DOTALL).group(1)


def slot_help(path):
    text = path.read_text(encoding="utf-8")
    return dict(re.findall(r"^\| `\{([A-Z_]+)\}` \| (.*?) \|$", text, re.MULTILINE))


def spec_part(spec, part):
    """The part's row in the table of SPEC.md, and its own section."""
    row = {}
    for line in spec.splitlines():
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        if len(cells) >= 5 and cells[1] == part:
            row = dict(zip(("wave", "part", "gets", "needs", "files"), cells))
    found = re.search(rf"^### `?{re.escape(part)}`?[^\n]*\n(.*?)(?=^#|\Z)", spec, re.MULTILINE | re.DOTALL)
    return row, (found.group(1).strip() if found else "")


def neighbours(spec, row):
    out = []
    for line in spec.splitlines():
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        if len(cells) >= 5 and row and cells[0] == row["wave"] and cells[1] != row["part"]:
            out.append(f"{cells[1]} ({cells[4]})")
    return "; ".join(out) or "none"


def worktree(top, part, base):
    """The part's own folder and branch. A builder that was cut off left it behind: use it again."""
    folder, branch = top / ".worktrees" / part, f"part/{part}"
    if folder.is_dir():
        return folder, branch, True
    if git(top, "branch", "--list", branch):
        git(top, "worktree", "add", "-q", str(folder), branch)
        return folder, branch, True
    git(top, "worktree", "add", "-q", "-b", branch, str(folder), base)
    return folder, branch, False


def main():
    args = sys.argv[1:]
    roles = KIT / "library/ai-rulebook/agents/roles"
    if not roles.is_dir():
        stop(f"the library is missing at {roles}. Run ~/workspace/bin/ready.sh.")
    if not args or args[0] in ("-h", "--help"):
        sys.exit(__doc__)
    if args[0] == "list":
        short = {v: k for k, v in SHORT.items()}
        for p in sorted(roles.glob("[a-z]*.md")):
            print(f"{short.get(p.stem, p.stem)}: {', '.join(slot_help(p))}")
        return
    where = Path.cwd()
    if "--project" in args:
        i = args.index("--project")
        where = WORK / "projects" / args[i + 1]
        del args[i:i + 2]
    row_name = SHORT.get(args[0], args[0])
    page = roles / f"{row_name}.md"
    if not page.is_file():
        stop(f"there is no row called {args[0]}. See: brief.py list")
    slots = {k: v for k, v in (a.split("=", 1) for a in args[1:] if re.match(r"[A-Z_]+=", a))}
    names = [a for a in args[1:] if not re.match(r"[A-Z_]+=", a)]
    part = names[0] if names else ""

    top = Path(git(where, "rev-parse", "--path-format=absolute", "--git-common-dir")).parent
    base = git(top, "branch", "--show-current") or "main"
    notes = [f"Project: {top.name}. The user's spec is SPEC.md at the top of the project."]
    fill = {"TIME": f"started {datetime.datetime.now().astimezone():%Y-%m-%d %H:%M %Z}. Take what the task needs, and stop after three failed rounds of the same check",
            "PROJECT_RULES": "the block \"This computer and this project\" below",
            "WORDS": "400", "STATE": "PROGRESS.md and `gh pr list`", "PROJECT": top.name}
    review = top / "REVIEW.md"
    fill["REVIEW_CHECKS"] = "every line of REVIEW.md, copied below" if review.is_file() else "none are written for this project"
    task = "Do the task at the top of this brief."
    folder = branch = None

    if part:
        spec = (top / "SPEC.md").read_text(encoding="utf-8")
        row, section = spec_part(spec, part)
        if not row:
            stop(f"SPEC.md has no part `{part}` in its table")
        if row_name in WRITES and not base.startswith("build/"):
            stop(f"the project is on {base}. Switch it to the build branch first: git switch build/<feature>")
        run = f"tests/acceptance/{part}/run.sh"
        if row_name in WRITES:
            folder, branch, again = worktree(top, part, base)
        else:
            folder, branch, again = top / ".worktrees" / part, f"part/{part}", False
            if not folder.is_dir():
                stop(f"{folder} is missing. The part was not built yet, or it is already merged.")
        head = git(folder, "rev-parse", "HEAD")
        rules = re.findall(r"^[-*] (.+(?:\n  .+)*)", section, re.MULTILINE)
        fill.update({
            "GOAL": f"part `{part}` of SPEC.md: {row['gets']}. Everything else in the spec is out of scope",
            "CONTEXT": f"the text of the part is copied below. It needs: {row['needs']}. It may edit: {row['files']}. "
                       f"Built beside it right now, by other agents: {neighbours(spec, row)}",
            "WORKSPACE": f"{folder} (branch {branch}, made from {base})",
            "HEAD": head, "COMMIT": head})
        if row_name == "feature-builder":
            fill["DONE_WHEN"] = (f"`~/workspace/bin/heavy.sh bash {run}` exits 0 with the test unedited, the tests of the code you "
                                 f"changed pass, and your pushed branch has one open pull request into {base}. Show the last lines of each output")
            task = (f"Build part `{part}`. Read SPEC.md first. Then run `bash {run}` and watch it fail, before you write code. "
                    f"Push {branch} and open its pull request once, when the part is finished: "
                    f"`gh pr create --base {base} --head {branch}`. You may do these two acts.")
            if again:
                task += " This folder already holds work from a run that was cut off. Read `git log` and `git status`, and go on from there."
        elif row_name == "bug-fixer":
            fill["DONE_WHEN"] = (f"a test that failed before the fix passes now, `~/workspace/bin/heavy.sh bash {run}` exits 0 with the "
                                 f"test unedited, and {branch} is pushed")
            task = f"Fix it on {branch}, starting with a test that shows the bug. Push the branch when it is fixed. You may do that act."
            if "GOAL" not in slots:
                stop('say what is wrong: brief.py fix <part> GOAL="what you saw, with the exact output"')
            slots["GOAL"] = f"{slots['GOAL']} (part `{part}`: {row['gets']})"
        elif row_name == "merge-integrator":
            fill["GOAL"] = f"merge {base} into {branch}, so that the pull request of part `{part}` can be merged"
            fill["DONE_WHEN"] = f"{branch} holds the newest {base}, `~/workspace/bin/heavy.sh bash {run}` exits 0, and the branch is pushed"
            task = f"Merge {base} into {branch}, resolve it so that both sides keep working, and push {branch}. You may do these acts."
        elif row_name == "code-reviewer":
            fill["GOAL"] = f"part `{part}` claims to give the user this: {row['gets']}. The bar is every line of its text in SPEC.md, and nothing broken that worked before"
            fill["DONE_WHEN"] = "a verdict and a ranked list of findings. Each finding has a file, a line and what goes wrong for whom"
            fill["FOCUS"] = ("1. Does the code miss a line of the part's text? 2. Does a test pass without proving its line? "
                             f"3. Does the change edit files outside `{row['files']}`? 4. Can wrong input, empty data or a stop halfway lose or "
                             "damage data? 5. Can the part work alone and still break another part?")
            task = f"Judge commit {head} of {branch} against {base}. Change no files."
        elif row_name == "claim-verifier":
            listed = " ".join(f"({i}) {' '.join(r.split())}" for i, r in enumerate(rules, 1)) or row["gets"]
            fill["GOAL"] = f"part `{part}` is about to be merged into {base}"
            fill["CONTEXT"] = f"{listed} The commit is {head}"
            fill["DONE_WHEN"] = "one PASS, FAIL or NOT CHECKED line for each claim, with what you saw"
            task = f"Try to prove each claim about {branch} wrong by running it. Change no files that git tracks."
        notes += ["", f"### The part `{part}`, as SPEC.md has it", "", section or "(SPEC.md has no text for it. Report that as a SPEC PROBLEM.)"]

    fill.update(slots)
    prompt = block(page, "## The prompt")
    needs = slot_help(page)   # a row may name another row's slot in its text, so only its own are filled
    prompt = re.sub(r"\{([A-Z_]+)\}", lambda m: fill.get(m[1], m[0]) if m[1] in needs else m[0], prompt)
    missing = [k for k in needs if "{" + k + "}" in prompt]
    if missing:
        stop("this row still needs:\n" + "\n".join(f'  {k}="..."   {needs[k]}' for k in missing))

    if review.is_file():
        notes += ["", "### REVIEW.md", "", review.read_text(encoding="utf-8").strip()]
    skills = []
    for sign, name in (("Cargo.toml", "ohmyrust"), ("package.blood", "blood"), ("pyproject.toml", "python-pro")):
        if git(top, "ls-files", sign, f"*/{sign}"):
            skills.append(f"~/workspace/custom-skills/{name}/SKILL.md")
    if skills and row_name in WRITES | {"code-reviewer"}:
        notes += ["", f"Read before you touch the code: {', '.join(skills)}."]
    worker = (KIT / "library/pstack/skills/poteto-mode/worker.md").read_text(encoding="utf-8").strip()
    overlay = block(KIT / "custom-skills/beast-build/overlay.md")
    tdd = "~/workspace/library/superpowers/test-driven-development/SKILL.md"
    last = [f"Work only in {folder or 'the folders named above'}." if row_name in WRITES else "Change no files that git tracks.",
            "Leave SPEC.md, REVIEW.md, tests/acceptance/, tools/ and .github/ exactly as they are.",
            "Keep every test at full strength. Fix the code until it passes.",
            "Stop at a security notice from Muse and report FLAGGED.",
            "Your last message is the report. Its first line is PASS, ISSUES, BLOCKED or FLAGGED with the commit. It ends with `Verified:` and `Not verified:`."]
    if row_name in ("feature-builder", "bug-fixer"):
        last.insert(0, f"Write the failing test first ({tdd}).")
    parts = ["# Your brief", "", prompt, "", "## Rules for every agent", "", block(roles.parent / "common.md"), "",
             "## Voice", "", block(roles.parent / "voice.md"), "", "## Working for the operator", "", worker, "",
             "## This kit", "", overlay, "", "## The task's own facts", "", *notes, "", "## Right before you start", "",
             *[f"{i}. {line}" for i, line in enumerate(last, 1)], "", task, ""]
    out = WORK / "briefs" / top.name
    out.mkdir(parents=True, exist_ok=True)
    stem = "-".join(x for x in (part, args[0]) if x)
    count = len(list(out.glob(f"{stem}-[0-9]*.md"))) + 1
    path = out / f"{stem}-{count}.md"
    path.write_text("\n".join(parts), encoding="utf-8")
    print(f"Read {path} before anything else. It is your whole task. Do it, and end with the report it asks for.")


if __name__ == "__main__":
    main()
