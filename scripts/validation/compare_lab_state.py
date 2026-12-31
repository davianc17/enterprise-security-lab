"""Compare a desired manifest with a read-only lab snapshot. No host calls."""

import argparse
import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator


SYNCHRONIZE = 0x100000
INT32_MIN = -(1 << 31)
INT32_MAX = (1 << 31) - 1
DESIRED_SCHEMA = Path(__file__).resolve().parents[2] / "config/lab-desired.schema.json"
ALLOWED_ERROR_CODES = frozenset({
    "probe_exception",
    "auditpol_exit_nonzero",
    "auditpol_empty_output",
    "auditpol_invalid_header",
    "auditpol_malformed_csv",
    "auditpol_invalid_columns",
    "auditpol_invalid_guid",
    "auditpol_invalid_target",
    "auditpol_missing_subcategory",
    "auditpol_duplicate_subcategory",
    "auditpol_ambiguous_value",
    "auditpol_invalid_value",
    "ambiguous_group",
    "ambiguous_user",
    "ambiguous_share",
    "ou_scope_unavailable",
    "group_identities_unavailable",
    "invalid_share_root",
    "invalid_share_directory",
    "guest_account_not_found",
})
ALLOWED_EXCEPTION_TYPES = frozenset({
    "System.InvalidOperationException",
    "System.Management.Automation.RuntimeException",
    "System.Management.Automation.CommandNotFoundException",
    "System.Management.Automation.ItemNotFoundException",
    "System.Management.Automation.PSArgumentException",
    "System.UnauthorizedAccessException",
    "System.Security.SecurityException",
    "System.IO.IOException",
    "System.ComponentModel.Win32Exception",
    "Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException",
    "Microsoft.ActiveDirectory.Management.ADServerDownException",
    "Microsoft.ActiveDirectory.Management.ADException",
    "Microsoft.Management.Infrastructure.CimException",
    "UnknownException",
})
ALLOWED_SUBCATEGORIES = frozenset({
    "audit-logon",
    "audit-account-lockout",
    "audit-user-management",
    "audit-security-group-management",
    "audit-process-creation",
})
# None means a JSON boolean. Numeric settings use inclusive Windows value limits.
SECURITY_VALUES = {
    "security:firewall": dict.fromkeys(("firewall-domain", "firewall-private", "firewall-public")),
    "security:policy": {
        "advanced-audit-override": 1,
        "guest-enabled": None,
        "inactivity-seconds": 599940,
        "script-block-logging": 1,
    },
    "security:audit": dict.fromkeys(ALLOWED_SUBCATEGORIES, 3),
}
OBSERVED_ENUMS = {
    "category": {"security", "distribution"},
    "department": {"it", "hr", "finance", "operations", "unlisted"},
    "enumeration": {"accessbased", "unrestricted"},
}
EXPECTED_FIELDS = {
    "ous": set(), "groups": {"category"},
    "users": {"ou", "department", "enabled"}, "shares": {"path", "enumeration"},
    "security": {"value"}, "direct": {"type"}, "recursive": {"type"},
    "smb": {"entries"}, "ntfs": {"entries"},
}


def identifier(value):
    if not isinstance(value, str) or not value.strip():
        raise ValueError("Expected a non-empty text identifier")
    return value.strip().casefold()


def entries(value, ntfs):
    if not isinstance(value, list):
        raise ValueError("ACL entries must be an array")
    normalized = []
    for ace in value:
        if not isinstance(ace, dict):
            raise ValueError("ACL entry must be an object")
        required = {"principal", "type", "rights"}
        if ntfs:
            required.update(("inherited", "inheritanceFlags", "propagationFlags"))
        if set(ace) != required:
            raise ValueError("Unexpected ACL fields")
        result = {key: identifier(ace[key]) for key in ("principal", "type")}
        if result["type"] not in {"allow", "deny"}:
            raise ValueError("Invalid ACE type")
        if ntfs:
            if (type(ace["rights"]) is not int or not INT32_MIN <= ace["rights"] <= 0xFFFFFFFF
                    or type(ace["inherited"]) is not bool):
                raise ValueError("Invalid NTFS access mask or inheritance flag")
            result["rights"] = (ace["rights"] & 0xFFFFFFFF) & ~SYNCHRONIZE
            result["inherited"] = ace["inherited"]
            for flag in ("inheritanceFlags", "propagationFlags"):
                if type(ace[flag]) is not int or not 0 <= ace[flag] <= 3:
                    raise ValueError("Invalid NTFS inheritance or propagation mask")
                result[flag] = ace[flag]
        else:
            rights = identifier(ace["rights"])
            if rights not in {"read", "change", "full"}:
                raise ValueError("Invalid SMB access right")
            result["rights"] = rights
        normalized.append(result)
    # Keep duplicate ACEs visible. Order here is for drift reporting only.
    return sorted(normalized, key=lambda ace: json.dumps(ace, sort_keys=True))


def records(values, section):
    if not isinstance(values, list):
        raise ValueError("Section records must be an array")
    by_id = {}
    kind = section.split(":")[0]
    for record in values:
        if not isinstance(record, dict):
            raise ValueError("Section record must be an object")
        key = identifier(record["id"])
        if key in by_id:
            raise ValueError(f"Duplicate resource identifier in {section}")
        if record.keys() - {"id"} != EXPECTED_FIELDS[kind]:
            raise ValueError(f"Invalid record fields in {section}")
        normalized = {}
        for field, value in record.items():
            if field == "id":
                continue
            if field == "entries":
                value = entries(value, kind == "ntfs")
            elif field == "path":
                value = identifier(value).replace("/", "\\").rstrip("\\")
                if not value:
                    raise ValueError("Expected a non-empty share path")
            elif field in {"category", "department", "enumeration", "ou", "type"}:
                value = identifier(value)
                if field in OBSERVED_ENUMS and value not in OBSERVED_ENUMS[field]:
                    raise ValueError(f"Unrecognized {field} value")
            elif field == "enabled" and type(value) is not bool:
                raise ValueError("Enabled must be boolean")
            elif field == "value":
                limit = SECURITY_VALUES[section][key]
                if limit is None:
                    if type(value) is not bool:
                        raise ValueError("Security observation must be boolean")
                elif type(value) is not int or not 0 <= value <= limit:
                    raise ValueError("Security observation is outside its integer domain")
            normalized[field] = value
        by_id[key] = normalized
    return by_id


def no_duplicate_keys(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise ValueError("Duplicate JSON object key")
        obj[key] = value
    return obj


def load_json_strict(path):
    return json.loads(
        path.read_text(encoding="utf-8-sig"),
        object_pairs_hook=no_duplicate_keys,
        parse_constant=reject_json_constant,
    )


def reject_json_constant(_value):
    raise ValueError("Non-finite number in JSON")


def sanitize_error(raw):
    if not isinstance(raw, dict):
        return None
    sanitized = {}
    code = raw.get("code")
    if isinstance(code, str) and code in ALLOWED_ERROR_CODES:
        sanitized["code"] = code
    exception_type = raw.get("exceptionType")
    if isinstance(exception_type, str) and exception_type in ALLOWED_EXCEPTION_TYPES:
        sanitized["exceptionType"] = exception_type
    exit_code = raw.get("exitCode")
    if type(exit_code) is int and INT32_MIN <= exit_code <= INT32_MAX:
        sanitized["exitCode"] = exit_code
    subcategory = raw.get("subcategory")
    if isinstance(subcategory, str) and subcategory in ALLOWED_SUBCATEGORIES:
        sanitized["subcategory"] = subcategory
    return sanitized or None


def validated_desired_records(desired):
    validator = Draft202012Validator(load_json_strict(DESIRED_SCHEMA))
    if not validator.is_valid(desired) or type(desired["schemaVersion"]) is not int:
        raise ValueError("Invalid version 1 desired-state manifest")
    sections = {section: records(values, section) for section, values in desired["sections"].items()}
    for section, required in SECURITY_VALUES.items():
        if sections[section].keys() != required.keys():
            raise ValueError("Incomplete workstation security configuration")

    # The v1 schema names the membership and ACL sections for each department.
    group_ids = {section.split(":")[1] for section in sections if section.startswith("direct:")}
    share_ids = {section.split(":")[1] for section in sections if section.startswith("smb:")}
    if sections["groups"].keys() != group_ids or sections["shares"].keys() != share_ids:
        raise ValueError("Departmental group or share inventory does not match the managed sections")
    root_ou = desired["managedOu"].casefold()
    required_ous = {root_ou} | {
        f"ou={name},{root_ou}" for name in share_ids | {"workstations", "service accounts"}
    }
    ous = sections["ous"].keys()
    if not required_ous <= ous or any(ou != root_ou and not ou.endswith(f",{root_ou}") for ou in ous):
        raise ValueError("Invalid or incomplete managed OU inventory")
    users = sections["users"]
    if any(user["ou"] not in ous for user in users.values()):
        raise ValueError("Desired user references an unmanaged OU")
    for group in group_ids:
        direct = sections[f"direct:{group}"].keys()
        recursive = sections[f"recursive:{group}"].keys()
        if not direct <= recursive <= users.keys():
            raise ValueError("Desired membership is inconsistent or references an unmanaged user")

    share_root = identifier(desired["shareRoot"])
    for share in share_ids:
        if sections["shares"][share]["path"] != f"{share_root}\\{share}":
            raise ValueError("Desired share path does not match its managed directory")
        for kind in ("smb", "ntfs"):
            acl = sections[f"{kind}:{share}"]
            if acl.keys() != {share}:
                raise ValueError("Desired ACL does not describe its managed share")
            aces = acl[share]["entries"]
            required_principals = {"s-1-5-32-544", f"sg-{share}"}
            if kind == "ntfs":
                required_principals.add("s-1-5-18")
            if not required_principals <= {ace["principal"] for ace in aces if ace["type"] == "allow"}:
                raise ValueError("Desired ACL is missing a required principal's grant")
            if len(aces) != len({json.dumps(ace, sort_keys=True) for ace in aces}):
                raise ValueError("Desired ACL contains duplicate normalized entries")
    return sections


def compare(desired, observed):
    desired_sections = validated_desired_records(desired)
    if not isinstance(observed, dict):
        raise ValueError("Snapshot must be a JSON object")
    if type(observed.get("schemaVersion")) is not int or observed["schemaVersion"] != 1:
        raise ValueError("Unsupported snapshot schema")
    observed_sections = observed.get("sections")
    if not isinstance(observed_sections, dict):
        raise ValueError("Snapshot sections must be an object")
    controller = identifier(desired["controller"])
    workstation = identifier(desired["workstation"])
    role = identifier(observed["role"])
    if role not in {controller, workstation} or identifier(observed["scope"]) != identifier(desired["domain"]):
        raise ValueError("Snapshot scope or role does not match manifest")
    results = []
    for section, expected_by_id in sorted(desired_sections.items()):
        if (section in SECURITY_VALUES) != (role == workstation):
            continue
        if section not in observed_sections:
            results.append({"section": section, "status": "NOT_EVALUATED",
                            "reason": "Observation unavailable or not applicable"})
            continue
        packet = observed_sections[section]
        try:
            if not isinstance(packet, dict) or packet.keys() - {"status", "records", "error"}:
                raise ValueError("Invalid snapshot section")
            status = packet["status"]
            if status == "error" and packet["records"] == []:
                entry = {"section": section, "status": "COLLECTION_ERROR",
                         "reason": "Section collection did not complete"}
                diagnostic = sanitize_error(packet.get("error"))
                if diagnostic:
                    entry["diagnostic"] = diagnostic
                results.append(entry)
                continue
            if "error" in packet:
                raise ValueError("Unexpected collection error diagnostic")
            if status == "skipped" and packet["records"] == []:
                results.append({"section": section, "status": "NOT_EVALUATED",
                                "reason": "Observation unavailable or not applicable"})
                continue
            if status != "ok":
                raise ValueError("Invalid snapshot section status or records")
            actual_by_id = records(packet["records"], section)
        except (KeyError, TypeError, ValueError):
            results.append({"section": section, "status": "COLLECTION_ERROR",
                            "reason": "Invalid or contradictory snapshot section"})
            continue
        if not expected_by_id and not actual_by_id:
            results.append({"section": section, "status": "COMPLIANT",
                            "reason": "Group membership is empty as specified"})
        for key in sorted(expected_by_id.keys() | actual_by_id.keys()):
            wanted, actual = expected_by_id.get(key), actual_by_id.get(key)
            if key not in expected_by_id:
                status = "UNEXPECTED"
            elif key not in actual_by_id:
                status = "MISSING"
            elif wanted == actual:
                status = "COMPLIANT"
            else:
                status = "INCORRECT"
            results.append(dict(section=section, id=key, status=status, expected=wanted,
                                observed=actual))
    if not results:
        raise ValueError("Comparison produced no evaluated checks")
    return dict(schemaVersion=1, scope=identifier(desired["domain"]), role=role, results=results)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("desired", type=Path)
    parser.add_argument("snapshot", type=Path)
    args = parser.parse_args()
    try:
        desired = load_json_strict(args.desired)
        snapshot = load_json_strict(args.snapshot)
        report = compare(desired, snapshot)
    except (OSError, KeyError, AttributeError, TypeError, ValueError):
        print("Invalid or unreadable manifest or snapshot.", file=sys.stderr)
        return 2
    print(json.dumps(report, sort_keys=True, indent=2))
    return int(any(result["status"] != "COMPLIANT" for result in report["results"]))


if __name__ == "__main__":
    sys.exit(main())
