# Read-only guest validation

Run inside the intended guest and review [acceptance coverage](../../testing/acceptance/README.md). These scripts query OS configuration and status and print JSON to stdout. They do not repair settings, restart services, create files in shares, generate test events, or perform Wazuh API calls. The Windows DNS checks send normal queries to the lab DC, and the workstation secure-channel check contacts the domain. No live checks have been executed for this milestone.

## Windows

Use elevated Windows PowerShell 5.1. On DC-01 the ActiveDirectory module is required. On WS-01 use 64-bit PowerShell with the built-in LocalAccounts module. Inspect your NIC aliases and replace `Ethernet` if needed.

```powershell
.\scripts\validation\Test-LabWindows.ps1 -Role DC-01 -InterfaceAlias Ethernet
.\scripts\validation\Test-LabWindows.ps1 -Role WS-01 -InterfaceAlias Ethernet
```

Run the appropriate command on its matching host. This checks addressing, DNS, firewall, Wazuh agent service and role-specific state. The NTFS inventory, audit settings and time source require operator interpretation. A passing share configuration check only covers its path, enumeration mode and one expected SMB grant. Use the manual matrix for effective access. The GPO check recognizes English `gpresult` output.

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

Use the Python comparator on a private workstation or inside the guest if Python is already installed. The manifest, snapshot and report are separate. The comparator makes no OS or network probes.

```powershell
python scripts/validation/compare_lab_state.py config/lab-desired.v1.json "$env:TEMP\dc-state.json"
```

The report distinguishes `COMPLIANT`, `MISSING`, `UNEXPECTED`, `INCORRECT`, `COLLECTION_ERROR` and `NOT_EVALUATED`. Exit 0 means every evaluated record matched and no section was unavailable. Exit 1 includes differences or coverage gaps. Exit 2 means the input could not be read or its version/scope was invalid. A failed initial domain identity check stops collection. Review group nesting and ACL flags, then validate actual user access with the [operator matrix](../../testing/acceptance/README.md#5-departmental-smb-and-ntfs). See [design decisions](../../architecture/offline-verification.md) for scope and limitations.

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
