# Active Directory Infrastructure

## Overview

The Sentinel enterprise lab uses Active Directory Domain Services (AD DS) to simulate centralized identity management, authentication, and administrative control within an enterprise environment.

## Domain Configuration

| Property | Configuration |
|---|---|
| Domain Controller | DC-01 |
| Operating System | Windows Server 2025 Standard Evaluation |
| Domain | corp.sentinel.test |
| NetBIOS Name | SENTINEL |
| IP Address | 192.168.50.10 |
| Domain Functional Level | Windows Server 2025 |
| DNS | Active Directory-integrated DNS |
| Domain Workstation | WS-01 |

## Organizational Structure

```text
corp.sentinel.test
└── Sentinel
    ├── IT
    ├── HR
    ├── Finance
    ├── Operations
    ├── Workstations
    └── Service Accounts
```

## Security Groups

| Group | Purpose |
|---|---|
| SG-IT | IT department access |
| SG-HR | Human resources access |
| SG-Finance | Financial resources access |
| SG-Operations | Operational resources access |

## Employee Provisioning

A PowerShell-based provisioning workflow was developed to automate the creation of 25 fictional employee identities, assign departmental attributes, and manage security group membership.

Employee accounts are configured as standard domain users rather than administrators.

## Validation

- Active Directory services operational.
- DNS host and LDAP service records successfully resolved.
- SYSVOL and NETLOGON shares verified.
- Domain controller advertising tests passed.
- Basic DNS diagnostic tests passed.
- WS-01 successfully joined the domain.
- Centralized Group Policy successfully applied.

## Next Steps

- Verify final employee and group membership counts.
- Implement departmental file shares.
- Validate role-based access control.
- Integrate endpoint activity with centralized security monitoring.
