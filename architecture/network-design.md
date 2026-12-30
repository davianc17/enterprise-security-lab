# Network topology

This is the documented VMware topology. Live bindings, firewall state, host adapter access, and forwarding require operator verification.

```mermaid
flowchart LR
    subgraph CorpLab["VMnet2 · CorpLab · 192.168.50.0/24"]
        DC["DC-01 · .10 · AD DS, DNS, SMB"]
        WS["WS-01 · .20 · Windows workstation"]
        LX["LINUX-01 · .30 · Ubuntu and SSH"]
        LAN["SIEM-01 · .40 · CorpLab NIC"]
        WS -->|Domain, DNS, SMB| DC
        WS -->|SSH| LX
        DC -->|Agent telemetry| LAN
        WS -->|Agent telemetry| LAN
        LX -->|Agent telemetry| LAN
    end
    LAN --- SIEM["SIEM-01 · Wazuh all-in-one"]
    SIEM --- NAT["VMnet8 · NAT NIC · DHCP"]
    HOST["VMware physical host"] -->|Dashboard HTTPS via VMnet8| NAT
    NAT -->|Installation and updates| UP["Upstream network"]
```

| Property | Documented configuration |
|---|---|
| CorpLab | VMnet2 host-only, `192.168.50.0/24`, VMware DHCP disabled |
| CorpLab gateway | None on CorpLab NICs |
| AD domain / NetBIOS | `corp.sentinel.test` / `SENTINEL` |
| Windows DNS | DC-01 at `192.168.50.10` |
| SIEM-01 | Static CorpLab address and DHCP on VMnet8. Default route intended via NAT. |
| Dashboard | HTTPS via the NAT-side address from the physical host. The captured address is historical. |
| Boundary | No public dashboard forwarding is documented. Verify VMware host adapter access and NAT settings separately. IP forwarding, bridging, and forwarding rules on SIEM-01 require confirmation. |

See [telemetry flow](telemetry-flow.md), [offline verification design](offline-verification.md), [deployment order](../documentation/deployment/README.md), and the [Day 02 network build record](../documentation/network-configuration.md).
