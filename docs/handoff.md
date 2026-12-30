# Coding agent handoff

Read [AGENTS.md](../AGENTS.md), then inspect Git before reusing this snapshot. [Benchmarks](benchmarks.md) is the quantitative record. [Evidence](../evidence/README.md) indexes original captures and their limits.

## Current state

- The offline milestone includes CI, preview-only reconciliation, the ordered acceptance runbook, and a refreshed README. The reconciliation collector and comparator contain no apply or remediation path.
- The Windows and Linux mocks, PowerShell and Bash lint, Markdown checks, local references, schema validation, and Mermaid rendering passed locally. Check the GitHub Actions run attached to the release commit for hosted results. Gemini's import resolved statically. Runtime verification is pending because the CLI was unavailable on PATH.
- The next unstarted work is owner-run acceptance. Configuration-changing automation remains outside the approved scope. The lab owns Indexer integration prerequisites; Sentinel AI owns connector behavior and tests.

## Git and recent changes

The offline release commit on `main` is **Add infrastructure reconciliation, offline CI, and acceptance testing**, based on `2abc68586780058a43d337590c98be742c7acf9f`. Use `git log -1 --format='%H %s' -- docs/handoff.md` to resolve this handoff revision and `git status --short --branch` to inspect the current worktree.

| Area | Changes |
|---|---|
| Workflow and tooling | `.github/workflows/offline.yml`, Markdown lint config, locked tooling and check scripts under `testing/offline/`, Node tooling ignore rule, Bash LF checkout rule |
| Desired and observed state | `config/lab-desired.v1.json` and schema, `scripts/validation/Get-LabState.ps1`, `scripts/validation/compare_lab_state.py`, lint fixes to the existing Windows and Bash validators, new Pester and Python tests |
| Operator material | Ordered acceptance runbook, record schema and synthetic example, architecture decisions, updated self-hosted SIEM prerequisites and validator guide |
| Session record | Canonical instructions, this handoff and append-only benchmark results. Unused agent loader removed. The Gemini import is unchanged. |

Historical evidence images, logs and case reports retain their existing paths and contents. Downloaded modules, wheels, browser output and Node installation files are local tooling.

## Verification and limitations

From the repository root, with the pinned dependencies in [the workflow](../.github/workflows/offline.yml):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testing/offline/test-powershell.ps1
$env:LAB_TEST_BASH = 'C:\Program Files\Git\bin\bash.exe'
& $env:LAB_TEST_BASH -n scripts/validation/test-lab-linux.sh
shellcheck scripts/validation/test-lab-linux.sh
python -m unittest discover -s testing/unit -p 'test_*.py' -v
& testing/offline/node_modules/.bin/markdownlint-cli2.cmd
python testing/offline/check_repository.py --schemas --render
git diff --check
```

The local run used Windows PowerShell 5.1, Git Bash, Python 3.12 and the installed Chromium-based Edge browser. The process-only PowerShell bypass was for the test shell. Configure the local browser with `PUPPETEER_EXECUTABLE_PATH`. Windows guest provider outputs, including actual audit policy and ACL representation, still need first-run validation. The config comparison covers scoped state. It cannot conclude effective access, agent delivery or actual isolation. See [design decisions](../architecture/offline-verification.md).

## Resume in this order

1. Confirm the checked-out revision and consult the [benchmark record](benchmarks.md). Review the hosted run for the milestone commit. Record its conclusion only after it completes. Future commits and pushes require explicit approval.
2. When Gemini CLI is available, open the repo and use `/memory show` to verify runtime context. Static `@./AGENTS.md` resolution already passed.
3. When the operator starts the lab, begin with network isolation, AD/DNS, secure channel and Group Policy. Confirm the intended ACL propagation baseline, then compare both Windows role snapshots and execute the departmental matrix from fresh standard-user sessions.
4. Verify time consistency, Wazuh services and agent freshness, controlled event delivery, then host-to-Indexer connectivity, TLS and scoped read access. Application integration work belongs in Sentinel AI.
5. Run a disposable clean rebuild and repeat reconciliation. Retain sanitized evidence and append measurements to [benchmarks](benchmarks.md). Refresh this handoff before changing agents or milestones.
