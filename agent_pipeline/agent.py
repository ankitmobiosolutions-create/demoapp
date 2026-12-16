import json
import os
import re
import subprocess
import sys

from .pull_requests import publish
from .review import parse_review

env = os.environ


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def api(path, method="GET", **data):
    auth = dict(env)
    if method == "PUT":
        auth["GH_TOKEN"] = env["APP_TOKEN"]
    cmd = ["gh", "api", "repos/" + env["GITHUB_REPOSITORY"] + "/" + path, "--method", method]
    if data:
        cmd.extend(["--input", "-"])
    return json.loads(
        subprocess.check_output(cmd, input=json.dumps(data).encode() if data else None, env=auth)
    )


def comment(number, body):
    api(f"issues/{number}/comments", "POST", body=body)


def approved_by(n, actor, sha, requested_at):
    # GitHub returns reviews in chronological order. Comments do not revoke a vote.
    latest = None
    page = 1
    while True:
        reviews = api(f"pulls/{n}/reviews?per_page=100&page={page}")
        for review in reviews:
            if (review.get("user") or {}).get("id") != actor:
                continue
            if review["state"] not in ("COMMENTED", "PENDING"):
                latest = review
        if len(reviews) < 100:
            break
        page += 1
    return bool(
        latest
        and latest["state"] == "APPROVED"
        and latest["commit_id"] == sha
        and latest["submitted_at"] <= requested_at
    )


def validate(n, base, actor, requested_at):
    pr = api(f"pulls/{n}")
    require(
        pr["state"] == "open"
        and not pr["draft"]
        and pr["base"]["ref"] == base
        and pr["head"]["repo"]["full_name"] == env["GITHUB_REPOSITORY"]
        and pr["user"]["login"] == "github-actions[bot]",
        "Invalid agent PR",
    )
    match = re.fullmatch(r"agent/(\d+)/(\d+)", pr["head"]["ref"])
    require(match, "Invalid branch")
    issue, run_id = match.groups()
    run = api(f"actions/runs/{run_id}")
    require(run["actor"]["id"] != actor, "Issue runner cannot merge")
    require(
        run["event"] in ("issue_comment", "issues")
        and run["run_attempt"] == 1
        and run["path"] == ".github/workflows/agent.yml"
        and run["conclusion"] == "success",
        "No successful review",
    )
    require(api(f"issues/{issue}")["state"] == "closed", "Issue must be closed")
    sha = pr["head"]["sha"]
    artifacts = api(f"actions/runs/{run_id}/artifacts")["artifacts"]
    require(
        any(a["name"] == f"approved-{n}-{sha}" and not a["expired"] for a in artifacts),
        "Missing review for this commit",
    )
    require(
        approved_by(n, actor, sha, requested_at),
        "Approve the current commit in GitHub before commenting /merge",
    )
    return sha


def main(mode):
    with open(env["GITHUB_EVENT_PATH"]) as f:
        event = json.load(f)
    base = event["repository"]["default_branch"]
    n = event["issue"]["number"]
    actor = event["sender"]
    if mode in ("authorize", "merge"):
        require(
            actor["type"] == "User"
            and actor["id"] == int(env["GITHUB_ACTOR_ID"])
            and env["GITHUB_RUN_ATTEMPT"] == "1",
            "Invalid requester",
        )
        permission = api(f"collaborators/{actor['login']}/permission")["permission"]
        require(permission in ("admin", "write", "maintain"), "Write access required")
        if mode == "merge" or event.get("comment", {}).get("body") == "/merge":
            sha = validate(n, base, actor["id"], event["comment"]["created_at"])
            if mode == "merge":
                result = api(f"pulls/{n}/merge", "PUT", sha=sha, merge_method="squash")
                require(result["merged"], "Merge refused")
                comment(n, f"✅ Merged at the request of @{actor['login']}.")
        else:
            require(event["issue"]["state"] == "open", "Issue must be open")
    elif mode == "publish":
        publish(n, base, api, comment)
    elif mode == "report":
        try:
            passed, review = parse_review(env["REVIEW"])
        except ValueError:
            passed, review = False, "**BLOCK** Codex returned an incomplete or invalid review."
        note = (
            "After this run succeeds, a maintainer other than the runner must approve this commit in GitHub and then comment /merge."
            if passed
            else "Merge blocked."
        )
        comment(env["PR"], f"Codex review of {env['HEAD_SHA']}\n\n{review[:50000]}\n\n{note}")
        require(passed, "Codex did not pass the change")
    else:
        raise SystemExit("Unknown operation")


if __name__ == "__main__":
    main(sys.argv[1])
