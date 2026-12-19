# Enterprise Network Connectivity Tests

**Date:** December 19, 2026

## Objective

Validate communication between Windows and Linux
systems within the isolated enterprise network.

## Initial ICMP Testing

| Source | Destination | Packet Loss | Result |
|---|---|---|---|
| DC-01 | LINUX-01 | 0% | PASS |
| DC-01 | WS-01 | 100% | FAIL |
| WS-01 | DC-01 | 100% | FAIL |
| WS-01 | LINUX-01 | 0% | PASS |
| LINUX-01 | DC-01 | 100% | FAIL |
| LINUX-01 | WS-01 | 100% | FAIL |

## Root Cause Investigation

Both Windows machines could successfully communicate
with LINUX-01, indicating that the virtual network
and static IPv4 configuration were functioning.

Failed inbound ICMP requests to Windows machines
indicated Windows Firewall restrictions.

## Remediation

Created inbound ICMPv4 firewall rules restricted
to the 192.168.50.0/24 enterprise subnet.

## Post-Remediation Testing

Connectivity was retested following firewall
configuration and VMware Tools installation.

## SSH Connectivity Test

Source: WS-01 (192.168.50.20)
Destination: LINUX-01 (192.168.50.30)
Protocol: SSH
Transport: TCP
Destination port: 22

Connection command:

    ssh labadmin@192.168.50.30

Remote verification commands:

    hostname
    whoami
    uptime
    echo $SSH_CONNECTION

## Observed Results

Hostname: linux-01
Authenticated user: labadmin

SSH connection information:

    192.168.50.20 49673 192.168.50.30 22

## SSH Test Result

PASS

Successfully established an authenticated remote
administration session from a Windows workstation
to an Ubuntu server.

Remote command execution and connection information
confirmed successful cross-platform communication.

## Future Testing

- DNS resolution
- Active Directory authentication
- Domain joining
- Group Policy enforcement
- File server accessibility
- Security event forwarding
- SIEM agent connectivity


## Verification Evidence

![Successful SSH connection](../screenshots/day-02/successful-ssh-connection.webp)

Authenticated SSH session from WS-01 to LINUX-01,
demonstrating successful cross-platform communication
and remote command execution over TCP port 22.

