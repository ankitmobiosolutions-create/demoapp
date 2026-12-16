import json
import os
import unittest
from unittest.mock import mock_open, patch

from agent_pipeline import agent, config
from agent_pipeline.review import parse_review


class Settings(unittest.TestCase):
    def test_demoapp_defaults(self):
        command = config.test_command("ankitmobiosolutions-create/demoapp", "")
        self.assertEqual(command, "flutter pub get && flutter analyze && flutter test")

    def test_template_has_default(self):
        command = config.test_command("ankitmobiosolutions-create/agent-pipeline", "")
        self.assertIn("test_pipeline", command)

    def test_project_requires_real_checks(self):
        with self.assertRaises(ValueError):
            config.test_command("team/shop", " ")

    def test_multiline_commands(self):
        command = "npm ci\nnpm test"
        self.assertEqual(config.test_command("team/shop", command), command)


class Review(unittest.TestCase):
    def run_report(self, raw):
        event = {"issue": {"number": 4}, "sender": {}, "repository": {"default_branch": "main"}}
        with (
            patch.dict(os.environ, GITHUB_EVENT_PATH="event", REVIEW=raw, PR="9", HEAD_SHA="abc"),
            patch("builtins.open", mock_open(read_data=json.dumps(event))),
            patch.object(agent, "comment") as post,
        ):
            try:
                agent.main("report")
            finally:
                post.assert_called_once()
                self.assertEqual(post.call_args.args[0], "9")
                self.assertIn("abc", post.call_args.args[1])

    def test_pass(self):
        self.run_report('{"verdict":"PASS","summary":"Covered by tests","blockers":[]}')

    def test_block(self):
        with self.assertRaises(SystemExit):
            self.run_report('{"verdict":"BLOCK","summary":"Missing tests","blockers":[]}')

    def test_pass_with_blocker_fails(self):
        with self.assertRaises(SystemExit):
            self.run_report('{"verdict":"PASS","summary":"Review","blockers":["Regression"]}')

    def test_plain_text_cannot_pass(self):
        with self.assertRaises(SystemExit):
            self.run_report("PASS\nlooks good")

    def test_missing_or_invalid_fields(self):
        for data in (
            None,
            {},
            {"verdict": "PASS", "summary": "", "blockers": []},
            {"verdict": "PASS", "summary": "ok", "blockers": "none"},
        ):
            with self.subTest(data=data), self.assertRaises(ValueError):
                parse_review(json.dumps(data))
