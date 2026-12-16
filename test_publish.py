import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from agent_pipeline.pull_requests import git, publish


class Publish(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(tmp.name)
        git("init", "-q", "-b", "main")
        git("init", "--bare", "-q", "remote.git")
        git("remote", "add", "origin", "remote.git")
        git(
            "-c",
            "user.name=test",
            "-c",
            "user.email=test@example.org",
            "commit",
            "--allow-empty",
            "-m",
            "base",
        )
        self.enterContext(
            patch.dict(
                os.environ,
                GITHUB_RUN_ID="99",
                GITHUB_ACTOR="alice",
                GITHUB_SERVER_URL="https://github.com",
                GITHUB_REPOSITORY="a/b",
                GITHUB_OUTPUT="outputs",
                RUNNER_TEMP=tmp.name,
            )
        )
        self.events = []
        self.reject = False

    def make_patch(self, name):
        path = Path(name)
        path.parent.mkdir(exist_ok=True)
        path.write_text("new code\n")
        git("add", name)
        Path("change.patch").write_text(git("diff", "--cached", "--binary") + "\n")
        git("restore", "--staged", name)
        path.unlink()

    def api(self, path, method="GET", **data):
        self.events.append((method, path))
        if method == "GET":
            return dict(state="open", title="Example")
        if method == "POST":
            self.assertEqual(data["head"], "agent/2/99")
            self.assertEqual(data["base"], "main")
            self.assertIn("@alice", data["body"])
            sha = git("--git-dir=remote.git", "rev-parse", data["head"])
            self.assertEqual(git("--git-dir=remote.git", "show", sha + ":app.txt"), "new code")
            if self.reject:
                raise RuntimeError("PR creation denied")
            return dict(number=4, head=dict(sha=sha))
        self.assertEqual(data["state"], "closed")
        return data

    def notify(self, number, body):
        self.assertIn("PR #4", body)
        self.events.append(("comment", number))

    def test_push_open_notify_close(self):
        self.make_patch("app.txt")
        publish(2, "main", self.api, self.notify)
        self.assertEqual(
            self.events,
            [("GET", "issues/2"), ("POST", "pulls"), ("comment", 2), ("PATCH", "issues/2")],
        )
        self.assertEqual(Path("outputs").read_text(), f"sha={git('rev-parse', 'HEAD')}\npr=4\n")

    def test_failed_pr_leaves_issue_open(self):
        self.make_patch("app.txt")
        self.reject = True
        with self.assertRaises(RuntimeError):
            publish(2, "main", self.api, self.notify)
        self.assertEqual(self.events, [("GET", "issues/2"), ("POST", "pulls")])

    def test_automation_change_rejected(self):
        self.make_patch("agent_pipeline/agent.py")
        with self.assertRaises(SystemExit):
            publish(2, "main", self.api, self.notify)
        self.assertEqual(git("ls-remote", "origin"), "")
