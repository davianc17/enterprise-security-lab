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
