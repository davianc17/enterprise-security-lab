# Enterprise Security Lab workspace guide

## Session handoff

- Start with this file and [docs/handoff.md](docs/handoff.md), then check the actual Git status. Codex reads this file directly. Keep `CLAUDE.md` and `GEMINI.md` as single imports of this file.
- Refresh [docs/handoff.md](docs/handoff.md) after each milestone and before switching coding agents. Record the current commit, worktree changes, verification commands and results, remaining limitations, approval gates, and exact next steps.
- Keep project decisions and roadmap updates here. Record quantitative results in [docs/benchmarks.md](docs/benchmarks.md).
- The 2026-12-29 closeout leaves Milestones 1 and 2 and the cross-agent files unstaged in the local worktree. Offline verification completed. The next live acceptance run belongs to the owner, and Milestone 3 remains unopened pending approval.

## Scope and boundaries

- This repository is a reproducible infrastructure and cybersecurity engineering portfolio for a manually administered VMware Workstation lab. Documented deployment spans DC-01, WS-01, LINUX-01 and SIEM-01.
- Telemetry comes from self-hosted Wazuh all-in-one on SIEM-01. CorpLab uses VMnet2 and `192.168.50.0/24`. SIEM-01 uses `192.168.50.40` on CorpLab and a second NIC on VMware NAT. Sentinel AI receives operator-exported JSON today. The future Indexer connector contract is in [SIEM deployment](documentation/siem-deployment.md#future-read-only-connector).
- Work locally with source, documents, and mocked inputs. The owner alone runs checks and changes inside the VMs. Do not connect to VMware, guests, Active Directory, Wazuh or dashboard endpoints, request credentials, or alter live settings. Obtain explicit authorization before expanding this scope.
- Stop at read-only validation in this implementation. Leave configuration-changing automation, connector implementation and deployment workflows for separate approval. Do not commit or push without explicit authorization.

## Audit findings

- The local audit reviewed 37 reachable commits through `bdcd49d`, 23 tracked Markdown files and ten original images. The SSH capture shows authenticated WS-01 to LINUX-01 access. WS-01 captures show domain membership, a healthy secure channel, effective auditing and the applied workstation baseline. The Day 04 capture shows three active agents.
- Four cases are in the repository. Captures show Windows 4625, Linux SSH findings and FIM creation and modification. FIM deletion and 4104 collection are operator-reported. Case 004 originating process remains unresolved.
- The employee script contains 25 fictional inputs across four departments. Its prerequisite entities, shared temporary password, membership behavior and retry limitations require operator review. Four share outcomes were reported for one IT identity. The full ICMP retest, permanent time synchronization, SIEM forwarding behavior and clean rebuild remain pending.
- [Evidence index](evidence/README.md) describes what each capture substantiates. Describe screenshots as evidence at the time of capture and distinguish owner-reported checks, offline verification and current operator-run results.

## Development preferences

- Keep the README short and route readers to the canonical Mermaid diagrams, runbooks, controls, tests and evidence. Preserve dated logs, original images, case reports and Git history. Use relative links and keep original paths where practical.
- Use PowerShell 5.1-compatible Windows checks and Bash with Ubuntu guest tools for Linux. Validate expected role before running probes. Report expected and observed values with UTC time, and distinguish pass, fail, skipped and probe errors. Keep offline tests deterministic with mocks and synthetic fixtures.
- Use a least-privilege, findings-only Indexer identity for any future connector after operator verification. Keep TLS verification enabled. Omit secrets, private keys, enrollment material and raw telemetry from Git and benchmark reports.
- For a future approved configuration phase, preview managed changes, compare desired and current state, preserve unmanaged objects, handle partial failures, and verify that a second apply produces no unintended changes.

## Roadmap and progress

1. **Documentation and evidence complete.** Current topology and telemetry diagrams, ordered operator runbooks, controls, evidence and benchmark indexes are linked from the README.
2. **Read-only validation and offline tests complete.** Guest validators and mocked Windows and Linux checks are in the repository. Live acceptance is pending owner execution. See the [validation guide](scripts/validation/README.md) and [acceptance matrix](testing/acceptance/README.md).
3. **Pending approval.** Begin configuration automation with AD inventory and SMB/NTFS reconciliation, then guest settings, GPO and Wazuh agents. Add offline CI for lint, tests, links and diagram rendering. Keep lab execution with the operator.
4. **Pending operator validation.** Record a clean rebuild, expand detection cases, measure repeat runs and publish supported portfolio outcomes. Defer topology expansion until the baseline can be rebuilt and measured.

## Permanent benchmark requirements

- Maintain [docs/benchmarks.md](docs/benchmarks.md) as an append-only record of historical, offline-verified and operator-validated outcomes. Preserve earlier results, including original finding normalization 4/4 and synthetic normalization 4/4 in the Day 05 companion-app report.
- For each new run record UTC time, commit, versions and scope, procedure, expected and observed outcomes, units, sample count or denominator, and a sanitized evidence pointer. Include failures, skipped cases and caveats. Keep mocks and synthetic fixtures out of live pass counts.
- Track clean rebuild time, hands-on deployment time, effective authorization outcomes, endpoint telemetry coverage and detection latency. Validate clock sources and offsets before calculating latency. Tie resume metrics to evidence and record the acceptance run that supports each claim.
