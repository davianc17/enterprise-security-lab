# Group Policy and Endpoint Security

## Overview

A centralized Group Policy Object (GPO) was configured to enforce a workstation security baseline and establish endpoint visibility for future security monitoring.

## GPO Configuration

- **Name:** Sentinel - Workstation Security Baseline
- **Target:** Workstations organizational unit
- **Managed endpoint:** WS-01
- **Policy source:** DC-01.corp.sentinel.test

## Advanced Audit Policies

| Policy | Configuration |
|---|---|
| Audit Logon | Success and Failure |
| Audit Account Lockout | Failure |
| Audit User Account Management | Success and Failure |
| Audit Security Group Management | Success and Failure |
| Audit Process Creation | Success |

These policies provide visibility into authentication attempts, account activity, group membership changes, and process execution.

## Additional Security Controls

| Control | Configuration |
|---|---|
| PowerShell Script Block Logging | Enabled |
| Guest Account | Disabled |
| Machine Inactivity Limit | 600 seconds |
| Domain Firewall | Enabled |
| Private Firewall | Enabled |
| Public Firewall | Enabled |
| Advanced Audit Policy Override | Enabled in GPO |

## Verification Commands

```powershell
gpresult /r /scope computer

auditpol /get /category:*
```
