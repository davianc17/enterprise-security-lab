# Enterprise Network Architecture

**Version:** 0.1
**Date:** December 18, 2026
**Status:** Initial deployment

## Overview

The enterprise security lab simulates a small business
with 25 employees across four departments: IT, Human
Resources, Finance, and Operations.

The environment will serve as the infrastructure
foundation for the Sentinel AI project.

## Network Configuration

- Hypervisor: VMware Workstation Pro
- Virtual network: VMnet2
- Network name: CorpLab
- Network type: Isolated host-only network
- Subnet: 192.168.50.0/24
- Subnet mask: 255.255.255.0
- VMware DHCP: Disabled
- Proposed domain: corp.sentinel.test

## Infrastructure Inventory

| Hostname | Operating System | Assigned/Planned IP | Role |
|---|---|---|---|
| DC-01 | Windows Server 2025 | 192.168.50.10 | Active Directory and DNS |
| WS-01 | Windows 11 Pro | 192.168.50.20 | Employee workstation |
| LINUX-01 | Ubuntu Server 24.04.5 LTS | 192.168.50.30 | Linux enterprise services |
| SIEM-01 | Ubuntu Server | 192.168.50.40 | Wazuh SIEM |

## Security Considerations

- Isolate lab infrastructure from physical networks.
- Use static IP addresses for infrastructure.
- Enable temporary NAT access only when necessary.
- Maintain separate administrative and employee accounts.
- Use virtual TPM for Windows 11 security requirements.
- Maintain baseline snapshots for recovery.

## Future Expansion

- Active Directory Domain Services
- Centralized DNS and authentication
- Group Policy
- Network segmentation
- Virtual firewall
- Centralized security monitoring
- Incident response workflows
- Python security automation
- Sentinel AI integration
