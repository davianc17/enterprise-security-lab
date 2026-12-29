# Telemetry flow

```mermaid
flowchart LR
    DC["DC-01 · Windows Security"] --> M
    WS["WS-01 · Security and PowerShell Operational"] --> M
    LX["LINUX-01 · SSH authentication and FIM"] --> M
    subgraph SIEM["SIEM-01 · Self-hosted Wazuh"]
        M["Manager"] --> I["Indexer · event and finding streams"]
        I --> D["Dashboard · Threat Hunting"]
    end
    D -->|Operator exports selected JSON| A["Sentinel AI · physical host"]
```

The lab guide documents Wazuh 5.0.0. The case 001 screenshot captures `.ds-wazuh-findings-v5-system-activity-000001` and a related event backing index. Use the stream name for future queries and confirm its mappings in the actual deployment.

Manual export is the documented integration. A future read-only connector would query the Indexer API after the operator verifies access. [Connector requirements](../documentation/siem-deployment.md#future-read-only-connector) · [Evidence index](../evidence/README.md)
