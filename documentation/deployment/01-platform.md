# 01 — VMware and guest networking

| Guest | Media from build record | vCPU / RAM / disk |
|---|---|---|
| DC-01 | Windows Server 2025 Standard Evaluation, Desktop Experience | 2 / 4 GB / 80 GB |
| WS-01 | Windows 11 Pro | 2 / 6 GB / 80 GB |
| LINUX-01 | Ubuntu Server 24.04.5 LTS | 2 / 2 GB / 30 GB |
| SIEM-01 | Ubuntu Server 24.04 LTS, exact patch pending | 4 / 8 GB / 50 GB |

1. Verify hardware virtualization, VMware Workstation version, host resource headroom, and that `192.168.50.0/24` does not overlap host or VPN routes. Record exact guest image builds and package provenance.
2. In VMware, configure VMnet2 as host-only with DHCP disabled. Record whether the host virtual adapter is enabled. Keep VMnet8 as VMware NAT. Record adapter-to-network assignments and review NAT forwarding.
3. Install the four guests using vendor media. Configure WS-01 with virtual TPM and partial VM encryption according to the [build record](../vm-deployment.md). If Windows setup needs temporary NAT, restore WS-01 to VMnet2 after setup. Record Windows VMware Tools versions.
4. Use the [IP inventory](../../architecture/network-design.md) to configure static CorpLab addresses and no CorpLab gateway. Configure Windows DNS to point at DC-01 in preparation for AD. Identify Ubuntu NICs from their actual MAC addresses before editing Netplan. On SIEM-01 give only the NAT NIC a default route through DHCP and verify its effective DNS and routing. Verify forwarding and bridging against the intended isolation.
5. Install and verify OpenSSH on LINUX-01. Check the listener and account for socket activation. Keep Windows firewalls enabled. If using the historical ICMP rule, scope it to inbound ICMPv4 echo from `192.168.50.0/24`.
6. Capture guest addresses, routes, DNS settings and VMware assignments. Record all six original directional ICMP checks and a fresh WS-01 to LINUX-01 SSH result. Record a recovery point before domain creation.

See the historical [network configuration](../network-configuration.md), [connectivity record](../../testing/connectivity-tests.md), and [troubleshooting](../troubleshooting.md). The original connectivity record leaves the full post-remediation ICMP matrix open.
