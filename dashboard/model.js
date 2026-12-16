function repository(value) {
  const name = value
    .trim()
    .replace(/^https:\/\/github\.com\//i, "")
    .replace(/\/$/, "")
    .replace(/\.git$/i, "");
  if (
    !/^[A-Za-z0-9-]+\/[A-Za-z0-9_.-]+$/.test(name) ||
    [".", ".."].includes(name.split("/")[1])
  )
    throw Error("Use owner/repository or a github.com repository URL.");
  return name;
}

async function pages(get, endpoint, field) {
  const rows = [];
  for (let page = 1; ; page++) {
    const result = await get(
      endpoint +
        (endpoint.includes("?") ? "&" : "?") +
        "per_page=100&page=" +
        page,
    );
    const batch = field ? result[field] : result;
    rows.push(...batch);
    if (batch.length < 100) return rows;
  }
}

function assemble(issues, prs, runs, available) {
  const latest = new Map();
  for (const run of runs) {
    const match = /^Issue(?: or PR)? #(\d+) · /.exec(run.display_title);
    if (!match || run.conclusion === "skipped") continue;
    const id = Number(match[1]);
    if (!latest.has(id) || latest.get(id).id < run.id) latest.set(id, run);
  }
  const linked = new Map();
  for (const pr of prs) {
    const match = /^agent\/(\d+)\/(\d+)$/.exec(pr.head.ref);
    if (
      !match ||
      pr.user?.login !== "github-actions[bot]" ||
      pr.head.repo?.full_name !== pr.base.repo.full_name
    )
      continue;
    const id = Number(match[1]),
      runId = Number(match[2]);
    if (!linked.has(id) || linked.get(id).runId < runId)
      linked.set(id, { pr, runId });
  }
  return issues
    .filter((i) => !i.pull_request)
    .map((i) => {
      const run = latest.get(i.number),
        link = linked.get(i.number);
      const pr = link && (!run || link.runId === run.id) ? link.pr : null;
      let status = available ? "No run" : "Unavailable";
      if (pr?.merged_at) status = "Merged";
      else if (pr?.state === "closed") status = "PR closed";
      else if (run && run.status !== "completed")
        status =
          run.status !== "in_progress"
            ? "Queued"
            : pr
              ? "Reviewing"
              : "Running";
      else if (run?.conclusion === "success")
        status = pr ? "Awaiting approval" : "Run passed";
      else if (run)
        status = run.conclusion === "cancelled" ? "Cancelled" : "Failed";
      else if (pr) status = "PR open";
      return { ...i, pr: pr?.number, run: run?.id, status };
    });
}
