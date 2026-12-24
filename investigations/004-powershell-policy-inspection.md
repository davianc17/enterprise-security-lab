# Investigation 004 - PowerShell Password Policy Inspection

## Finding Overview

| Field | Value |
|---|---|
| Date | December 24, 2026 |
| Endpoint | WS-01 |
| SIEM Severity | High |
| Event ID | 4104 |
| Rule Title | Files searched for passwords (PowerShell) |
| Execution Context | LocalSystem |
| MITRE ATT&CK | T1552 - Unsecured Credentials |
| Disposition | Potential false positive |

## Objective

Validate PowerShell script block collection and investigate a high-severity security finding.

## Detection Configuration

- Enabled PowerShell script block logging through Group Policy.
- Configured the Wazuh agent to collect the PowerShell Operational event channel.
- Restarted the agent and verified event collection.

## Observed Evidence

The captured PowerShell script performed the following operations:

1. Created a temporary configuration file.
2. Exported local security policy using secedit.
3. Searched the exported policy for PasswordHistorySize.
4. Removed the temporary file.

The event recorded the LocalSystem security identifier S-1-5-18.

## Analysis

The PasswordHistorySize setting describes password policy configuration. It does not contain actual user passwords.

The script behavior is consistent with administrative or security compliance assessment activity.

The timing suggests a possible Wazuh security configuration assessment, but the originating process was not independently confirmed.

Temporary file cleanup does not independently establish malicious concealment.

## AI-Assisted Investigation

Initial model output overinterpreted password-related terminology and temporary file removal.

Security reference knowledge was subsequently added to Sentinel AI to distinguish:

- Password policy inspection from credential discovery.
- LocalSystem execution from proof of malicious activity.
- Routine temporary file cleanup from concealment.

A subsequent investigation classified the finding as medium risk and inconclusive, while acknowledging plausible benign explanations.

## Recommended Analyst Actions

- Verify the originating process.
- Correlate process creation and parent process events.
- Review scheduled security assessment activity.
- Confirm whether actual credential material was accessed.

## Conclusion

PowerShell monitoring successfully validated.

The available evidence does not establish credential theft. The finding remains a potential false positive pending confirmation of the originating process.

This investigation demonstrates the importance of contextual analysis and human verification of AI-generated assessments.
