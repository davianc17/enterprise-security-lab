# Virtual Machine Deployment

> Historical build record. See the [current deployment runbook](deployment/01-platform.md) for the four-VM build order.

**Date:** December 18, 2026

## Virtual Hardware Configuration

| VM | vCPUs | RAM | Disk |
|---|---|---|---|
| DC-01 | 2 | 4 GB | 80 GB |
| WS-01 | 2 | 6 GB | 80 GB |
| LINUX-01 | 2 | 2 GB | 30 GB |

## DC-01

- Operating system: Windows Server 2025
- Edition: Standard Evaluation (Desktop Experience)
- Installation: ISO-based manual installation
- Network: VMnet2
- Status: Operating system installed

### Pending Configuration

- Operating system hostname
- Static IPv4 address
- VMware Tools
- Active Directory Domain Services
- DNS Server
- Baseline snapshot

## WS-01

- Operating system: Windows 11 Pro
- Installation: ISO-based manual installation
- Virtual TPM 2.0 configured
- Partial VM encryption configured
- Device name: WS-01
- Local administrator: labadmin
- Temporary NAT access for initial Windows setup

### Pending Configuration

- Restore isolated VMnet2 network connection
- Verify hostname and Windows edition
- Configure static IPv4 address
- Install VMware Tools
- Join enterprise domain
- Create baseline snapshot

## LINUX-01

- Operating system: Ubuntu Server 24.04.5 LTS
- Hostname: linux-01
- Administrator: labadmin
- Network interface: ens33
- Static IPv4 address: 192.168.50.30/24
- OpenSSH Server installed
- SSH socket active and listening on TCP port 22
- Virtual disk: 30 GB
- Root logical volume: 14 GB
- Boot partition: 2 GB

### Verification Commands

- lsb_release -a
- free -h
- df -h
- uptime
- systemctl status ssh
- systemctl status ssh.socket
- ip -br addr
- lsblk

### Pending Configuration

- Verify communication with other virtual machines
- Test remote SSH authentication
- Install system updates
- Verify baseline snapshot

## Deployment Summary

Three virtual machines were provisioned to establish
the initial enterprise infrastructure. Operating
system deployment and initial Linux configuration
were completed ahead of enterprise service deployment.
