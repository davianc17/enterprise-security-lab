# Evidence index

Originals and day indexes remain in `screenshots/`. Dates represent the reported capture day. Guest and host clocks differed in historical records. The reviewed tree was `bdcd49d`, which records repository provenance rather than capture time.

| Artifact | What can be read from it | Evidence limit |
|---|---|---|
| [Dec 19 SSH](../screenshots/day-02/successful-ssh-connection.webp) | Authenticated WS-01 session to LINUX-01, TCP 22, with hostname, identity and connection tuple | One session |
| [Dec 22 domain join](../screenshots/day-03/workstation-domain-join.png) | WS-01 domain membership and secure channel returned true | One workstation, point in time |
| [Dec 22 baseline](../screenshots/day-03/workstation-security-baseline.png) | Applied GPO, three enabled firewall profiles, logging enabled, Guest disabled, 600-second configured timeout | Settings capture. Interactive lock timing was outside the capture. |
| [Dec 22 auditing](../screenshots/day-03/workstation-audit-policy-verification.png) | Effective Logon, Account Lockout, Process Creation, User Account Management and Security Group Management audit settings | WS-01 scope |
| [Dec 23 agents](../screenshots/day-04/active-endpoints.png) | WS-01, DC-01 and LINUX-01 active, reported agent version 5.0.0 | Point-in-time enrollment view |
| [Dec 24 window](../screenshots/day-05/threat-hunting-baseline.png) | 1,244 findings in the selected 24-hour view, including 1,146 informational, 58 high and 40 medium | Dashboard count with clock caveat |
| [Dec 24 Windows list](../screenshots/day-05/failed-authentication-detection.png) and [details](../screenshots/day-05/authentication-event-investigation.png) | 4625, loopback source, failed outcome and incorrect-password substatus | Controlled lab context comes from case notes. |
| [Dec 24 Linux authentication](../screenshots/day-05/linux-authentication-detection.png) | LINUX-01 authentication and SSH findings | Correlate separate rows using a sanitized event record. |
| [Dec 24 FIM](../screenshots/day-05/file-integrity-detection.png) | Creation and modification findings under the lab test directory | Deletion is operator-reported. |

The [access-control notes](../documentation/access-controls.md) report four share outcomes from one IT identity. [Case 004](../investigations/004-powershell-policy-inspection.md) documents 4104 collection and a potential false positive. Originating process attribution remains open. [Day 05](../daily-logs/2026-12-24.md) records companion-app tests and baseline snapshots.

For new evidence, record the check ID, UTC time, role and host, commit, expected and actual outcome, and collection method. Publish reviewed excerpts with identifiers and sensitive event fields removed as needed. Preserve original artifacts and history.
