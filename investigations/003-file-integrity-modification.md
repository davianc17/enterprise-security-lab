# Investigation 003 - File Integrity Modification

## Finding Overview

| Field | Value |
|---|---|
| Date | December 24, 2026 |
| Endpoint | LINUX-01 |
| Severity | Medium |
| Detection Source | Wazuh File Integrity Monitoring |
| File | /opt/sentinel-test/test.txt |
| MITRE ATT&CK | T1565 - Data Manipulation |
| Disposition | Controlled benign activity |

## Objective

Validate detection of changes to monitored Linux files.

## Test Method

Configured real-time file integrity monitoring for a dedicated test directory.

Performed controlled file creation, modification, and deletion operations.

## Observed Evidence

- Wazuh detected modification of the monitored test file.
- Additional findings recorded file creation and deletion.
- The modification finding was classified as medium severity.

## Analysis

The finding confirms a monitored file changed.

File integrity monitoring establishes that a change occurred but does not independently establish whether the change was authorized or malicious.

The test activity was intentionally performed by the lab operator.

## Recommended Analyst Actions

- Compare previous and current file contents.
- Review file ownership and permissions.
- Correlate process and authentication activity.
- Confirm whether the modification was authorized.

## Conclusion

File integrity monitoring successfully validated across creation, modification, and deletion operations.

The representative modification finding was exported and analyzed through Sentinel AI.

## Visual Evidence

![File integrity detection](../screenshots/day-05/file-integrity-detection.png)
