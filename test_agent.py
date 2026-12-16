import unittest
from unittest.mock import patch

from agent_pipeline import agent


class Gate(unittest.TestCase):
    def setUp(self):
        self.reviews = [
            dict(
                user=dict(id=8),
                state="APPROVED",
                commit_id="abc",
                submitted_at="2026-01-01T10:00:00Z",
            )
        ]
        self.data = {
            "pulls/4/reviews?per_page=100&page=1": self.reviews,
            "pulls/4": dict(
                state="open",
                draft=False,
                base=dict(ref="main"),
                head=dict(repo=dict(full_name="a/b"), ref="agent/2/99", sha="abc"),
                user=dict(login="github-actions[bot]"),
            ),
            "actions/runs/99": dict(
                actor=dict(id=7),
                event="issue_comment",
                run_attempt=1,
                path=".github/workflows/agent.yml",
                conclusion="success",
            ),
            "issues/2": dict(state="closed"),
            "actions/runs/99/artifacts": dict(
                artifacts=[dict(name="approved-4-abc", expired=False)]
            ),
        }

    def check(self, actor=8):
        with (
            patch.dict(agent.env, GITHUB_REPOSITORY="a/b"),
            patch.object(agent, "api", side_effect=self.data.__getitem__),
        ):
            return agent.validate(4, "main", actor, "2026-01-01T11:00:00Z")

    def test_other_person(self):
        self.assertEqual(self.check(), "abc")

    def test_runner(self):
        self.assertRaises(SystemExit, self.check, 7)

    def test_changed_commit(self):
        self.data["pulls/4"]["head"]["sha"] = "new"
        self.assertRaises(SystemExit, self.check)

    def test_failed_review(self):
        self.data["actions/runs/99"]["conclusion"] = "failure"
        self.assertRaises(SystemExit, self.check)

    def test_reopened(self):
        self.data["issues/2"]["state"] = "open"
        self.assertRaises(SystemExit, self.check)

    def test_rerun(self):
        self.data["actions/runs/99"]["run_attempt"] = 2
        self.assertRaises(SystemExit, self.check)

    def test_label_review(self):
        self.data["actions/runs/99"]["event"] = "issues"
        self.assertEqual(self.check(), "abc")
        self.assertRaises(SystemExit, self.check, 7)

    def test_label_dispatch(self):
        event = '{"sender":{"login":"alice","id":7,"type":"User"},"repository":{"default_branch":"main"},"issue":{"number":2,"state":"open"},"label":{"name":"run-issue"}}'
        from unittest.mock import mock_open

        with (
            patch.dict(
                agent.env, GITHUB_EVENT_PATH="event", GITHUB_ACTOR_ID="7", GITHUB_RUN_ATTEMPT="1"
            ),
            patch("builtins.open", mock_open(read_data=event)),
            patch.object(agent, "api", return_value={"permission": "write"}) as api,
        ):
            agent.main("authorize")
            api.assert_called_once_with("collaborators/alice/permission")
            api.return_value = {"permission": "read"}
            self.assertRaises(SystemExit, agent.main, "authorize")

    def test_runner_blocked_even_with_own_and_other_approval(self):
        self.reviews.append(dict(self.reviews[0], user=dict(id=7)))
        self.assertRaises(SystemExit, self.check, 7)

    def test_no_approval(self):
        self.reviews.clear()
        self.assertRaises(SystemExit, self.check)

    def test_cannot_borrow_approval(self):
        self.assertRaises(SystemExit, self.check, 9)

    def test_stale_approval(self):
        self.reviews[0]["commit_id"] = "old"
        self.assertRaises(SystemExit, self.check)

    def test_late_approval(self):
        self.reviews[0]["submitted_at"] = "2026-01-01T12:00:00Z"
        self.assertRaises(SystemExit, self.check)

    def test_revoked_vote_on_next_page(self):
        self.reviews.extend([dict(user=dict(id=8), state="COMMENTED")] * 99)
        for state in ("DISMISSED", "CHANGES_REQUESTED"):
            self.data["pulls/4/reviews?per_page=100&page=2"] = [dict(user=dict(id=8), state=state)]
            self.assertRaises(SystemExit, self.check)
