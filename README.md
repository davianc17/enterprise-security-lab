# Enterprise Security Lab

A four-VM VMware Workstation lab for enterprise identity, endpoint hardening, Windows and Linux telemetry, and security investigation.

| Host | CorpLab address | Role |
|---|---|---|
| DC-01 | 192.168.50.10 | Windows Server 2025, AD DS, DNS, departmental SMB |
| WS-01 | 192.168.50.20 | Windows 11 Pro domain workstation |
| LINUX-01 | 192.168.50.30 | Ubuntu Server, SSH, file integrity monitoring |
| SIEM-01 | 192.168.50.40 | Ubuntu Server, self-hosted Wazuh all-in-one, second NIC on VMware NAT |

CorpLab uses VMnet2 and static addressing. The AD domain is `corp.sentinel.test`. SIEM-01 receives telemetry from three agents. [Network topology](architecture/network-design.md) · [Telemetry flow](architecture/telemetry-flow.md)

## Rebuild, validate, investigate

| Task | Entry point |
|---|---|
| Rebuild on VMware | [Ordered deployment runbooks](documentation/deployment/README.md) |
| Check configuration and capture acceptance evidence | [Validation guide](scripts/validation/README.md) · [Operator acceptance](testing/acceptance/README.md) |
| Review enforcement and gaps | [Security controls](documentation/controls/README.md) |
| Read the investigations | [Windows logon](investigations/001-windows-failed-authentication.md) · [Linux SSH](investigations/002-linux-ssh-authentication.md) · [File integrity](investigations/003-file-integrity-modification.md) · [PowerShell triage](investigations/004-powershell-policy-inspection.md) |

## Evidence and results

- December 19, 2026 capture shows authenticated SSH from WS-01 to LINUX-01.
- December 22 captures show workstation domain membership, a healthy secure channel, and effective security policy settings.
- December 23 capture shows three active Wazuh agents. Four case reports document the findings investigated on December 24.

The captures are historical. Current lab health and a clean rebuild require an operator run. [Evidence index](evidence/README.md) · [Benchmarks and validation status](docs/benchmarks.md) · [Troubleshooting](documentation/troubleshooting.md)

## Development record

[Dec 18](daily-logs/2026-12-18.md) · [Dec 19](daily-logs/2026-12-19.md) · [Dec 22](daily-logs/2026-12-22.md) · [Dec 23](daily-logs/2026-12-23.md) · [Dec 24](daily-logs/2026-12-24.md)

The companion Sentinel AI application imports manually exported Wazuh findings for human-reviewed analysis. [Sentinel AI](https://github.com/davianc17/sentinel-ai) · [Video walkthrough](https://www.youtube.com/watch?v=to7COcyVQFg)

Davian Cabral · [MIT License](LICENSE)
