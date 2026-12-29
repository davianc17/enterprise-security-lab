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

## Future read-only connector

The telemetry source is self-hosted SIEM-01. The dashboard screenshot confirms historical access to the dashboard, while Indexer API reachability and permissions from the Sentinel AI process are pending.

| Verify manually | Record before integration |
|---|---|
| Versions | Exact manager, dashboard, indexer and agent versions/builds, including any release-candidate suffix. |
| Network and endpoint | Connector runtime and source IP, intended SIEM interface, Indexer HTTPS hostname, port and proxy base path if any. The direct API uses TCP 9200 by default. Confirm the listener bind, route and firewall scope from the chosen runtime. A dashboard URL does not establish API reachability. |
| TLS and auth | Confirm the Indexer authentication method and certificate chain, hostname/SAN match, trust bundle location and expiry. Verify TLS with the intended hostname and trusted CA. Keep secret values and certificate private keys out of this repository. |
| Query contract | Confirm the stream `wazuh-findings-v5-system-activity` and any additional explicitly authorized categories, plus retention, field paths and types. In a sanitized hit, verify `_index`, `_id`, `_source`, `@timestamp`, sortable tie-breaker, rule and agent fields. Record what each timestamp represents. |
| Permission proof | Map a dedicated Indexer service identity to a custom role with `indices:data/read/search*` on the exact approved stream, or use the scoped `read` index action group if field mapping reads are required and approved. Verify search through the stream name and any required backing-index permissions, scoped to its rollover pattern. Check effective role mappings for unintended inherited access. |

Use a bounded `POST /<approved-stream>/_search` with a UTC time range, small result limit and selected source fields as the initial read-only test. Record a successful allowed search and denial on one explicitly out-of-scope existing stream. Review role permissions for write and administration access instead of attempting writes. Start with no cluster-wide permissions and no dashboard tenant, manager, raw-event, or agent enrollment permissions for the findings connector. Confirm the exact intended query before extending privileges. If stable paging later requires Point in Time, verify the scoped create and delete-context operations on the stream and its backing indexes separately.

If agent enrichment becomes a separate requirement, the Manager API uses a different identity and token. `GET /agents` requires `agent:read` on the specified `agent:id:<id>` resources. Keep TCP 55000 and that permission outside the findings-only connector.

Mock-only candidates include HTTPS configuration validation, query construction, response-envelope parsing, mapping synthetic Windows/SSH/FIM/PowerShell hits into the existing normalization interface, deduplication via source identity and hit ID, paging and checkpoint transitions, and retry/error handling. Test empty pages, equal timestamps, duplicate replay, malformed hits, 401/403, 429, timeouts, 5xx and partial shard results. Keep mock data clearly labeled. This milestone documents the contract and leaves connector code and live verification pending.

[Wazuh findings streams](https://documentation.wazuh.com/current/user-manual/wazuh-indexer/wazuh-indexer-indices.html) · [Indexer API](https://documentation.wazuh.com/current/user-manual/indexer-api/getting-started.html) · [OpenSearch permissions](https://docs.opensearch.org/latest/security/access-control/permissions/) · [Point in Time permissions](https://docs.opensearch.org/latest/api-reference/search-apis/point-in-time-api/) · [Manager RBAC](https://documentation.wazuh.com/current/user-manual/api/rbac/reference.html)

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
