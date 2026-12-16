"""Validate Codex output before it can authorize a merge artifact."""

import json


def parse_review(raw: str) -> tuple[bool, str]:
    try:
        data = json.loads(raw)
    except ValueError as exc:
        raise ValueError("Expected a JSON review") from exc
    if not isinstance(data, dict) or set(data) != {"verdict", "summary", "blockers"}:
        raise ValueError("Unexpected review fields")
    verdict, summary, blockers = data["verdict"], data["summary"], data["blockers"]
    if verdict not in ("PASS", "BLOCK") or not isinstance(summary, str) or not summary.strip():
        raise ValueError("Review needs a verdict and explanation")
    if not isinstance(blockers, list) or any(
        not isinstance(item, str) or not item.strip() for item in blockers
    ):
        raise ValueError("Invalid blocker list")
    passed = verdict == "PASS" and not blockers
    lines = ["**PASS**" if passed else "**BLOCK**", summary.strip()]
    lines.extend(f"- {item}" for item in blockers)
    return passed, "\n\n".join(lines)
