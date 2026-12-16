const $ = (id) => document.getElementById(id);
const demo = [
  ["Preserve filters when switching projects", "maya", "Running"],
  ["Add keyboard navigation to the command menu", "leo", "Awaiting approval"],
  ["Update account preferences layout", "ana", "Merged"],
  ["Handle expired upload links", "leo", "Failed"],
  ["Improve mobile navigation spacing", "maya", "No run"],
  ["Add timezone support to reports", "sam", "Reviewing"],
  ["Document webhook retries", "ana", "Merged"],
].map(([title, login, status], index) => ({
  title,
  user: { login },
  status,
  number: 182 - index,
  state: [0, 3, 4].includes(index) ? "open" : "closed",
  pr: [1, 2, 5, 6].includes(index) ? 196 - index : null,
  updated_at: new Date(Date.now() - (index + 1) ** 2 * 3600000).toISOString(),
}));
const connections = new Map();
let active = "",
  issues = demo,
  filter = "All",
  page = 0,
  sequence = 0;
const size = 20;
function element(tag, text, css = "") {
  const node = document.createElement(tag);
  node.textContent = text;
  node.className = css;
  return node;
}
function link(text, path, css = "") {
  const a = element(active ? "a" : "b", text, css);
  if (active) {
    a.href = "https://github.com/" + active + "/" + path;
    a.target = "_blank";
    a.rel = "noopener noreferrer";
  }
  return a;
}
function badge(value, id) {
  const colors = {
    Open: "green",
    Closed: "purple",
    Running: "blue",
    Reviewing: "blue",
    Queued: "blue",
    Failed: "red",
    Merged: "purple",
    "Awaiting approval": "gold",
  };
  const css = "badge " + (colors[value] || "");
  return id
    ? link(value, "actions/runs/" + id, css)
    : element("span", value, css);
}
function render() {
  const query = $("search").value.trim().toLowerCase();
  const filtered = issues.filter(
    (i) =>
      (filter === "All" || i.state === filter.toLowerCase()) &&
      (!$("stage").value || i.status === $("stage").value) &&
      ("#" + i.number + " " + i.title + " @" + i.user?.login)
        .toLowerCase()
        .includes(query),
  );
  const start = page * size;
  $("rows").replaceChildren();
  for (const i of filtered.slice(start, start + size)) {
    const row = $("rows").insertRow();
    row
      .insertCell()
      .append(
        link(i.title, "issues/" + i.number),
        element(
          "small",
          "#" + i.number + " · @" + (i.user?.login || "deleted"),
        ),
      );
    row.insertCell().append(badge(i.state === "open" ? "Open" : "Closed"));
    row.insertCell().append(badge(i.status, i.run));
    row.insertCell().append(i.pr ? link("#" + i.pr, "pull/" + i.pr) : "—");
    row.insertCell().textContent = new Date(i.updated_at).toLocaleDateString(
      undefined,
      { month: "short", day: "numeric", year: "numeric" },
    );
  }
  if (!filtered.length) {
    const cell = $("rows").insertRow().insertCell();
    cell.colSpan = 5;
    cell.textContent = issues.length
      ? "No issues match these filters."
      : "No issues yet. Create one on GitHub to get started.";
  }
  $("counter").textContent = filtered.length
    ? start +
      1 +
      "–" +
      Math.min(filtered.length, start + size) +
      " of " +
      filtered.length +
      " issues"
    : "0 issues";
  $("prev").disabled = !page;
  $("next").disabled = start + size >= filtered.length;
}
function update(info, warning = "") {
  $("info").textContent = info;
  $("notice").textContent = warning;
  $("repos").value = active;
  $("disconnect").hidden = $("new").hidden = !active;
  $("new").href = "https://github.com/" + active + "/issues/new/choose";
  $("metrics").replaceChildren();
  const open = issues.filter((i) => i.state === "open").length;
  for (const [label, count] of [
    ["Total issues", issues.length],
    ["Open", open],
    ["Closed", issues.length - open],
    [
      "Active runs",
      issues.filter((i) =>
        ["Running", "Reviewing", "Queued"].includes(i.status),
      ).length,
    ],
  ]) {
    const card = element("div", label);
    card.append(element("strong", count));
    $("metrics").append(card);
  }
  const previous = $("stage").value;
  $("stage").replaceChildren(new Option("All pipeline statuses", ""));
  for (const status of [...new Set(issues.map((i) => i.status))].sort())
    $("stage").add(new Option(status, status));
  if (issues.some((i) => i.status === previous)) $("stage").value = previous;
  page = 0;
  render();
}
function resetFilters() {
  $("search").value = "";
  $("stage").value = "";
  filter = "All";
  for (const b of $("tabs").children)
    b.setAttribute("aria-pressed", b.textContent === filter);
}
function showDemo() {
  $("submit").disabled = false;
  sequence++;
  active = "";
  issues = demo;
  resetFilters();
  update("Demo data · Add a repository to view live GitHub issues.");
}
async function load(repo, token) {
  if (!repo) return showDemo();
  const request = ++sequence;
  $("info").textContent = "Loading " + repo + "…";
  $("submit").disabled = true;
  $("error").textContent = "";
  async function get(path) {
    const headers = { Accept: "application/vnd.github+json" };
    if (token) headers.Authorization = "Bearer " + token;
    const response = await fetch(
      "https://api.github.com/repos/" + repo + "/" + path,
      { headers, redirect: "error", cache: "no-store", credentials: "omit" },
    );
    if (!response.ok)
      throw Error(
        {
          401: "GitHub rejected the token.",
          403: "Check permissions or the GitHub API rate limit.",
          404: "Repository not found or access denied.",
        }[response.status] || "GitHub returned " + response.status,
      );
    return response.json();
  }
  try {
    const data = await pages(
      get,
      "issues?state=all&sort=updated&direction=desc",
    );
    const [prs, runs] = await Promise.allSettled([
      pages(get, "pulls?state=all"),
      pages(get, "actions/workflows/agent.yml/runs", "workflow_runs"),
    ]);
    if (request !== sequence) return;
    const warnings = [];
    if (!prs.value)
      warnings.push("PR data unavailable. Check Pull requests access.");
    if (!runs.value)
      warnings.push(
        "Run data unavailable. Check Actions access and agent.yml.",
      );
    if (active !== repo) resetFilters();
    issues = assemble(data, prs.value || [], runs.value || [], !!runs.value);
    if (!connections.has(repo)) $("repos").add(new Option(repo, repo));
    connections.set(repo, token);
    active = repo;
    if ($("dialog").open) $("dialog").close("connected");
    update(
      repo + " · Updated " + new Date().toLocaleTimeString(),
      warnings.join(" "),
    );
  } catch (e) {
    if (request !== sequence) return;
    $("repos").value = active;
    $("info").textContent = active
      ? active + " · Previous results"
      : "Demo data";
    $($("dialog").open ? "error" : "notice").textContent = e.message;
  } finally {
    if (request === sequence) $("submit").disabled = false;
  }
}
$("add").onclick = () => {
  $("error").textContent = "";
  $("dialog").returnValue = "";
  $("dialog").showModal();
};
$("cancel").onclick = () => $("dialog").close();
$("dialog").onclose = () => {
  sequence++;
  $("submit").disabled = false;
  $("connect").reset();
  if ($("dialog").returnValue === "connected") return;
  $("info").textContent = active
    ? active + " · GitHub issues"
    : "Demo data · Add a repository to view live GitHub issues.";
};
$("connect").onsubmit = (e) => {
  e.preventDefault();
  try {
    const repo = repository($("name").value);
    const token = $("key").value.trim();
    $("key").value = "";
    load(repo, token);
  } catch (error) {
    $("error").textContent = error.message;
  }
};
$("repos").onchange = (e) =>
  load(e.target.value, connections.get(e.target.value));
$("disconnect").onclick = () => {
  connections.delete(active);
  for (const option of $("repos").options)
    if (option.value === active) {
      option.remove();
      break;
    }
  showDemo();
};
$("refresh").onclick = () => load(active, connections.get(active));
$("tabs").onclick = (e) => {
  if (e.target.tagName !== "BUTTON") return;
  filter = e.target.textContent;
  for (const b of $("tabs").children)
    b.setAttribute("aria-pressed", b === e.target);
  page = 0;
  render();
};
$("stage").onchange = $("search").oninput = () => {
  page = 0;
  render();
};
$("next").onclick = () => {
  page++;
  render();
};
$("prev").onclick = () => {
  page--;
  render();
};
showDemo();
