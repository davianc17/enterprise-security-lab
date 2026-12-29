# Enterprise Network Configuration

> Historical build record. See the [current deployment runbook](deployment/01-platform.md) for the four-VM design.

**Date:** December 19, 2026
**Phase:** Infrastructure and Networking

## Overview

Configured static IPv4 addressing across the three
foundational virtual machines to establish communication
within the simulated enterprise environment.

## Network Specifications

- Virtual network: VMnet2
- Network name: CorpLab
- Network type: Host-only
- Subnet: 192.168.50.0/24
- Subnet mask: 255.255.255.0
- DHCP: Disabled
- Default gateway: None
- Internet access: Restricted by design

## IP Address Allocation

| Hostname | IPv4 Address | Role |
|---|---|---|
| DC-01 | 192.168.50.10 | Future domain controller |
| WS-01 | 192.168.50.20 | Employee workstation |
| LINUX-01 | 192.168.50.30 | Linux server |
| SIEM-01 | 192.168.50.40 | Planned security monitoring |

## Windows Configuration

Configured static IPv4 addresses through the Windows
network adapter properties.

Both Windows machines use 192.168.50.10 as their
preferred DNS server in preparation for Active Directory
and DNS deployment.

DNS services have not yet been deployed.

## Linux Configuration

LINUX-01 uses a static IPv4 address of 192.168.50.30/24
on the ens33 network interface.

OpenSSH is configured using socket-based activation
and listens on TCP port 22.

## Firewall Configuration

Created a scoped inbound ICMPv4 firewall rule on both
Windows machines to permit diagnostic ping requests
from the enterprise subnet.

The Windows Defender Firewall remains enabled.

## Guest Integration

Installed VMware Tools on DC-01 and WS-01 to improve
guest operating system integration, display resolution,
and virtual hardware support.

Both Windows machines were restarted following
installation.

## Security Considerations

- Maintain isolation from the physical network.
- Restrict diagnostic traffic to the lab subnet.
- Avoid disabling host firewalls.
- Maintain separate administrative accounts.
- Preserve recovery snapshots before major changes.
