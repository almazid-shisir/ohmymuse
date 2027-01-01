#!/usr/bin/env python3
"""Drives a build until every goal of SPEC.md is reached.

It looks at what is really there: git, the reports of the agents and the checks on GitHub. It does every
step that needs no judgment (the first check, pull requests, merges, ticks) and prints which agents to
start now. Inside the project, or with its name at the end:
  next.py                           do the next steps, and print what to start
  next.py --wait                    the same, but come back only when there is something to start or to tell
  next.py again <part> ["<text>"]   start a part over that waited for the user, with what they said. Also for a row
                                    of the first check: risk-1, need-<name> for a dependency or an account, github, or computer
  next.py agents <number>           the most agents at the same time. Without it: 6, and 2 more for every 6 parts that are in, up to 10
  next.py pause | go                the user said stop: agents finish what they do, and nothing new starts. And go on again
These change nothing: --short (one line), --page (muse.md), --wake (for the hook: exit 10 when a build
stands still although something can be done).

Exit: 0 finished, 10 start the printed agents, 11 others are at work, 12 only the user can go on.
"""
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
import time
import tomllib
from dataclasses import dataclass, field
from pathlib import Path

import brief
import firstcheck
import spec as specs
from spec import HOME, LOCKED, MINUTE, alive, at_most, git, stop

WORK = HOME / "workspace"
STATE = WORK / ".ohmymuse"
DONE, START, BUSY, USER = 0, 10, 11, 12
WORDS = re.compile(r"\b(CHANGES NEEDED|MERGE AFTER|NOT FINISHED|INVALIDATED|VALIDATED|PARTIAL|BLOCKED|FLAGGED|MERGE|ISSUES|PASS|FAIL)\b")
GOOD = {"review": "MERGE", "verify": "PASS"}
EMPTY = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"   # the empty tree of git
LOCKS = {"Cargo.lock": "cargo metadata --format-version 1", "uv.lock": "uv lock", "bun.lock": "bun install --lockfile-only"}


# ---------------------------------------------------------------- agents

@dataclass
class Agent:
    """One brief, and the report beside it when the agent has finished."""
    path: Path
    part: str
    kind: str
    began: float
    commit: str = ""
    change: str = ""
    goal: str = ""
    word: str = ""       # the verdict; empty while there is no report
    ended: float = 0.0

    @property
    def report(self):
        return self.path.with_suffix(".report.md")


def read_agents(folder):
    found = []
    for path in folder.glob("*.md"):
        name = re.fullmatch(r"(.+)-(build|fix|merge|review|verify|trial|scout)-(\d+)", path.stem)
        if not name:
            continue
        with path.open(encoding="utf-8") as f:
            about = re.match(r"<!-- (\{.*\}) -->", f.readline())
        agent = Agent(path, name[1], name[2], path.stat().st_mtime, **(json.loads(about[1]) if about else {}))
        if agent.report.is_file() and (text := agent.report.read_text(encoding="utf-8", errors="replace").strip()):
            head = "\n".join(text.splitlines()[:5])
            agent.word = found_word[1] if (found_word := WORDS.search(head)) else "NOT FINISHED"
            agent.ended = agent.report.stat().st_mtime
        found.append(agent)
    return sorted(found, key=lambda a: (a.began, a.path.name))


def booted():
    try:
        return float(re.search(r"^btime (\d+)", Path("/proc/stat").read_text(), re.MULTILINE)[1])
    except (OSError, TypeError):
        return 0.0


def in_line(tree):
    """Whether a command from this folder runs through heavy.sh, or waits for its turn there. That can take long and changes no file."""
    for run in Path("/proc").glob("[0-9]*"):
        try:
            if b"heavy.lock" in (run / "cmdline").read_bytes() and Path(os.readlink(run / "cwd")).is_relative_to(tree.resolve()):
                return True
        except OSError:   # it ended just now
            continue
    return False


def last_sign(agent, tree):
    """When this agent last did something that can be seen from outside."""
    seen = [agent.began]
    started = agent.path.with_suffix(".started")
    if started.is_file():
        seen.append(started.stat().st_mtime)
    if agent.kind in brief.WRITES and (tree / ".git").exists():
        seen.append(float(git(tree, "log", "-1", "--format=%ct", check=False) or 0))
        for name in git(tree, "ls-files", "-z", "-m", "-o", "--exclude-standard", check=False).split("\0")[:500]:
            if name and (tree / name).exists():
                seen.append((tree / name).stat().st_mtime)
    return max(seen)


def at_work(agent, tree):
    """An agent without a report counts as working until it has been silent for too long."""
    if agent.word:
        return False
    began = agent.path.with_suffix(".started").is_file()
    patience = 15 if not began else 45 if agent.kind in brief.WRITES else 25 if agent.kind == "scout" else 60
    if agent.began < booted():   # the computer was reset, so this agent is most likely gone
        patience = 10
    silent = time.time() - max(last_sign(agent, tree), booted() if agent.began < booted() else 0)
    return silent < patience * MINUTE or (time.time() - agent.began < 240 * MINUTE and in_line(tree))


# ---------------------------------------------------------------- GitHub

def gh(path, *args):
    run = subprocess.run([*at_most(2), "gh", "api", path, *args], capture_output=True, encoding="utf-8", errors="replace", check=False)
    if run.returncode:
        return None
    try:
        return json.loads(run.stdout) if run.stdout.strip() else {}
    except json.JSONDecodeError:
        return {"text": run.stdout}


class GitHub:
    def __init__(self, top):
        url = git(top, "remote", "get-url", "origin", check=False)
        self.top = top
        self.repo = "/".join(re.split(r"[/:]", url.removesuffix(".git"))[-2:])
        self.pulls = self.recent = None   # each list is asked for once per look, because GitHub allows 5,000 questions an hour

    def pull(self, branch, base):
        if self.pulls is None:
            self.pulls = gh(f"repos/{self.repo}/pulls?state=open&per_page=100") or []
        return next((p for p in self.pulls if (p["head"]["ref"], p["base"]["ref"]) == (branch, base)), None)

    def open(self, branch, base, title, body):
        made = gh(f"repos/{self.repo}/pulls", "-f", f"title={title[:200]}", "-f", f"head={branch}", "-f", f"base={base}", "-f", f"body={body[:60000]}")
        self.pulls = [*(self.pulls or []), *([made] if made else [])]
        return made

    def runs(self, sha):
        if self.recent is None:
            self.recent = (gh(f"repos/{self.repo}/actions/runs?event=pull_request&per_page=100") or {}).get("workflow_runs", [])
        return [r for r in self.recent if r["head_sha"] == sha and r["name"] == "Gate" and r["conclusion"] != "cancelled"]

    def verdict(self, sha, context, asked):
        """(green, red, waiting or dead, link). Dead means GitHub does not run the checks, as when the free minutes are used up."""
        for s in (gh(f"repos/{self.repo}/commits/{sha}/status") or {}).get("statuses", []):
            if s["context"] == context and s["state"] in ("success", "failure", "error"):
                return ("green" if s["state"] == "success" else "red"), s.get("target_url") or ""
        runs = self.runs(sha)
        waited = time.time() - asked
        if not runs:
            return ("dead" if waited > 15 * MINUTE else "waiting"), ""
        run = runs[0]
        if run["status"] != "completed":
            return ("dead" if waited > 120 * MINUTE else "waiting"), run["html_url"]
        if run["conclusion"] != "success":
            jobs = (gh(f"repos/{self.repo}/actions/runs/{run['id']}/jobs") or {}).get("jobs", [])
            if jobs and not any(j.get("steps") for j in jobs):
                return "dead", run["html_url"]
        return ("dead" if waited > 30 * MINUTE else "waiting"), run["html_url"]

    def log(self, sha):
        """Why the last run is red. tools/tell.sh says it in a note, because GitHub keeps the logs on a website that Muse may have to ask for."""
        for run in self.runs(sha):
            for job in (gh(f"repos/{self.repo}/actions/runs/{run['id']}/jobs") or {}).get("jobs", []):
                if job["conclusion"] == "failure":
                    notes = [n["message"] for n in gh(f"repos/{self.repo}/check-runs/{job['id']}/annotations") or [] if "\n" in n["message"]]
                    if notes:
                        return "\n".join(notes)
                    text = (gh(f"repos/{self.repo}/actions/jobs/{job['id']}/logs") or {}).get("text", "")
                    return "\n".join(re.sub(r"^\S+Z ", "", line) for line in text.splitlines()[-120:])
        return ""


# ---------------------------------------------------------------- the build

@dataclass
class Step:
    """What a part needs now."""
    what: str                 # done, waits, start, ready, busy, github, user
    text: str = ""
    kinds: list = field(default_factory=list)
    goal: str = ""


class Build:
    def __init__(self, top, act=True):
        self.top, self.act, self.name = top, act, top.name
        self.branch = git(top, "branch", "--show-current")
        self.folder = brief.folder_of(top)
        self.spec = specs.read(top)
        self.agents = read_agents(self.folder)
        self.hub = GitHub(top) if git(top, "remote") else None
        self.did = []
        self.tested = []     # parts that are up to date and reviewed, and only wait for their check
        self.refused = {}    # what GitHub said when it did not take the branch of a part
        progress = top / "PROGRESS.md"
        text = progress.read_text(encoding="utf-8") if progress.is_file() else ""
        self.ticks = set(re.findall(r"^- \[[xX]\] ([\w-]+)", text, re.MULTILINE)) - set(re.findall(r"^- \[ \] ([\w-]+)", text, re.MULTILINE))

    def tree(self, part):
        return self.top / ".worktrees" / part

    def at_work(self, agent):
        return at_work(agent, self.tree(agent.part))

    def busy(self):
        return [a for a in self.agents if self.at_work(a)]

    def limit(self):
        file = STATE / "agents"
        most = int(file.read_text()) if file.is_file() else 6 + 2 * (len(self.ticks) // 6)   # it went well so far, so a few more
        free = re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text())
        if free and int(free[1]) < 1_200_000:   # under 1.2 GB: let the running ones finish first
            return max(1, len(self.busy()))
        return min(10, most)

    def free(self):
        """How many agents can start now. All projects share this computer, so they share the places too."""
        others = [a for folder in (WORK / "briefs").glob("*") if folder.is_dir() and folder.name != self.name
                  for a in read_agents(folder) if at_work(a, WORK / "projects" / folder.name / ".worktrees" / a.part)]
        return self.limit() - len(self.busy()) - len(others)

    # ---- bookkeeping in git

    def count(self, commits):
        return int(git(self.top, "rev-list", "--count", commits, check=False) or 0)

    def merged(self):
        """Whether main has everything of the build. A user can also squash it into one commit, so the files count too."""
        main = "origin/main" if self.hub else "main"
        there, here = (git(self.top, "rev-parse", "-q", "--verify", f"{x}^{{tree}}", check=False) for x in (main, self.branch))
        return bool(there) and (there == here or not self.count(f"{main}..{self.branch}"))

    def complete(self):
        """Every part is in, and nobody works on one again."""
        return all(p.id in self.ticks for p in self.spec.parts) and not any(a.kind in brief.WRITES and self.spec.part(a.part) for a in self.agents)

    def sync_base(self):
        """Bring the build branch of this computer and of GitHub together, and notice what the user merged."""
        there = f"origin/{self.branch}"
        if self.hub:
            git(self.top, "fetch", "-q", "--prune", "origin", check=False)
            if self.count(f"HEAD..{there}"):
                git(self.top, "merge", "-q", "--no-edit", there)
            if self.count("main..origin/main") and not self.count("origin/main..main"):
                git(self.top, "update-ref", "refs/heads/main", "origin/main")
        if self.count("HEAD..main") and self.newer_spec(self.branch, "main"):   # the user merged it, or new-project.sh was cut off
            specs.follow(self.top)
        known = git(self.top, "rev-parse", "-q", "--verify", there, check=False)   # the user may delete it after the last merge
        if self.hub and (self.count(f"{there}..HEAD") if known else not (self.complete() and self.merged())):
            git(self.top, "push", "-q", "origin", self.branch, check=False)

    def newer_spec(self, old, new):
        """Whether a branch lacks the spec or the judge of another one. Nobody else may change them, so the other one is newer."""
        return bool(git(self.top, "diff", "--name-only", old, new, "--", *LOCKED, ".github", "tools", check=False))

    def tick(self, tree, part, on=True):
        """Mark a part in PROGRESS.md. All other lines are those of the build branch, also in the branch of a part."""
        text = git(self.top, "show", f"{self.branch}:PROGRESS.md")
        line = rf"^- \[[ xX]\] {re.escape(part)}\b.*$"
        if not re.search(line, text, re.MULTILINE):
            text += f"\n- [ ] {part}"
        (tree / "PROGRESS.md").write_text(re.sub(line, f"- [{'x' if on else ' '}] {part}", text, flags=re.MULTILINE) + "\n", encoding="utf-8")
        if git(tree, "status", "--porcelain", "--", "PROGRESS.md"):
            git(tree, "commit", "-q", "-m", f"progress: {part} {'is ready' if on else 'is open again'}", "--", "PROGRESS.md")

    def bring_up(self, part):
        """Merge the newest build branch into the part and tick it, so that GitHub tests exactly what the merge will give."""
        tree = self.tree(part)
        if not self.current(part):
            run = subprocess.run(["git", "-C", str(tree), "merge", "-q", "--no-edit", self.branch], capture_output=True, text=True, check=False)
            if run.returncode:
                clash = git(tree, "diff", "--name-only", "--diff-filter=U").splitlines()
                if not clash or any(Path(f).name not in LOCKS for f in clash):
                    git(tree, "merge", "--abort", check=False)
                    return False
                for f in clash:   # a lock file is made again from the newest one, never merged by hand
                    git(tree, "checkout", "--theirs", "--", f)
                    subprocess.run(["bash", "-c", f"source {WORK}/bin/rehydrate.sh; {LOCKS[Path(f).name]}"], cwd=(tree / f).parent, capture_output=True, check=False)
                    git(tree, "add", "--", f)
                git(tree, "commit", "-q", "--no-edit")
        self.tick(tree, part)
        if self.hub:
            push = subprocess.run([*at_most(10), "git", "-C", str(tree), "push", "-q", "-u", "origin", f"part/{part}"], capture_output=True, text=True, check=False)
            if re.search(r"rejected\]|REFUSED", push.stderr):   # anything else is the network, and that passes
                self.refused[part] = " ".join(push.stderr.split())[-900:]
        return True

    def unite(self, part, work):
        """Bring a part up to date, or let an agent do it when git cannot."""
        if self.bring_up(part):
            return Step("github", "tested again with the parts that were merged since")
        head = git(self.top, "rev-parse", f"part/{part}")
        tried = [a for a in work if a.kind == "merge" and a.commit == head]
        if len(tried) >= 3:
            return Step("user", f"Three agents could not bring it together with the parts that are in. Last report: {tried[-1].report}")
        return Step("start", kinds=["merge"])

    def current(self, part):
        return not self.count(f"part/{part}..{self.branch}")

    def brings(self, part):
        """Whether the branch of a part has anything that the build branch lacks."""
        if not self.count(f"{self.branch}..part/{part}"):
            return False
        both = git(self.top, "merge-tree", "--write-tree", self.branch, f"part/{part}", check=False)
        return both != git(self.top, "rev-parse", f"{self.branch}^{{tree}}")

    def merge(self, part, pull):
        head = git(self.top, "rev-parse", f"part/{part.id}")
        title = f"{part.id}: {part.gets}"[:200]
        if pull:
            done = gh(f"repos/{self.hub.repo}/pulls/{pull['number']}/merge", "-X", "PUT", "-f", "merge_method=merge", "-f", f"sha={head}", "-f", f"commit_title={title}")
            if not done or not done.get("merged"):
                return False
            self.sync_base()
        else:
            git(self.top, "merge", "-q", "--no-ff", "-m", title, f"part/{part.id}")
        self.clean_up(part.id)
        self.ticks.add(part.id)
        self.did.append(f"{part.id} is in: {part.gets}")
        return True

    def clean_up(self, part):
        """Remove the branch and the folder of a part that is in. The briefs go last, so this is done again after a reset."""
        if self.hub:
            git(self.top, "push", "-q", "origin", "--delete", f"part/{part}", check=False)
        shutil.rmtree(self.tree(part), ignore_errors=True)
        git(self.top, "worktree", "prune")
        git(self.top, "branch", "-D", f"part/{part}", check=False)
        self.put_away(part)

    def put_away(self, part):
        old = self.folder / "done"
        old.mkdir(parents=True, exist_ok=True)
        for f in self.folder.glob(f"{part}-*"):
            if re.fullmatch(rf"{re.escape(part)}-(build|fix|merge|review|verify|gate)-.*", f.name):
                f.rename(old / f.name)
        (self.folder / f"{part}.note").unlink(missing_ok=True)
        self.agents = [a for a in self.agents if a.part != part]

    def tidy(self, tree):
        """What the testers left behind, such as pictures, goes into .evidence/, which git does not see. A file of git that they changed comes back."""
        git(tree, "checkout", "-q", "--", ".", check=False)
        for name in git(tree, "ls-files", "-z", "-o", "--exclude-standard").split("\0"):
            if name and not name.startswith((".evidence/", ".worktrees/")):
                to = tree / f".evidence/left-{int(time.time())}" / name
                to.parent.mkdir(parents=True, exist_ok=True)
                (tree / name).replace(to)

    # ---- the gate on this computer, for when GitHub does not run it

    def gate_here(self, part, tree, base, head, start):
        """(green, red or waiting, log file). Starts the gate in the background when there is no result yet and nobody works in the folder."""
        log = self.folder / f"{part}-gate-{head[:12]}.log"
        text = log.read_text(encoding="utf-8", errors="replace") if log.is_file() else ""
        if end := re.search(r"^exit (\d+)$", text, re.MULTILINE):
            return ("green" if end[1] == "0" else "red"), str(log)
        pid = log.with_suffix(".pid")
        if self.act and start and not alive(pid, log.name):
            self.folder.mkdir(parents=True, exist_ok=True)
            self.tidy(tree)
            limit = max(1, int(90 * MINUTE))
            work = (f'exec >"{log}" 2>&1; source {WORK}/bin/rehydrate.sh; cd "{tree}"; '
                    f'GATE_BRANCH="{git(tree, "branch", "--show-current")}" HEAVY_WAIT=7200 {WORK}/bin/heavy.sh timeout -k 30 {limit} bash tools/gate.sh "{base}"; rc=$?; '
                    f'[ $rc != 124 ] || echo "RED: stopped after {limit // 60} minutes. Something in it waits for what never comes."; [ $rc = 75 ] || echo "exit $rc"')   # 75: its turn never came
            job = subprocess.Popen(["bash", "-c", work], start_new_session=True, stdin=subprocess.DEVNULL)
            pid.write_text(str(job.pid))
        return "waiting", str(log)

    def judged(self, part, tree, base, head, context, asked, start=True):
        """The check of this exact commit: by GitHub, or here when there is no GitHub or it does not answer."""
        if self.hub:
            word, link = self.hub.verdict(head, context, asked)
            if word == "red":
                log = self.folder / f"{part}-gate-{head[:12]}.github.log"
                if self.act and not log.is_file():
                    log.write_text(self.hub.log(head) or "GitHub did not give its log. To see the same here, run in the folder of this part: "
                                   f"GATE_BRANCH={git(tree, 'branch', '--show-current')} ~/workspace/bin/heavy.sh bash tools/gate.sh {base}\n", encoding="utf-8")
                return word, f"{link} (the end of its log is in {log})"
            if word != "dead":
                return word, link
        return self.gate_here(part, tree, base, head, start)

    # ---- what a part needs

    def fresh(self, agents, kinds, goal, tries, text):
        """Start an agent again that stopped without a result, unless that happened too often."""
        lost = 0
        for a in reversed(agents):
            if a.kind not in kinds or a.word not in ("", "BLOCKED", "NOT FINISHED", "ISSUES"):
                break
            lost += 1
        if lost >= tries:
            return Step("user", f"{text} {lost} times. Last report: {agents[-1].report if agents[-1].word else 'none'}")
        return Step("start", kinds=kinds, goal=goal)

    def fix(self, work, goal):
        """Another round of fixes, unless six were not enough."""
        rounds = len([a for a in work if a.kind == "fix"])
        if rounds >= 6:
            return Step("user", f"Six rounds of fixes did not settle it. What is left: {goal}")
        if rounds >= 3:
            goal += (". Three fixes did not settle this, so follow Phase 4.5 of ~/workspace/library/superpowers/systematic-debugging/SKILL.md: "
                     "read all earlier reports first, and question the approach before you fix again")
        return Step("start", kinds=["fix"], goal=goal)

    def look(self, part):
        mine = [a for a in self.agents if a.part == part.id]
        work = [a for a in mine if a.kind in brief.WRITES]
        if part.id in self.ticks and not work:
            return Step("done")
        if missing := [n for n in part.needs if n not in self.ticks]:
            return Step("waits", ", ".join(missing[:4]) + (" and more" if len(missing) > 4 else ""))
        tree = self.tree(part.id)
        there = (tree / ".git").exists()   # without it, git would take the folder for the project itself
        last = work[-1] if work else None
        tested = [a for a in mine if last and a.kind in GOOD and a.began >= last.ended - 1]
        loose = git(tree, "status", "--porcelain") if there and not tested else ""   # the testers may leave something behind
        if part.id in self.ticks and last.word == "PASS" and not loose and not self.brings(part.id):   # merged by hand, or cut off right after the merge
            if self.act and not any(self.at_work(a) for a in mine):
                self.clean_up(part.id)
                self.did.append(f"{part.id} is in: {part.gets}")
            return Step("done")
        if not work or not there:
            return Step("start", kinds=["build"])
        if self.at_work(last):
            return Step("busy", f"{last.kind}, {self.age(last.began)}")
        if last.word == "FLAGGED":
            return Step("user", f"Muse's own safety check stopped this agent. The command and the notice are in {last.report}")
        if last.word != "PASS":
            return self.fresh(work, [last.kind], last.goal, 2 if last.word == "BLOCKED" else 4, f"The {last.kind} of this part ended without a result")

        if loose:
            return self.fix(work, "these files are not committed. Commit what belongs to the part, name in .gitignore what a program writes each time it runs, "
                                  f"and delete the rest: {' '.join(loose.split())[:600]}")
        if not self.brought(part.id):
            if not self.act:
                return Step("ready", "built, and waiting for its review")
            if (step := self.unite(part.id, work)).what != "github":
                return step
        if part.id in self.refused:
            return self.fix(work, f"GitHub does not take this branch, and nothing of the part can be checked before it does. It said: {self.refused[part.id]}")
        head, asked = git(self.top, "rev-parse", f"part/{part.id}"), max(last.ended, float(git(tree, "log", "-1", "--format=%ct")))
        if last.kind == "fix" and last.commit == head and self.judged(part.id, tree, self.branch, head, "judge-part", asked, start=False)[0] == "red":
            if not self.act:
                return Step("ready", "a fixer found nothing wrong, and its check has to run again")
            git(tree, "commit", "-q", "--allow-empty", "-m", "check: run again, because the last fixer found nothing to change")
            self.bring_up(part.id)
            return Step("github", "tested again, because the last fixer found nothing to change")
        change = brief.change(self.top, self.branch, part.id)
        checks = {k: next((a for a in reversed(mine) if a.kind == k and a.change == change and (a in tested or a.word == GOOD[k])), None) for k in GOOD}
        running = [k for k, a in checks.items() if a and self.at_work(a)]
        pull = None
        if self.hub:
            pull = self.hub.pull(f"part/{part.id}", self.branch)
            if not pull and self.act:
                pull = self.hub.open(f"part/{part.id}", self.branch, f"{part.id}: {part.gets}", self.pull_text(last.report))
        if absent := [k for k, a in checks.items() if not a]:
            return Step("start", kinds=absent)
        if running:
            return Step("busy", f"{' and '.join(running)}, {self.age(min(checks[k].began for k in running))}")
        for kind, a in checks.items():
            if a.word == "FLAGGED":
                return Step("user", f"Muse's own safety check stopped the {kind}. The command and the notice are in {a.report}")
            if a.word in ("", "BLOCKED", "NOT FINISHED"):
                same = [x for x in mine if x.kind == kind and x.change == change]
                return self.fresh(same, [kind], "", 3, f"The {kind} of this part ended without a result")
        findings = [str(a.report) for k, a in checks.items() if a.word != GOOD[k]]
        gate, link = self.judged(part.id, tree, self.branch, head, "judge-part", asked, start=not findings)
        if gate == "red":
            findings.append(link)
        if findings:
            if self.act:
                self.tidy(tree)
            return self.fix(work, f"the findings in {' and '.join(findings)}")
        if not self.current(part.id):   # others were merged since, so this check says too little. round_ takes one part at a time
            return Step("line", "in line for the merge")
        if gate == "waiting":
            self.tested.append(part.id)
            return Step("github", link or "the check has not started yet")
        if not self.act:
            return Step("ready", "every check is green")
        if self.hub and not pull:
            return Step("github", "GitHub has not taken its pull request yet")
        if not self.merge(part, pull):
            return Step("github", "GitHub did not take the merge yet")
        return Step("done")

    def brought(self, part):
        """Whether the branch of a part is ticked, has the newest spec and is on GitHub."""
        text = git(self.top, "show", f"part/{part}:PROGRESS.md", check=False)
        return bool(re.search(rf"^- \[x\] {re.escape(part)}\b", text, re.MULTILINE)) and not self.newer_spec(f"part/{part}", self.branch) and \
            (not self.hub or git(self.top, "rev-parse", f"part/{part}") == git(self.top, "rev-parse", "-q", "--verify", f"origin/part/{part}", check=False))

    @staticmethod
    def pull_text(report):
        text = report.read_text(encoding="utf-8", errors="replace").strip()
        for word, line in (("Verified", "only what the checks of this pull request show"), ("Not verified", "the agent that built it did not say")):
            if not re.search(rf"^[ *_>#-]*{word}[*_]*:[*_ ]*[^\s*_<]", text, re.MULTILINE | re.IGNORECASE):
                text += f"\n\n{word}: {line}"
        return text

    @staticmethod
    def age(since):
        return f"{max(0, int((time.time() - since) / 60))} min"

    # ---- the end

    def finish(self):
        """All parts are in: one pull request into main, for the user."""
        if self.hub and (clash := self.clash()):   # the user edited main too, such as the README. Then GitHub runs no check, and its Merge button is dead
            run = subprocess.run(["git", "-C", str(self.top), "merge", "-q", "--no-edit", "origin/main"], capture_output=True, text=True, check=False)
            if run.returncode:
                git(self.top, "merge", "--abort", check=False)
                return self.fix_goal(f"the user changed main too, and it clashes with the build in {clash}. Merge origin/main into your branch. Keep what the user wrote, and make it all work together")
            self.sync_base()
        head = git(self.top, "rev-parse", "HEAD")
        pull = None
        if self.hub:
            pull = self.hub.pull(self.branch, "main")
            if not pull and self.act:
                pull = self.hub.open(self.branch, "main", f"{self.spec.name}: ready for you", self.last_text())
        gate, link = self.judged("goal", self.top, "origin/main" if self.hub else "main", head, "judge", float(git(self.top, "log", "-1", "--format=%ct")))
        if gate == "red":
            return self.fix_goal(f"the last check of the whole product is red: {link}")
        if gate == "waiting":
            return BUSY, [], f"The last check of the whole product is running. {link}"
        if self.hub and not pull:
            return BUSY, [], "Every check is green, and GitHub has not taken the last pull request yet."
        where = pull["html_url"] if pull else f"the branch {self.branch} in {self.top}"
        (STATE / f"finished-{self.name}").write_text(f"{head} {where}")
        return DONE, [], (f"FINISHED: every part of the spec is in, and every test passes at {head[:12]}: {where}\n"
                          "Tell the user in a few lines what works, what the report of the last test lists under `Not verified:`, and that the merge into main is theirs. "
                          "Then remove the hourly job of this build, and the hook ohmymuse-keep-going when no other project is being built.")

    def clash(self):
        """The files that keep GitHub from merging the build into main. Unlike git here, GitHub does not follow merge=union of .gitattributes."""
        run = subprocess.run(["git", "-C", str(self.top), "-c", f"attr.tree={EMPTY}", "merge-tree", "--write-tree", "--name-only", "--no-messages", "origin/main", "HEAD"],
                             capture_output=True, text=True, check=False)
        return ", ".join(run.stdout.splitlines()[1:]) if run.returncode == 1 else ""

    def fix_goal(self, goal):
        if not self.act:
            return START, [], ""
        since = float(git(self.top, "log", "-1", "--format=%ct", "main", "--", *LOCKED) or 0)
        if len([f for f in (self.folder / "done").glob("goal-fix-*[0-9].md") if f.stat().st_mtime > since]) >= 6:
            return USER, [], f"FOR THE USER, with your recommendation: six rounds of fixes did not finish the whole product. What is left: {goal}"
        self.tick(self.top, "goal", on=False)
        path = brief.make(self.top, "fix", "goal", {"GOAL": goal})
        return START, [f'goal fix: "{brief.start_line(path)}"'], ""

    def last_text(self):
        """The text of the pull request into main: every part, and what the last test of the whole product saw."""
        tests = sorted((self.folder / "done").glob("goal-verify-*.report.md"), key=lambda f: f.stat().st_mtime)
        seen = tests[-1].read_text(encoding="utf-8", errors="replace") if tests else ""
        def line(word):
            return found[1] if (found := re.search(rf"^[ *_>#-]*{word}[*_]*:[*_ ]*(.+)$", seen, re.MULTILINE | re.IGNORECASE)) else ""
        rows = "\n".join(f"- `{p.id}`: {p.gets}" for p in self.spec.parts)
        return (f"## What works\n\n{rows}\n\n## Verification\n\nEach part has its own acceptance test, and this pull request runs all of them together.\n\n"
                f"Verified: {line('Verified') or 'every test in tests/acceptance, by the gate'}\n\nNot verified: {line('Not verified') or 'the agent that tested the whole product did not say'}\n")


# ---------------------------------------------------------------- one round

def round_(top, act=True):
    """One look at a project. Returns (exit code, agents to start, text)."""
    if (STATE / f"paused-{top.name}").exists():
        return USER, [], f"{top.name} is paused, because the user said stop. When they say go on: ~/workspace/bin/next.py go {top.name}"
    b = Build(top, act)
    if not b.branch.startswith("build/"):
        return USER, [], f"{b.name} is on the branch {b.branch}. Go to its build branch: git -C {top} switch build/{b.name}"
    if not b.hub and not git(top, "config", "ohmymuse.local", check=False):
        return START, [], f"{b.name} is not on GitHub and has no live save, because new-project.sh was cut off. Run it again first: ~/workspace/bin/new-project.sh {b.name}"
    if act:
        if git(top, "status", "--porcelain", "--untracked-files=no"):
            return USER, [], f"{top} has changes that are not committed. Commit them, then run this again."
        b.sync_base()
        b = Build(top, act)   # with what came in just now
    ids = [p.id for p in b.spec.parts]
    if len(ids) < 2:
        return USER, [], f"{b.name} has no spec yet. Claude writes it with the user. Then: ~/workspace/bin/new-project.sh {b.name} --spec <file>"
    if b.complete() and b.merged():
        return DONE, [], f"{b.name} is finished, and the user has merged it into main."
    if not all(i in b.ticks for i in ids):   # a new spec is checked again, but only the rows that are new
        code, starts, text = firstcheck.round_(b)
        if code != DONE:
            return code, starts, text
        b.did += [text] if text else []

    steps = {p.id: b.look(p) for p in b.spec.parts}   # in the order of the waves, so a merge opens the way for what needs it
    line = [i for i, s in steps.items() if s.what == "line"]
    for i in line:
        steps[i].what = "github"
    if line and not any(b.current(i) for i in b.tested):   # each merge makes the checks of all others old, so only the next one is tested
        steps[line[0]] = b.unite(line[0], [a for a in b.agents if a.part == line[0]]) if act else Step("ready", "next in line for the merge")
    if all(s.what == "done" for s in steps.values()):
        return b.finish()

    free, starts, held = b.free(), [], 0
    order = {"fix": 0, "merge": 0, "review": 1, "verify": 1, "build": 2}
    for p in sorted((p for p in b.spec.parts if steps[p.id].what == "start"), key=lambda p: (order[steps[p.id].kinds[0]], p.wave, p.id)):
        for kind in steps[p.id].kinds:
            if free <= 0:
                held += 1
                continue
            free -= 1
            if act:
                path = brief.make(top, kind, p.id, {"GOAL": steps[p.id].goal} if steps[p.id].goal else {})
                starts.append(f'{p.id} {kind}: "{brief.start_line(path)}"')
            else:
                starts.append(f"{p.id} {kind}")
    lines = [f"Since the last look: {'; '.join(b.did)}."] if b.did else []
    lines.append(f"{b.name}: {len([i for i in ids if i in b.ticks])} of {len(ids)} parts are in.")
    for what, title in (("busy", "At work"), ("github", "In the check"), ("ready", "Ready for its next step")):
        some = [f"{i} ({s.text})" for i, s in steps.items() if s.what == what]
        if some:
            lines.append(f"{title}: {', '.join(some)}")
    if held:
        lines.append(f"{held} more can start when a place is free.")
    saves = [(STATE / f"sync/{b.name}.{x}") for x in ("fails", "err")]
    if all(f.is_file() for f in saves) and int(saves[0].read_text() or 0) >= 5:
        lines.append(f"THE LIVE SAVE FAILED {saves[0].read_text().strip()} times in a row, so the newest work is only on this computer. Repair it now. It says: {' '.join(saves[1].read_text(errors='replace').split())[:400]}")
    asks = [f"- {i}: {s.text}" for i, s in steps.items() if s.what == "user"]
    if asks:
        lines += ["FOR THE USER, all in one message, each with your recommendation:", *asks,
                  f'When they answered: ~/workspace/bin/next.py again <part> "<what they said>" {b.name}']
    if starts or any(s.what == "ready" for s in steps.values()):
        code = START
    elif held or any(s.what in ("busy", "github") for s in steps.values()):
        code = BUSY
    else:
        code = USER
    return code, starts, "\n".join(lines)


def say(code, starts, text, name):
    if text:
        print(text)
    if starts:
        print("\nSTART NOW, all at once. The words in quotes are the whole task of each subagent:")
        print("\n".join(f"{i}. {s}" for i, s in enumerate(starts, 1)))
    if code in (START, BUSY):
        print(f"\n{'Then' if code == START else 'Now'} run: ~/workspace/bin/next.py --wait {name}")
    return code


def locked(name):
    file = HOME / f".cache/locks/next-{name}.lock"
    file.parent.mkdir(parents=True, exist_ok=True)
    handle = file.open("w")
    fcntl.flock(handle, fcntl.LOCK_EX)
    return handle


# ---------------------------------------------------------------- muse.md

def page(top):
    """The page that says where a build stands. It names no time of day, so it changes only when something happened."""
    b = Build(top, act=False)
    ids = [p.id for p in b.spec.parts]
    working = {a.part: a.kind for a in b.busy()}
    last = {a.part: a for a in b.agents}
    lines = [f"# {b.spec.name or b.name}", "", "Where this build stands. Muse saves this page and all code about once a minute. A script writes it.", "",
             f"**{len([i for i in ids if i in b.ticks])} of {len(ids)} parts are in.** Branch: `{b.branch}`"
             + (". Paused, because the user said stop." if (STATE / f"paused-{b.name}").exists() else ""), "",
             "| Wave | Part | What the user gets | State |", "|---|---|---|---|"]
    for p in b.spec.parts:
        now = f"at work: {working[p.id]}" if p.id in working else "done" if p.id in b.ticks else \
            f"{last[p.id].kind}: {last[p.id].word or 'stopped'}" if p.id in last else "not started"
        lines.append(f"| {p.wave} | `{p.id}` | {p.gets} | {now} |")
    lines += ["", "## Done lately", ""] + [f"- {x}" for x in git(top, "log", "-12", "--first-parent", "--format=%s (%h)").splitlines()]
    check = top / "FIRST-CHECK.md"
    if check.is_file() and (word := re.search(r"^\*\*Verdict: .*$", check.read_text(encoding="utf-8"), re.MULTILINE)):
        lines += ["", "## First check", "", f"{word[0]} See `FIRST-CHECK.md`."]
    lines += ["", "## Libraries of this project", "", *(libraries(top) or ["- none yet"])]
    lines += ["", "## This computer", "", *[f"- {x}" for x in computer()], "", "The exact list is in `environment/`.", "",
              "## Go on with it on a new Muse", "",
              "1. Set up the kit: `git clone --depth 1 https://github.com/almazid-shisir/ohmymuse ~/workspace/ohmymuse && ~/workspace/ohmymuse/scripts/bootstrap.sh`",
              f"2. Bring the project back: `~/workspace/bin/sync.sh restore {b.hub.repo if b.hub else '<owner>/' + b.name}`",
              f"3. Go on: `~/workspace/bin/next.py {b.name}`"]
    return "\n".join(lines) + "\n"


def libraries(top):
    out = []
    for f in git(top, "ls-files", "*Cargo.toml", "*package.json", "*pyproject.toml", "*package.blood").splitlines():
        text = (top / f).read_text(encoding="utf-8", errors="replace") if (top / f).is_file() else ""
        try:
            if f.endswith(".json"):
                data = json.loads(text)
                found = {**data.get("dependencies", {}), **data.get("devDependencies", {})}
            elif f.endswith("Cargo.toml"):
                data = tomllib.loads(text)
                found = {**data.get("dependencies", {}), **data.get("workspace", {}).get("dependencies", {})}
                found = {k: v if isinstance(v, str) else v.get("version", v.get("path", "of the workspace")) for k, v in found.items()}
            elif f.endswith(".toml"):
                data = tomllib.loads(text)
                found = dict.fromkeys(data.get("project", {}).get("dependencies", []), "")
            else:
                found = dict.fromkeys(re.findall(r"^\s*(\w[\w./-]*): *(?:Dep|\{|\")", section[1], re.MULTILINE), "") if (section := re.search(r"deps: *\{(.*?)\n\s*\}", text, re.DOTALL)) else {}
        except (ValueError, AttributeError):
            continue
        if found:
            out.append(f"- `{f}`: " + ", ".join(f"{k} {v}".strip() for k, v in sorted(found.items())))
    return out


def computer():
    """The tools of this computer, as the last check of the setup saw them."""
    file = STATE / "versions"
    tools = file.read_text(encoding="utf-8").split("\n") if file.is_file() else []
    added = STATE / "tools.tsv"
    extra = [line.split("\t")[0] for line in added.read_text(encoding="utf-8").splitlines()] if added.is_file() else []
    return [", ".join(t for t in tools if t) or "see `environment/`", *([f"Added for a project: {', '.join(extra)}"] if extra else [])]


# ---------------------------------------------------------------- commands

def wake(top):
    """For the hook. Exit 10 when the build stands still although a step can be done, and nobody looked at it lately."""
    name = top.name
    if not (top / "SPEC.md").is_file():
        return 0
    looked = STATE / f"looked-{name}"
    if looked.is_file() and time.time() - looked.stat().st_mtime < 10 * MINUTE:
        return 0
    code, starts, text = round_(top, act=False)
    if code != START:
        return 0
    print(f"{text.splitlines()[0] if text else name} Next: {', '.join(starts[:4]) or 'a check has ended'}")
    return START


def short(top):
    """One line for ready.sh. Only UNFINISHED asks Muse to go on by itself."""
    b = Build(top, act=False)
    ids = [p.id for p in b.spec.parts]
    done = [i for i in ids if i in b.ticks]
    if len(ids) < 2 or not b.branch.startswith("build/"):
        return ""
    so_far = f"{b.name}, {len(done)} of {len(ids)} parts are in."
    end = STATE / f"finished-{b.name}"
    if b.complete():
        head, _, where = end.read_text().partition(" ") if end.is_file() else ("", "", "")
        if head == git(top, "rev-parse", "HEAD"):   # ask GitHub whether the user merged it by now
            subprocess.run(["timeout", "20", "git", "-C", str(top), "fetch", "-q", "origin", "main"], capture_output=True, check=False)
            return "" if b.merged() else f"FINISHED: {b.name}. The merge into main is the user's: {where}"
        if b.merged():
            return ""
    if (STATE / f"paused-{b.name}").exists():
        return f"PAUSED: {so_far} The user said stop. When they say go on: ~/workspace/bin/next.py go {b.name}"
    return f"UNFINISHED: {so_far} Go on with: ~/workspace/bin/next.py {b.name}"


def main():
    args = sys.argv[1:]
    if args[:1] in (["-h"], ["--help"]):
        print(__doc__)
        return 0
    STATE.mkdir(parents=True, exist_ok=True)
    what = args.pop(0) if args and (args[0].startswith("--") or args[0] in ("again", "agents", "pause", "go")) else ""
    if what == "agents":
        most = int(args[0]) if args and args[0].isdigit() else stop("say how many: next.py agents 8")
        (STATE / "agents").write_text(str(min(10, max(1, most))))
        print(f"At most {min(10, max(1, most))} agents work at the same time.")
        return 0
    if what == "again":
        part = args.pop(0) if args else stop("which part? next.py again <part> \"<what the user said>\"")
        text = args.pop(0) if len(args) > 1 or (args and not (WORK / "projects" / args[0]).is_dir()) else ""
        top = specs.project(args[0] if args else None)
        with locked(top.name):
            b = Build(top)
            if b.spec.part(part):
                b.put_away(part)
                for done in {part, "goal"} & b.ticks if part in b.ticks else ():   # it is in already, so it is opened again, and the whole product is tested again after it
                    b.tick(top, done, on=False)
            else:
                part = firstcheck.forget(b, part)
            if text:
                b.folder.mkdir(parents=True, exist_ok=True)
                (b.folder / f"{part}.note").write_text(text + "\n", encoding="utf-8")
        print(f"{part} starts over. Now run: ~/workspace/bin/next.py {top.name}")
        return 0
    top = specs.project(args[0] if args else None)
    name = top.name
    if what in ("pause", "go"):
        flag = STATE / f"paused-{name}"
        flag.touch() if what == "pause" else flag.unlink(missing_ok=True)
        print(f"{name} is paused. Agents at work finish their task, and nothing new starts until: ~/workspace/bin/next.py go {name}" if what == "pause" else
              f"{name} goes on. Now run: ~/workspace/bin/next.py {name}")
        return 0
    if what == "--page":
        print(page(top), end="")
        return 0
    if what == "--wake":
        return wake(top)
    if what == "--short":
        if line := short(top):
            print(line)
        return 0
    if what not in ("", "--wait"):
        stop(f"unknown option {what}. See --help")
    end = time.time() + 25 * 60
    while True:
        with locked(name):
            (STATE / f"looked-{name}").touch()
            code, starts, text = round_(top)
        if what != "--wait" or code != BUSY or time.time() > end:
            return say(code, starts, text, name)
        time.sleep(float(os.environ.get("OHMYMUSE_EVERY", "30")))


if __name__ == "__main__":
    sys.exit(main())
