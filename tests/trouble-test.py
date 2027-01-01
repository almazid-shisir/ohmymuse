#!/usr/bin/env python3
"""What goes wrong in a long build: a step that is cut off, a button that the user presses, a tester who leaves a file behind.

Each case gets a computer and a GitHub of its own, made by journey-test.py, and all agents do good work unless
the case says otherwise. All cases run side by side.
  trouble-test.py [case...]     without a name: all of them
"""
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve()
FAIL = '''#!/usr/bin/env bash
# The real program, but the command that holds the words in $BOX/refuse fails, as without a permission or a network.
[ ! -s "$BOX/refuse" ] || [[ "$*" != *"$(cat "$BOX/refuse")"* ]] || { echo "refused" >&2; exit 1; }
[ ! -s "$BOX/hold" ] || [[ "$*" != *"$(cat "$BOX/hold")"* ]] || exec sleep 600
exec %s "$@"
'''


class Crew:
    """A project, and agents that do their work well. A rule for (part, kind) can do something else: it returns True when it did it all."""

    def __init__(self, new=True):
        loader = importlib.util.spec_from_file_location("journey", HERE.parent / "journey-test.py")
        self.j = j = importlib.util.module_from_spec(loader)
        loader.loader.exec_module(j)
        j.ENV["BOX"] = str(j.BOX)
        self.rules, self.count, self.spec, self.hub = {}, {}, j.BOX / "SPEC.md", j.BOX / "hub/someone/greeter"
        for d in (j.BIN, j.BOX / "tools", j.WORK / "custom-skills"):
            d.mkdir(parents=True)
        for f in (j.KIT / "scripts").iterdir():
            if f.is_file():
                shutil.copy(f, j.BIN)
        (j.BIN / "verify.sh").write_text("#!/bin/sh\necho READY\n")
        for d in ("library", "project-template"):
            shutil.copytree(j.KIT / d, j.WORK / d)
        shutil.copytree(j.KIT / "custom-skills/beast-build", j.WORK / "custom-skills/beast-build")
        shutil.copy(j.KIT / "tests/fake-gh.py", j.BOX / "fake-gh.py")
        for name, real in (("gh", f"{sys.executable} {j.BOX}/fake-gh.py"), ("git", shutil.which("git"))):
            (j.BOX / "tools" / name).write_text(FAIL % real)
            (j.BOX / "tools" / name).chmod(0o755)
        shutil.copy(j.KIT / "tests/greeter/SPEC.md", self.spec)
        if new:
            code, out = self.new_project()
            assert code == 0, out

    def new_project(self):
        return self.j.run(self.j.BIN / "new-project.sh", "greeter", "--spec", self.spec)

    def refuse(self, words, how="refuse"):
        (self.j.BOX / how).write_text(words)

    def tree(self, part):
        return self.j.P / ".worktrees" / part

    def git(self, *args, part=None):
        return self.j.git(*args, cwd=self.tree(part) if part else None)

    def report(self, brief, word, part):
        self.j.report(brief, f"{word} {self.git('rev-parse', '--short', 'HEAD', part=part)}")

    def agent(self, brief):
        part, kind = re.fullmatch(r"(.+)-(\w+)-\d+", brief.stem).groups()
        times = self.count[part, kind] = self.count.get((part, kind), 0) + 1
        brief.with_suffix(".started").touch()
        rule = self.rules.get((part, kind))
        if rule and rule(brief, self.tree(part), times):
            return
        if kind in ("scout", "trial"):
            self.j.report(brief, "PASS: nothing fits" if kind == "scout" else "VALIDATED: it works\nChanged: nothing")
            return
        if kind in ("build", "fix"):
            files = {"README.md": "# Greeter\n\nStart it with `python -m app status`.\n"} if part == "goal" else {f"python/{k}": v for k, v in self.j.CODE[part].items()}
            self.write(part, files)
        self.report(brief, "MERGE" if kind == "review" else "PASS", part)

    def write(self, part, files, *flags):
        for name, body in files.items():
            (self.tree(part) / name).parent.mkdir(parents=True, exist_ok=True)
            (self.tree(part) / name).write_text(body)
        self.git("add", "-A", part=part)
        return self.j.run("git", "commit", "-qm", f"feat: {part}", *flags, cwd=self.tree(part))

    def next(self, *args, **env):
        return self.j.run(sys.executable, self.j.BIN / "next.py", *args, "greeter", **env)

    def step(self, **env):
        code, out = self.next(**env)
        started = re.findall(r'^\d+\. (.+): "Read (\S+) before', out, re.MULTILINE)
        for _, path in started:
            self.agent(Path(path))
        return code, out, [name for name, _ in started]

    def until(self, what, tries=40, **env):
        for _ in range(tries):
            code, out, started = self.step(**env)
            if re.search(what, out):
                return True, out, started
            if code == 11:
                time.sleep(1)
        return False, out, started

    def pulls(self, state="open"):
        return [p for p in json.loads((self.j.BOX / "hub/db.json").read_text())["pulls"] if p["state"] == state]

    def press_merge(self, head="build/greeter", method="merge"):
        number = next(p["number"] for p in self.pulls() if p["head"] == head)
        return self.j.run("gh", "api", "-X", "PUT", f"repos/someone/greeter/pulls/{number}/merge", "-f", f"merge_method={method}")[0] == 0

    def other_greeting(self, part="02-hello", old="Hello, ", new="Hello there, "):
        """The user comes back with a new spec."""
        self.spec.write_text(self.spec.read_text().replace(f"{old}Ada!", f"{new}Ada!"))
        self.j.CODE[part] = {k: v.replace(old, new) for k, v in self.j.CODE[part].items()}
        return self.new_project()

    def on_hub(self, *args):
        return self.j.run("git", "-C", self.hub, *args)


# ---------------------------------------------------------------- the cases

def cut_off(ok):
    """new-project.sh is cut off while it makes the repository, and the same command runs again"""
    for words in ("user/repos", "push -q -u origin main", "push -q -u origin build/"):
        c = Crew(new=False)
        c.refuse(words)
        code, out = c.new_project()
        ok(f"a failure at `{words}` is said", code != 0 and "Run the same command again" in out, out)
        code, out, started = c.step()
        if words == "user/repos":
            ok("no build starts without GitHub and without the live save", code == 10 and not started and "new-project.sh greeter" in out, out)
        c.refuse("")
        code, out = c.new_project()
        branches = c.on_hub("for-each-ref", "--format=%(refname:short)", "refs/heads")[1].split()
        saved = (c.j.WORK / ".ohmymuse/projects.tsv").read_text()
        ok("the second run finishes it", code == 0 and {"main", "build/greeter"} <= set(branches) and "someone/greeter" in saved, f"{out} {branches} {saved}")
        code, out, started = c.step()
        ok("and the build goes on", bool(started), out)
        yield c


def deleted_branch(ok):
    """after the last merge the user presses "Delete branch", and comes back with a new spec"""
    c = Crew()
    ok("the product is finished and merged", c.until("FINISHED")[0] and c.press_merge())
    c.on_hub("branch", "-D", "build/greeter")
    code, out, _ = c.step()
    ok("the deleted branch stays deleted", code == 0 and "merged it" in out and c.on_hub("rev-parse", "-q", "--verify", "build/greeter")[0] != 0, out)
    c.other_greeting()
    good, out, _ = c.until("FINISHED")
    ok("the second version is finished too", good, out)
    yield c


def edits_main(ok):
    """the user writes into README.md on GitHub while Muse builds"""
    c = Crew()
    c.until("02-hello build")
    user = c.j.BOX / "user"
    c.j.run("bash", "-c", f'git clone -q "{c.hub}" "{user}" && cd "{user}" && printf "# My greeter\\n" > README.md && git commit -qam "my own words" && git push -q origin main')

    def both(brief, tree, times):
        if "Merge origin/main" not in brief.read_text():
            return False
        c.j.run("git", "merge", "-q", "--no-edit", "-X", "theirs", "origin/main", cwd=tree)
        c.write("goal", {"README.md": "# My greeter\n\nStart it with `python -m app status`.\n"})
        c.report(brief, "PASS", "goal")
        return True
    c.rules["goal", "fix"] = both
    good, out, _ = c.until("FINISHED")
    ok("an agent brings both together", good and c.count.get(("goal", "fix")) == 1, out)
    ok("and the Merge button works", c.press_merge())
    ok("with the words of the user", "My greeter" in c.on_hub("show", "main:README.md")[1])
    yield c


def part_by_hand(ok):
    """the user merges the pull request of a part, which is also the state after a reset right behind a merge"""
    c = Crew()
    c.until("02-hello review")
    ok("the user merges a part", c.press_merge("part/02-hello"))
    good, out, _ = c.until("FINISHED")
    ok("the build goes on and ends", good, out)
    ok("nothing of the part is left behind", not list((c.j.P / ".worktrees").glob("*")) and "part/" not in c.git("branch") and not list((c.j.WORK / "briefs/greeter").glob("02-hello-*")))
    yield c


def spec_in_review(ok):
    """a new spec changes a finished part while another one is with its checkers, and then only the words of a part that has passed them"""
    c, late = Crew(), []
    hold = lambda brief, tree, times: late.append(brief) is None if times == 1 else False
    c.rules |= {("03-bye", "review"): hold, ("03-bye", "verify"): hold}
    c.until("02-hello is in")
    c.step()
    code, out = c.other_greeting()
    ok("the finished part is open again", code == 0 and "- [ ] 02-hello" in c.git("show", "build/greeter:PROGRESS.md"), out)
    for brief in late:
        c.report(brief, "MERGE" if "review" in brief.name else "PASS", "03-bye")
    c.until("03-bye is in")
    ok("the part that comes in does not close it", "- [ ] 02-hello" in c.git("show", "build/greeter:PROGRESS.md") or c.count["02-hello", "build"] == 2)
    good, out, _ = c.until("02-hello (review|verify)")
    seen = c.count["02-hello", "review"]
    text = c.spec.read_text()
    at = text.index("### 02-hello")
    c.spec.write_text(text[:at] + text[at:].replace("\n\n", "\n- The greeting is read out loud.\n\n", 1))
    c.new_project()
    good, out, _ = c.until("FINISHED")
    ok("it is built by the new rules, and fresh checkers read them", good and "Hello there" in c.git("show", "build/greeter:python/app/hello.py") and c.count["02-hello", "review"] > seen, out)
    yield c


def renamed(ok):
    """a new spec gives a part another name while its builder is at work"""
    c = Crew()
    c.rules["02-hello", "build"] = lambda *_: True
    c.until("02-hello build")
    c.spec.write_text(c.spec.read_text().replace("02-hello", "02-greet"))
    c.j.CODE["02-greet"] = c.j.CODE["02-hello"]
    c.new_project()
    good, out, _ = c.until("FINISHED")
    ok("the build ends with the new name", good and "02-greet" in c.git("show", "build/greeter:PROGRESS.md"), out)
    yield c


def big_file(ok):
    """an agent commits a file that GitHub does not take"""
    c = Crew()

    def build(brief, tree, times):
        if times > 1:
            return False
        subprocess.run(["truncate", "-s", "101M", str(tree / "python/model.bin")], check=True)
        code, out = c.write("02-hello", {f"python/{k}": v for k, v in c.j.CODE["02-hello"].items()})
        ok("git refuses it and says what to do", code != 0 and "Instead: git rm --cached" in out, out)
        c.write("02-hello", {}, "--no-verify")
        c.report(brief, "PASS", "02-hello")
        return True

    def fix(brief, tree, times):
        ok("the fixer is told that GitHub does not take the branch", "GitHub does not take this branch" in brief.read_text() and "100" in brief.read_text())
        c.git("rm", "-q", "--cached", "python/model.bin", part="02-hello")
        (tree / "python/model.bin").unlink()
        c.git("reset", "-q", "--soft", "build/greeter", part="02-hello")
        c.git("commit", "-qm", "feat: hello, without the model", part="02-hello")
        c.report(brief, "PASS", "02-hello")
        return True
    c.rules |= {("02-hello", "build"): build, ("02-hello", "fix"): fix}
    good, out, _ = c.until("FINISHED")
    ok("one fix is enough", good and c.count.get(("02-hello", "fix")) == 1, out)
    yield c


def leftovers(ok):
    """a tester leaves a picture in the folder, the lead starts a fix for a part that is in, and the user opens one again"""
    c = Crew()
    c.rules["02-hello", "verify"] = lambda brief, tree, times: (tree / "page.png").write_bytes(b"x") and False
    c.until("02-hello is in")
    ok("a picture of a tester costs no fix", ("02-hello", "fix") not in c.count and c.count["02-hello", "verify"] == 1, str(c.count))
    c.j.run(sys.executable, c.j.BIN / "brief.py", "fix", "01-base", "GOAL=status must say more", cwd=c.j.P)
    brief = next((c.j.WORK / "briefs/greeter").glob("01-base-fix-*.md"))
    brief.with_suffix(".started").touch()
    main = c.tree("01-base") / "python/app/__main__.py"
    c.write("01-base", {"python/app/__main__.py": main.read_text() + "# fixed by the lead\n"})
    c.report(brief, "PASS", "01-base")
    good, out, _ = c.until("FINISHED")
    ok("a fix for a part that is in comes in too", good and "fixed by the lead" in c.git("show", "build/greeter:python/app/__main__.py"), out)
    code, out = c.next("again", "02-hello", "it needs a full stop")
    code, out, started = c.step()
    ok("the user can open a finished part again", started == ["02-hello build"], out)
    yield c


def no_minutes(ok):
    """GitHub has no free minutes, a tester is still in the folder when the gate could start, and a test never ends"""
    c, late = Crew(), []
    c.j.ENV["FAKE_MINUTES"] = "0"

    def verify(brief, tree, times):
        (tree / "page.png").write_text("x")
        late.append(brief)
        return times == 1
    c.rules["02-hello", "verify"] = verify
    c.until("02-hello verify", OHMYMUSE_MINUTE="0.5")
    for _ in range(3):
        c.step(OHMYMUSE_MINUTE="0.5")
        time.sleep(1)
    c.report(late[0], "PASS", "02-hello")
    good, out, _ = c.until("02-hello is in", OHMYMUSE_MINUTE="0.5")
    ok("the gate waits for the tester, and no fix is needed", good and ("02-hello", "fix") not in c.count, f"{out} {c.count}")
    yield c
    c = Crew()
    c.j.ENV["FAKE_MINUTES"] = "0"

    def build(brief, tree, times):
        wait = {"python/tests/test_wait.py": "import time\n\n\ndef test_wait():\n    time.sleep(100000)\n    assert True\n"}
        c.write("02-hello", {f"python/{k}": v for k, v in c.j.CODE["02-hello"].items()} | wait)
        c.report(brief, "PASS", "02-hello")
        return True

    def fix(brief, tree, times):
        log = re.search(r"(/\S+02-hello-gate\S+?\.log)", brief.read_text())
        ok("a test that never ends is stopped, and the fixer can read why", bool(log) and "RED: stopped after" in Path(log[1]).read_text())
        c.git("rm", "-q", "python/tests/test_wait.py", part="02-hello")
        c.git("commit", "-qm", "fix: no wait", part="02-hello")
        c.report(brief, "PASS", "02-hello")
        return True
    c.rules |= {("02-hello", "build"): build, ("02-hello", "fix"): fix}
    good, out, _ = c.until("02-hello is in", 200, OHMYMUSE_MINUTE="0.012")   # 90 minutes are 65 seconds
    ok("and the part comes in", good, out)
    yield c


def long_waits(ok):
    """a builder waits for its turn in heavy.sh longer than its patience, and a website holds a request because nobody allowed it"""
    c, jobs = Crew(), []

    def build(brief, tree, times):
        jobs.append(subprocess.Popen([c.j.BIN / "heavy.sh", "sleep", "300"], cwd=tree / "python", env=c.j.ENV, start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
        return True
    c.rules["02-hello", "build"] = build
    c.until("02-hello build")
    for _ in range(3):
        time.sleep(2.3)
        c.step(OHMYMUSE_MINUTE="0.05")   # 45 minutes of patience are 2 seconds
    ok("nobody else starts in its folder", len(jobs) == 1)
    os.killpg(jobs[0].pid, 15)
    yield c
    c = Crew()
    c.until("02-hello build")
    c.refuse("actions/runs", "hold")
    start = time.time()
    try:
        code, out = subprocess.run([sys.executable, str(c.j.BIN / "next.py"), "greeter"], env={**c.j.ENV, "OHMYMUSE_MINUTE": "0.01"}, capture_output=True, text=True, timeout=90).returncode, ""
    except subprocess.TimeoutExpired:
        code, out = None, "it hangs, and holds the lock of the project"
    ok(f"next.py comes back from a request that is held ({time.time() - start:.0f} s)", code in (10, 11), out)
    yield c


CASES = {f.__name__: f for f in (cut_off, deleted_branch, edits_main, part_by_hand, spec_in_review, renamed, big_file, leftovers, no_minutes, long_waits)}


def one(name):
    bad = 0

    def ok(what, good, more=""):
        nonlocal bad
        bad += not good
        print(f"{'ok  ' if good else 'FAIL'} {what}" + ("" if good else f"\n     {more}"), flush=True)
    print(f"== {CASES[name].__doc__}")
    for c in CASES[name](ok):
        subprocess.run([c.j.BIN / "sync.sh", "stop"], env=c.j.ENV, capture_output=True, check=False)
        shutil.rmtree(c.j.BOX, ignore_errors=True)
    return bool(bad)


def main():
    names = sys.argv[1:] or list(CASES)
    if len(names) == 1:
        sys.exit(one(names[0]))
    with ThreadPoolExecutor(max(4, (os.cpu_count() or 1))) as pool:
        runs = list(pool.map(lambda n: subprocess.run([sys.executable, str(HERE), n], capture_output=True, text=True, check=False), names))
    for r in runs:
        print(r.stdout + r.stderr, end="")
    bad = sum(r.returncode != 0 for r in runs)
    print(f"\n{'Nothing of it stops a build.' if not bad else f'{bad} of {len(runs)} cases failed'}")
    sys.exit(bool(bad))


if __name__ == "__main__":
    main()
