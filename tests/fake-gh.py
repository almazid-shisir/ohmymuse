#!/usr/bin/env python3
"""A stand-in for the command gh, with a small GitHub behind it in the folder $FAKE_GITHUB.

It keeps bare repositories and pull requests. For each new commit of an open pull request it runs the
project's own gate and judge, as gate.yml and judge.yml do, on the merged result of both branches.
FAKE_MINUTES=0 behaves like an account whose free minutes are used up.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(os.environ["FAKE_GITHUB"])
DB = ROOT / "db.json"
ME = "someone"


def git(repo, *args, check=True):
    run = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=False)
    if check and run.returncode:
        fail(f"git {args}: {run.stderr}")
    return run.stdout.strip()


def fail(text, code=1):
    print(text, file=sys.stderr)
    sys.exit(code)


def check(db, name, pull):
    """What gate.yml and judge.yml do for one commit."""
    repo = ROOT / name
    sha = git(repo, "rev-parse", pull["head"])
    if any(r["head_sha"] == sha for r in db["runs"]):
        return
    run = {"id": len(db["runs"]) + 1, "name": "Gate", "repo": name, "head_sha": sha, "status": "completed", "html_url": f"https://github.example/{name}/runs/{len(db['runs']) + 1}",
           "job": f"gate into {pull['base']}", "log": "", "conclusion": "failure", "steps": [{}]}
    db["runs"].append(run)
    if os.environ.get("FAKE_MINUTES") == "0":
        run["steps"] = []
        return
    with tempfile.TemporaryDirectory() as tmp:
        git(ROOT, "clone", "-q", str(repo), f"{tmp}/w")
        git(f"{tmp}/w", "checkout", "-q", "--detach", f"origin/{pull['base']}")
        merged = subprocess.run(["git", "-C", f"{tmp}/w", "-c", "user.name=g", "-c", "user.email=g@g", "merge", "-q", "--no-ff", "-m", "merge", sha], capture_output=True, text=True, check=False)
        if merged.returncode:
            run["conclusion"], run["log"] = "failure", "conflict with the base"
        else:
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
        db["repos"][name] = {"private": True, "topics": []}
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
        with tempfile.TemporaryDirectory() as tmp:
            git(ROOT, "clone", "-q", "-b", pull["base"], str(repo), f"{tmp}/w")
            if data.get("merge_method") == "squash":
                git(f"{tmp}/w", "merge", "-q", "--squash", head)
                git(f"{tmp}/w", "-c", "user.name=g", "-c", "user.email=g@g", "commit", "-q", "-m", pull["title"])
            else:
                git(f"{tmp}/w", "-c", "user.name=g", "-c", "user.email=g@g", "merge", "-q", "--no-ff", "-m", data.get("commit_title", "merge"), head)
            git(f"{tmp}/w", "push", "-q", "origin", pull["base"])
        pull["state"] = "closed"
        save(db)
        return {"merged": True}
    if found := re.fullmatch(r"commits/(\w+)/status", rest):
        seen = {s["context"]: s for s in db["statuses"] if s["sha"] == found[1]}
        return {"statuses": list(seen.values())}
    if found := re.fullmatch(r"statuses/(\w+)", rest):
        db["statuses"].append({"sha": found[1], **data})
        save(db)
        return {}
    if rest == "actions/runs":
        return {"workflow_runs": [r for r in reversed(db["runs"]) if r["repo"] == name and ask.get("head_sha") in (None, r["head_sha"])]}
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
