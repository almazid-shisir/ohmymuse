#!/usr/bin/env python3
"""A stand-in for the command gh, with a small GitHub behind it in the folder $FAKE_GITHUB.

It keeps bare repositories and pull requests. For each new commit of an open pull request it runs the
project's own gate and judge, as gate.yml and judge.yml do, on the merged result of both branches.
It is as strict as the real one: a pull request needs both of its branches, there is only one for a pair of
branches, one that cannot be merged gets no checks, and a push with a file over 100 MB is refused.
FAKE_MINUTES=0 behaves like an account whose free minutes are used up.
FAKE_SECONDS=5 makes every check take at least that long, as seen from outside.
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

ROOT = Path(os.environ["FAKE_GITHUB"])
DB = ROOT / "db.json"
ME = "someone"
EMPTY = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"   # the empty tree of git


def git(repo, *args, check=True):
    run = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=False)
    if check and run.returncode:
        fail(f"git {args}: {run.stderr}")
    return run.stdout.strip()


def fail(text, code=1):
    print(text, file=sys.stderr)
    sys.exit(code)


TOO_BIG = """#!/bin/sh
while read -r old new ref; do
  git rev-list --objects "$new" --not --all | git cat-file --batch-check='%(objecttype) %(objectsize) %(rest)' |
    awk '$1 == "blob" && $2 > 100 * 1024 * 1024 {print "error: File " $3 " is over 100.00 MB; this exceeds GitHub'"'"'s file size limit of 100.00 MB"; bad = 1} END {exit bad}' >&2 || exit 1
done
"""


def together(repo, base, head):
    """The tree of both branches merged, or nothing when they clash. GitHub does not read merge=union from .gitattributes."""
    run = subprocess.run(["git", "-C", str(repo), "-c", f"attr.tree={EMPTY}", "merge-tree", "--write-tree", base, head], capture_output=True, text=True, check=False)
    return run.stdout.strip() if run.returncode == 0 else ""


def settle(db):
    """A pull request is closed when one of its branches is gone, and counts as merged when its base has every commit."""
    for pull in (p for p in db["pulls"] if p["state"] == "open"):
        head, base = (git(ROOT / pull["repo"], "rev-parse", "-q", "--verify", f"refs/heads/{pull[x]}", check=False) for x in ("head", "base"))
        if not head or not base or not git(ROOT / pull["repo"], "rev-list", "-1", f"{base}..{head}"):
            pull["state"] = "closed"


def check(db, name, pull):
    """What gate.yml and judge.yml do for one commit."""
    repo = ROOT / name
    sha = git(repo, "rev-parse", pull["head"])
    if any(r["head_sha"] == sha for r in db["runs"]):
        return
    if not together(repo, pull["base"], pull["head"]):
        return   # a conflict. GitHub cannot make the merged result, so it starts nothing
    run = {"id": len(db["runs"]) + 1, "name": "Gate", "repo": name, "head_sha": sha, "status": "completed", "html_url": f"https://github.example/{name}/runs/{len(db['runs']) + 1}",
           "job": f"gate into {pull['base']}", "log": "", "conclusion": "failure", "steps": [{}], "ends": time.time() + float(os.environ.get("FAKE_SECONDS", "0"))}
    db["runs"].append(run)
    if os.environ.get("FAKE_MINUTES") == "0":
        run["steps"] = []
        return
    with tempfile.TemporaryDirectory() as tmp:
        git(ROOT, "clone", "-q", str(repo), f"{tmp}/w")
        git(f"{tmp}/w", "checkout", "-q", "--detach", f"origin/{pull['base']}")
        git(f"{tmp}/w", "-c", "user.name=g", "-c", "user.email=g@g", "merge", "-q", "--no-ff", "-m", "merge", sha)
        env = {**os.environ, "GATE_BRANCH": pull["head"], "PR_BODY": pull["body"], "GITHUB_ACTIONS": "true"}
        gate = subprocess.run(["bash", "tools/gate.sh", f"origin/{pull['base']}"], cwd=f"{tmp}/w", env=env, capture_output=True, text=True, check=False)
        run["conclusion"], run["log"] = ("success" if gate.returncode == 0 else "failure"), gate.stdout + gate.stderr
        save(db)
        git(f"{tmp}/w", "checkout", "-q", "main")
        env = {**os.environ, "SHA": sha, "RESULT": run["conclusion"], "RUN": str(run["id"]), "URL": run["html_url"], "GITHUB_REPOSITORY": name, "GH_TOKEN": "x"}
        judge = subprocess.run(["bash", "tools/judge.sh"], cwd=f"{tmp}/w", env=env, capture_output=True, text=True, check=False)
        if judge.returncode:
            fail(f"judge.sh: {judge.stdout}{judge.stderr}")
    db.clear()
    db.update(load())


def load():
    return json.loads(DB.read_text()) if DB.is_file() else {"repos": {}, "pulls": [], "runs": [], "statuses": []}


def save(db):
    ROOT.mkdir(parents=True, exist_ok=True)
    DB.write_text(json.dumps(db))


def show(pull):
    head = git(ROOT / pull["repo"], "rev-parse", "-q", "--verify", pull["head"], check=False)
    return {"number": pull["number"], "state": pull["state"], "body": pull["body"], "title": pull["title"], "head": {"sha": head, "ref": pull["head"]},
            "base": {"ref": pull["base"]}, "html_url": f"https://github.example/{pull['repo']}/pull/{pull['number']}"}


def answer(method, path, data):
    db = load()
    settle(db)
    path, _, query = path.partition("?")
    ask = dict(q.split("=", 1) for q in query.split("&") if q)
    if path == "user":
        return {"login": ME, "id": 7}
    if path == "user/repos":
        name = f"{ME}/{data['name']}"
        if name in db["repos"]:
            fail("name already exists on this account")
        if data.get("private") != "true":
            fail("this kit makes private repositories only")
        git(".", "init", "-q", "--bare", "-b", "main", str(ROOT / name))
        hook = ROOT / name / "hooks/pre-receive"
        hook.parent.mkdir(exist_ok=True)
        hook.write_text(TOO_BIG)
        hook.chmod(0o755)
        db["repos"][name] = {"full_name": name, "private": True, "topics": []}
        save(db)
        return {"full_name": name}
    name, rest = "/".join(path.split("/")[1:3]), "/".join(path.split("/")[3:])
    if name not in db["repos"]:
        fail("Not Found (HTTP 404)")
    if rest == "":
        return db["repos"][name]
    if rest == "topics":
        db["repos"][name]["topics"] = data["names[]"]
        save(db)
        return {}
    if rest == "pulls" and method == "GET":
        for pull in db["pulls"]:
            if pull["repo"] == name and pull["state"] == "open" and git(ROOT / name, "rev-parse", "-q", "--verify", pull["head"], check=False):
                check(db, name, pull)
        save(db)
        return [show(p) for p in db["pulls"] if p["repo"] == name and p["state"] == "open"
                and ask.get("head") in (None, f"{ME}:{p['head']}") and ask.get("base") in (None, p["base"])]
    if rest == "pulls":
        for side in ("head", "base"):
            if not git(ROOT / name, "rev-parse", "-q", "--verify", f"refs/heads/{data[side]}", check=False):
                fail(f"Validation Failed: {side} invalid (HTTP 422)")
        if any((p["repo"], p["head"], p["base"], p["state"]) == (name, data["head"], data["base"], "open") for p in db["pulls"]):
            fail(f"A pull request already exists for {ME}:{data['head']} (HTTP 422)")
        if not git(ROOT / name, "rev-list", f"{data['base']}..{data['head']}"):
            fail("No commits between them (HTTP 422)")
        pull = {"number": len(db["pulls"]) + 1, "repo": name, "state": "open", **{k: data[k] for k in ("title", "head", "base", "body")}}
        db["pulls"].append(pull)
        save(db)
        return show(pull)
    if found := re.fullmatch(r"pulls/(\d+)", rest):
        pull = db["pulls"][int(found[1]) - 1]
        pull["state"] = data["state"]
        save(db)
        return show(pull)
    if found := re.fullmatch(r"pulls/(\d+)/merge", rest):
        pull, repo = db["pulls"][int(found[1]) - 1], ROOT / name
        head = git(repo, "rev-parse", pull["head"])
        if data.get("sha", head) != head:
            fail("Head branch was modified (HTTP 409)")
        tree = together(repo, pull["base"], head)
        if not tree:
            fail("Pull Request is not mergeable (HTTP 405)")
        parents = ["-p", pull["base"]] + ([] if data.get("merge_method") == "squash" else ["-p", head])
        made = git(repo, "-c", "user.name=g", "-c", "user.email=g@g", "commit-tree", tree, *parents, "-m", data.get("commit_title", pull["title"]))
        git(repo, "update-ref", f"refs/heads/{pull['base']}", made)
        pull["state"] = "closed"
        save(db)
        return {"merged": True}
    if found := re.fullmatch(r"commits/(\w+)/status", rest):
        running = {r["html_url"] for r in db["runs"] if r.get("ends", 0) > time.time()}
        seen = {s["context"]: s for s in db["statuses"] if s["sha"] == found[1] and s["target_url"] not in running}
        return {"statuses": list(seen.values())}
    if found := re.fullmatch(r"statuses/(\w+)", rest):
        db["statuses"].append({"sha": found[1], **data})
        save(db)
        return {}
    if rest == "actions/runs":
        return {"workflow_runs": [{**r, "status": "in_progress", "conclusion": None} if r.get("ends", 0) > time.time() else r
                                  for r in reversed(db["runs"]) if r["repo"] == name and ask.get("head_sha") in (None, r["head_sha"])]}
    if found := re.fullmatch(r"actions/runs/(\d+)/jobs", rest):
        run = db["runs"][int(found[1]) - 1]
        return {"jobs": [{"id": run["id"], "name": run["job"], "conclusion": run["conclusion"], "steps": run["steps"]}]}
    if found := re.fullmatch(r"actions/jobs/(\d+)/logs", rest):
        return db["runs"][int(found[1]) - 1]["log"]
    return fail(f"fake gh does not know {method} {path}")


def main():
    args = sys.argv[1:]
    if args[:1] != ["api"]:
        return   # auth setup-git and the like
    method, path, data, jq = "", "", {}, ""
    args = args[1:]
    while args:
        a = args.pop(0)
        if a in ("-X", "--method"):
            method = args.pop(0)
        elif a in ("-f", "-F"):
            key, _, value = args.pop(0).partition("=")
            data[key] = [*data.get(key, []), value] if key.endswith("[]") else value
        elif a == "--jq":
            jq = args.pop(0)
        elif not a.startswith("-"):
            path = a
    out = answer(method or ("POST" if data else "GET"), path, data)
    text = out if isinstance(out, str) else json.dumps(out)
    if jq:
        text = subprocess.run([shutil.which("jq"), "-r", jq], input=text, capture_output=True, text=True, check=True).stdout
    print(text, end="" if text.endswith("\n") else "\n")


if __name__ == "__main__":
    main()
