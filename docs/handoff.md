# Coding agent handoff

Start in the repository root. Read [AGENTS.md](../AGENTS.md) for project decisions, work boundaries, and the roadmap. Use [benchmarks.md](benchmarks.md) for quantitative results and [the evidence index](../evidence/README.md) for historical artifacts. This handoff records worktree state and how to resume.

## Current milestone

- **Milestone 1 complete in the worktree.** Portfolio README, network and telemetry diagrams, evidence index, control matrix, and ordered deployment runbooks.
- **Milestone 2 complete offline.** Windows and Ubuntu read-only validators, mock tests, and an operator acceptance matrix. No guest runs or clean rebuild have been reported.
- **Cross-agent portability complete at the file level.** Codex reads `AGENTS.md`; Claude Code imports it with `@AGENTS.md`; Gemini CLI imports it with `@./AGENTS.md`. The import syntax was checked against official documentation. Claude Code and Gemini CLI were unavailable on the local PATH, so runtime loading was not tested. [Codex instructions](https://developers.openai.com/codex/guides/agents-md) · [Claude Code project memory](https://code.claude.com/docs/en/memory#share-one-file-with-other-coding-tools) · [Gemini CLI context files](https://geminicli.com/docs/cli/gemini-md/#modularize-context-with-imports)
- **Milestone 3 pending approval.** Configuration changes, connector code, and CI workflows are outside the completed scope.

## Git and recent files

Closeout snapshot on 2026-12-29: branch `main`, HEAD `bdcd49d2a00a094e58453f7926e6d590af7a2b5c`. The files below are local and unstaged: seven modified tracked files and eighteen untracked files. The index is empty. A checkout of HEAD alone excludes this work. Use the same working directory or an approved transfer of the full worktree when switching machines.

| State | Files |
|---|---|
| Modified tracked | `README.md`, `architecture/network-design.md`, `documentation/{group-policy,network-configuration,siem-deployment,vm-deployment}.md`, `screenshots/day-03/readme.md` |
| Untracked instructions and handoff | `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `docs/handoff.md` |
| Untracked architecture, evidence and metrics | `architecture/telemetry-flow.md`, `docs/benchmarks.md`, `documentation/controls/README.md`, `documentation/deployment/{README,01-platform,02-windows,03-wazuh}.md`, `evidence/README.md` |
| Untracked validators and tests | `scripts/validation/{README.md,Test-LabWindows.ps1,test-lab-linux.sh}`, `testing/acceptance/README.md`, `testing/unit/{Test-LabWindows.Tests.ps1,test_lab_linux.py}` |

Daily logs, investigation reports and original screenshot images match HEAD. The Day 03 index uses a local relative image link.

## Latest verification

Run from the root on the workstation. The execution-policy option applies to the test process only. On Linux, use the available Bash executable and `python3`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testing/unit/Test-LabWindows.Tests.ps1
$env:LAB_TEST_BASH = 'C:\Program Files\Git\bin\bash.exe'
& $env:LAB_TEST_BASH -n scripts/validation/test-lab-linux.sh
python testing/unit/test_lab_linux.py -v
git diff --check
git status --short --untracked-files=all
git diff --cached --name-only
git rev-parse HEAD
git hash-object docs/benchmarks.md
```

- Windows mocks passed. Bash syntax passed and all six Linux mocks passed. These checks used substitute commands and did not reach lab infrastructure.
- Git whitespace checks passed. The index was empty and HEAD matched the snapshot above.
- Both loader files are one-line imports resolved relative to the repository root. Markdown relative links and fence pairing were checked locally. The benchmark Git blob hash remained `5a777c9f2f25fcd98c91bb97b4aab952cc2f5c78`.
- At closeout, all tracked development and test commands had returned. No background development process was started. A Windows CIM process inventory was denied, so closeout relies on the completed command sessions. No new benchmark measurement was collected.
- Closeout reviewed the changed paths, added text in tracked diffs, and full contents of untracked files for common credential markers and raw telemetry or generated artifact patterns. No findings were flagged, and no unexpected paths or ignored files appeared. This review covered pending worktree changes.

## Suggested commits after approval

1. `feat(lab): document the rebuild and add offline-tested read-only validators` — Milestones 1 and 2, including the evidence and benchmark records. Keep them together so README links to validation and acceptance are present in the same commit.
2. `docs(agents): add shared project instructions and session handoff` — `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, and this handoff.

## Outstanding limitations and dependencies

- Windows GPO extraction recognizes English output. NTFS and audit inventories still require operator interpretation. The validators need PowerShell 5.1 and the applicable Windows modules, or Bash, Python 3, systemd, iproute2 and procps on Ubuntu. They do not establish the effective SMB access matrix or Wazuh delivery.
- Mermaid rendering still needs a renderer. Workstation and SIEM guest behavior, ICMP retest, effective share access, clock offsets, forwarding and agent freshness need owner-run acceptance.
- The existing employee provisioning script has a shared temporary password and assumes OUs/groups already exist. Reconciliation and safe replay are future work. Case 004 still lacks verified process attribution.
- The findings connector targets the self-hosted SIEM-01 Indexer. Central builds, route/binding, TLS trust, stream mappings and scoped read permissions remain unconfirmed. See the [connector checklist](../documentation/siem-deployment.md#future-read-only-connector). No credentials have been requested.
- The owner runs all live checks. Configuration-changing automation, connector implementation, and CI/deployment work need the next approved scope. Commits and pushes need explicit approval.

## Resume in this order

1. Open the same worktree, read [AGENTS.md](../AGENTS.md), and compare `git rev-parse HEAD` and `git status --short --untracked-files=all` with the snapshot. Keep inherited edits and untracked files.
2. Rerun the offline commands above as needed. When the CLIs are available, inspect Claude Code with `/context all` and Gemini CLI with `/memory show` from the repository root. Check Mermaid rendering when a renderer is available.
3. Review any owner-provided results against the [acceptance matrix](../testing/acceptance/README.md). Append sanitized results and evidence references to [benchmarks.md](benchmarks.md). Leave checks pending until evidence is available.
4. Once Milestone 3 is approved, start with AD inventory and previewable reconciliation for OUs, department groups and employees. Add mocked converge, no-change rerun and partial-failure cases before any owner-run apply. If connector work is approved separately, start with the mock-only components in the connector checklist.
5. Refresh this handoff after each milestone and before switching agents. Keep durable instructions in [AGENTS.md](../AGENTS.md) and measurements in [benchmarks.md](benchmarks.md).
