# Departmental Access Controls

## Overview

Departmental file sharing was implemented using Active Directory security groups, SMB permissions, and NTFS access control lists.

## Configuration

File shares are hosted on DC-01 under:

    C:\DepartmentShares

| Department | Security Group | Share |
|---|---|---|
| IT | SG-IT | IT |
| Human Resources | SG-HR | HR |
| Finance | SG-Finance | Finance |
| Operations | SG-Operations | Operations |

## Permission Model

### NTFS Permissions

- SYSTEM: Full Control.
- Administrators: Full Control.
- Corresponding departmental security group: Modify.
- Unnecessary inherited permissions removed.

### SMB Permissions

- Administrators: Full Control.
- Corresponding departmental security group: Change.
- Access-based enumeration enabled.

## Validation

Testing was performed from WS-01 using a standard IT employee account.

| Resource | Expected Result | Observed Result |
|---|---|---|
| IT share | Read/write permitted | Passed |
| HR share | Access denied | Passed |
| Finance share | Access denied | Passed |
| Operations share | Access denied | Passed |

An authorized test file was successfully created within the IT share.

## Security Principles

- Least privilege.
- Role-based access control.
- Centralized identity management.
- Separation of departmental resources.
- Defense in depth through SMB and NTFS permissions.

## Limitations

Departmental shares are hosted on the domain controller to reduce lab resource requirements. A dedicated member file server would be preferable in a production environment.
