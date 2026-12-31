# Read-only guest validation

Run inside the intended guest and review [acceptance coverage](../../testing/acceptance/README.md). These scripts query OS configuration and status and print JSON to stdout. They do not repair settings, restart services, create files in shares, generate test events, or perform Wazuh API calls. The Windows DNS checks send normal queries to the lab DC, and the workstation secure-channel check contacts the domain. Live baseline validation completed on 2026-12-31 (41 PASS, 0 FAIL, 8 manual-review SKIP across all four VMs; see [benchmarks](../../docs/benchmarks.md#operator-validated-baseline-2026-12-31)).

## Windows

Use elevated Windows PowerShell 5.1. On DC-01 the ActiveDirectory module is required. On WS-01 use 64-bit PowerShell with the built-in LocalAccounts module. Inspect your NIC aliases and replace `Ethernet` if needed.

```powershell
.\scripts\validation\Test-LabWindows.ps1 -Role DC-01 -InterfaceAlias Ethernet
.\scripts\validation\Test-LabWindows.ps1 -Role WS-01 -InterfaceAlias Ethernet
```

Run the appropriate command on its matching host. This checks addressing, DNS, firewall, Wazuh agent service and role-specific state. On `DC-01`, `dns-client` accepts `192.168.50.10`, loopback `127.0.0.1`, or both; `WS-01` requires `192.168.50.10` exclusively. Invalid or missing network adapter queries classify `corplab-address` and `dns-client` as `ERROR` rather than `FAIL`. The NTFS inventory, audit settings and time source require operator interpretation. A passing share configuration check only covers its path, enumeration mode and one expected SMB grant. Use the manual matrix for effective access. The GPO check recognizes English `gpresult` output.

## Ubuntu

Use Bash with Python 3, systemd, iproute2 and procps installed. Replace `ens33` with the CorpLab interface on that guest.

```bash
bash scripts/validation/test-lab-linux.sh LINUX-01 ens33
bash scripts/validation/test-lab-linux.sh SIEM-01 ens33
```

Check that the intended SIEM default route uses VMnet8. The script checks for a non-CorpLab IPv4 default and inspects forwarding sysctls. Inspect bridges, NAT rules and reachability independently. Review listener bindings and clock source separately. Service checks report runtime state. Enrollment freshness and event delivery remain operator checks.

## Reading results

- `PASS` means the automated condition matched.
- `FAIL` means observed state differed from the condition.
- `ERROR` means the probe did not produce a usable result.
- `SKIP` marks an observation needing manual interpretation or a check the script could not assess.

A completed Windows or Linux run exits 1 if any check fails or errors. Both reject missing arguments. The Linux entry point uses exit 2 for invalid invocation or report serialization failure. Keep raw JSON private and link sanitized evidence from [benchmarks](../../docs/benchmarks.md).

## Preview-only reconciliation

The operator runs collection from an elevated Windows PowerShell 5.1 session inside the matching guest. DC-01 needs the ActiveDirectory and SMB modules. WS-01 needs 64-bit PowerShell, LocalAccounts, NetSecurity and access to the local audit policy. Use a private output path outside the repository. The command creates an evidence file only. It queries configuration without modifying it.

```powershell
# On DC-01
.\scripts\validation\Get-LabState.ps1 -Role DC-01 | Set-Content -Encoding UTF8 "$env:TEMP\dc-state.json"
# On WS-01
.\scripts\validation\Get-LabState.ps1 -Role WS-01 | Set-Content -Encoding UTF8 "$env:TEMP\ws-state.json"
```

Use the Python comparator on a private workstation or inside the guest with Python and the pinned `jsonschema` dependency from `testing/offline/requirements.txt`. Keep the repository schema available at `config/lab-desired.schema.json`. The manifest, snapshot and report are separate. The comparator reads local files without making OS or network probes.

```powershell
python scripts/validation/compare_lab_state.py config/lab-desired.v1.json "$env:TEMP\dc-state.json"
```

For `security:audit`, the collector accepts the English six-column and seven-column `auditpol /r` headers. It requires exact row widths, valid CSV quoting, the `System` target, and a hyphenated subcategory GUID with either no braces or one matched brace pair. Unquoted blank separator lines are permitted. Quoted empty records, duplicates, missing subcategories, and malformed rows fail collection. Managed settings require an empty exclusion field. The six-column form requires recognized inclusion text. The seven-column form requires a numeric value from 0 to 3, and any inclusion text must be recognized and agree with it.

The comparator rejects duplicate JSON keys at any depth and validates the entire desired manifest against the repository schema before selecting a role. It separately checks the fixed workstation security records, managed OU, group, share and ACL coverage, inventory references, and the value domains of managed records. Desired SMB and NTFS ACLs require grants for Administrators and the departmental group. Desired NTFS ACLs also require a SYSTEM grant. Employee identities are declared in the manifest. Desired membership records must reference those identities, and direct members must also appear in recursive membership. An explicitly empty membership may be compliant when an available probe also returns no members. Missing or skipped membership observations are `NOT_EVALUATED`.

The report distinguishes `COMPLIANT`, `MISSING`, `UNEXPECTED`, `INCORRECT`, `COLLECTION_ERROR` and `NOT_EVALUATED`. Failed or contradictory managed snapshot sections yield `COLLECTION_ERROR`. The collector suppresses native `auditpol.exe` stderr and keeps provider output and exception messages out of diagnostics. Both implementations use case-sensitive allowlists for `code`, `exceptionType` and optional `subcategory`. An optional `exitCode` must be a signed 32-bit integer.

- Exit 0 requires a valid manifest and matching observations for every applicable check.
- Exit 1 reports drift, collection errors, or coverage gaps.
- Exit 2 reports invalid or unreadable inputs, including a manifest that fails validation or a snapshot with an invalid version, role, or scope.

A failed initial domain identity check stops collection. Review group nesting and ACL flags, then validate actual user access with the [operator matrix](../../testing/acceptance/README.md#5-departmental-smb-and-ntfs). See [design decisions](../../architecture/offline-verification.md) for scope and limitations.

## Offline tests

```powershell
powershell.exe -NoProfile -File testing/unit/Test-LabWindows.Tests.ps1
```

```bash
bash -n scripts/validation/test-lab-linux.sh
python3 testing/unit/test_lab_linux.py
```

On Windows the Python suite can use Git for Windows Bash by setting `LAB_TEST_BASH` to its executable. Both suites substitute probe commands before testing the guest logic.

The Windows suite was verified using a process-only execution policy override for the test shell. Follow your normal execution policy when running reviewed guest scripts.

The [offline workflow](../../.github/workflows/offline.yml) uses Pester 5.7.1, PSScriptAnalyzer 1.24.0, ShellCheck 0.10.0, and locked documentation tools. With those dependencies available locally, run `testing/offline/test-powershell.ps1`, `python -m unittest discover -s testing/unit -p "test_*.py" -v` and `python testing/offline/check_repository.py --schemas --render`. For local rendering, point `PUPPETEER_EXECUTABLE_PATH` to a supported installed Chromium browser. The repository checker reports Gemini's static import resolution. Verify runtime loading separately with Gemini CLI's `/memory show`.
