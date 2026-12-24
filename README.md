# Enterprise Security Lab

**Virtualized enterprise infrastructure, cybersecurity operations, and security automation.**

A simulated enterprise IT environment designed to demonstrate practical experience in system administration, identity management, endpoint security, centralized monitoring, and incident investigation.

This environment serves as the foundation for [Sentinel AI](https://github.com/davianc17/sentinel-ai), a companion full-stack application for local AI-assisted security investigations.

## Project Status

**Core lab implemented — December 2026**

| Metric | Result |
|---|---|
| Virtual machines | 4 |
| Active Directory employee accounts | 25 |
| Business departments | 4 |
| Monitored endpoints | 3 |
| Investigated security scenarios | 4 |
| Companion application | Sentinel AI v0.1.0 |

## Implemented Capabilities

- Isolated virtual enterprise network.
- Windows Server Active Directory Domain Services and DNS.
- Windows domain-joined workstation.
- Ubuntu Linux administration and SSH.
- Organizational units and departmental security groups.
- Automated employee provisioning using PowerShell.
- Centralized Group Policy security configurations.
- Departmental SMB and NTFS access controls.
- Wazuh centralized security monitoring.
- Windows and Linux endpoint event collection.
- File integrity monitoring.
- PowerShell script block event collection.
- Security alert investigation and false-positive assessment.
- Export of security findings for AI-assisted analysis.

## Infrastructure

| System | Operating System | Role |
|---|---|---|
| DC-01 | Windows Server 2025 | Domain controller, DNS, departmental file shares |
| WS-01 | Windows 11 Pro | Domain-joined employee workstation |
| LINUX-01 | Ubuntu Server | Linux endpoint and SSH administration |
| SIEM-01 | Ubuntu Server | Wazuh security monitoring |

**Active Directory domain:** corp.sentinel.test

**Virtual enterprise subnet:** 192.168.50.0/24

## Network Architecture

```mermaid
flowchart TD
    H[Physical Host - VMware Workstation]
    H --> N[Isolated CorpLab Network]
    N --> DC[DC-01 - Active Directory and DNS]
    N --> WS[WS-01 - Windows Workstation]
    N --> LX[LINUX-01 - Ubuntu Server]
    N --> SIEM[SIEM-01 - Wazuh]
    DC -->|Security Events| SIEM
    WS -->|Security Events| SIEM
    LX -->|Security Events| SIEM
    SIEM -->|Manual JSON Export| AI[Sentinel AI]
```

The SIEM server also uses a separate NAT interface for installation, updates, and dashboard access from the physical host.

## Technology Stack

| Category | Technologies |
|---|---|
| Virtualization | VMware Workstation Pro |
| Operating Systems | Windows Server 2025, Windows 11, Ubuntu Server |
| Identity Management | Active Directory, Group Policy |
| Networking | TCP/IP, DNS, SSH, SMB |
| Security Monitoring | Wazuh |
| Automation | PowerShell, Python |
| Companion Application | React, TypeScript, FastAPI, SQLite, Ollama |
| Version Control | Git, GitHub |

## Enterprise Identity and Access Management

The simulated organization contains 25 fictional employee accounts across four departments.

| Department | Employees |
|---|---:|
| IT | 5 |
| Human Resources | 4 |
| Finance | 6 |
| Operations | 10 |
| Total | 25 |

Employee accounts are provisioned through PowerShell automation and assigned to departmental organizational units and security groups.

Departmental file shares enforce group-based access through SMB permissions and NTFS access control lists.

A standard IT employee account was used to verify authorized access to the IT share and denied access to the other three departmental shares.

### Workstation Security Baseline

![Workstation Security Baseline](screenshots/day-03/workstation-security-baseline.png)

## Video Demonstration

Explore the enterprise infrastructure, centralized security monitoring, and companion Sentinel AI application in this project walkthrough.

[![Watch the Sentinel Project Demonstration](https://img.youtube.com/vi/to7COcyVQFg/maxresdefault.jpg)](https://www.youtube.com/watch?v=to7COcyVQFg)

[Watch the full demonstration on YouTube](https://www.youtube.com/watch?v=to7COcyVQFg)

## Security Operations

### Centralized Endpoint Monitoring

![Active Wazuh endpoints](screenshots/day-04/active-endpoints.png)

### Threat Hunting Dashboard

![Threat hunting baseline](screenshots/day-05/threat-hunting-baseline.png)

Additional visual evidence:

- [Day 4 Screenshots](screenshots/day-04/readme.md)
- [Day 5 Screenshots](screenshots/day-05/readme.md)


Wazuh provides centralized security visibility across the domain controller, Windows workstation, and Linux endpoint.

Four representative security findings were investigated within the controlled environment.

| Scenario | Detection Source | Assessment |
|---|---|---|
| Windows failed authentication | Windows Event 4625 | Controlled failed logon |
| Linux failed SSH authentication | Linux authentication logs | Controlled failed authentication |
| File integrity modification | Wazuh FIM | Controlled file modification |
| PowerShell script execution | Windows Event 4104 | Potential false positive involving password policy inspection |

The investigations emphasize evidence-based analysis, distinguishing security detections from confirmed malicious activity.

### Investigation Reports

- [001 - Windows Failed Authentication](investigations/001-windows-failed-authentication.md)
- [002 - Linux SSH Authentication Failure](investigations/002-linux-ssh-authentication.md)
- [003 - File Integrity Modification](investigations/003-file-integrity-modification.md)
- [004 - PowerShell Password Policy Inspection](investigations/004-powershell-policy-inspection.md)

## Companion Application — Sentinel AI

[Explore Sentinel AI](https://github.com/davianc17/sentinel-ai)

Sentinel AI processes exported Wazuh security findings through a FastAPI backend, React dashboard, SQLite database, and local Qwen3 8B inference using Ollama.

Capabilities include:

- Security alert ingestion and normalization.
- Duplicate detection.
- Security operations dashboard.
- AI-assisted investigation.
- MITRE ATT&CK context.
- Persistent investigation history.
- Markdown incident report export.
- Observed asset visibility.

The application operates locally and does not require a paid AI API.

## Documentation

### Infrastructure and Administration

- [Network Design](architecture/network-design.md)
- [Virtual Machine Deployment](documentation/vm-deployment.md)
- [Network Configuration](documentation/network-configuration.md)
- [Active Directory](documentation/active-directory.md)
- [Group Policy](documentation/group-policy.md)
- [Departmental Access Controls](documentation/access-controls.md)
- [Wazuh SIEM Deployment](documentation/siem-deployment.md)
- [Troubleshooting](documentation/troubleshooting.md)
- [Connectivity Testing](testing/connectivity-tests.md)

### Automation

- [Employee Provisioning Script](scripts/powershell/provision-employees.ps1)

### Development Logs

| Date | Milestone |
|---|---|
| [December 18](daily-logs/2026-12-18.md) | Infrastructure deployment |
| [December 19](daily-logs/2026-12-19.md) | Networking and connectivity |
| [December 22](daily-logs/2026-12-22.md) | Active Directory and Group Policy |
| [December 23](daily-logs/2026-12-23.md) | Departmental access controls and SIEM deployment |
| [December 24](daily-logs/2026-12-24.md) | Security investigations and Sentinel AI release |

## Project Roadmap

### Completed

- [x] Virtual infrastructure deployment
- [x] Isolated enterprise networking
- [x] Active Directory and DNS
- [x] Automated employee provisioning
- [x] Group Policy security baseline
- [x] Departmental access controls
- [x] Wazuh SIEM deployment
- [x] Windows and Linux endpoint monitoring
- [x] Controlled security investigations
- [x] Sentinel AI application implementation
- [x] Sentinel AI v0.1.0 publication

### Future Enhancements

- [ ] Dedicated enterprise firewall and routing infrastructure
- [ ] DHCP deployment
- [ ] Dedicated file server
- [ ] Permanent internal time synchronization
- [ ] Automated SIEM-to-application integration
- [ ] Expanded detection scenarios
- [ ] Additional automated security testing

## Security and Ethics

All security testing is conducted within a personally controlled virtual lab using fictional enterprise data.

Security findings are not treated as definitive evidence of compromise. AI-generated assessments require human verification.

The environment is intended for educational and portfolio purposes rather than production deployment.

## Author

**Davian Cabral**

Computer Science Honors Student — University of Rhode Island

[GitHub](https://github.com/davianc17) | [LinkedIn](https://www.linkedin.com/in/davian-cabral/)

## License

MIT License.
