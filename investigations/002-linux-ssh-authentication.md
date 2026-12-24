# Investigation 002 - Linux SSH Authentication Failure

## Finding Overview

| Field | Value |
|---|---|
| Date | December 24, 2026 |
| Endpoint | LINUX-01 |
| Severity | Low |
| Service | OpenSSH |
| Account | labadmin |
| Source IP | 192.168.50.40 |
| MITRE ATT&CK | T1110 - Brute Force |
| Disposition | Controlled benign activity |

## Objective

Validate centralized monitoring of failed Linux SSH authentication.

## Test Method

Initiated an SSH connection from SIEM-01 to LINUX-01 and intentionally supplied an incorrect password.

## Observed Evidence

- Failed password recorded by sshd.
- Authentication failure collected from Linux system logs.
- Source address associated with SIEM-01.
- Corresponding Wazuh security finding.

## Analysis

The event confirms unsuccessful SSH authentication from an internal lab system.

A single authentication failure does not establish brute-force activity. The source system and controlled test conditions explain the observed behavior.

## Recommended Analyst Actions

- Review authentication frequency.
- Identify the source system.
- Correlate successful SSH sessions.
- Investigate unexpected authentication patterns.

## Conclusion

Linux authentication monitoring successfully validated. No malicious activity established.

The finding was exported and analyzed through Sentinel AI.

## Visual Evidence

![Linux authentication detection](../screenshots/day-05/linux-authentication-detection.png)
