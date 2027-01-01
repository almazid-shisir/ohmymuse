#!/usr/bin/env python3
"""A whole project, from the spec to the finished pull request. GitHub (fake-gh.py) and the agents are stand-ins.

Everything else is real: the scripts, git, the gate and the judge. The agents of this test make the
mistakes that real agents make: they leave a rule out, stop without a word, or are stopped by Muse.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

KIT = Path(__file__).resolve().parent.parent
BOX = Path(tempfile.mkdtemp())
HOME = BOX / "home"
WORK, BIN = HOME / "workspace", HOME / "workspace/bin"
P = WORK / "projects/greeter"
ENV = {**os.environ, "HOME": str(HOME), "FAKE_GITHUB": str(BOX / "hub"), "SYNC_HOST": f"file://{BOX}/hub", "PATH": f"{BOX}/tools:{os.environ['PATH']}",
       "GIT_CONFIG_GLOBAL": str(HOME / ".gitconfig"), "OHMYMUSE_EVERY": "1", "UV_CACHE_DIR": os.environ.get("UV_CACHE_DIR", str(BOX / "uv")), "SYNC_EVERY": "3600"}
bad = 0


def ok(what, good, more=""):
    global bad
    bad += not good
    print(f"{'ok  ' if good else 'FAIL'} {what}" + ("" if good else f"\n     {more}"), flush=True)


def run(*args, cwd=None, **env):
    r = subprocess.run([str(a) for a in args], cwd=cwd or P if P.is_dir() else HOME, env={**ENV, **env}, capture_output=True, text=True, check=False)
    return r.returncode, r.stdout + r.stderr


def git(*args, cwd=None):
    return run("git", "-C", cwd or P, *args)[1].strip()


# ---------------------------------------------------------------- the agents

MAIN = '''import sys

USAGE = "usage: python -m app <status, hello or bye> [name]"


def main(args: list[str]) -> int:
    if args == ["status"]:
        print("ok")
        return 0
    if len(args) == 2 and args[0] in ("hello", "bye"):
        words = __import__(f"app.{args[0]}", fromlist=["words"]).words
        print(words(args[1]))
        return 0
    %s


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
'''
GOOD_END = "print(USAGE, file=sys.stderr)\n    return 2"
CODE = {
    "01-base": {"app/__main__.py": MAIN % GOOD_END,
                "tests/test_main.py": 'from app.__main__ import main\n\n\ndef test_healthy(capsys):\n    assert main(["status"]) == 0\n    assert capsys.readouterr().out == "ok\\n"\n'},
    "02-hello": {"app/hello.py": 'def words(name: str) -> str:\n    return f"Hello, {name}!"\n',
                 "tests/test_hello.py": 'from app.hello import words\n\n\ndef test_hello():\n    assert words("Ada") == "Hello, Ada!"\n'},
    "03-bye": {"app/bye.py": 'def words(name: str) -> str:\n    return f"Bye, {name}!"\n',
               "tests/test_bye.py": 'from app.bye import words\n\n\ndef test_bye():\n    assert words("Ada") == "Bye, Ada!"\n'},
}
seen = {}      # how often each kind of agent ran for each part
briefs = []


def report(path, text):
    path.with_suffix(".report.md").write_text(text + "\n\nVerified: ran it, and it printed what the spec says\nNot verified: slow computers\n")


def agent(brief):
    """Does what a subagent does with its brief."""
    text = brief.read_text()
    briefs.append(text)
    brief.with_suffix(".started").touch()
    part, kind = re.fullmatch(r"(.+)-(\w+)-\d+", brief.stem).groups()
    times = seen[part, kind] = seen.get((part, kind), 0) + 1
    tree = P / ".worktrees" / part
    if kind == "scout" and times == 1:
        seen["scout"] = seen.get("scout", 0) + 1
        ok("the scout is told what is there already", ("Already taken: acme/skills@greetings" in text) == (seen["scout"] > 1), text[:600])
        if seen["scout"] > 1:                            # later the spec has other needs, and Muse stops the new scout
            return report(brief, "FLAGGED\nMuse stopped `git clone` with a security notice")
        found = brief.parent / "skills/acme-greetings"   # what deep_skill_finder.py does, see finder-test.py
        found.mkdir(parents=True)
        (found / "SKILL.md").write_text("Say it warmly.\n")
        (found / "skill.json").write_text(json.dumps({"source": "acme/skills@greetings", "commit": "1", "for": ["02-hello"], "why": "how to greet"}))
        return report(brief, "PASS: one skill for 02-hello")
    if kind == "trial" and "Clocks" in text and "yes, look at the clock" not in text:
        return report(brief, "FLAGGED\nMuse stopped `date` with a security notice")
    if kind == "trial":
        return report(brief, "VALIDATED: a command starts in 0.02 s\nChanged: nothing")
    head = git("rev-parse", "--short", "HEAD", cwd=tree)
    if kind == "build":
        if part == "03-bye" and times == 1:
            return None                                  # stops without a word
        if part == "03-bye" and times == 2:
            return report(brief, f"FLAGGED {head}\nMuse stopped `git log` with a security notice")
        files = {"README.md": "# Greeter\n\nStart it with `python -m app status`.\n"} if part == "goal" else {f"python/{k}": v for k, v in CODE[part].items()}
        if part == "02-hello" and times == 1:            # forgets a rule, and says it is done
            files["python/app/hello.py"] = files["python/app/hello.py"].replace("Hello, ", "Hi, ")
            files["python/tests/test_hello.py"] = files["python/tests/test_hello.py"].replace("Hello, ", "Hi, ")
    elif kind == "fix":
        ok(f"the fixer of {part} is told what is wrong", "the findings in" in text and "report.md" in text and "github.log" in text, text[-900:])
        files = {**{f"python/{k}": v for k, v in CODE[part].items()}, "MISTAKES.md": (tree / "MISTAKES.md").read_text() + f"| 2027-01-01 | {part}: wrong word | its own test | here |\n"}
    elif kind == "review":
        wrong = part == "02-hello" and "Hi, " in (tree / "python/app/hello.py").read_text()
        return report(brief, f"Verdict for {head}: CHANGES NEEDED\n1. python/app/hello.py:2 says Hi" if wrong else f"**Verdict for {head}: MERGE**")
    else:
        return report(brief, f"PASS {head}\nEach claim holds.")
    for name, body in files.items():
        (tree / name).parent.mkdir(parents=True, exist_ok=True)
        (tree / name).write_text(body)
    git("add", "-A", cwd=tree)
    if git("status", "--porcelain", cwd=tree):   # a part that needs no change is a good answer too
        code, out = run("git", "commit", "-qm", f"feat: {part}", cwd=tree)
        if code:
            ok(f"{part} commits", False, out)
    return report(brief, f"PASS {git('rev-parse', '--short', 'HEAD', cwd=tree)}\nBuilt {part}.")


def step(**env):
    """The lead: run next.py, and start every agent it prints. Returns (exit code, text, started)."""
    code, out = run(sys.executable, BIN / "next.py", "greeter", **env)
    started = re.findall(r'^\d+\. (.+): "Read (\S+) before', out, re.MULTILINE)
    for _, path in started:
        agent(Path(path))
    return code, out, [name for name, _ in started]


def short():
    return run(sys.executable, BIN / "next.py", "--short", "greeter")[1].strip()


def merge(method):
    """The user presses the green button of the last pull request."""
    number = len(json.loads((BOX / "hub/db.json").read_text())["pulls"])
    run("gh", "api", "-X", "PUT", f"repos/someone/greeter/pulls/{number}/merge", "-f", f"merge_method={method}")


def until(what, tries=40):
    """Go on until the text appears."""
    out = ""
    for _ in range(tries):
        code, out, started = step()
        if re.search(what, out):
            return code, out, started
        if code == 11:
            time.sleep(1)
    return code, out, started


# ---------------------------------------------------------------- the journey

def main():
    for d in (BIN, BOX / "tools", WORK / "custom-skills"):
        d.mkdir(parents=True)
    for f in (KIT / "scripts").iterdir():
        if f.is_file():
            shutil.copy(f, BIN)
    (BIN / "verify.sh").write_text("#!/bin/sh\necho READY\n")
    for d in ("library", "project-template"):
        shutil.copytree(KIT / d, WORK / d)
    shutil.copytree(KIT / "custom-skills/beast-build", WORK / "custom-skills/beast-build")
    shutil.copy(KIT / "tests/fake-gh.py", BOX / "tools/gh")
    (BOX / "tools/gh").chmod(0o755)
    spec = BOX / "SPEC.md"
    spec.write_bytes((KIT / "tests/greeter/SPEC.md").read_bytes().replace(b"\n", b"\r\n"))   # as some phones save it

    code, out = run(BIN / "new-project.sh", "greeter", "--spec", spec)
    ok("a private repository is made from the spec", code == 0 and "someone/greeter" in out, out)
    hub = json.loads((BOX / "hub/db.json").read_text())
    ok("it carries the topic of this kit", hub["repos"]["someone/greeter"]["topics"] == ["ohmymuse"])
    ok("the page of the repository links to where the build stands", "someone/greeter/blob/muse/muse.md" in (P / "README.md").read_text() and "blob/muse/muse.md" in out)
    ok("the spec is apart from its tests", "## Files" not in (P / "SPEC.md").read_text() and (P / "tests/acceptance/goal/run.sh").is_file() and "\r" not in (P / "SPEC.md").read_text())
    code, out = run(BIN / "new-project.sh", "greeter", "--spec", spec)
    ok("the same command again changes nothing", code == 0 and "already in main" in out, out)

    code, out = run(sys.executable, BIN / "next.py", "--wake", "greeter")
    ok("a project that nobody started wakes an agent", code == 10 and "greeter" in out, out)
    run(sys.executable, BIN / "next.py", "pause", "greeter")
    code, out, started = step()
    ok("after a stop from the user nothing starts, in no chat and in no hourly run", code == 12 and not started and "paused" in out and short().startswith("PAUSED:")
       and not run(sys.executable, BIN / "next.py", "--wake", "greeter")[1].strip() and "Paused" in run(sys.executable, BIN / "next.py", "--page", "greeter")[1], out + short())
    run(sys.executable, BIN / "next.py", "go", "greeter")
    ok("and it goes on when they say so", short().startswith("UNFINISHED: greeter, 0 of 4 parts are in."), short())
    code, out, started = step()
    ok("the first check asks an agent about the risk, and one about skills", code == 10 and started == ["Risk 1, Speed", "Skills of others"], out)
    fake = (BOX / "tools/gh").read_text()   # GitHub has a bad minute while it tries the empty project
    (BOX / "tools/gh").write_text(fake.replace('["bash", "tools/gate.sh", ', '["bash", "-c", "echo curl: 503; exit 1", '))
    code, out, started = until("the first check FAILED")
    ok("a red GitHub stops the first check, and the way on is named", code == 12 and not started and "again github greeter" in out, out)
    (BOX / "tools/gh").write_text(fake)
    code, out = run(sys.executable, BIN / "next.py", "again", "github", "greeter")
    ok("the same spec gets a second chance at GitHub", code == 0 and "the row GitHub starts over" in out, out)
    code, out, started = until("the first check passed")
    ok("the first check passes, and the build starts by itself", started == ["01-base build"], out)
    text = (P / "FIRST-CHECK.md").read_text()
    ok("its report names what was tried", all(x in text for x in ("Verdict: PASS", "idna", "jq", "the empty project is green", "VALIDATED: a command starts in 0.02 s", "acme/skills@greetings for 02-hello")), text)
    ok("the user gets a copy", (WORK / "your_files/greeter-FIRST-CHECK.md").is_file())

    code, out, started = step()
    ok("two fresh agents check a built part", sorted(started) == ["01-base review", "01-base verify"], out)
    other = WORK / "briefs/other"   # five agents of another project hold five of the six places
    other.mkdir(parents=True)
    for i in range(5):
        (other / f"0{i}-x-build-1.md").write_text("<!-- {} -->\n")
    code, out, started = until("02-hello build")
    ok("all projects share the places for agents", started == ["02-hello build"] and "1 more can start when a place is free" in out, out)
    shutil.rmtree(other)
    code, out, started = step()
    started.sort()
    ok("the next wave runs side by side", started == ["02-hello review", "02-hello verify", "03-bye build"], out)
    here = [b.splitlines()[0] for b in briefs if "acme-greetings/SKILL.md (from acme/skills@greetings): how to greet" in b]
    ok("the builder and the reviewer of that part got the skill, and nobody else", len(here) == 2, str(here))
    code, out, started = step()
    ok("a silent agent counts as working at first", "03-bye (build" in out, out)
    ok("a wrong part goes to a fresh fixer", started == ["02-hello fix"], out)
    code, out, started = step()
    ok("a fix is checked again by fresh agents", sorted(started) == ["02-hello review", "02-hello verify"], out)
    code, out, started = until("02-hello is in")
    ok("the fixed part is merged", code in (10, 11), out)
    code, out, started = step(OHMYMUSE_MINUTE="0")
    ok("a silent agent is replaced", started == ["03-bye build"], out)
    code, out, started = step()
    ok("a part that Muse stopped waits for the user", code == 12 and "FOR THE USER" in out and "03-bye" in out and not started, out)
    code, out = run(sys.executable, BIN / "next.py", "--wake", "greeter")
    ok("nobody is woken up when only the user can help", code == 0 and not out.strip(), out)
    run(sys.executable, BIN / "next.py", "again", "03-bye", "yes, go ahead with git log", "greeter")
    code, out, started = step()
    ok("it starts over with what the user said", started == ["03-bye build"] and "yes, go ahead with git log" in briefs[-1], out)
    code, out, started = until("FINISHED")
    ok("it goes on by itself until every goal is reached", code == 0 and "https://github.example/someone/greeter/pull/" in out, out)
    pulls = json.loads((BOX / "hub/db.json").read_text())["pulls"]
    last = pulls[-1]
    ok("one pull request into main waits for the user", (last["head"], last["base"], last["state"]) == ("build/greeter", "main", "open"), str(last))
    ok("it says what is not verified", "Not verified: slow computers" in last["body"], last["body"])
    ok("no part is left behind", not list((P / ".worktrees").glob("*")) and git("status", "--porcelain") == "", git("status", "--porcelain"))
    ok("each mistake became a row", "02-hello: wrong word" in (P / "MISTAKES.md").read_text())
    ok("main holds the spec and no code yet", "app/hello.py" not in git("ls-tree", "-r", "--name-only", "origin/main"))

    ok("a finished build asks nobody to go on", short().startswith("FINISHED: greeter") and f"/pull/{last['number']}" in short(), short())

    # the user merges, as one squashed commit, and later comes back with a changed spec
    merge("squash")
    ok("ready.sh notices the user's merge", short() == "", short())
    code, out, _ = step()
    ok("after the user's merge there is nothing left to do", code == 0 and "the user has merged it" in out, out)
    ok("and no second pull request is opened", len(json.loads((BOX / "hub/db.json").read_text())["pulls"]) == last["number"])
    spec.write_text(spec.read_text().replace("Bye, Ada!", "Goodbye, Ada!"))
    CODE["03-bye"] = {k: v.replace("Bye, ", "Goodbye, ") for k, v in CODE["03-bye"].items()}
    code, out = run(BIN / "new-project.sh", "greeter", "--spec", spec)
    ok("a new spec opens only the changed parts", code == 0 and "Changed: 03-bye, goal" in out, out)
    code, out, started = step()
    ok("the first check is not repeated", started == ["03-bye build"], out)
    code, out, started = until("FINISHED")
    ok("the changed product is finished too", code == 0, out)

    # GitHub has no free minutes: the same gate runs here
    merge("merge")
    spec.write_text(spec.read_text().replace("`Hello, Ada!`", "`Hello, Ada!` with a big H")
                    .replace("\n## Parts\n", "| Clocks | Given two time zones, when Clocks are read, then are they the same? | `date` twice | the numbers match |\n\n## Parts\n", 1))
    spec.write_text(spec.read_text().replace("- **Stack:** python", "- **Stack:** python, web"))
    spec.write_text(re.sub(r"(\| jq \| computer .*\n)", r"\1| mail | account | open the mail page and copy the key to `~/mail-key` | `test -s ~/mail-key` | sends the greeting |\n", spec.read_text(), count=1))
    code, out = run(BIN / "new-project.sh", "greeter", "--spec", spec)
    ok("a new language in the spec is added to the project", code == 0 and "with web" in out and (P / "web/package.json").is_file() and git("status", "--porcelain") == "", out)
    ENV["FAKE_MINUTES"] = "0"
    code, out, started = step()
    ok("a new risk in the spec is tried first, and only that one", started == ["Risk 2, Clocks", "Skills of others"], out)
    code, out, started = step()
    ask = re.search(r"again <name>.*", out)
    ok("a trial that Muse stopped waits for the user", code == 12 and "FOR THE USER" in out and bool(ask) and not started, out)
    ok("a scout that Muse stopped does not", "skills-" not in out, out)
    run(sys.executable, BIN / "next.py", "again", re.search(r"^- (risk-2-\w+)", out, re.MULTILINE)[1], "yes, look at the clock", "greeter")
    code, out, started = until("FOR THE USER")
    text = (P / "FIRST-CHECK.md").read_text()
    ok("an account that is not connected stops the build", code == 12 and not started and "Verdict: FAIL" in text and "Account mail" in text and "open the mail page" in text, out + text)
    (HOME / "mail-key").write_text("1")   # the user connects it
    code, out = run(sys.executable, BIN / "next.py", "again", "need-mails", "greeter")
    ok("a wrong name is answered with the right ones", code != 0 and "need-mail" in out, out)
    code, out = run(sys.executable, BIN / "next.py", "again", "need-mail", "done", "greeter")
    ok("one word from the user is enough", code == 0 and "starts over" in out, out)
    code, out, started = until("FINISHED")
    ok("without GitHub's minutes the gate runs here, and the build still ends", code == 0 and list((WORK / "briefs/greeter").rglob("goal-gate-*.log")), out)

    print(f"\n{'All of it works.' if not bad else f'{bad} failed'}")
    if bad and "--keep" in sys.argv:
        print(BOX)
    else:
        subprocess.run([BIN / "sync.sh", "stop"], env=ENV, capture_output=True, check=False)
        shutil.rmtree(BOX, ignore_errors=True)
    sys.exit(bool(bad))


if __name__ == "__main__":
    main()
