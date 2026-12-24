# Investigation 001 - Windows Failed Authentication

## Finding Overview

| Field | Value |
|---|---|
| Date | December 24, 2026 |
| Endpoint | WS-01 |
| Severity | Low |
| Event ID | 4625 |
| Account | alex.morgan |
| Source | ::1 (loopback) |
| MITRE ATT&CK | T1110 - Brute Force |
| Disposition | Controlled benign activity |

## Objective

Validate centralized detection of unsuccessful Windows authentication attempts.

## Test Method

Intentionally supplied an incorrect password during a local authentication attempt using a fictional domain employee account.

## Observed Evidence

- Windows Security Event 4625.
- Authentication failure recorded by Wazuh.
- Status 0xC000006D: invalid authentication information.
- Substatus 0xC000006A: incorrect password.
- Loopback source address.

## Analysis

The evidence establishes a failed local authentication attempt. It does not independently establish brute-force activity or unauthorized remote access.

The known test conditions explain the observed failure.

## Recommended Analyst Actions

- Review surrounding authentication events.
- Determine whether failures are repeated.
- Correlate successful authentication events.
- Confirm the activity with the account owner when appropriate.

## Conclusion

Detection successfully validated. No malicious activity established.

The finding was exported and analyzed through Sentinel AI.

## Visual Evidence

![Windows authentication detection](../screenshots/day-05/failed-authentication-detection.png)

![Authentication event details](../screenshots/day-05/authentication-event-investigation.png)
