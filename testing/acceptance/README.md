# Operator-run lab acceptance

Run these gates in order from the VMware console and the intended lab guests. The operator owns all live execution. The collector and validators inspect settings and status. Test sign-ins, file writes and controlled event generation are separate behavioral steps.

## Prerequisites and result criteria

- Have the reviewed [topology](../../architecture/network-design.md), [deployment order](../../documentation/deployment/README.md), [control matrix](../../documentation/controls/README.md), repository commit, role/NIC mapping and a recovery point. Use a disposable rebuild for repeatability testing.
- Use approved administrative sessions for inspection and four representative standard domain identities for SMB testing. Begin each SMB test row in a fresh sign-in session so cached SMB connections and group tokens cannot affect another row. Keep values used to sign in outside documentation and Git.
- Record an acceptance run ID, UTC start/end and guest/component builds. Declare the planned sample window, maximum clock skew, agent freshness window and finding delivery timeout before testing. Choose local targets appropriate to the configured heartbeat and pipeline rather than assuming vendor defaults.
- Record **PASS** when expected behavior was demonstrated with usable evidence, **FAIL** when valid observations contradict the expectation, **SKIP** when out of scope or blocked by a prerequisite, and **ERROR** when attempted collection failed or evidence is inconclusive. Record the reason on every skipped or errored check. An earlier failure does not turn later skipped checks into passes.
- Keep original logs, raw JSON, record identifiers and account details private. Publish only reviewed observations and evidence under [evidence](../../evidence/README.md). The [record example](record.example.json) is synthetic. Use its shape for sanitized summaries and keep measurements in [benchmarks](../../docs/benchmarks.md).

## 1. Connectivity and isolation

**Inspect configuration.** Compare each vNIC's VMnet, assigned addresses and routes with the topology. On Windows use `Get-NetIPConfiguration` and `Get-NetRoute`. On Ubuntu use `ip -br addr`, `ip -4 route show table all` and `ip -6 route show table all`. On SIEM-01 inspect forwarding with `sysctl net.ipv4.ip_forward net.ipv6.conf.all.forwarding`, bridges with `bridge link`, and host-approved firewall review with `sudo nft list ruleset` or the configured firewall tooling. Review VMware NAT port forwards and host-only adapter access in VMware.

**Demonstrate behavior.** Repeat all six directional checks from the [historical ICMP matrix](../connectivity-tests.md), and test designated allowed flows such as WS-01 to DNS/SMB on DC-01 and SSH on LINUX-01. From Windows use `Test-NetConnection <lab-host> -Port <port>` and from Linux use the intended service client. Test one operator-controlled endpoint beyond the CorpLab boundary from the intended allowed and denied vantage points. Use the known service state to distinguish a timeout from a stopped service. Record source, destination, active interface, protocol, expected result and actual result for each flow.

**PASS** requires expected service access and the planned negative isolation checks. CorpLab interfaces have no default gateway and SIEM-01 uses VMnet8 for its intended default route without transiting CorpLab traffic. **FAIL** includes unexpected routing or a reachable listener across a denied boundary. **SKIP** individual negative tests when no authorized responsive target is available. Keep affected checks **ERROR** when the probe cannot distinguish network failure from target failure.

## 2. AD DS and DNS health

On DC-01 run `dcdiag /test:Advertising /v`, `dcdiag /test:DNS /DnsBasic /v`, and `Get-SmbShare -Name SYSVOL,NETLOGON`. On WS-01 run `Resolve-DnsName dc-01.corp.sentinel.test -Type A -Server 192.168.50.10` and `Resolve-DnsName _ldap._tcp.dc._msdcs.corp.sentinel.test -Type SRV -Server 192.168.50.10`. Compare configured users, OUs, security groups and memberships with the [desired state](../../config/lab-desired.v1.json) using the [reconciliation guide](../../scripts/validation/README.md#preview-only-reconciliation).

**PASS** requires the expected records, advertised services and shared directories for the scoped checks. Capture diagnostic outcomes with warnings and their disposition. **FAIL** includes wrong targets, missing service records or unmet configuration expectations. **SKIP** downstream domain checks when the DC is unavailable.

## 3. Domain membership and secure channel

On WS-01 run `Get-CimInstance Win32_ComputerSystem | Select-Object Name,Domain,PartOfDomain` and `Test-ComputerSecureChannel -Verbose`. Sign in using an approved standard identity when behavior must be demonstrated. Review that the workstation computer object is in the intended Workstations OU.

**PASS** requires the expected domain, a healthy secure channel and successful sign-in where tested. **FAIL** includes a wrong domain, unhealthy channel or rejected expected sign-in. Capture sanitized query results and record sign-in separately from membership.

## 4. Group Policy and local enforcement

On WS-01 run `gpresult /r /scope computer`, `auditpol /get /category:*` and the [Windows validator](../../scripts/validation/README.md#windows). Inspect the applied GPO and effective audit, firewall, Script Block Logging, Guest and inactivity settings against the [documented baseline](../../documentation/group-policy.md). Compare the role snapshot with the manifest. Test an idle standard-user session and record lock behavior and elapsed time independently of the configured value.

**PASS** requires matching policy and effective settings and observed behavior for the behavioral checks. **FAIL** includes applied policy with incorrect settings or a session that fails the declared lock test. Capture GPO conclusions, audit subcategories and observed duration.

## 5. Departmental SMB and NTFS

On DC-01 inspect `Get-SmbShare`, `Get-SmbShareAccess -Name <department>` and `Get-Acl -LiteralPath 'C:\DepartmentShares\<department>'`. Record access-based enumeration, root ACLs, explicit deny rules, inheritance/propagation, and direct/nested membership. Check group and privilege context in each WS-01 test session with `whoami /groups` and keep the full output private.

| Standard identity | IT | HR | Finance | Operations |
|---|---|---|---|---|
| IT | Allow | Deny | Deny | Deny |
| HR | Deny | Allow | Deny | Deny |
| Finance | Deny | Deny | Allow | Deny |
| Operations | Deny | Deny | Deny | Allow |

For each cell test the explicit `\\DC-01\<share>` path with `Get-ChildItem -LiteralPath <UNC>` and an operator-approved write attempt using a unique run-scoped scratch filename, for example `New-Item -ItemType File -Path <unique-UNC-file> -ErrorAction Stop`. For allowed cells read back the scratch file and remove it. If a forbidden write succeeds, record **FAIL** and remove only the test file. Never overwrite or delete existing content. Record share visibility separately. A hidden share may still be reachable by its UNC path.

**PASS** requires all four authorized read/write outcomes and all twelve denied outcomes for the expected operation. Network/name errors do not count as denial. Record expected vs observed for both operations in all 16 cells. A configured ACL comparison covers root entries, while the session test exercises SMB and NTFS together with the actual access token. **SKIP** rows with missing approved test identities and record cleaning up all scratch artifacts.

## 6. Wazuh health and time consistency

Run the [Ubuntu validators](../../scripts/validation/README.md#ubuntu) in each applicable guest. On SIEM-01 inspect `systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard`. Verify DC-01, WS-01 and LINUX-01 are active in the Wazuh dashboard and their last seen timestamps fall in the declared freshness window. Record expected and observed agent counts and UTC freshness. Check Windows `w32tm /query /source` and `w32tm /query /status`, and Linux `timedatectl status` plus the configured time daemon's status. Compare observed offsets against the same trusted time reference.

**PASS** requires expected services, three fresh agents and clocks within the declared skew for timing-based measurements. **FAIL** includes stale reporting or excessive measured offset. Record timing-dependent latency tests as **SKIP** until clocks are suitable, even when findings can be confirmed by ID and content.

## 7. Controlled events and finding delivery

After authorizing the exercise window, record event time in UTC, role, source event reference and a run-scoped marker where safe. On WS-01 perform a single intentional failed logon using the approved lab identity within lockout policy, and run a benign PowerShell command such as `Write-Output 'lab-acceptance-RUNID'` in a new session. Inspect the Security 4625 and PowerShell Operational 4104 events with `Get-WinEvent` and the run window. On LINUX-01 record an approved SSH authentication test and review its journal entry using `journalctl -t sshd --since <UTC-start>` or the configured authentication log. In the configured FIM scratch directory, create a unique file with `mktemp <test-directory>/lab-acceptance.XXXXXXXX`, write a benign marker with `printf`, then remove only that file. Verify each FIM operation was observed before proceeding so the tests can be distinguished. In the Wazuh dashboard filter by endpoint, UTC window and event or finding fields for the expected match. Document channel delivery separately if a collected event does not match a finding rule.

**PASS** requires the expected endpoint event and corresponding central finding within the declared window for each finding test. Record which stages pass independently if local generation succeeds and delivery fails. **FAIL** includes missing or mismatched findings after the observation window when collection was healthy. **ERROR** covers an invalid query or ambiguous correlation. Capture identifiers privately and record sanitized provider, event code/category, rule, ingestion time and matching fields. A benign match establishes detection coverage for that case.

## 8. Sentinel AI integration prerequisite

Use the [Indexer checklist](../../documentation/siem-deployment.md#future-read-only-connector) from the owner-approved client vantage point. Record central build, approved endpoint/port, route, certificate trust and hostname, intended findings stream, allowed bounded search and denial for a designated out-of-scope stream. Use the supported read-only account and certificate trust without recording credential values. Review role configuration instead of attempting writes.

**PASS** requires working scoped reads over validated TLS and the designated denial. **FAIL** includes TLS trust errors or broad access. **SKIP** if the read-only identity, endpoint or test scope is unavailable. Application ingestion, paging, deduplication, analysis and correlation belong in Sentinel AI acceptance.

## 9. Clean rebuild and repeated reconciliation

Use isolated disposable guests and the [ordered rebuild steps](../../documentation/deployment/README.md). Save the exact artifacts, versions, hands-on time, elapsed time and deviations. Repeat steps 1–8 in the documented scope. Capture two snapshots per configured Windows role without changing the baseline between samples and compare both. If a report differs because the environment changed, retain both and explain the change. For deterministic comparison, rerun the comparator on the identical input and compare the JSON outputs byte-for-byte.

**PASS** requires a documented clean rebuild, the required acceptance checks, and stable preview results on unchanged inputs. Preview reproducibility does not establish remediation idempotency. **FAIL** includes undocumented manual dependencies or unexplained configuration divergence. **SKIP** if a disposable environment is unavailable. Append the run and its denominator to [benchmarks](../../docs/benchmarks.md).
