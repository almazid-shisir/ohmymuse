#!/usr/bin/env python3
"""The first check: can this spec be built here at all? It runs before the first part.

It is quick and it is real: this computer, GitHub, every dependency of the spec installed in an empty project,
and one small experiment by an agent for each risk. Beside them one scout looks for skills of other people.
Its answer never stops a build. next.py runs the check, and goes on by itself when the verdict is PASS.
The method is the spike of GSD by Lex Christopherson (library/gsd/spike.md).
  firstcheck.py [project]           print the last report
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

import brief
import spec as specs
from spec import STACKS, alive, git, stop

WORK = brief.WORK
DONE, START, BUSY, USER = 0, 10, 11, 12
NEW = {"rust": "cargo init --lib --name trial .", "python": "uv init --bare --name trial .", "web": "bun init -y .", "blood": "blood new . --name trial"}
PROOF = {"rust": "{ cargo check -q 2>/dev/null || cargo check; } && cargo tree --depth 1 --prefix none | tail -n +2 | tr '\\n' ' '", "blood": "blood check", "python": "uv pip list -q --format freeze 2>/dev/null | tr '\\n' ' '",
         "web": "bun pm ls | tail -n +2 | tr '\\n' ' '"}


def digest(*things):
    return hashlib.sha256(json.dumps(things, sort_keys=True).encode()).hexdigest()[:12]


def room(top):
    return WORK / "trials" / top.name


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")[:30]


class Results:
    """What was tried already. A new spec tries only the rows that changed."""

    def __init__(self, top):
        self.folder = room(top) / "results"
        self.folder.mkdir(parents=True, exist_ok=True)

    def get(self, key):
        file = self.folder / f"{key}.json"
        return json.loads(file.read_text(encoding="utf-8")) if file.is_file() else None

    def put(self, key, ok, seen, log=""):
        file = self.folder / f"{key}.json"
        file.with_suffix(".new").write_text(json.dumps({"ok": ok, "seen": seen, "log": str(log)}), encoding="utf-8")
        file.with_suffix(".new").rename(file)
        return self.get(key)


def need_key(n):
    return digest("need", n.name, n.place, n.install, n.proof)


# ---------------------------------------------------------------- the steps a script can do

def shell(command, cwd, log, minutes=30):
    """(worked, last lines). Runs with the tools of the kit, one heavy job at a time. Only its own time counts, and then all of it stops, or it would hold the place."""
    line = f"source {WORK}/bin/rehydrate.sh; set -o pipefail; {command}"
    with log.open("a", encoding="utf-8") as out:
        out.write(f"\n$ {command}\n")
        out.flush()
        start = out.tell()
        run = subprocess.run([str(WORK / "bin/heavy.sh"), "timeout", "-k", "10", str(max(1, int(minutes * 60))), "bash", "-c", line], cwd=cwd, stdout=out, stderr=subprocess.STDOUT,
                             stdin=subprocess.DEVNULL, env={**os.environ, "HEAVY_WAIT": "7200"}, check=False)
        if why := {124: f"stopped after {minutes} minutes", 137: f"killed, because it needed too much memory or more than {minutes} minutes"}.get(run.returncode):
            out.write(f"\n{why}\n")
    text = log.read_bytes()[start:].decode("utf-8", errors="replace").strip()
    return run.returncode == 0, " ".join(text.split("\n")[-3:])[-240:].strip()


def try_needs(top):
    """In the background: install every dependency of the spec in an empty project, and run its proof."""
    spec, results = specs.read(top), Results(top)
    for n in spec.needs:
        if results.get(need_key(n)):
            continue
        log = results.folder / f"{slug(n.name)}.log"
        log.write_text("", encoding="utf-8")
        cwd, worked, seen = room(top), True, ""
        if n.place in STACKS:
            cwd = room(top) / f"scratch-{n.place}"
            if not cwd.is_dir():
                cwd.mkdir(parents=True)
                worked, seen = shell(NEW[n.place], cwd, log)
        if worked and n.place != "account":
            worked, seen = shell(n.install, cwd, log)
        proof = n.proof if n.proof.lower() not in specs.NOTHING else PROOF.get(n.place, "")
        if worked and proof:
            worked, seen = shell(proof, cwd, log)
            if own := re.search(rf"(?<![\w@/-]){re.escape(n.name)}[ =@]+v?\d[\w.+-]*", seen):   # its own line of the list
                seen = own[0]
        results.put(need_key(n), worked, seen or ("installed" if worked else f"no answer to `{proof}`"), log)


def needs(b, results):
    """Results of all dependencies. Starts the background job when some are missing."""
    found = {n.name: results.get(need_key(n)) for n in b.spec.needs}
    pid = results.folder / "needs.pid"
    working = alive(pid, "--needs")
    if all(found.values()) or not (b.act or working):
        return found, ""
    if not working:
        with (results.folder / "needs.log").open("w", encoding="utf-8") as out:
            job = subprocess.Popen([sys.executable, __file__, "--needs", str(b.top)], start_new_session=True, stdin=subprocess.DEVNULL, stdout=out, stderr=out)
        pid.write_text(str(job.pid))
    return found, "trying the dependencies: " + ", ".join(k for k, v in found.items() if not v)


def github(b, results):
    """GitHub runs the checks of the empty project once, through a pull request that is closed again. None while it does."""
    if not b.hub:
        return {"ok": True, "seen": "not used. Every check runs on this computer"}
    key = "-".join(["github", *b.spec.stacks])   # another language makes it another project for GitHub
    if old := results.get(key):
        return old
    branch = "check/first"
    head = git(b.top, "rev-parse", "-q", "--verify", f"refs/heads/{branch}", check=False)
    if not head:
        if not b.act:
            return {"ok": True, "seen": "not started"}
        head = git(b.top, "commit-tree", "HEAD^{tree}", "-p", "HEAD", "-m", "check: can GitHub run this project")
        git(b.top, "update-ref", f"refs/heads/{branch}", head)
    pull = b.hub.pull(branch, b.branch)
    if not pull and b.act:
        git(b.top, "push", "-q", "origin", branch, check=False)
        pull = b.hub.open(branch, b.branch, "First check: can GitHub run this project",
                          "Verified: nothing yet. GitHub installs the tools and runs the checks of the empty project.\n\nNot verified: every part of the spec. None is built yet.")
    word, link = b.hub.verdict(head, "judge-part", float(git(b.top, "log", "-1", "--format=%ct", branch)))
    if word == "waiting":
        return None
    if not b.act:
        return {"ok": True, "seen": "GitHub has answered"}
    if word == "red":
        log = results.folder / "github.log"
        log.write_text(b.hub.log(head), encoding="utf-8")
        result = results.put(key, False, f"the empty project is red on GitHub: {link}", log)
    elif word == "dead":
        result = results.put(key, True, "GitHub does not run checks now, most likely because the free minutes of this month are used up. Every check runs on this computer until it does")
    else:
        result = results.put(key, True, f"the empty project is green: {link}")
    if pull:
        subprocess.run(["gh", "api", f"repos/{b.hub.repo}/pulls/{pull['number']}", "-X", "PATCH", "-f", "state=closed"], capture_output=True, check=False)
    git(b.top, "push", "-q", "origin", "--delete", branch, check=False)
    git(b.top, "branch", "-D", branch, check=False)
    return result


def computer(results):
    run = subprocess.run([str(WORK / "bin/verify.sh")], capture_output=True, text=True, check=False)
    miss = [line.split(None, 1)[1] for line in run.stdout.splitlines() if line.strip().startswith("MISS")]
    free = shutil.disk_usage(WORK).free // 2**30
    memory = re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text())
    seen = f"{free} GB of disk and {int(memory[1]) // 1024 if memory else '?'} MB of memory are free"
    return {"ok": run.returncode == 0 and free >= 5, "seen": seen + (f". Missing: {', '.join(miss)}" if miss else ". Every tool runs")}


# ---------------------------------------------------------------- the trials of the agents

def risk_name(r):
    return f"risk-{r.number}-{digest(r.question, r.trial, r.passes)[:4]}"


def need_name(n):
    return f"need-{slug(n.name)}-{need_key(n)[:4]}"


def scout_name(b):
    return f"skills-{digest([vars(n) for n in b.spec.needs], b.spec.stacks)[:4]}"


def questions(b, found):
    """What agents must find out: each risk of the spec, a way around each dependency that did not work, and which skills help."""
    asks = {risk_name(r):
            (f"Risk {r.number}, {r.name}", f"answer this: {r.question} The smallest trial, as the spec sees it: {r.trial}. It passes when: {r.passes}") for r in b.spec.risks}
    for n in b.spec.needs:
        result = found.get(n.name)
        if result and not result["ok"] and n.place != "account":
            asks[need_name(n)] = (
                f"Dependency {n.name}", (f"`{n.name}` ({n.why or n.place}) did not work with `{n.install}`. The log is {result['log']}. Find out why, and find a version, a setting or "
                                         "another library that gives the user the same result. Prove it with a small program that uses it the way the spec needs"))
    here = ", ".join(s["source"] for s in brief.found_skills(b.folder))
    asks[scout_name(b)] = ("Skills of others", f"find the skills that help to build {b.spec.name or b.name}" + (f". Already taken: {here}" if here else ""))
    return asks


def forget(b, name):
    """Try one row again, after the user answered or did something about it. The short names work too: risk-1, need-stripe."""
    names = {x: risk_name(r) for r in b.spec.risks for x in (f"risk-{r.number}", risk_name(r))} | dict.fromkeys(("skills", scout_name(b)), scout_name(b))
    names |= {"github": "the row GitHub", "computer": "the row This computer"}   # both fail for reasons outside the spec, so the same spec gets a second chance
    if name == "github":
        for f in Results(b.top).folder.glob("github-*.json"):
            f.unlink()
    for n in b.spec.needs:
        names |= dict.fromkeys((f"need-{slug(n.name)}", need_name(n)), need_name(n))
        if names.get(name) == need_name(n):
            (Results(b.top).folder / f"{need_key(n)}.json").unlink(missing_ok=True)
    if name not in names:
        stop(f"SPEC.md has no part and no row `{name}`. It has: {', '.join([p.id for p in b.spec.parts] + [x for x in names if x not in names.values()])}")
    name = names[name]
    for f in [*b.folder.glob(f"{name}-*"), b.folder / f"{name}.note"]:
        f.unlink(missing_ok=True)
    git(b.top, "rm", "-q", "--ignore-unmatch", "FIRST-CHECK.md", check=False)
    git(b.top, "commit", "-q", "-m", "first check: one question starts over", check=False)
    return name


def key_of(spec):
    return digest([vars(n) for n in spec.needs], [vars(r) for r in spec.risks], spec.stacks)


def round_(b):
    """One look at the first check. Returns (exit code, agents to start, text) like next.py."""
    key, file = key_of(b.spec), b.top / "FIRST-CHECK.md"
    text = file.read_text(encoding="utf-8") if file.is_file() else ""
    if f"Spec {key}" in text:
        if "**Verdict: PASS**" in text:
            return DONE, [], ""
        return USER, [], failed(b)
    results = Results(b.top)
    found, trying = needs(b, results)
    gate = github(b, results)
    waiting = [x for x in (trying, "" if gate else "GitHub runs the checks of the empty project") if x]
    starts, answers = [], {}
    free = b.free()
    for name, (title, goal) in questions(b, found).items():
        mine = [a for a in b.agents if a.part == name]
        last = mine[-1] if mine else None
        scout = name == scout_name(b)
        if last and (last.word in ("VALIDATED", "INVALIDATED", "PARTIAL", "FLAGGED") or (scout and last.word)):
            answers[name] = (title, last)
        elif last and b.at_work(last):
            waiting.append(f"{title}, {b.age(last.began)}")
        elif len(mine) >= (1 if scout else 3):   # a build can do without skills, so nobody waits for a second scout
            answers[name] = (title, last)
        elif free > 0:
            free -= 1
            starts.append(f'{title}: "{brief.start_line(brief.make(b.top, "scout" if scout else "trial", name, {"GOAL": goal}))}"' if b.act else title)
        else:
            waiting.append(f"{title}, when a place is free")
    if starts or waiting:
        return (START if starts else BUSY), starts, f"{b.name}: the first check is running." + (f" Now: {'; '.join(waiting)}." if waiting else "")
    flagged = [f"- {name} ({title}): Muse's own safety check stopped this trial. The command and the notice are in {a.report}" for name, (title, a) in answers.items() if a.word == "FLAGGED" and name != scout_name(b)]
    if flagged:
        return USER, [], "\n".join([f"{b.name}: the first check needs the user.", "FOR THE USER, all in one message, each with your recommendation:", *flagged,
                                    f'When they answered: ~/workspace/bin/next.py again <name> "<what they said>" {b.name}'])
    if not b.act:
        return START, [], f"{b.name}: the first check can be finished."
    passed = report(b, key, results, found, gate, answers)
    b.did.append("the first check ended")
    if passed:
        return DONE, [], f"the first check passed, and the build starts. Tell the user in a few lines and give them {copy(b)}"
    return USER, [], failed(b)


def copy(b):
    return WORK / "your_files" / f"{b.name}-FIRST-CHECK.md"


def failed(b):
    return (f"{b.name}: the first check FAILED, so nothing new is built.\nFOR THE USER: tell them in a few lines what does not work, and give them {copy(b)} for Claude.\n"
            f"When they come back with a new SPEC.md: ~/workspace/bin/new-project.sh {b.name} --spec <file>, then ~/workspace/bin/next.py {b.name}\n"
            f"When only `GitHub` or `This computer` says NO, the spec is fine. Find the cause and repair it yourself, then: ~/workspace/bin/next.py again github {b.name} (or computer)")


def report(b, key, results, found, gate, answers):
    """Write FIRST-CHECK.md into the build branch, and a copy where the user finds it."""
    rows, wrong, know, pages = [], [], [], []

    def row(what, ok, seen, fix=""):
        rows.append(f"| {what} | {'ok' if ok else 'NO'} | {' '.join(seen.split())[:400].replace('|', '/')} |")
        if not ok:
            wrong.append(f"- **{what}:** {fix or seen}")
    here = computer(results)
    row("This computer", here["ok"], here["seen"], f"the spec is fine. {here['seen']}. When it is repaired: `next.py again computer {b.name}`")
    row("The spec", True, f"{len(b.spec.parts) - 1} parts in {b.spec.parts[-1].wave - 1} waves, and a test for each")
    row("GitHub", gate["ok"], gate["seen"], f"no part is built yet, so the spec is most likely fine. {gate['seen']}. When the log shows a download that failed: `next.py again github {b.name}`")
    if not gate["ok"]:   # Claude cannot open the link of a private repository
        pages += ["", "### GitHub", "", "The end of its log:", "", "~~~~", *Path(gate["log"]).read_text(encoding="utf-8", errors="replace").splitlines()[-60:], "~~~~"]
    solved = {}
    for name, (title, agent) in answers.items():
        text = agent.report.read_text(encoding="utf-8", errors="replace").strip() if agent.word else ""
        lines = [x.strip(" *-#") for x in text.splitlines() if x.strip()]
        if name == scout_name(b):
            took = [f"{s['source']} for {', '.join(s['for'])}" for s in brief.found_skills(b.folder)]
            row(title, True, "; ".join(took) or "none is used. " + (lines[0] if lines else "The agent that looked for them ended without an answer"))
            pages += ["", f"### {title}", "", text or "No report."]
            continue
        ok = agent.word == "VALIDATED"
        first = lines[0].rstrip(".") + "." if lines else "three agents ended without an answer"
        changed = next((x for x in lines if x.lower().startswith("changed:")), "")
        solved[name] = ok
        row(title, ok, first, f"{first} {changed}".strip())
        if ok:
            know.append(f"- {title}: {first} {'' if re.fullmatch(r'(?i)changed: *nothing\.?', changed) else changed} The trial is in {room(b.top) / name}.".replace("  ", " "))
        pages += ["", f"### {title}", "", text or "No report."]
    for n in b.spec.needs:
        result, name = found[n.name], need_name(n)
        if result["ok"]:
            row(f"Dependency {n.name}", True, result["seen"])
            know.append(f"- {n.name} works here: `{n.install}`. Seen: {result['seen']}" if n.place != "account" else f"- {n.name} is connected")
        elif n.place == "account":
            row(f"Account {n.name}", False, result["seen"], f"the user must do this first: {n.install}")
        elif solved.get(name):
            rows.append(f"| Dependency {n.name} | replaced | see its trial below |")
    passed = not wrong
    waves = {}
    for p in b.spec.parts:
        waves.setdefault(p.wave, []).append(f"`{p.id}`")
    text = [f"# First check: {b.spec.name or b.name}", "", f"**Verdict: {'PASS' if passed else 'FAIL'}**", "",
            f"Tried on {time.strftime('%Y-%m-%d %H:%M %Z')} on the computer that builds it. Spec {key}.", "",
            "| What was tried | Works | What was seen |", "|---|---|---|", *rows]
    if wrong:
        text += ["", "## What must change in the spec", "", *wrong]
    text += ["", "## What the build must know", "", *(know or ["- nothing special"]), "", "## How the build will go", "",
             *[f"- Wave {w}: {', '.join(parts)}" for w, parts in waves.items()],
             f"- Up to {b.limit()} agents work at the same time. Each part is built, then reviewed and used by two fresh agents, then tested by {'GitHub' if b.hub else 'the gate on this computer'}, and only then merged."]
    if pages:
        text += ["", "## The reports of the trials", *pages]
    file = b.top / "FIRST-CHECK.md"
    file.write_text("\n".join(text) + "\n", encoding="utf-8")
    git(b.top, "add", "FIRST-CHECK.md")
    git(b.top, "commit", "-q", "-m", f"first check: {'pass' if passed else 'fail'} [skip ci]")
    copy(b).parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(file, copy(b))
    b.sync_base()
    return passed


def main():
    args = sys.argv[1:]
    if args[:1] in (["-h"], ["--help"]):
        print(__doc__)
    elif args[:1] == ["--needs"]:
        try_needs(specs.project(args[1]))
    else:
        file = specs.project(args[0] if args else None) / "FIRST-CHECK.md"
        print(file.read_text(encoding="utf-8") if file.is_file() else "No first check has run yet. next.py runs it.")


if __name__ == "__main__":
    main()
