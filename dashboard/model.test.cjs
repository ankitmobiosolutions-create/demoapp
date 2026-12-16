const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const model = {};
vm.runInNewContext(fs.readFileSync(__dirname + "/model.js", "utf8"), model);
const issue = { number: 42, state: "closed" };
const repo = { full_name: "team/app" };
const pr = {
  number: 55,
  state: "open",
  user: { login: "github-actions[bot]" },
  head: { ref: "agent/42/10", repo },
  base: { repo },
};
const run = {
  id: 10,
  status: "completed",
  conclusion: "success",
  display_title: "Issue or PR #42 · alice",
};
const row = (pull = pr, execution = run) =>
  model.assemble([issue], [pull], [execution], true)[0];
test("repository names and GitHub URLs", () => {
  assert.equal(model.repository("https://github.com/team/app.git"), "team/app");
  assert.throws(() => model.repository("https://other.example/team/app"));
  assert.throws(() => model.repository("team/.."));
});
test("closed issue may await review or merge", () => {
  assert.equal(row().status, "Awaiting approval");
  assert.equal(row(pr, { ...run, status: "in_progress" }).status, "Reviewing");
  assert.equal(row({ ...pr, merged_at: "2026-01-01" }).status, "Merged");
});
test("exclude pull requests and report unavailable runs", () => {
  const rows = model.assemble([issue, { pull_request: {} }], [], [], false);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].status, "Unavailable");
});
test("a newer failed run supersedes the old PR", () => {
  const current = row(pr, { ...run, id: 11, conclusion: "failure" });
  assert.equal(current.status, "Failed");
  assert.equal(current.pr, undefined);
});
test("ignore skipped comment events and unrelated PRs", () => {
  assert.equal(
    model.assemble(
      [issue],
      [pr],
      [{ ...run, id: 12, conclusion: "skipped" }, run],
      true,
    )[0].run,
    10,
  );
  assert.equal(row({ ...pr, user: { login: "alice" } }).pr, undefined);
});
test("pagination retrieves older issues", async () => {
  const data = await model.pages(
    async (path) =>
      path.endsWith("page=1") ? Array(100).fill(issue) : [issue],
    "issues?state=all",
  );
  assert.equal(data.length, 101);
});
