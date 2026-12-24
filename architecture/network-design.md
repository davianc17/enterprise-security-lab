# Enterprise Network Architecture

## Overview

Four virtual machines hosted in VMware Workstation Pro provide a simulated enterprise environment.

## Logical Topology

    Physical Host
        |
        +-- VMnet8 (NAT)
        |       |
        |       +-- SIEM-01 (NAT interface)
        |
        +-- VMnet2 (Isolated CorpLab)
                |
                +-- DC-01    192.168.50.10
                +-- WS-01    192.168.50.20
                +-- LINUX-01 192.168.50.30
                +-- SIEM-01  192.168.50.40

Security telemetry flows from the three monitored endpoints to SIEM-01.

Representative findings are manually exported from Wazuh into Sentinel AI running on the physical host.

## Enterprise Network

| Property | Configuration |
|---|---|
| Virtual Network | VMnet2 |
| Network Name | CorpLab |
| Subnet | 192.168.50.0/24 |
| Subnet Mask | 255.255.255.0 |
| VMware DHCP | Disabled |
| Address Assignment | Static |
| Enterprise Default Gateway | None |
| Active Directory Domain | corp.sentinel.test |
| NetBIOS Domain | SENTINEL |

## Addressing

| System | Enterprise IP | Primary Role |
|---|---|---|
| DC-01 | 192.168.50.10 | Active Directory, DNS, file shares |
| WS-01 | 192.168.50.20 | Domain workstation |
| LINUX-01 | 192.168.50.30 | Linux endpoint |
| SIEM-01 | 192.168.50.40 | Wazuh SIEM |

## SIEM Connectivity

SIEM-01 uses two network interfaces:

- CorpLab interface with static address 192.168.50.40.
- VMware NAT interface with dynamically assigned address.

The NAT interface provides installation and update connectivity and allows dashboard access from the physical host.

Managed endpoints communicate with Wazuh through the CorpLab interface.

## Security Design

- Isolated enterprise virtual network.
- Static endpoint addressing.
- Centralized Active Directory authentication.
- Group Policy security enforcement.
- Departmental access controls.
- Centralized Windows and Linux monitoring.
- No public dashboard port forwarding.

## Validation

- Internal endpoint connectivity verified.
- SSH connectivity verified.
- Active Directory DNS resolution verified.
- Windows domain membership verified.
- Three Wazuh agents successfully enrolled.
- Security event collection validated.

## Limitations and Future Improvements

- Dedicated firewall and routing infrastructure not yet deployed.
- DHCP services not implemented.
- Permanent internal time synchronization requires additional configuration.
- SIEM network forwarding configuration requires further verification.
- Automated SIEM integration with Sentinel AI remains future work.
