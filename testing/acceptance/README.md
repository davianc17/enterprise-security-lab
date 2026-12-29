# Operator-run acceptance

Run role checks from inside the intended guests using the [validation guide](../../scripts/validation/README.md). Keep the raw outputs private. Record a run ID, commit, timestamp, versions, VM role, command, expected result, observed result, status and sanitized evidence link. A skipped or inaccessible check is not a pass.

| Area | Procedure and acceptance |
|---|---|
| Network | Repeat the six directions in the historical connectivity matrix. Confirm expected CorpLab addresses, mask and lack of a CorpLab default route. Inspect SIEM-01 forwarding, VMware NAT and dashboard listener scope. |
| AD and policy | Review current LDAP SRV and AD service diagnostics, SYSVOL/NETLOGON, workstation secure channel, effective audit settings, GPO and policy values. Compare expected 5 IT, 4 HR, 6 Finance and 10 Operations identities and memberships. |
| Shares | From WS-01 use one standard identity per department in separate sessions. For each identity test its own share for read/write with a designated scratch file and the other three for denial. Record all 16 outcomes and check enumeration separately. Review both SMB and NTFS ACLs and remove created scratch files. |
| Wazuh | Confirm expected services and three recent active agents. Separately observe a controlled Windows failed logon, Linux SSH authentication, file creation/modification/deletion in the lab scratch directory, and a harmless PowerShell command on WS-01. Capture the matching findings and fields. Avoid lockout thresholds. |
| Time and recovery | Record clock sources, UTC timestamps and offsets before measuring event-to-finding lag. Validate recovery with a coordinated restore in a disposable environment. |

The guest scripts inspect configuration and status. The share writes and controlled telemetry events above are separate operator actions. Keep each historical run when publishing new results in [benchmarks](../../docs/benchmarks.md).
