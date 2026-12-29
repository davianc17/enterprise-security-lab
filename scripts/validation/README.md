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
