"""Build a self-contained dashboard with no external scripts."""

from pathlib import Path

root = Path(__file__).resolve().parent
html = (root / "index.html").read_text()
for tag, name in [("STYLE", "style.css"), ("MODEL", "model.js"), ("APP", "app.js")]:
    marker = f"/*{tag}*/"
    if html.count(marker) != 1:
        raise ValueError(f"Missing template marker {tag}")
    html = html.replace(marker, (root / name).read_text())
(root.parent / "dashboard.html").write_text(html)
