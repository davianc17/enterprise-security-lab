# Benchmarks and evidence status

Use three statuses in new entries: **Historical** for dated captures or operator records, **Offline verified** for reproduced repository-only checks, and **Pending operator validation** for live measurements. Keep earlier measurements and append new runs with commit, environment, date/time in UTC, method, units, denominator, outcome and evidence location. Record failing and inconclusive runs. Store raw sensitive artifacts privately.

## Historical results

| Measurement | Result and scope | Evidence |
|---|---|---|
| Lab build | Four documented VMs. Three active Wazuh agents at capture time. | [Topology](../architecture/network-design.md) · [Agent capture](../screenshots/day-04/active-endpoints.png) |
| Identity inventory | 25 fictional inputs across four departments. Actual counts pending. | [Provisioning source](../scripts/powershell/provision-employees.ps1) |
| Initial ICMP | Two passes and four failures across six directions. Post-change matrix pending. | [Connectivity record](../testing/connectivity-tests.md) |
| Department shares | Four owner-reported checks using one IT identity, one authorized and three denied | [Access control](../documentation/access-controls.md) |
| Wazuh telemetry | 1,244 rule findings in the selected 24-hour capture, including 1,146 informational, 58 high and 40 medium | [Dashboard capture](../screenshots/day-05/threat-hunting-baseline.png) |
| Investigation output | Four written cases across Windows logon, Linux SSH, FIM and PowerShell policy inspection | [Evidence index](../evidence/README.md) |
| Sentinel AI normalization | Original findings 4/4 passed. Synthetic samples 4/4 passed. Historical companion-app results. | [Day 05 report](../daily-logs/2026-12-24.md#application-validation) |
| Other Sentinel AI checks | Historical frontend lint and build and Python compilation and dependency checks passed. Duplicate handling, persistence and export were manually verified. | [Day 05 report](../daily-logs/2026-12-24.md#application-validation) |

## Offline verification

The Milestone 1–2 working tree was tested locally against base commit `bdcd49d` on December 29, 2026. These results cover the files under review before commit.

| Check | Offline result |
|---|---|
| Windows PowerShell 5.1 | Mock suite passed for both roles, including address drift, denied GPO, resolver error, membership mismatch and wrong-host guard. |
| Bash and Python | Bash syntax check passed. Six mocked tests passed for both roles, including drift, service and probe errors, wrong-host guard and invalid arguments. Tested with Git Bash on the workstation. |
| Documentation | 34 Markdown files checked for fence pairing and 92 relative links checked, including local headings. Mermaid rendering remains pending. |
| Preservation | Git diff shows no changes to daily logs, investigation reports or original screenshot images. |

Live network access, execution inside the guests and Wazuh permissions remain pending.

### Approved offline follow-up

Local working-tree verification against base commit `2abc685` on 2026-12-30 UTC. Windows PowerShell 5.1, Git Bash, Python 3.12 and headless Edge ran on the workstation. Test sources and repeat commands are listed in the [handoff](handoff.md#verification-and-limitations).

| Measurement | Offline result |
|---|---|
| Windows lint and mocks | PSScriptAnalyzer 1.24.0 lint gate passed for 6 scripts. Pester 5.7.1 passed 5/5 cases, including the existing Windows mock suite. |
| Bash and Python | Bash syntax and ShellCheck 0.10.0 passed. Linux mocks passed 6/6 and reconciliation tests passed 9/9. |
| Documentation and evidence | Markdown lint passed for 37 files. Checked 127 local references, rendered 2/2 Mermaid diagrams, and validated 2/2 JSON schema examples. |
| Instructions and workflow | Gemini import resolved statically. Gemini runtime verification was skipped because the CLI was unavailable on PATH. YAML structure, read-only permission, checkout persistence and action SHA checks passed locally. Hosted CI has not run. |

No operator checks were run in this follow-up. A matching configured ACL is not an effective access result.

### Publication verification

The final worktree against `2abc685` passed local release checks. PowerShell lint covered six scripts and Pester passed 5/5. Bash syntax and ShellCheck passed, and Python suites passed 15/15. Markdown lint passed for 37 files, 135 relative links and evidence references resolved, both Mermaid diagrams rendered, and both JSON schema checks passed. Gemini import resolution was verified statically. This run included no guest execution.

### Validation defect fixes

Local offline working-tree verification against base commit `1aeb9f4` on 2026-12-30 UTC (uncommitted). Covers fixes for live DC-01 and WS-01 validation defects: `auditpol /r` 6- and 7-column CSV parsing with GUID matching and strict rejection of ambiguous/unrecognized rows, sanitized `COLLECTION_ERROR` diagnostics, DC-01 loopback DNS (`127.0.0.1`) acceptance, and invalid adapter `ERROR` classification.

| Measurement | Offline result |
|---|---|
| Windows PowerShell 5.1 syntax and mocks | AST parser passed 4/4 modified `.ps1` files. `Test-LabWindows.Tests.ps1` passed, including DC-01 loopback DNS, WS-01 loopback rejection, empty DNS `FAIL`, and invalid/missing adapter `ERROR`. All `Get-LabState.ps1` auditpol (6-col, 7-col, 8 negative cases, exit nonzero) and DC-01 sanitized exception assertions passed directly in PowerShell 5.1. |
| Python unit suites | `python -m unittest discover -s testing/unit -p 'test_*.py' -v` passed 16/16 (6/6 Linux mocks via Git Bash + 10/10 reconciliation tests including sanitized diagnostic allowlisting). |
| Tooling caveats | `Pester 5.7.1` and `PSScriptAnalyzer 1.24.0` were not installed on this workstation's `PSModulePath` (only `Pester 3.4.0` was present), so `testing/offline/test-powershell.ps1` could not run. Git Bash required unsandboxed execution due to an MSYS `NtCreateDirectoryObject` restriction. No live guest retest has been recorded yet for these fixes. |

### Release candidate offline verification

Local offline working-tree verification against base commit `1aeb9f4` on 2026-12-31 UTC (uncommitted). Includes the tightened `ConvertFrom-LabAuditCsv` rule rejecting non-empty unrecognized `Inclusion` values even when the numeric `Value` column is valid (`0`–`3`), plus three new negative Pester regression cases. Dependencies were installed into isolated temporary directories (`Pester 5.7.1`, `PSScriptAnalyzer 1.24.0`, and `testing/offline/requirements.txt` in Python 3.12.10; existing `testing/offline/node_modules` reused with Node `v26.15.1` and local Google Chrome).

| Measurement | Offline result |
|---|---|
| PowerShell lint, AST and mocks | AST parser passed 6/6 repo `.ps1` files. `PSScriptAnalyzer 1.24.0` passed 6/6 scripts. `Pester 5.7.1` passed 8/8 cases (including 6-col, 7-col, and 11 negative `auditpol` CSV cases). |
| Bash and Python | `bash -n` and `ShellCheck 0.10.0` passed on `scripts/validation/test-lab-linux.sh`. Python unit suites passed 16/16 (6/6 Linux mocks via Git Bash + 10/10 reconciliation tests). |
| Documentation, schemas and diagrams | `markdownlint-cli2` passed 37 files (0 errors). Checked 134 local references, rendered and validated 2/2 Mermaid SVGs, validated 2/2 JSON schemas, and confirmed static Gemini import resolution. |
| Git hygiene | `git diff --check` passed. Same 9 modified files, 0 untracked files. Hosted CI remains pending commit/push. |

## Operator-validated baseline (2026-12-31)

Live read-only validation executed by the lab owner on December 31, 2026 against the release-candidate validation scripts (uncommitted working tree on base commit `1aeb9f4`). Distinct from historical acceptance captures above (which retain earlier departmental access tests, authentication telemetry, FIM, PowerShell logging, and Sentinel AI ingestion/replay results).

| Host | Validator result | Exit | Key verified baseline and cleanup observations |
|---|---|---|---|
| DC-01 | 15 PASS, 0 FAIL, 5 SKIP | 0 | 25 departmental accounts, 4 departmental shares, expected direct membership; DNS loopback accepted; AD, DNS, Netlogon, SYSVOL, NETLOGON and Wazuh agent operational; `test-user-a`, `test-user-b` and `Testing` OU absent; `Domain Admins` contains only `Administrator`; time synced through SIEM-01 (stratum 4). |
| WS-01 | 10 PASS, 0 FAIL, 2 SKIP | 0 | Healthy secure channel, expected GPO and effective audit settings; all 3 transferred file hashes matched; process-scoped `RemoteSigned` used; temporary RDP group membership and firewall rule absent; RDP disabled and `TermService` stopped; initially unsynchronized after startup, `w32tm /resync /rediscover` restored sync through DC-01 (stratum 5) without persistent changes. |
| LINUX-01 | 6 PASS, 0 FAIL, 0 SKIP | 0 | CorpLab `ens33`, no IPv4 or IPv6 default route; Wazuh agent and SSH socket active; `sentinel-test` account and home directory absent; `systemd-timesyncd` synced through `192.168.50.40` (offset `-7.424 ms`). |
| SIEM-01 | 10 PASS, 0 FAIL, 1 SKIP | 0 | CorpLab `ens37`, NAT `ens33`, default route exclusively via VMnet8; IPv4/IPv6 forwarding disabled; `bridge link` empty; UFW active (incoming deny, outgoing allow, routed disabled); CorpLab allows TCP 22, 443, 1514, 1515, 1517 and UDP 123; NAT allows TCP 22 and 443 only from host `192.168.61.1`; Wazuh manager, indexer and dashboard active; API 55000 and indexer 9200 loopback-only; dashboard 443 firewall-restricted; Chrony synced (stratum 3, ~`0.146 ms` slow of NTP). |
| **Total** | **41 PASS, 0 FAIL, 8 manual-review SKIP** | **0 (all 4)** | Raw snapshots kept privately outside Git. |

### Read-only desired-state reconciliation (2026-12-31)

Host-side comparator (`scripts/validation/compare_lab_state.py`) executed read-only against `config/lab-desired.v1.json` and the operator's private snapshots at `%TEMP%\dc-state.json` and `%TEMP%\ws-state.json`:

| Role | Exit | Total records | Result breakdown |
|---|---|---|---|
| DC-01 | 0 | 98 | 98 `COMPLIANT`, 0 drift, 0 `COLLECTION_ERROR`, 0 `NOT_EVALUATED` (`ous`: 7, `groups`: 4, `users`: 25, `shares`: 4, `direct:*`: 25, `recursive:*`: 25, `smb:*`: 4, `ntfs:*`: 4). |
| WS-01 | 0 | 12 | 12 `COMPLIANT`, 0 drift, 0 `COLLECTION_ERROR`, 0 `NOT_EVALUATED` (`security:firewall`: 3, `security:policy`: 4, `security:audit`: 5). |

Linux validator integrity check: `scripts/validation/test-lab-linux.sh` SHA-256 verified locally as `d99426fdca94073b50619cdac1273e8050a6e6468d2bbf1c68d10321ac7625f5`, matching both LINUX-01 and SIEM-01.

### Baseline limitations and notes (2026-12-31)

- **Account lockout threshold (`0`):** Observed domain `LockoutThreshold` on DC-01 is `0` (lockout disabled). The repository's desired-state manifest and [Group Policy baseline](../documentation/group-policy.md) require `Audit Account Lockout: Failure` (`audit-account-lockout: 2`) but do not specify a numeric lockout threshold. This is not a drift violation against `lab-desired.v1.json`, but represents a known hardening limitation (auditing is enabled without automatic account lockout enforcement).
- **WS-01 startup time sync:** WS-01 started unsynchronized and required `w32tm /resync /rediscover` to restore sync via DC-01 (stratum 5); no persistent configuration change was made.
- **Unresolved historical items:** Case 004 originating process remains unconfirmed; clean disposable rebuild repeatability and hosted GitHub Actions execution for the uncommitted changes remain pending.

### Codex audit remediation offline verification (2026-12-31)

Follow-up remediation against base commit `1aeb9f4` addressing all three independent Codex audit blockers (`ConvertFrom-LabAuditCsv` strict RFC 4180 parsing, fail-closed `compare_lab_state.py` validation, and explicit diagnostic allowlists with native stderr suppression).

| Measurement | Offline result |
|---|---|
| PowerShell lint and mocks | `PSScriptAnalyzer 1.24.0` passed 6/6 scripts. `Pester 5.7.1` passed **10/10** cases (including 6-col, 7-col, blank separator/quoted fields, native stderr suppression, and 21 negative `auditpol` CSV cases). |
| Bash and Python | `bash -n` and `ShellCheck 0.10.0` passed. Python unit suites passed **18/18** (6/6 Linux mocks via Git Bash + 12/12 reconciliation tests covering duplicate JSON keys, empty/missing required sections, role collision, and token-shaped diagnostic stripping). |
| Docs, schemas and diagrams | `markdownlint-cli2` passed 37 files (0 errors). Checked 134 local references, rendered 2/2 Mermaid SVGs, validated 2/2 JSON schemas, static Gemini import passed. |
| Snapshot re-verification | Read-only host reconciliation rerun against existing private `%TEMP%\dc-state.json` (**98/98 `COMPLIANT`**, exit `0`) and `%TEMP%\ws-state.json` (**12/12 `COMPLIANT`**, exit `0`) passed unchanged. |

### Targeted validation contract verification (2026-12-31)

Local working tree against `1aeb9f4`, verified around 23:13 UTC on 2026-12-31. Used Windows PowerShell 5.1, Python 3.12.10 with the pinned requirements, Git Bash, the locked documentation packages, and local Chrome with Node 26.15.1. Hosted CI uses Node 22.15.0. Commands are listed in the [validation guide](../scripts/validation/README.md#offline-tests). Raw snapshots and provider output were kept private.

| Measurement | Result |
|---|---|
| PowerShell | AST and PSScriptAnalyzer 1.24.0 passed on six scripts. Pester 5.7.1 passed 11/11, including 32 negative CSV fixtures, valid six- and seven-column reports, exact diagnostic tokens, and a native failure with both output streams. |
| Bash and Python | Bash syntax and ShellCheck 0.10.0 passed. Python passed 22/22, including six Linux mocks and 16 reconciliation tests. The matrix checks all 23 managed sections for missing, malformed or duplicate data and covers invalid value domains, incomplete managed sets, conflicting packet status, and valid empty membership. |
| Documentation and repository checks | Markdown lint passed 37 files with zero errors and 137 local references resolved. Both Mermaid diagrams rendered, both JSON schemas validated, the static Gemini import resolved, and `git diff --check` passed. Historical evidence, the desired-state manifest and schema, and the Linux validator matched `HEAD`. |
| Saved snapshot reconciliation | DC-01 returned 98/98 compliant and WS-01 returned 12/12 compliant, both exit 0, with zero drift, collection errors, or skipped sections. |

The initial offline run found one legacy fixture that used a Boolean for an integer policy setting. The fixture now models valid integer drift, and the matrix separately rejects an invalid Boolean. The final run passed.

### Final independent audit and fresh WS-01 recollection (2026-12-31)

Independent final release audit of the uncommitted candidate against `1aeb9f4` returned **`READY WITH NON-BLOCKING LIMITATIONS`** (zero Critical/High/Medium blockers). Independently reproduced in that audit: AST and `PSScriptAnalyzer 1.24.0` (6/6), `Pester 5.7.1` (11/11, 32 negative CSV fixtures), `ShellCheck 0.10.0` and `bash -n`, Python `unittest` (22/22 across 23 managed sections), exact case-sensitive allowlist parity (`ALLOWED_ERROR_CODES` 20/20, `ALLOWED_EXCEPTION_TYPES` 14/14, `ALLOWED_SUBCATEGORIES` 5/5), `markdownlint-cli2` (37 files, 0 errors), 137 local references, 2/2 Mermaid SVGs, 2/2 JSON schemas, static Gemini import, and saved DC-01 snapshot (`98/98 COMPLIANT`, exit `0`).

Fresh WS-01 recollection using the final audited collector was completed by the operator on 2026-12-31 and reconciled read-only on the host with the hardened comparator (pinned Python 3.12.10 environment):

| Verification item | Provenance | Result |
|---|---|---|
| Collector SHA-256 (`Get-LabState.ps1`) | Operator-confirmed (guest) / independently verified (host) | `4993046E4CF5F138B58FE919D13650C0C1F41E173FE573065B72390719A347E0` (exact match) |
| WS-01 clock sync | Operator-reported | Started unsynchronized; `w32tm /resync /rediscover` restored sync via `DC-01.corp.sentinel.test` (stratum 5, leap indicator 0) |
| Snapshot metadata (`%TEMP%\ws-state-final.json`) | Independently verified (host, raw kept private) | `schemaVersion: 1`, `role: WS-01`, `scope: corp.sentinel.test`, UTF-8 without BOM, 4,602 bytes, file mtime `2026-12-31T23:19:31Z` (schema v1 has no embedded timestamp) |
| Required collection sections | Independently verified | `security:audit` (`ok`, 5), `security:firewall` (`ok`, 3), `security:policy` (`ok`, 4) |
| Comparator outcome | Independently verified | Exit **`0`**, **`12/12 COMPLIANT`**, 0 drift, 0 `COLLECTION_ERROR`, 0 `NOT_EVALUATED` |

The fresh WS-01 recollection gate is now closed. Hosted GitHub Actions (`offline.yml`) remains the only pending technical gate after owner-approved commit and push.

## Pending operator measurements

| Acceptance item | Measurement to retain |
|---|---|
| Clean rebuild | Elapsed and hands-on minutes, versions, blockers, manual steps and successful stages out of total |
| Network and identity | Six directional ICMP outcomes, designated permitted service flows, unexpected routes/listeners, expected versus observed identity counts |
| Share access | 16 identity/share outcomes, four allowed and twelve denied expected, plus enumeration and ACL review |
| Telemetry | Agents reporting out of three, event-source successes out of tests run, measured clock offsets, event-to-finding latency samples |
| Recovery | Recovery time and verified state after an operator restore in a disposable lab |
| Future configuration replay | Managed changes on first run and second run, plus retry outcome after a partial failure |

## Resume candidates

- Built a four-VM VMware security lab with Active Directory and Wazuh, captured three active Windows and Linux agents, and authored four investigations.
- Wrote a PowerShell provisioning workflow for 25 fictional employee identities across four departments and documented four departmental access checks using a standard account.
- After operator validation, report actual clean rebuild time, authorization coverage, and telemetry latency with their denominators. Retain the corresponding run records.
