# Security controls

| ID | Scope and documented enforcement | Evidence and next validation |
|---|---|---|
| NET-01 | VMnet2 static addresses with no CorpLab default gateway. SIEM-01 has a separate NAT NIC. | Verify host adapter and NAT settings in VMware. Check addresses, default routes, forwarding, and firewall scope from approved roles. |
| NET-02 | Windows firewalls enabled. Inbound ICMPv4 exception scoped to CorpLab. | WS-01 profile screenshot. Verify effective rule scope on both Windows nodes and repeat all six directional checks. |
| ID-01 | AD DS, AD-integrated DNS, departmental OUs and groups, standard employee identities. | WS-01 secure-channel capture. Validate directory and DNS health, membership counts, and privileged-group exclusions. |
| WIN-01 | Workstations OU policy enforces auditing, PowerShell logging, firewall profiles, Guest disablement and 600-second inactivity limit. | Applied policy and effective settings captured on WS-01. Validate settings again and separately observe interactive locking. |
| ACL-01 | Department groups receive SMB Change and NTFS Modify, with access-based enumeration and administrative access retained. | Four operator-reported IT results. Review current SMB and NTFS entries, then test 16 identity/share combinations. |
| SIEM-01 | Agents report to self-hosted Wazuh. Host dashboard uses HTTPS and a documented self-signed certificate. | Three active agents captured. Confirm service health, freshness, bindings and actual TLS trust from the intended client. |
| DET-01 | Windows Security, PowerShell Operational, Linux authentication and FIM are collected. | Four investigation reports. Capture sanitized deletion and 4104 records and correlate benign cases. |
| TIME-01 | Operator corrected an observed three-hour discrepancy. Permanent synchronization is open. | Capture the actual time source and measured offsets before publishing latency. |
| REC-01 | Operator reported four baseline VM snapshots. | Record snapshot metadata and demonstrate a restore in a disposable environment before claiming recoverability. |

Known constraints include a single DC that also hosts file shares, a single all-in-one Wazuh server, and manual finding export. Public documentation excludes credentials, enrollment secrets, certificates' private keys and raw telemetry. [Evidence](../../evidence/README.md) · [Acceptance procedures](../../testing/acceptance/README.md)
