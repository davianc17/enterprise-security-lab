# Coding agent handoff

Read [AGENTS.md](../AGENTS.md), then inspect Git. [Benchmarks](benchmarks.md) records offline runs and the operator baseline. [Evidence](../evidence/README.md) indexes original captures and their limits.

## Current candidate

- Base commit `1aeb9f4` (Add infrastructure reconciliation, offline CI, and acceptance testing). The uncommitted release candidate passed independent final audit with verdict **`READY WITH NON-BLOCKING LIMITATIONS`** (zero Critical/High/Medium blockers).
- The comparator validates the entire desired manifest against its existing schema and checks fixed record coverage, value domains, inventory references, and snapshot section status. An explicitly empty membership can match a successful empty observation.
- The WS-01 collector validates six- and seven-column AuditPol reports, distinguishes blank separators from quoted records, and accepts hyphenated GUIDs with either no braces or one matched brace pair. PowerShell and Python use exact case-sensitive diagnostic allowlists (20 error codes, 14 exception types, 5 subcategories) and signed 32-bit exit codes. Native `auditpol.exe` stdout/stderr suppression is verified against both streams.
- Fresh WS-01 recollection using the final audited collector (`4993046E4CF5F138B58FE919D13650C0C1F41E173FE573065B72390719A347E0`) completed on 2026-12-31 and reconciled read-only at **`12/12 COMPLIANT`**, exit `0`, zero drift, errors, or skips (`%TEMP%\ws-state-final.json`, UTF-8 without BOM, mtime `2026-12-31T23:19:31Z`).
- Historical evidence, the desired-state manifest and schema, the Windows health validator, the Linux validator and hosted workflow retain their prior contents for the remediation follow-up. The candidate’s earlier Windows health changes remain in the worktree.

## Verification and limitations

- Windows PowerShell 5.1 AST and PSScriptAnalyzer 1.24.0 passed on six scripts. Pester 5.7.1 passed **11/11**, including 32 negative CSV fixtures and a native failure with both stdout and stderr.
- Python 3.12.10 with the pinned requirements passed **22/22** (six Linux mocks and 16 reconciliation tests). Bash syntax and ShellCheck 0.10.0 passed. The matrix checks all 23 managed sections and exercises malformed matching inputs, missing observations, contradictory status, and signed integer boundaries.
- Markdown lint passed on 37 files. Repository verification checked 137 local references, rendered both Mermaid diagrams, validated both JSON schemas, and confirmed the static Gemini import. Rendering used local Chrome outside the Windows sandbox with Node 26.15.1. Hosted CI pins Node 22.15.0.
- Private saved DC-01 snapshot reconciled at **98/98 COMPLIANT** (exit 0), and fresh WS-01 snapshot (`%TEMP%\ws-state-final.json`) reconciled at **12/12 COMPLIANT** (exit 0). The repository Linux validator SHA-256 is `d99426fdca94073b50619cdac1273e8050a6e6468d2bbf1c68d10321ac7625f5`. See the [verification commands](../scripts/validation/README.md#offline-tests) and [benchmarks](benchmarks.md#final-independent-audit-and-fresh-ws-01-recollection-2026-12-31).

## Remaining verification and limitations

1. Commit, push, and optionally tag `v1.0.0` only after explicit owner authorization.
2. Verify the hosted GitHub Actions `Offline lab checks` workflow passes on `main` (sole remaining technical release gate).

The earlier live baseline of 41 pass, zero fail, and eight manual-review skips is operator-reported. The domain lockout threshold was reported as 0 and is outside desired state. WS-01 required manual `w32tm /resync /rediscover` after startup (restored sync via `DC-01.corp.sentinel.test`, stratum 5, leap indicator 0). Case 004 attribution and disposable rebuild timing remain open. See the [operator baseline](benchmarks.md#operator-validated-baseline-2026-12-31).
