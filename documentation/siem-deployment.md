# Wazuh SIEM Deployment

## Overview

Wazuh 5.0.0 provides centralized security monitoring for the simulated enterprise environment.

## Server Configuration

| Property | Configuration |
|---|---|
| Hostname | SIEM-01 |
| Operating System | Ubuntu Server 24.04 LTS |
| CPU | 4 virtual CPUs |
| Memory | 8 GB |
| Virtual Disk | 50 GB |
| Enterprise IP | 192.168.50.40 |
| Deployment | All-in-one |

## Network Architecture

SIEM-01 uses two virtual network interfaces:

- NAT interface for installation, updates, and host dashboard access.
- Isolated CorpLab interface for endpoint communication.

The Wazuh dashboard is accessed through HTTPS from the physical host.

## Components

- Wazuh Manager.
- Wazuh Indexer.
- Wazuh Dashboard.
- Wazuh endpoint agents.

All three central services were verified as operational.

## Managed Endpoints

| Endpoint | IP Address | Platform |
|---|---|---|
| DC-01 | 192.168.50.10 | Windows Server |
| WS-01 | 192.168.50.20 | Windows 11 |
| LINUX-01 | 192.168.50.30 | Ubuntu Linux |

All three agents were verified as active following enrollment.

## Event Collection

The deployment collects security findings from:

- Windows security events.
- Linux authentication logs.
- File integrity monitoring.
- PowerShell script block events.
- Security configuration assessments.
- Vulnerability detection.

## Additional Detection Configuration

### Linux File Integrity Monitoring

Configured real-time monitoring of a dedicated test directory.

Validated detection of:

- File creation.
- File modification.
- File deletion.

### Windows PowerShell Monitoring

Enabled PowerShell script block logging through Group Policy.

Configured the Windows Wazuh agent to collect:

    Microsoft-Windows-PowerShell/Operational

Verified collection of Event ID 4104.

## Sentinel AI Integration

Representative Wazuh findings are manually exported as JSON and imported into Sentinel AI.

This architecture separates the security monitoring environment from the application development environment.

https://github.com/davianc17/sentinel-ai

## Security Considerations

- No public dashboard exposure or port forwarding.
- Administrator credentials excluded from documentation.
- Enrollment tokens excluded from version control.
- Original security telemetry retained privately.
- Findings require contextual investigation before classification.

## Limitations

- Resource-constrained educational deployment.
- Self-signed dashboard certificate.
- Manual finding export.
- Permanent internal time synchronization remains future work.
- Not intended as a production SIEM deployment.

## Visual Evidence

![Three active Wazuh endpoints](../screenshots/day-04/active-endpoints.png)

![Threat hunting baseline](../screenshots/day-05/threat-hunting-baseline.png)
