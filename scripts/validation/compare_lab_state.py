"""Compare a desired manifest with a read-only lab snapshot. No host calls."""

import argparse
import json
import sys
from pathlib import Path


SYNCHRONIZE = 0x100000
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
        required = {"principal", "type", "rights"}
        if ntfs:
            required.update(("inherited", "inheritanceFlags", "propagationFlags"))
        if set(ace) != required:
            raise ValueError("Unexpected ACL fields")
        result = {key: identifier(ace[key]) for key in ("principal", "type")}
        if result["type"] not in {"allow", "deny"}:
            raise ValueError("Invalid ACE type")
        if ntfs:
            if type(ace["rights"]) is not int or type(ace["inherited"]) is not bool:
                raise ValueError("Invalid NTFS access mask or inheritance flag")
            result["rights"] = (ace["rights"] & 0xFFFFFFFF) & ~SYNCHRONIZE
            result["inherited"] = ace["inherited"]
            for flag in ("inheritanceFlags", "propagationFlags"):
                if type(ace[flag]) is not int or not 0 <= ace[flag] <= 3:
                    raise ValueError("Invalid NTFS inheritance or propagation mask")
                result[flag] = ace[flag]
        else:
            result["rights"] = identifier(ace["rights"])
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
            elif field in {"category", "department", "enumeration", "ou", "type"}:
                value = identifier(value)
            elif field == "enabled" and type(value) is not bool:
                raise ValueError("Enabled must be boolean")
            elif field == "value" and type(value) not in {bool, int}:
                raise ValueError("Security observations must be boolean or integer")
            normalized[field] = value
        by_id[key] = normalized
    return by_id


def compare(desired, observed):
    if type(desired.get("schemaVersion")) is not int or desired["schemaVersion"] != 1:
        raise ValueError("Unsupported desired-state schema")
    if type(observed.get("schemaVersion")) is not int or observed["schemaVersion"] != 1:
        raise ValueError("Unsupported snapshot schema")
    role = identifier(observed["role"])
    targets = {
        identifier(desired["controller"]): lambda kind: kind != "security",
        identifier(desired["workstation"]): lambda kind: kind == "security",
    }
    if role not in targets or identifier(observed["scope"]) != identifier(desired["domain"]):
        raise ValueError("Snapshot scope or role does not match manifest")
    results = []
    for section, expected in sorted(desired["sections"].items()):
        if not targets[role](section.split(":")[0]):
            continue
        expected_by_id = records(expected, section)
        packet = observed["sections"].get(section)
        if packet is None or (isinstance(packet, dict) and packet.get("status") == "skipped"):
            results.append({"section": section, "status": "NOT_EVALUATED",
                            "reason": "Observation unavailable or not applicable"})
            continue
        if not isinstance(packet, dict) or packet.get("status") != "ok":
            results.append({"section": section, "status": "COLLECTION_ERROR",
                            "reason": "Section collection did not complete"})
            continue
        try:
            actual_by_id = records(packet["records"], section)
        except (KeyError, TypeError, ValueError):
            results.append({"section": section, "status": "COLLECTION_ERROR",
                            "reason": "Invalid or ambiguous section records"})
            continue
        for key in sorted(expected_by_id.keys() | actual_by_id.keys()):
            wanted, actual = expected_by_id.get(key), actual_by_id.get(key)
            if key not in expected_by_id:
                status = "UNEXPECTED"
            elif key not in actual_by_id:
                status = "MISSING"
            elif json.dumps(wanted, sort_keys=True) == json.dumps(actual, sort_keys=True):
                status = "COMPLIANT"
            else:
                status = "INCORRECT"
            results.append(dict(section=section, id=key, status=status, expected=wanted,
                                observed=actual))
    return dict(schemaVersion=1, scope=identifier(desired["domain"]), role=role, results=results)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("desired", type=Path)
    parser.add_argument("snapshot", type=Path)
    args = parser.parse_args()
    try:
        desired = json.loads(args.desired.read_text(encoding="utf-8-sig"))
        snapshot = json.loads(args.snapshot.read_text(encoding="utf-8-sig"))
        report = compare(desired, snapshot)
    except (OSError, KeyError, AttributeError, TypeError, ValueError):
        print("Invalid or unreadable manifest or snapshot.", file=sys.stderr)
        return 2
    print(json.dumps(report, sort_keys=True, indent=2))
    return int(any(result["status"] != "COMPLIANT" for result in report["results"]))


if __name__ == "__main__":
    sys.exit(main())
