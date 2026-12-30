# Enterprise Security Lab workspace guide

## Session handoff

- Start with this file and [docs/handoff.md](docs/handoff.md), then check the actual Git status. Codex reads this file directly. Keep `GEMINI.md` as a single import of this file.
- Refresh [docs/handoff.md](docs/handoff.md) after each milestone and before switching coding agents. Record the current commit, worktree changes, verification commands and results, remaining limitations, approval gates, and exact next steps.
- Keep project decisions and roadmap updates here. Record quantitative results in [docs/benchmarks.md](docs/benchmarks.md).
- The offline milestone includes CI, preview-only reconciliation, and an ordered acceptance runbook. See [benchmarks](docs/benchmarks.md) for local results and the [handoff](docs/handoff.md) for the release baseline and remaining operator work.

## Scope and boundaries

- This repository is a reproducible infrastructure and cybersecurity engineering portfolio for a manually administered VMware Workstation lab. Documented deployment spans DC-01, WS-01, LINUX-01 and SIEM-01.
- Telemetry comes from self-hosted Wazuh all-in-one on SIEM-01. CorpLab uses VMnet2 and `192.168.50.0/24`. SIEM-01 uses `192.168.50.40` on CorpLab and a second NIC on VMware NAT. Sentinel AI receives operator-exported JSON today. The future Indexer connector contract is in [SIEM deployment](documentation/siem-deployment.md#future-read-only-connector).
- Work locally with source, documents, and mocked inputs. The owner alone runs checks and changes inside the VMs. Do not connect to VMware, guests, Active Directory, Wazuh or dashboard endpoints, request credentials, or alter live settings. Obtain explicit authorization before expanding this scope.
- The lab owns infrastructure configuration, security controls, telemetry generation, validation, and reproducible deployment documentation. Sentinel AI owns connector implementation, ingestion, deduplication, event correlation, and AI analysis.
- Reconciliation is collection and comparison only. Configuration-changing automation and deployment workflows require separate approval. Do not commit or push without explicit authorization.

## Audit findings

- The local audit reviewed 37 reachable commits through `bdcd49d`, 23 tracked Markdown files and ten original images. The SSH capture shows authenticated WS-01 to LINUX-01 access. WS-01 captures show domain membership, a healthy secure channel, effective auditing and the applied workstation baseline. The Day 04 capture shows three active agents.
- Four cases are in the repository. Captures show Windows 4625, Linux SSH findings and FIM creation and modification. FIM deletion and 4104 collection are operator-reported. Case 004 originating process remains unresolved.
- The employee script contains 25 fictional inputs across four departments. Its prerequisite entities, shared temporary password, membership behavior and retry limitations require operator review. Four share outcomes were reported for one IT identity. The full ICMP retest, permanent time synchronization, SIEM forwarding behavior and clean rebuild remain pending.
- [Evidence index](evidence/README.md) describes what each capture substantiates. Describe screenshots as evidence at the time of capture and distinguish owner-reported checks, offline verification and current operator-run results.

## Development preferences

- Keep the README short and route readers to the canonical Mermaid diagrams, runbooks, controls, tests and evidence. Preserve dated logs, original images, case reports and Git history. Use relative links and keep original paths where practical.
- Use PowerShell 5.1-compatible Windows checks and Bash with Ubuntu guest tools for Linux. Validate expected role before running probes. Report expected and observed values with UTC time, and distinguish pass, fail, skipped and probe errors. Keep offline tests deterministic with mocks and synthetic fixtures.
- Document least-privilege Indexer access, verified TLS and fresh telemetry as operator prerequisites to Sentinel AI integration. Omit secrets, private keys, enrollment material and raw telemetry from Git and benchmark reports.
- Keep [desired state](config/lab-desired.v1.json), observed snapshots, deterministic comparison and evidence separate. Compare only the managed scope, distinguish configuration from effective access, and report failed or skipped observations explicitly. See [offline verification design](architecture/offline-verification.md).
- Keep hosted CI independent of the lab. Pin action SHAs and tool versions, and report a hosted result only after a workflow completes.
- For a future approved configuration phase, preview managed changes, compare desired and current state, preserve unmanaged objects, handle partial failures, and verify that a second apply produces no unintended changes.

## Roadmap and progress

1. **Documentation and evidence complete.** Current topology and telemetry diagrams, ordered operator runbooks, controls, evidence and benchmark indexes are linked from the README.
2. **Read-only validation and offline tests complete.** Guest validators and mocked Windows and Linux checks are in the repository. Live acceptance is pending owner execution. See the [validation guide](scripts/validation/README.md) and [acceptance matrix](testing/acceptance/README.md).
3. **Offline milestone complete.** Read-only AD, SMB, NTFS and workstation policy reconciliation, GitHub Actions checks, and the ordered operator acceptance runbook passed local verification. Check GitHub for the hosted workflow result separately.
4. **Pending operator validation.** Run network and identity gates, the effective access matrix, Wazuh delivery and Sentinel AI prerequisites. Record a clean rebuild and repeated reconciliation. Configuration-changing automation and topology expansion need separate approval.

## Permanent benchmark requirements

- Maintain [docs/benchmarks.md](docs/benchmarks.md) as an append-only record of historical, offline-verified and operator-validated outcomes. Preserve earlier results, including original finding normalization 4/4 and synthetic normalization 4/4 in the Day 05 companion-app report.
- For each new run record UTC time, commit, versions and scope, procedure, expected and observed outcomes, units, sample count or denominator, and a sanitized evidence pointer. Include failures, skipped cases and caveats. Keep mocks and synthetic fixtures out of live pass counts.
- Track clean rebuild time, hands-on deployment time, effective authorization outcomes, endpoint telemetry coverage and detection latency. Validate clock sources and offsets before calculating latency. Tie resume metrics to evidence and record the acceptance run that supports each claim.
