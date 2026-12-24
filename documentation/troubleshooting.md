# Infrastructure Troubleshooting Log

## Issue 001 - EFI Network Boot Timeout

**Date:** December 18, 2026
**Affected systems:** DC-01, WS-01
**Status:** Resolved

### Symptoms

Virtual machines failed to boot from installation
media and attempted EFI network boot instead.

### Resolution

Verified ISO attachment and virtual CD/DVD
configuration, then successfully booted from
the installation media.

### Lessons Learned

- Understand virtual machine boot order.
- Verify installation media connectivity.
- Recognize PXE boot as a fallback when other
  boot devices are unsuccessful.

## Issue 002 - Virtual SATA Device Connection Failure

**Affected system:** WS-01
**Status:** Resolved

### Symptoms

VMware reported that the virtual SATA device
could not connect to a corresponding host device.

### Resolution

Configured the virtual CD/DVD drive to use
the Windows 11 ISO instead of a physical drive.

## Issue 003 - Windows 11 TPM Requirement

**Affected system:** WS-01
**Status:** Resolved

### Symptoms

Windows 11 installation was blocked because
TPM 2.0 was unavailable.

### Resolution

Used partial virtual machine encryption and
configured a virtual Trusted Platform Module.

### Lessons Learned

TPM supports hardware-backed security features
such as cryptographic key protection and BitLocker.

## Issue 004 - Ubuntu Network Autoconfiguration

**Affected system:** LINUX-01
**Status:** Resolved

### Symptoms

Ubuntu failed to automatically obtain an IP address.

### Cause

DHCP was intentionally disabled on the isolated
enterprise network.

### Resolution

Manually configured the static IPv4 address
192.168.50.30/24.

## Issue 005 - SSH Service Appearing Inactive

**Affected system:** LINUX-01
**Status:** Resolved

### Symptoms

The SSH service reported an inactive status
despite OpenSSH being installed.

### Investigation

Checked the SSH socket using:

systemctl status ssh.socket

### Findings

The SSH socket was active and listening on TCP
port 22. Ubuntu uses socket-based activation,
allowing the SSH service to start when needed.

## Issue 006 - Windows 11 Internet Requirement

**Affected system:** WS-01
**Status:** Setup workaround implemented

### Symptoms

Windows setup required internet access while
connected to the isolated enterprise network.

### Resolution

Temporarily switched the virtual network adapter
to NAT to continue Windows setup.

### Follow-up

Restore VMnet2 after initial setup to maintain
network isolation.


## Issue 007 - Windows Inbound ICMP Restrictions

**Date:** December 19, 2026
**Affected systems:** DC-01, WS-01

### Symptoms

Both Windows machines successfully communicated
with LINUX-01, but incoming ping requests to either
Windows machine timed out.

### Investigation

Verified static IPv4 addresses, subnet masks,
and communication with the Linux server.

The results indicated that Windows Firewall was
restricting incoming ICMP echo requests.

### Resolution

Created a scoped inbound firewall rule using
administrative PowerShell:

    New-NetFirewallRule -DisplayName "CorpLab - Allow ICMPv4 Echo" -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -RemoteAddress 192.168.50.0/24 -Action Allow -Profile Any

The firewall remained enabled.

### Lessons Learned

- Failed ping requests do not necessarily indicate
  complete network connectivity failure.
- Firewalls can restrict specific protocols.
- Firewall exceptions should be limited in scope.
- Diagnostic testing helps isolate network problems.

## Issue 008 - PowerShell Access Denied

**Date:** December 19, 2026
**Affected system:** WS-01
**Status:** Resolved

### Symptoms

Attempting to create a firewall rule returned:

    Access is denied.
    Windows System Error 5.

### Cause

PowerShell was not running with elevated
administrative privileges.

### Resolution

Opened PowerShell using Run as administrator
and executed the firewall configuration command.

### Lessons Learned

- Administrative group membership does not
  automatically elevate every process.
- User Account Control restricts privileged operations.
- System configuration changes require appropriate
  authorization.
- Security controls should not be disabled simply
  to resolve permission errors.

  ## Day 03 — Active Directory and Group Policy

### Initial Domain Controller Diagnostic Warnings

**Issue:** Initial domain controller diagnostics reported DFS Replication and system event log warnings following domain promotion.

**Troubleshooting:**
- Verified SYSVOL and NETLOGON shares.
- Tested domain controller advertising.
- Triggered DNS record registration.
- Performed targeted DNS diagnostics.

**Result:** SYSVOL, NETLOGON, advertising, and basic DNS verification passed. A completely clean full domain controller diagnostic was not independently established.

### PowerShell Employee Provisioning

**Issue:** Employee provisioning encountered missing PowerShell variables between sessions.

**Resolution:** Reinitialized domain variables and employee data within a self-contained provisioning script. Added existing-account checks and exception handling to improve reliability.

**Lesson:** Automation scripts should explicitly initialize their dependencies rather than rely on previous interactive session state.

### VMware Clipboard Sharing

**Issue:** Host-to-guest clipboard sharing did not work under a newly created domain user account on WS-01.

**Resolution:** Manually launched the VMware Tools user-session process using Windows Run:

```text
"C:\Program Files\VMware\VMware Tools\vmtoolsd.exe" -n vmusr
```

**Result:** Clipboard sharing was restored in the domain user session.

**Lesson:** Guest integration services can depend on user-session processes. Troubleshooting should not require granting unnecessary administrative privileges.


## Day 04 - SIEM Deployment and Endpoint Enrollment

### Windows Agent Installation

- Encountered MSI installation error 1619.
- Transferred the installation package locally to the isolated endpoint.
- Successfully installed and enrolled the Windows agent.

### Linux Agent Deployment

- Isolated endpoint lacked direct internet access.
- Downloaded the installation package through SIEM-01.
- Verified package integrity and transferred it through SSH.
- Successfully enrolled the Linux endpoint.

### Credential Management

- Rotated the initial Wazuh dashboard administrator password.
- Excluded administrator credentials and enrollment tokens from public documentation.

## Day 05 - Security Monitoring

### Missing PowerShell Events

- Verified local PowerShell script block logging.
- Identified missing PowerShell Operational event collection in the Wazuh agent configuration.
- Added the event channel, validated the configuration, and restarted the agent.
- Confirmed centralized collection of Event ID 4104.

### Inconsistent Event Timestamps

- Identified a three-hour clock discrepancy affecting Windows systems.
- Corrected observed clock offsets.
- Permanent internal time synchronization remains unresolved.
- Historical Windows event timestamps should be interpreted cautiously.

### AI Investigation Accuracy

- Initial model output misinterpreted Windows authentication codes and password policy inspection.
- Added contextual security reference knowledge.
- Subsequent investigations demonstrated improved interpretation of the selected findings.
- Broader model accuracy remains unverified.

