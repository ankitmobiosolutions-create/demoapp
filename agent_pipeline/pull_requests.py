"""Publish a tested patch from a fresh checkout of the workflow commit."""

import os
import subprocess
from pathlib import Path


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def publish(number, base, api, comment):
    issue = api(f"issues/{number}")
    if issue["state"] != "open" or "pull_request" in issue:
        raise SystemExit("Expected an open issue")

    run = os.environ["GITHUB_RUN_ID"]
    branch = f"agent/{number}/{run}"
    patch = Path(os.environ["RUNNER_TEMP"]) / "change.patch"
    # Apply to the index only. Never execute files from the patch in this job.
    git("apply", "--cached", str(patch))
    paths = git("diff", "--cached", "--no-renames", "--name-only", "-z").split("\0")
    if any(
        p.startswith((".github/", "agent_pipeline/", "dashboard/"))
        or p in {"dashboard.html", "test_agent.py", "test_publish.py", "test_pipeline.py"}
        for p in paths
    ):
        raise SystemExit("Pipeline changes require a separate human PR")
    summary = git("diff", "--cached", "--shortstat")
    if not summary:
        raise SystemExit("No changes to publish")

    title = f"#{number} {issue['title']}"[:200]
    git(
        "-c",
        "user.name=github-actions[bot]",
        "-c",
        "user.email=41898282+github-actions[bot]@users.noreply.github.com",
        "commit",
        "-m",
        title,
    )
    sha = git("rev-parse", "HEAD")
    git("push", "origin", f"HEAD:refs/heads/{branch}")
    url = f"{os.environ['GITHUB_SERVER_URL']}/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{run}"
    body = (
        f"Related to #{number} · [Test run]({url}) · Runner @{os.environ['GITHUB_ACTOR']}\n\n"
        f"**Tests passed** on the proposed patch. {summary}.\n\n"
        f"Commit `{sha}` is awaiting Codex review. After PASS, another writer must "
        "approve this commit in GitHub and then comment `/merge`. The runner cannot merge."
    )
    pr = api("pulls", "POST", title=title, head=branch, base=base, body=body)
    if pr["head"]["sha"] != sha:
        raise SystemExit("Unexpected PR commit. Leaving issue open")
    comment(
        number,
        f"✅ Run issue #{number} succeeded. Tests passed. PR #{pr['number']} created. Closing for Codex review.",
    )
    closed = api(f"issues/{number}", "PATCH", state="closed", state_reason="completed")
    if closed["state"] != "closed":
        raise SystemExit("Closure failed")
    with open(os.environ["GITHUB_OUTPUT"], "a") as out:
        print(f"sha={sha}\npr={pr['number']}", file=out)
