# demoapp · Codex issue-to-PR pipeline

## Flutter quick start

This installation is proposed as an exception to the repository's workflow policy. Review that exception before merging. AGENTS.md remains unchanged. The Codex editor should only edit source. The hosted test job provisions stable Flutter and runs `flutter pub get && flutter analyze && flutter test` on the proposed patch. No TEST_COMMAND variable is needed for this repository. The application and its existing tests are unchanged.

After merging, configure the secrets and merge rules below. Run **Actions → Check pipeline and prepare issue label** manually on main. Then run **Check Codex configuration**. The optional **Pipeline tests** workflow is also manual. Submit a new issue with the run-issue label or comment /run-issue on an existing open issue. Connect the dashboard to `ankitmobiosolutions-create/demoapp`.

For a local developer setup, install stable Flutter with Dart 3.9 or newer, open the repository root, run `flutter doctor`, `flutter pub get` and `flutter run -d chrome`. No local agent is required.

A writer submits a GitHub issue. Codex edits the project on a GitHub-hosted Ubuntu runner. A separate job tests the patch. If the tests pass, the publisher pushes a branch, opens a PR, posts a success message and closes the issue. Codex reviews the resulting commit. Another writer approves it and requests the merge.

**No local agent or open browser is required.** Budget for GitHub Actions minutes and two Codex sessions per successful implementation. Each session can use multiple model requests. Issue text and relevant project code are processed by OpenAI. Use a repository with trusted writers.

## Issue monitor

Download [dashboard.html](dashboard.html) with GitHub’s **Download raw file** button. Open the saved HTML in a browser. No server, build or agent process is needed. The initial sample is labeled Demo. The dashboard is optional and works independently of the Actions installation.

1. Choose **Add repository** and enter an owner/repository pair or a GitHub.com repository URL.
2. Public projects work without a token within GitHub’s anonymous rate limit. For private projects, use a short-lived fine-grained GitHub token scoped to the selected repository with read-only Issues, Pull requests and Actions permissions. Only enter it in a trusted copy of the dashboard. The page calls api.github.com directly. Never put a token in chat or commit it.
3. Connect additional repositories and use the selector to switch. The page retains names and tokens only in tab memory. Disconnect removes a connection. Reloading clears all connections. Refresh retrieves new results.
4. Filter by open or closed state, pipeline stage, author, title or issue number. Select an issue, run or linked PR to inspect it on GitHub. **New issue** opens GitHub’s issue chooser.

Results include all accessible issue pages, excluding PRs. Run and PR status are inferred from the latest non-skipped agent.yml run title and the bot’s agent/ISSUE/RUN branch. Awaiting approval means a successful run with an open PR. Verify actual votes and merge eligibility on GitHub. Missing permissions, expired history or different workflow names can limit status information. Large repositories may hit API limits. No repository data is published to GitHub Pages.

To maintain the page, edit dashboard/ and rebuild with `python3 dashboard/build.py`. Run `node --test dashboard/model.test.cjs`. Copy dashboard/, dashboard.html and ruff.toml with the workflow files if using the included CI checks in a separate project.

## 1. Install the code

For this repository, have a second maintainer review and merge the pipeline update into the default branch before using its issue triggers. A normal maintenance PR is separate from an agent-created PR. Set up branch restrictions after installation.

For another project, copy these paths to the root of the repository that contains the application. Preserve existing workflows and check for filename conflicts. Include the hidden .github folder. Commit through a reviewed PR. Each installation operates on its own issues and code.

| Path | Purpose |
| --- | --- |
| [.github/workflows/agent.yml](.github/workflows/agent.yml) | Trigger, implementation prompt, tests, publication, review and merge |
| [.github/workflows/setup.yml](.github/workflows/setup.yml) | Create the run-issue label and check the pipeline on manual dispatch |
| [.github/workflows/checks.yml](.github/workflows/checks.yml) | Run pipeline tests on demand |
| [.github/workflows/readiness.yml](.github/workflows/readiness.yml) | Check configuration on demand |
| [.github/ISSUE_TEMPLATE/run.yml](.github/ISSUE_TEMPLATE/run.yml) | Run issue form |
| [agent_pipeline/](agent_pipeline/) | All Python modules including configuration, GitHub API, publication and review |
| [test_agent.py](test_agent.py), [test_publish.py](test_publish.py), [test_pipeline.py](test_pipeline.py) | Policy, Git and review tests |

Enable Issues and squash merging in **Settings → General**. In **Settings → Actions → General**, allow the actions used here and enable **Allow GitHub Actions to create and approve pull requests**. The publisher needs permission to open PRs. The pipeline never approves on a human’s behalf. Organization policy may limit these options.

Open **Actions → Check pipeline and prepare issue label**. Verify the most recent run succeeded or run it manually on your default branch. If your default branch differs from main, change the push filter in setup.yml.

## 2. Set the project test command and API key

Under **Settings → Secrets and variables → Actions** add the following items. Never put private keys or API keys in issues, commits or chat.

| Name | Location | Value |
| --- | --- | --- |
| OPENAI_API_KEY | Secrets → New repository secret | [OpenAI project key](https://platform.openai.com/api-keys) with API billing and Codex model access |
| TEST_COMMAND | Variables → New repository variable | Bash commands to install dependencies and run your application tests |
| MERGE_APP_ID | Variables → New repository variable | Numeric GitHub App ID from step 3 |

The original ankitmobiosolutions-create/agent-pipeline repository defaults to its own pipeline tests. Override this if you add application code. demoapp uses the Flutter default above. Other repositories require TEST_COMMAND. Examples assume the named build tools and manifests exist.

| Project | Example TEST_COMMAND |
| --- | --- |
| Node with package-lock.json | `npm ci && npm test` |
| Python with requirements.txt and pytest | `python3 -m venv .venv && .venv/bin/pip install -r requirements.txt pytest && .venv/bin/python -m pytest` |
| Java with Maven wrapper | `./mvnw -B verify` |
| Go | `go test ./...` |
| .NET | `dotnet test` |
| Rust | `cargo test --locked` |

For a monorepo, start with the appropriate directory change or workspace command. Pin required runtime versions in the test job if the Ubuntu runner defaults differ. Test commands run in a fresh checkout with the proposed patch applied and no publisher or merge credentials. A nonzero exit prevents publication.

## 3. Configure independent merging

1. Go to **GitHub profile → Settings → Developer settings → GitHub Apps → New GitHub App**. Give the app a unique name, use the repository URL as the homepage and disable webhooks.
2. Set repository permissions **Contents** and **Pull requests** to **Read and write**. Keep installation limited to your account. Create the app, record its App ID and install it only on the target repository.
3. Generate a private key. In the repository open **Settings → Environments → New environment**, name it **agent-merge** and restrict deployments to the exact default branch. Add the full PEM as the **environment secret** MERGE_APP_PRIVATE_KEY. Keep this key exclusive to the merge workflow.
4. In **Settings → Rules → Rulesets**, create an active branch ruleset targeting the default branch. Enable **Restrict updates**. Add only the installed GitHub App to the bypass list in **For pull requests only** mode. Remove all human bypasses and disable auto-merge.
5. Create a second active ruleset for the same branch with **no bypasses**. Require a pull request, at least one approval, dismissal of stale approvals, and restrict deletion and force pushes.

**Important:** This configuration restricts updates for the entire branch. The included app only merges PRs created by this pipeline. Plan a separate reviewed maintenance process before imposing this on a shared application repository. If your GitHub plan or account cannot configure these rules and environment restrictions, direct human merges remain possible. The Python check alone controls only /merge. Administrators able to change these settings must be trusted.

## 4. Verify and run

1. Open **Actions → Check Codex configuration → Run workflow** on the default branch. It checks API key presence, test configuration and App ID without spending API credits. It cannot validate billing, app installation, the environment key, branch rules or PR permissions.
2. Choose **Issues → New issue → Run issue**. Supply the requested change and acceptance criteria. Confirm the **run-issue** label was applied. Alternatively, apply the label to an existing open issue or comment `/run-issue` once. Use one trigger only. The human applying the label or commenting must have write access and becomes the runner.
3. Watch **Actions → Agent pipeline**. The branch is named agent/ISSUE/RUN. A successful issue comment links the PR. Closure means the implementation passed tests and a PR exists. It precedes review and merge.
4. Wait for a green run and a **PASS** comment. A different writer opens **Files changed → Review changes → Approve → Submit review** and then posts `/merge` as its own PR comment. The app squash-merges the exact reviewed commit on that person’s behalf.

### First issue example

**Title** Add a troubleshooting example for a failed test command

**Requested change** Add a short README example showing how to fix an npm test failure caused by missing dependencies.

**Acceptance criteria** Include npm ci, mention the lockfile, preserve existing instructions and leave all automation untouched.

### Two-account acceptance test

Use a disposable project. Alice starts the issue. Confirm Alice cannot use GitHub’s Merge button or /merge. Before approving, Bob must also be denied /merge. After Bob approves, Alice must still be denied. Bob then posts /merge and verifies the app merged the reviewed commit. A third writer cannot reuse Bob’s approval.

## 5. Recover from failures

| Symptom | Action |
| --- | --- |
| No build | Verify the workflow is on the default branch, the event is new, the issue is open and the sender has write access. Check the dispatch job. |
| Build or test failed | Check the failing job, API billing, runtime and TEST_COMMAND. Correct the issue and post a new /run-issue comment. |
| Branch exists but no PR | Check Actions PR permissions. Inspect any leftover branch before starting another run. |
| Review blocked or missing | Keep the PR unmerged. Reopen the issue, update its description with feedback, close the obsolete PR and start a new run. |
| Merge rejected | Check the requester’s latest approval, the current commit, closed issue, app permissions and environment. Changed commits, expired approval artifacts and Actions reruns require a fresh implementation run. |

PRs created with GITHUB_TOKEN may not start other workflows automatically. The required application tests run before publication. Pipeline tests use a temporary Git remote and simulated GitHub responses. In demoapp they are available by manual dispatch. For optional development checks use Python 3.11+ and `python3 -B -m unittest -v test_agent test_publish test_pipeline`, then run `actionlint`.

See the [official Codex GitHub Action](https://github.com/openai/codex-action) and [GitHub ruleset documentation](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets). Workflow action references are pinned to commit IDs. Review upstream changes before updating them.
