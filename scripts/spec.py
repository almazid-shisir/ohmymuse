#!/usr/bin/env python3
"""Reads, checks and stores a spec that Claude wrote.

Usage:
  spec.py check <file>               say what is wrong with it, or "The spec is complete"
  spec.py save  <file> [project]     put a new spec into a project: on main, then into the build branch
  spec.py parts [project]            the parts of a project, wave by wave

The user attaches one file, SPEC.md. Everything above "## Files" is the spec. Below it, each file of the
judge stands under its own name: REVIEW.md, and the tests in tests/acceptance/<part>/. The part "goal" is
always last: the whole product, used from start to end.
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path

HOME = Path(os.environ.get("HOME", "/home/hatch"))
PROJECTS = HOME / "workspace/projects"
STACKS = ("rust", "blood", "python", "web")
PLACES = (*STACKS, "computer", "account")
LOCKED = ("SPEC.md", "REVIEW.md", "tests/acceptance")
MINUTE = 60 * float(os.environ.get("OHMYMUSE_MINUTE", "1"))   # tests make time run faster
NOTHING = ("", "-", "none", "nothing")


def stop(text):
    sys.exit(f"{Path(sys.argv[0]).name}: {text}")


def at_most(minutes):
    """Goes before a command that asks a website. One that the user has not allowed yet can hold a request for ever."""
    return ["timeout", "-k", "5", str(max(10, int(minutes * MINUTE)))]


def git(where, *args, check=True, stdin=None, env=None):
    run = subprocess.run([*(at_most(10) if args[0] in ("fetch", "push") else []), "git", "-C", str(where), *args], capture_output=True, encoding="utf-8", errors="surrogateescape",
                         check=False, input=stdin, env={**os.environ, "GIT_TERMINAL_PROMPT": "0", **(env or {})})   # nobody is there to type a password
    if check and run.returncode:
        stop(f"git {' '.join(args)}: {run.stderr.strip()}")
    return run.stdout.rstrip("\n") if run.returncode == 0 else ""


def alive(file, word):
    """Whether the program with the number in this file still runs. After a reset the number can belong to another one."""
    try:
        return word in Path(f"/proc/{file.read_text().strip()}/cmdline").read_bytes().decode(errors="replace")
    except OSError:
        return False


def project(name=None):
    """The main folder of a project: by name, by path, or the one around the current folder."""
    where = Path.cwd()
    if name:
        where = Path(name) if "/" in name else PROJECTS / name
    if not where.is_dir():
        stop(f"there is no project in {where}")
    shared = git(where, "rev-parse", "--path-format=absolute", "--git-common-dir", check=False)
    if not shared:
        stop(f"{where} is not inside a project. Give its name, or go to ~/workspace/projects/<name> first")
    return Path(shared).parent


# ---------------------------------------------------------------- reading

@dataclass
class Part:
    wave: int
    id: str
    gets: str
    needs: list
    files: list
    text: str = ""

    def __str__(self):
        return f"{self.id}: {self.gets}"


@dataclass
class Need:
    name: str
    place: str
    install: str
    proof: str
    why: str


@dataclass
class Risk:
    number: int
    name: str
    question: str
    trial: str
    passes: str


@dataclass
class Spec:
    name: str = ""
    goal: str = ""
    stacks: list = field(default_factory=list)
    parts: list = field(default_factory=list)
    needs: list = field(default_factory=list)
    risks: list = field(default_factory=list)
    files: dict = field(default_factory=dict)
    text: str = ""
    problems: list = field(default_factory=list)

    def part(self, name):
        return next((p for p in self.parts if p.id == name), None)


def headings(lines):
    """(level, title, line number) of every heading. A # inside a fenced block is not one."""
    fence = None
    for i, line in enumerate(lines):
        mark = re.match(r" {0,3}(`{3,}|~{3,})(.*)$", line)
        if mark and fence is None:
            fence = mark[1]
        elif mark and mark[1][0] == fence[0] and len(mark[1]) >= len(fence) and not mark[2].strip():
            fence = None
        elif fence is None and (head := re.match(r"(#{1,6}) +(.*?)[ #]*$", line)):
            yield len(head[1]), head[2].strip(), i


def section(lines, title, level=2):
    """The lines under a heading, up to the next one of the same level or above."""
    found = None
    for depth, name, i in headings(lines):
        if found is not None and depth <= level:
            return lines[found:i]
        if depth == level and name.strip("`").lower() == title.lower():
            found = i + 1
    return lines[found:] if found is not None else None


def table(lines):
    """The cells of each row below the header of the first table."""
    rows = [line.strip() for line in lines or [] if line.strip().startswith("|")]
    cells = [[c.strip().replace("\\|", "|") for c in re.split(r"(?<!\\)\|", r.strip("|"))] for r in rows]
    return [c for c in cells[2:] if any(c)]


def code(cell):
    """What is inside the backticks of a cell, or the whole cell."""
    found = re.findall(r"`([^`]+)`", cell)
    return found[0] if len(found) == 1 else cell.strip("` ")


def names(cell):
    return [x for x in (n.strip("` ") for n in re.split(r",|\band\b", cell)) if x.lower() not in NOTHING]


def blocks(lines):
    """The files below "## Files": a heading with the path, then a fenced block with the content."""
    heads = [(title.strip("`"), i) for depth, title, i in headings(lines) if depth == 3]
    for (path, start), (_, end) in zip(heads, [*heads[1:], ("", len(lines))]):
        body, mark = None, ""
        for line in lines[start + 1:end]:
            fence = re.match(r" {0,3}(`{3,}|~{3,})(.*)$", line)
            if body is None and fence:
                body, mark = [], fence[1]
            elif body is not None:
                if fence and fence[1][0] == mark[0] and len(fence[1]) >= len(mark) and not fence[2].strip():
                    break
                body.append(line)
        yield path, None if body is None else "\n".join(body) + "\n"


def read(source):
    """A spec from its text, or from the folder of a project, where the files are already apart."""
    spec = Spec()
    if isinstance(source, Path) and source.is_dir():
        spec.text = (source / "SPEC.md").read_text(encoding="utf-8") if (source / "SPEC.md").is_file() else ""
        for f in [source / "REVIEW.md", *sorted((source / "tests/acceptance").rglob("*"))]:
            if f.is_file():
                spec.files[str(f.relative_to(source))] = f.read_text(encoding="utf-8", errors="replace")
        lines = spec.text.split("\n")
    else:
        lines = source.replace("\r\n", "\n").lstrip("\ufeff").split("\n")
        cut = next((i for depth, title, i in headings(lines) if depth == 2 and title.lower() == "files"), len(lines))
        for path, body in blocks(lines[cut:]):
            if body is None:
                spec.problems.append(f"Files: `{path}` has no fenced block with its content below it")
            elif path in spec.files:
                spec.problems.append(f"Files: `{path}` is there twice")
            elif path != "REVIEW.md" and not re.fullmatch(r"tests/acceptance/[\w.-]+(/[\w.-]+)+", path) or ".." in path:
                spec.problems.append(f"Files: `{path}` is not allowed. Only REVIEW.md and files under tests/acceptance/<part>/ are")
            else:
                spec.files[path] = body
        lines = lines[:cut]
        spec.text = "\n".join(lines).rstrip() + "\n"

    title = next((t for depth, t, _ in headings(lines) if depth == 1), "")
    spec.name = title.removeprefix("SPEC").strip(": ").strip()
    spec.goal = "\n".join(section(lines, "Goal") or []).strip()
    chosen = re.search(r"^[-*] +\*\*Stack:?\*\*:?(.*)$", "\n".join(section(lines, "Decisions") or []), re.MULTILINE)
    words = re.findall(r"[a-z]+", chosen[1].lower()) if chosen else []
    spec.stacks = [s for s in STACKS if s in words]
    judged = section(lines, "How each part is judged") or []
    for cells in table(section(lines, "Parts")):
        if len(cells) < 5:
            spec.problems.append(f"Parts: the row `{' | '.join(cells)}` needs five cells: wave, part, what the user gets, needs, files")
            continue
        name = code(cells[1])
        wave = int(cells[0]) if cells[0].isdigit() else 0
        spec.parts.append(Part(wave, name, cells[2], names(cells[3]), names(cells[4]),
                               "\n".join(section(judged, name, 3) or []).strip()))
    last = max((p.wave for p in spec.parts), default=0) + 1
    spec.parts.append(Part(last, "goal", "the whole product, used from start to end the way the Goal of SPEC.md says",
                           [p.id for p in spec.parts], ["README.md", "any file that keeps the goal from working"],
                           "\n".join(section(judged, "goal", 3) or []).strip()))
    for cells in table(section(lines, "Dependencies")):
        cells += [""] * (5 - len(cells))
        if cells[0].lower() not in NOTHING:
            place = cells[1].strip("` ").lower()
            spec.needs.append(Need(code(cells[0]), place, cells[2] if place == "account" else code(cells[2]), code(cells[3]), cells[4]))
    for i, cells in enumerate((c for c in table(section(lines, "Risks")) if c[0].lower() not in NOTHING), 1):
        cells += [""] * (4 - len(cells))
        spec.risks.append(Risk(i, *cells[:4]))
    return spec


# ---------------------------------------------------------------- checking

def overlap(one, two):
    a, b = (re.split(r"[*?]", x)[0].rstrip("/") for x in (one, two))
    return a == b or a.startswith(b + "/") or b.startswith(a + "/")


def check(spec):
    """Every problem in plain words, each with what to do. An empty list means Muse can build from it."""
    bad = list(spec.problems)
    if not spec.name or "<" in spec.name:
        bad.append("Title: the first line must be `# SPEC: <name of the product>`")
    if len(spec.goal) < 40:
        bad.append("Goal: say who uses the product and what they can do when it is finished")
    if not spec.stacks:
        bad.append(f"Decisions: add a line `- **Stack:** ...` that names one or more of {', '.join(STACKS)}")
    parts = {p.id: p for p in spec.parts}
    if len(spec.parts) < 2:
        bad.append("Parts: the table has no parts")
    if len(parts) < len(spec.parts):
        bad.append("Parts: two rows have the same name. `goal` is added by itself, so leave it out of the table")
    for p in spec.parts[:-1]:
        if not re.fullmatch(r"\d\d-[a-z0-9]+(-[a-z0-9]+)*", p.id):
            bad.append(f"Parts: `{p.id}` must look like `02-login`: two digits, then small letters, digits and -")
        if p.wave < 1:
            bad.append(f"Parts: the wave of `{p.id}` must be a number from 1")
        if not p.files:
            bad.append(f"Parts: say which files `{p.id}` may edit")
        for n in p.needs:
            if n not in parts or n == "goal":
                bad.append(f"Parts: `{p.id}` needs `{n}`, which is not a part")
            elif parts[n].wave >= p.wave:
                bad.append(f"Parts: `{p.id}` needs `{n}`, so it belongs in a later wave than {parts[n].wave}")
        for q in spec.parts[:-1]:
            if q.wave == p.wave and q.id > p.id:
                for a, b in ((a, b) for a in p.files for b in q.files if overlap(a, b)):
                    bad.append(f"Parts: `{p.id}` and `{q.id}` are built at the same time and may both edit `{a if len(a) > len(b) else b}`. "
                               "Give them different files, or put one in a later wave")
    for p in spec.parts:
        if not re.search(r"^\s*([-*]|\d+\.) ", p.text, re.MULTILINE):
            bad.append(f"How each part is judged: add a heading `### {p.id}` with its rules as a list")
        test = f"tests/acceptance/{p.id}/run.sh"
        if test not in spec.files:
            bad.append(f"Files: `{test}` is missing. It decides whether `{p.id}` works")
    for path, body in spec.files.items():
        if path.startswith("tests/acceptance/") and path.split("/")[2] not in (*parts, "lib", "README.md"):
            bad.append(f"Files: `{path}` belongs to no part. Files for several tests go into tests/acceptance/lib/")
        if path.endswith(".sh"):
            run = subprocess.run(["bash", "-n"], input=body, capture_output=True, text=True, check=False)
            if run.returncode:
                bad.append(f"Files: `{path}` has a syntax error: {run.stderr.strip().replace('bash: ', '', 1)}")
        if path.endswith("/run.sh"):
            if not re.search(r"^\s*set -[a-z]*e", body, re.MULTILINE):
                bad.append(f"Files: `{path}` needs `set -euo pipefail` at the top. Without it a failed step does not fail the test")
            if port := re.search(r"(?:localhost|127\.0\.0\.1):\d{2,5}\b", body):
                bad.append(f"Files: `{path}` uses the fixed address {port[0]}. Several agents test at the same time, so take a free one: "
                           'port="$(bash tools/port.sh)"')
            folder = path.removesuffix("run.sh")
            if any(f.startswith(folder) and f.endswith(".spec.ts") for f in spec.files) and "tools/browser.sh" not in body:
                bad.append(f"Files: `{path}` never runs the browser tests beside it. Call: bash tools/browser.sh {folder.rstrip('/')} \"http://127.0.0.1:$port\"")
    review = spec.files.get("REVIEW.md", "")
    if not review:
        bad.append("Files: `REVIEW.md` is missing")
    elif re.search(r"\[(the worst thing|this part|what broke)", review):
        bad.append("Files: `REVIEW.md` still has a text in [brackets]. Say what failure means in this product")
    for n in spec.needs:
        if n.place not in PLACES:
            bad.append(f"Dependencies: `{n.name}` must say where it goes: {', '.join(PLACES)}")
        elif n.place in STACKS and n.place not in spec.stacks:
            bad.append(f"Dependencies: `{n.name}` is for {n.place}, which is not in the Stack line")
        if n.install.lower() in NOTHING:
            bad.append(f"Dependencies: `{n.name}` needs the command that installs it" if n.place != "account" else
                       f"Dependencies: `{n.name}` must say what the user has to do for it")
        if n.place in ("computer", "account") and n.proof.lower() in NOTHING:
            bad.append(f"Dependencies: `{n.name}` needs a command that proves it is there")
    for r in spec.risks:
        if not (r.question and r.trial and r.passes):
            bad.append(f"Risks: `{r.name}` needs a question, the smallest trial and when it passes")
    if len(spec.risks) > 6:
        bad.append("Risks: keep the six that could stop the whole build. Each one costs a trial before it starts")
    return bad


# ---------------------------------------------------------------- storing

def write(spec, folder):
    """Put the spec and its files into a folder, and nothing of an older spec beside them."""
    old = folder / "tests/acceptance"
    if old.is_dir():
        subprocess.run(["rm", "-rf", str(old)], check=True)
    for path, body in {"SPEC.md": spec.text, **spec.files}.items():
        to = folder / path
        to.parent.mkdir(parents=True, exist_ok=True)
        to.write_text(body, encoding="utf-8")
        to.chmod(0o755 if path.endswith(".sh") else 0o644)


def changed_parts(old, new):
    """What a new spec does to each part: (new, changed, gone)."""
    def judged(spec, p):
        return (p.gets, p.text, {k: v for k, v in spec.files.items() if k.startswith(f"tests/acceptance/{p.id}/")})
    was, now = {p.id: judged(old, p) for p in old.parts}, {p.id: judged(new, p) for p in new.parts}
    return ([i for i in now if i not in was], [i for i in now if i in was and now[i] != was[i]], [i for i in was if i not in now])


def follow(top):
    """Bring the spec of main into the build branch, and open finished parts again whose rules changed. Returns the parts that are (new, changed, gone)."""
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(f'git -C "{top}" archive main | tar -x -C "{tmp}"', shell=True, check=True)
        new, changed, gone = changed_parts(read(top), read(Path(tmp)))
    git(top, "merge", "--abort", check=False)   # of an earlier run that was cut off. Nothing else is open here, the callers made sure of that
    progress = top / "PROGRESS.md"
    text = progress.read_text(encoding="utf-8")
    for part in {*changed, *gone, "goal"}:   # a finished part with new rules is not finished
        text = re.sub(rf"^- \[[xX]\] {re.escape(part)}\b", f"- [ ] {part}", text, flags=re.MULTILINE)
    if text != progress.read_text(encoding="utf-8"):   # before the merge, so that a reset in between forgets nothing
        progress.write_text(text, encoding="utf-8")
        git(top, "commit", "-q", "-m", "progress: the spec changed, so these parts are open again", "--", "PROGRESS.md")
    run = subprocess.run(["git", "-C", str(top), "merge", "-q", "--no-commit", "--no-ff", "main"], capture_output=True, text=True, check=False)
    clash = [f for f in git(top, "diff", "--name-only", "-z", "--diff-filter=U").split("\0") if f]
    if run.returncode and not clash:
        stop(f"git merge main: {run.stderr.strip()}")
    for f in {*clash, "PROGRESS.md"}:   # the file as the build has it
        git(top, *(("checkout", "-q", "HEAD") if git(top, "ls-tree", "HEAD", "--", f) else ("rm", "-q", "-f")), "--", f)
    git(top, "commit", "-q", "--no-edit")
    if clash:   # the part "goal" is open again after every new spec, and its builder reads this note
        note = HOME / "workspace/briefs" / top.name / "goal.note"
        note.parent.mkdir(parents=True, exist_ok=True)
        with note.open("a", encoding="utf-8") as out:
            out.write(f"I changed {', '.join(clash)} in main while you were building, and the build kept its own version. See mine with `git show main:<file>`, and bring my changes in.\n")
    return new, changed, gone


def save(file, top):
    raw = file.read_bytes()
    spec = read(raw.decode("utf-8", errors="replace"))
    if bad := check(spec):
        stop("this spec is not complete, so nothing was saved. Send this list to Claude:\n- " + "\n- ".join(bad))
    branch = git(top, "branch", "--show-current")
    if git(top, "status", "--porcelain", "--untracked-files=no"):
        stop(f"{top} has changes that are not committed. Commit them first")
    if git(top, "remote"):   # the user may have merged something since
        git(top, "fetch", "-q", "origin", "main", check=False)
        if branch != "main" and git(top, "rev-list", "--count", "origin/main..main", check=False) == "0":
            git(top, "update-ref", "refs/heads/main", "origin/main")
    parts = changed_parts(read(top), spec)
    with tempfile.TemporaryDirectory() as tmp:   # an index of its own
        index = {"GIT_INDEX_FILE": f"{tmp}/.index"}
        git(top, "read-tree", "main", env=index)
        git(top, "rm", "-r", "-q", "-f", "--cached", "--ignore-unmatch", "--", *LOCKED, env=index)
        for path, body in {"SPEC.md": spec.text, **spec.files}.items():
            blob = git(top, "hash-object", "-w", "--stdin", stdin=body)
            git(top, "update-index", "--add", "--cacheinfo", f"{'100755' if path.endswith('.sh') else '100644'},{blob},{path}", env=index)
        tree = git(top, "write-tree", env=index)
    if there := tree == git(top, "rev-parse", "main^{tree}"):
        print("This spec is already in main.")
    else:
        note = f"spec: the user attached {file.name}\n\nsha256 {hashlib.sha256(raw).hexdigest()}"
        commit = git(top, "commit-tree", tree, "-p", "main", "-m", note)
        if git(top, "remote"):
            push = subprocess.run([*at_most(10), "git", "-C", str(top), "push", "-q", "origin", f"{commit}:refs/heads/main"], capture_output=True, text=True, check=False)
            if push.returncode:
                stop(f"GitHub did not take the new spec into main:\n{push.stderr.strip()}\n"
                     "If main is locked, push it as spec/<name>, open a pull request and ask the user to merge it.")
        git(top, "update-ref", "refs/heads/main", commit)
        if branch == "main":
            git(top, "reset", "-q", "--hard", "main")
    if branch.startswith("build/") and git(top, "diff", "--name-only", "HEAD", "main", "--", *LOCKED):   # also when an earlier run was cut off right here
        follow(top)
        if git(top, "remote"):
            git(top, "push", "-q", "origin", branch, check=False)
        print(f"The new spec is in main and in {branch}.")
    elif there:
        return
    else:
        print("The new spec is in main.")
    for word, some in zip(("New", "Changed", "No longer in the spec"), parts):
        if some:
            print(f"{word}: {', '.join(some)}")


def main():
    args = sys.argv[1:]
    if not args or args[0] in ("-h", "--help"):
        sys.exit(__doc__ if not args else print(__doc__))
    what, rest = args[0], args[1:]
    if what in ("check", "save") and rest:
        file = Path(rest[0]).expanduser()
        if not file.is_file():
            stop(f"there is no file {file}. Files the user attaches are in ~/workspace/user/")
        if what == "save":
            save(file, project(rest[1] if len(rest) > 1 else None))
            return
        spec = read(file.read_bytes().decode("utf-8", errors="replace"))
        if bad := check(spec):
            print("\n".join(f"- {b}" for b in bad))
            sys.exit(f"{len(bad)} problem(s). Send this list to Claude.")
        print(f"The spec is complete: {spec.name}, {len(spec.parts) - 1} parts in {spec.parts[-1].wave - 1} waves, "
              f"{len(spec.needs)} dependencies, {len(spec.risks)} risks. Stack: {' '.join(spec.stacks)}")
    elif what == "parts":
        wave = 0
        for p in read(project(rest[0] if rest else None)).parts:
            if p.wave != wave:
                wave = p.wave
                print(f"Wave {wave}")
            print(f"  {p}")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
