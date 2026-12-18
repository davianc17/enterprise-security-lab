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
