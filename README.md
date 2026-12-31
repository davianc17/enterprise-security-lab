# Enterprise Security Lab

A four-VM VMware Workstation lab for enterprise identity, endpoint hardening, Windows and Linux telemetry, and security investigation.

| Host | CorpLab address | Role |
|---|---|---|
| DC-01 | 192.168.50.10 | Windows Server 2025, AD DS, DNS, departmental SMB |
| WS-01 | 192.168.50.20 | Windows 11 Pro domain workstation |
| LINUX-01 | 192.168.50.30 | Ubuntu Server, SSH, file integrity monitoring |
| SIEM-01 | 192.168.50.40 | Ubuntu Server, self-hosted Wazuh all-in-one, second NIC on VMware NAT |

CorpLab uses a host-only VMnet2 segment with static addressing. SIEM-01 also has a VMware NAT interface. [Network topology](architecture/network-design.md) · [Telemetry flow](architecture/telemetry-flow.md)

## Infrastructure and security

- DC-01 hosts AD DS and DNS for `corp.sentinel.test`. WS-01 joins the domain and receives a workstation Group Policy baseline for firewall, auditing, and PowerShell logging. [Active Directory](documentation/active-directory.md) · [Group Policy](documentation/group-policy.md)
- Departmental SMB shares combine security group membership, share permissions, and NTFS ACLs. The acceptance runbook tests effective access using standard-user sessions. [Access controls](documentation/access-controls.md)
- Self-hosted Wazuh collects Windows and Linux telemetry. Four investigations document Windows logon, Linux SSH, file integrity monitoring, and PowerShell triage. [SIEM deployment](documentation/siem-deployment.md)

## Rebuild, validate, investigate

| Task | Entry point |
|---|---|
| Rebuild on VMware | [Ordered deployment runbooks](documentation/deployment/README.md) cover platform setup, identity, hardening, and Wazuh. |
| Inspect infrastructure | [Read-only validators](scripts/validation/README.md) collect Windows and Ubuntu health and configuration observations. |
| Report configuration drift | A [versioned desired-state manifest](config/lab-desired.v1.json) and read-only Windows snapshots feed a deterministic comparison that reports discrepancies and coverage gaps. [Reconciliation design](architecture/offline-verification.md) |
| Run automated checks | [GitHub Actions](.github/workflows/offline.yml) runs PowerShell and Bash lint, mock tests, Markdown and evidence reference checks, JSON schema validation, and Mermaid rendering without contacting the lab. |
| Verify live behavior | [Ordered operator acceptance](testing/acceptance/README.md) covers isolation, domain services, the 16-case departmental access matrix, telemetry delivery, Indexer access, and a clean rebuild. |
| Review enforcement and gaps | [Security controls](documentation/controls/README.md) |
| Read the investigations | [Windows logon](investigations/001-windows-failed-authentication.md) · [Linux SSH](investigations/002-linux-ssh-authentication.md) · [File integrity](investigations/003-file-integrity-modification.md) · [PowerShell triage](investigations/004-powershell-policy-inspection.md) |

## Evidence and results

- **Historical evidence:** Captures show authenticated SSH, workstation domain membership, a healthy secure channel, effective policy settings, and three active Wazuh agents. The case reports record four investigations and their evidence limits.
- **Verified offline:** PowerShell and Bash lint, 11 Pester cases, 22 Python tests, Markdown and evidence reference validation, JSON schema checks, and both Mermaid renders passed locally.
- **Live baseline validated (Dec 31, 2026):** All four read-only validators exited `0` (41 PASS, 0 FAIL, 8 manual-review SKIP). Host-side desired-state reconciliation exited `0` with 98/98 `COMPLIANT` on DC-01 and 12/12 `COMPLIANT` on WS-01. Disposable clean rebuild repeatability, hosted CI on the release candidate, and hardening items such as domain lockout threshold (`0` observed) remain documented limitations.

[Evidence index](evidence/README.md) · [Benchmarks and validation status](docs/benchmarks.md) · [Troubleshooting](documentation/troubleshooting.md)

## Development record

[Dec 18](daily-logs/2026-12-18.md) · [Dec 19](daily-logs/2026-12-19.md) · [Dec 22](daily-logs/2026-12-22.md) · [Dec 23](daily-logs/2026-12-23.md) · [Dec 24](daily-logs/2026-12-24.md)

The companion Sentinel AI application imports manually exported Wazuh findings for human-reviewed analysis. [Sentinel AI](https://github.com/davianc17/sentinel-ai) · [Video walkthrough](https://www.youtube.com/watch?v=to7COcyVQFg)

Davian Cabral · [MIT License](LICENSE)
