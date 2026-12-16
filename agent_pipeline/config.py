"""Resolve the test command from trusted repository settings before generating code."""

import os


def test_command(repo: str, configured: str) -> str:
    if configured.strip():
        return configured
    if repo.lower() == "ankitmobiosolutions-create/demoapp":
        return "flutter pub get && flutter analyze && flutter test"
    if repo.lower() == "ankitmobiosolutions-create/agent-pipeline":
        return "python3 -B -m unittest -v test_agent test_publish test_pipeline"
    raise ValueError("Set TEST_COMMAND in Settings → Secrets and variables → Actions → Variables")


if __name__ == "__main__":
    if os.getenv("HAS_KEY") != "true":
        raise SystemExit("Set OPENAI_API_KEY in GitHub Actions secrets before running an issue")
    try:
        test_command(os.environ["GITHUB_REPOSITORY"], os.getenv("TEST_COMMAND", ""))
    except ValueError as error:
        raise SystemExit(str(error)) from error
