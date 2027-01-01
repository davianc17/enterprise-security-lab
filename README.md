
# Enterprise Security Lab

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Virtual Machines](https://img.shields.io/badge/virtual%20machines-4-blue)
![Tests](https://img.shields.io/badge/tests-33%20passing-brightgreen)
![License](https://img.shields.io/badge/license-MIT-green)

A virtualized enterprise cybersecurity laboratory designed to develop practical experience in infrastructure administration, identity management, endpoint hardening, centralized security monitoring, controlled investigations, and automated configuration validation.

The laboratory serves as the supporting security infrastructure for [Sentinel AI](https://github.com/davianc17/sentinel-ai).

## Release Status

**Current version:** v1.0.0  
**Released:** December 31, 2026

[View Release](https://github.com/davianc17/enterprise-security-lab/releases/tag/v1.0.0) | [CI Results](https://github.com/davianc17/enterprise-security-lab/actions/runs/53054831918)

## Infrastructure Overview

| Host | Operating System | Responsibilities |
|---|---|---|
| DC-01 | Windows Server 2025 | Active Directory, DNS, Group Policy, departmental file shares |
| WS-01 | Windows 11 Pro | Domain workstation, endpoint policies, Windows telemetry |
| LINUX-01 | Ubuntu Server 24.04 LTS | Linux endpoint, SSH authentication, file integrity monitoring |
| SIEM-01 | Ubuntu Server | Wazuh manager, indexer, dashboard, centralized time synchronization |

The virtual environment uses an isolated corporate network with restricted management connectivity.

## Network Architecture

```mermaid
flowchart TD
    A[VMware Host] --> B[Isolated Corporate Network]
    B --> C[DC-01]
    B --> D[WS-01]
    B --> E[LINUX-01]
    B --> F[SIEM-01]
    C -->|Security Telemetry| F
    D -->|Security Telemetry| F
    E -->|Security Telemetry| F
    F -->|Read-Only Findings| G[Sentinel AI]
```

## Key Capabilities

### Identity and Access Management

- Active Directory Domain Services
- Internal DNS configuration
- Organizational units
- 25 simulated employee accounts
- Four departmental security groups
- Four departmental SMB file shares
- NTFS access controls
- PowerShell-based account provisioning

### Endpoint Security

- Domain-joined Windows workstation
- Group Policy security baseline
- Advanced Windows audit policies
- PowerShell script-block logging
- Windows Firewall configuration
- Linux firewall configuration
- SSH authentication monitoring

### Centralized Security Monitoring

- Self-hosted Wazuh SIEM
- Windows and Linux endpoint agents
- Authentication telemetry
- File integrity monitoring
- Security event collection
- Restricted SIEM service exposure
- Centralized time synchronization
- Controlled incident investigations

### Infrastructure Validation

- Machine-readable desired-state configuration
- PowerShell Windows state collection
- Bash Linux infrastructure validation
- Python desired-state reconciliation
- JSON Schema validation
- Configuration drift detection
- Malformed-input rejection
- Cross-platform automated regression testing

## Technology Stack

| Category | Technologies |
|---|---|
| Virtualization | VMware Workstation |
| Windows Infrastructure | Windows Server 2025, Windows 11 |
| Linux Infrastructure | Ubuntu Server 24.04 LTS |
| Identity | Active Directory, DNS, Group Policy |
| File Services | SMB, NTFS |
| Security Monitoring | Wazuh 5.0, OpenSearch |
| Network Security | Windows Firewall, UFW |
| Automation | PowerShell, Python, Bash |
| Validation | JSON Schema |
| Testing | Pester, Python unittest |
| Static Analysis | PSScriptAnalyzer, ShellCheck |
| CI | GitHub Actions |
| Architecture Documentation | Mermaid |

## Departmental Infrastructure

| Department | Simulated Accounts |
|---|---:|
| IT | 5 |
| Human Resources | 4 |
| Finance | 6 |
| Operations | 10 |
| **Total** | **25** |

Departmental security groups and file shares are configured around role-based access principles.

The validation procedures verify effective configuration and documented access controls.

## Verified Engineering Results

### Infrastructure

| Metric | Result |
|---|---:|
| Virtual machines | 4 |
| Departmental accounts | 25 |
| Departmental security groups | 4 |
| Departmental file shares | 4 |
| Managed Wazuh endpoints | 3 |

### Live Acceptance

| Metric | Result |
|---|---:|
| Live infrastructure checks passed | 41 |
| Live infrastructure checks failed | 0 |
| Manual-review skips | 8 |
| Domain controller desired-state reconciliation | 98/98 compliant |
| Workstation desired-state reconciliation | 12/12 compliant |
| Total managed configuration checks | 110/110 compliant |

### Automated Verification

| Metric | Result |
|---|---:|
| Pester automated tests | 11/11 passed |
| Python automated tests | 22/22 passed |
| Total automated tests | 33/33 passed |
| Negative audit CSV fixtures | 32 |
| Managed-section validation matrix | 23 sections |
| Hosted CI jobs | 2/2 passed |

The 41 live infrastructure checks are operator-reported acceptance results.

Final workstation reconciliation was independently reproduced using a fresh live snapshot and the audited collector.

The 110 desired-state checks apply to the documented managed configuration and do not establish comprehensive security compliance.

## Configuration Validation Architecture

```mermaid
flowchart LR
    A[Desired-State Manifest] --> D[Python Reconciliation]
    B[PowerShell Windows Collectors] --> D
    C[Bash Linux Validators] --> E[Linux Validation Results]
    D --> F[Configuration Drift Report]
    F --> G[Operator Review]
    E --> G
```

Validation identifies:

- Configuration drift
- Collection failures
- Missing managed records
- Invalid or contradictory observations
- Malformed infrastructure snapshots
- Unevaluated configuration state

The validators are designed to fail closed rather than incorrectly report incomplete infrastructure observations as compliant.

## Security Investigations

The laboratory includes documented controlled investigations covering:

1. Windows authentication events
2. Linux SSH authentication
3. File integrity monitoring
4. PowerShell activity triage

Each investigation records available evidence, observed behavior, analytical conclusions, and limitations.

Historical Case 004 retains an unresolved originating-process attribution limitation.

## Project Structure

```text
enterprise-security-lab/
├── architecture/         # Infrastructure diagrams
├── config/               # Desired-state configuration
├── daily-logs/            # Development records
├── docs/                 # Engineering documentation
├── documentation/        # Infrastructure documentation
├── evidence/             # Public-safe evidence references
├── investigations/      # Controlled security investigations
├── screenshots/         # Infrastructure screenshots
├── scripts/             # Provisioning and validation tools
├── testing/             # Automated verification
└── .github/workflows/   # Continuous integration
```

## Deployment and Verification

The laboratory is designed to be configured using the documented VMware deployment runbooks.

### Recommended Order

1. Configure the virtual network and virtual machines.
2. Deploy the Windows domain controller and DNS.
3. Configure organizational units, users, and security groups.
4. Join the Windows workstation to the domain.
5. Apply Group Policy and departmental access controls.
6. Configure Windows and Linux security auditing.
7. Deploy Wazuh and enroll the managed endpoints.
8. Configure network restrictions and centralized time synchronization.
9. Collect infrastructure observations.
10. Run desired-state reconciliation and operator acceptance checks.

Refer to the repository's existing deployment runbooks and validation scripts for the exact configuration and execution procedures.

## Automated Verification

The GitHub Actions workflows perform offline engineering verification without contacting the live laboratory.

Checks include:

- PowerShell and Bash static analysis
- Pester regression testing
- Python regression testing
- JSON Schema validation
- Markdown validation
- Evidence-reference validation
- Mermaid diagram rendering

[View Hosted CI Results](https://github.com/davianc17/enterprise-security-lab/actions/runs/53054831918)

## Documentation

- [Architecture](architecture/)
- [Desired-State Configuration](config/)
- [Engineering Documentation](docs/)
- [Infrastructure Documentation](documentation/)
- [Investigations](investigations/)
- [Validation Scripts](scripts/)
- [Automated Testing](testing/)
- [Development Records](daily-logs/)

## Sentinel AI Integration

The laboratory provides operational security telemetry to [Sentinel AI](https://github.com/davianc17/sentinel-ai), a companion AI-assisted security operations application.

Sentinel AI supports:

- Manual finding imports
- Bounded read-only Wazuh ingestion
- Persistent ingestion checkpoints
- Replay-safe deduplication
- Evidence-linked investigation workflows
- Synthetic authentication-event correlation
- Synthetic local AI assessment

Live Wazuh ingestion has been validated. Automated correlation and AI assessment remain restricted to synthetic scenarios.

## Security and Limitations

- This is an educational enterprise laboratory, not a production deployment.
- The 110 managed configuration checks are not a comprehensive security compliance assessment.
- Eight live acceptance checks require separate manual review.
- Domain account lockout auditing is enabled, but automatic account lockout enforcement is not configured in the desired-state baseline.
- WS-01 may require manual clock resynchronization after startup.
- Full disposable infrastructure rebuild verification remains pending.
- Historical investigation Case 004 contains unresolved originating-process attribution.
- Private credentials, raw operational telemetry, and infrastructure snapshots are excluded from public releases.

## Engineering Workflow

The laboratory was developed through a combination of hands-on infrastructure administration and AI-assisted engineering.

I directed architecture decisions, manually operated the virtual infrastructure, reviewed automated validation outcomes, and coordinated independent agent reviews and regression testing.

Engineering priorities included reproducibility, strict input validation, documented configuration boundaries, evidence integrity, and explicit treatment of incomplete observations.

## Project Status

The v1.0.0 infrastructure and automated validation milestone is complete.

Future work will focus on significant defects, justified hardening requirements, and specific learning objectives rather than unnecessary feature expansion.

## Author

**Davian Cabral**

Computer Science Honors Student | University of Rhode Island  
Cook-Cohen Scholar

[GitHub](https://github.com/davianc17) | [LinkedIn](https://www.linkedin.com/in/davian-cabral/)

## License

[MIT License](LICENSE)
