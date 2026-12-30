# Offline CI and reconciliation decisions

The lab owns the desired configuration, read-only inspection, telemetry generation and deployment evidence. Sentinel AI owns connector code, ingestion, deduplication, event correlation and AI analysis. The lab publishes the [Indexer integration prerequisites](../documentation/siem-deployment.md#future-read-only-connector).

## Configuration and observation

The versioned [manifest](../config/lab-desired.v1.json) describes the target using fictional account identifiers. The Windows PowerShell 5.1 collector emits a snapshot from explicitly chosen Windows roles. The Python comparator reads only files and produces a deterministic JSON report. Drift is a mismatch between desired configuration and an observed configuration. A failed query produces a collection error, while an unavailable dependent check is unevaluated.

We chose a declarative manifest and pure comparison over a provisioning framework because the current review needs observable drift without write privileges or an apply pathway. This is one part of Infrastructure as Code: the intended state is reviewable, versioned and can be checked in CI. Validation does not provision resources. A future separately approved write workflow would need idempotency, where a second apply against a converged system makes no further changes. Deterministic comparison demonstrates repeatability for the same inputs.

## Scope, normalization and effective access

The collector targets the Sentinel OU subtree, looks up explicitly named users and groups by identity, and evaluates named departmental shares plus other shares at or below the documented share root. Resource names outside those scopes are outside the inventory. Privileged groups elsewhere, arbitrary Windows shares, and non-Windows settings need the corresponding manual or role health checks. Unlisted principals and objects get a stable opaque identifier for troubleshooting; do not treat these identifiers as anonymous or publish unreviewed reports.

The comparison normalizes identifier case, Windows paths, ACE type, share rights and NTFS masks. Known administrative and SYSTEM principals use well-known SIDs. Managed department groups use the configured identity after SID lookup. NTFS comparisons omit the synchronization bit and retain deny entries, inherited entries, duplicate ACEs, inheritance flags and propagation flags. Manifest v1 proposes explicit, inheritable folder and file ACEs. The source notes do not establish exact propagation flags, group scope or group OU placement. Confirm policy intent with the operator before treating those choices as the approved live baseline. Root directory inspection neither inventories child ACLs nor interprets conditional ACEs or calculates access from ACE order.

Direct and recursive AD membership are inventoried separately. A nested group can change direct membership even when its recursive user set matches. Effective SMB access depends on the connection and access token and on both SMB and NTFS decisions. Verify least privilege using the complete standard-user [acceptance matrix](../testing/acceptance/README.md#5-departmental-smb-and-ntfs).

## Mock testing and hosted CI

Mocks exercise normalization, edge cases and partial failure without reaching a VM. They cannot establish that a real provider returns the expected data or that an access decision behaves as expected. CI runs repository checks on clean hosted runners using least-privilege checkout and pinned tools. Hosted results require a completed GitHub Actions run. Live acceptance requires an operator run with sanitized, dated evidence. Keep both distinct from local verification in [benchmarks](../docs/benchmarks.md).
