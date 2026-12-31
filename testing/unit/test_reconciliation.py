"""Synthetic desired-state and observed-state cases with no machine probes."""

import copy
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "config/lab-desired.v1.json"
SCRIPT = ROOT / "scripts/validation/compare_lab_state.py"
SPEC = importlib.util.spec_from_file_location("lab_compare", SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class ReconciliationTests(unittest.TestCase):
    def setUp(self):
        self.desired = json.loads(MANIFEST.read_text(encoding="utf-8"))
        self.snapshot = {
            "schemaVersion": 1,
            "role": "dc-01",
            "scope": "CORP.SENTINEL.TEST",
            "sections": {
                section: {"status": "ok", "records": copy.deepcopy(records)}
                for section, records in self.desired["sections"].items()
                if not section.startswith("security:")
            },
        }

    def result(self):
        report = MODULE.compare(self.desired, self.snapshot)
        return {(row["section"], row.get("id")): row["status"] for row in report["results"]}

    def matching_snapshot(self, desired, role):
        return dict(self.snapshot, role=role, sections={
            section: {"status": "ok", "records": copy.deepcopy(values)}
            for section, values in desired["sections"].items()
            if section.startswith("security:") == (role == "WS-01")
        })

    def test_matching_inventory_and_normalization(self):
        share = self.snapshot["sections"]["shares"]["records"][0]
        share.update(id=share["id"].upper(), path=share["path"].lower().replace("\\", "/") + "/")
        for ace in self.snapshot["sections"]["ntfs:it"]["records"][0]["entries"]:
            ace["rights"] ^= MODULE.SYNCHRONIZE
            ace["principal"] = ace["principal"].upper()
        self.assertEqual(set(self.result().values()), {"COMPLIANT"})

    def test_missing_and_unexpected_scoped_records(self):
        records = self.snapshot["sections"]["ous"]["records"]
        removed = records.pop()
        records.append({"id": "unlisted-ou"})
        self.snapshot["sections"]["unmanaged-forest"] = {"status": "ok", "records": [{"id": "unrelated"}]}
        result = self.result()
        self.assertEqual(result[("ous", removed["id"])], "MISSING")
        self.assertEqual(result[("ous", "unlisted-ou")], "UNEXPECTED")
        self.assertNotIn(("unmanaged-forest", "unrelated"), result)

    def test_incorrect_ntfs_permissions_and_smb_deny(self):
        acl = self.snapshot["sections"]["ntfs:it"]["records"][0]["entries"]
        acl[-1].update(rights=1, inherited=True, inheritanceFlags=0)
        smb = self.snapshot["sections"]["smb:it"]["records"][0]["entries"]
        smb.append({"principal": "sg-it", "type": "deny", "rights": "change"})
        result = self.result()
        self.assertEqual(result[("ntfs:it", "it")], "INCORRECT")
        self.assertEqual(result[("smb:it", "it")], "INCORRECT")

    def test_nested_membership_even_with_same_recursive_leaves(self):
        direct = self.snapshot["sections"]["direct:sg-it"]["records"]
        removed = direct.pop()
        direct.append({"id": "unlisted-group", "type": "group"})
        result = self.result()
        self.assertEqual(result[("direct:sg-it", "unlisted-group")], "UNEXPECTED")
        self.assertEqual(result[("direct:sg-it", removed["id"])], "MISSING")
        self.assertEqual(result[("recursive:sg-it", removed["id"])], "COMPLIANT")

    def test_partial_failure_and_absent_snapshot_do_not_become_missing(self):
        self.snapshot["sections"]["users"] = {"status": "error", "records": []}
        del self.snapshot["sections"]["ntfs:it"]
        self.snapshot["sections"]["recursive:sg-it"] = {"status": "skipped", "records": []}
        result = self.result()
        self.assertEqual(result[("users", None)], "COLLECTION_ERROR")
        self.assertEqual(result[("ntfs:it", None)], "NOT_EVALUATED")
        self.assertEqual(result[("recursive:sg-it", None)], "NOT_EVALUATED")
        self.assertEqual(result[("smb:it", "it")], "COMPLIANT")

    def test_collection_error_propagates_only_sanitized_diagnostics(self):
        self.snapshot["role"] = "WS-01"
        self.snapshot["sections"] = {
            "security:audit": {
                "status": "error",
                "records": [],
                "error": {
                    "code": "auditpol_exit_nonzero",
                    "exceptionType": "System.InvalidOperationException",
                    "exitCode": 4,
                    "subcategory": "audit-logon",
                    "message": "secret-account at C:\\Sensitive",
                    "extra": "drop-me",
                },
            }
        }
        report = MODULE.compare(self.desired, self.snapshot)
        audit_row = [r for r in report["results"] if r["section"] == "security:audit"][0]
        self.assertEqual(audit_row["status"], "COLLECTION_ERROR")
        self.assertEqual(
            audit_row["diagnostic"],
            {
                "code": "auditpol_exit_nonzero",
                "exceptionType": "System.InvalidOperationException",
                "exitCode": 4,
                "subcategory": "audit-logon",
            },
        )
        self.assertNotIn("secret-account", json.dumps(report))

    def test_sanitize_error_drops_token_shaped_non_allowlisted_values(self):
        self.snapshot["role"] = "WS-01"
        self.snapshot["sections"] = {
            "security:audit": {
                "status": "error",
                "records": [],
                "error": {
                    "code": "secret_token_leaked",
                    "exceptionType": "Leaky.SecretToken",
                    "subcategory": "audit-secret-token",
                    "exitCode": True,
                },
            }
        }
        report = MODULE.compare(self.desired, self.snapshot)
        audit_row = [r for r in report["results"] if r["section"] == "security:audit"][0]
        self.assertEqual(audit_row["status"], "COLLECTION_ERROR")
        self.assertNotIn("diagnostic", audit_row)
        dumped = json.dumps(report)
        self.assertNotIn("secret_token_leaked", dumped)
        self.assertNotIn("Leaky.SecretToken", dumped)
        self.assertNotIn("audit-secret-token", dumped)

    def test_diagnostic_matching_and_exit_code_domain(self):
        for value in (-2147483649, -2147483648, 0, 2147483647, 2147483648, True, 4.0, "4"):
            with self.subTest(exit_code=value):
                raw = {
                    "code": "auditpol_exit_\u00adnonzero",
                    "exceptionType": "system.invalidoperationexception",
                    "subcategory": "AUDIT-LOGON",
                    "exitCode": value,
                }
                wanted = {"exitCode": value} if type(value) is int and -2147483648 <= value <= 2147483647 else None
                self.assertEqual(MODULE.sanitize_error(raw), wanted)

    def test_manifest_and_snapshot_validation_matrix(self):
        # Exercise every managed section with matched bad inputs, then against a valid manifest.
        for section, expected in self.desired["sections"].items():
            role = "WS-01" if section.startswith("security:") else "DC-01"
            original = expected[0]
            duplicate = [*expected, dict(original, id=original["id"].upper())]
            for name, invalid in (
                ("wrong shape", {}),
                ("missing field", [{key: value for key, value in original.items() if key != "id"}]),
                ("duplicate identifier", duplicate),
            ):
                with self.subTest(section=section, defect=name):
                    desired = dict(self.desired, sections=dict(self.desired["sections"], **{section: invalid}))
                    observed = self.matching_snapshot(desired, role)
                    with self.assertRaises(ValueError):
                        MODULE.compare(desired, observed)
                    result = MODULE.compare(self.desired, observed)["results"]
                    self.assertEqual([row["status"] for row in result if row["section"] == section],
                                     ["COLLECTION_ERROR"])
            with self.subTest(section=section, defect="missing section"):
                desired = copy.deepcopy(self.desired)
                del desired["sections"][section]
                with self.assertRaises(ValueError):
                    MODULE.compare(desired, dict(self.snapshot, role=role, sections={}))
            with self.subTest(section=section, defect="missing observed record"):
                observed = dict(self.snapshot, role=role, sections={
                    section: {"status": "ok", "records": expected[1:]}
                })
                result = MODULE.compare(self.desired, observed)["results"]
                self.assertIn((original["id"].casefold(), "MISSING"),
                              [(row.get("id"), row["status"]) for row in result if row["section"] == section])

    def test_matching_inputs_cannot_hide_invalid_domains_or_incomplete_coverage(self):
        for section, index, changes in (
            ("users", 0, {"enabled": 1}),
            ("users", 0, {"ou": "ou=outside"}),
            ("groups", 0, {"category": "invalid"}),
            ("shares", 0, {"enumeration": "invalid"}),
            ("direct:sg-it", 0, {"id": "user-outside-inventory"}),
            ("recursive:sg-it", 0, {"id": "user-outside-inventory"}),
            ("smb:it", 0, {"entries": [{"principal": "sg-it", "type": "allow", "rights": "invalid"}]}),
            ("ntfs:it", 0, {"entries": [{
                "principal": "sg-it", "type": "allow", "rights": 2**32,
                "inherited": False, "inheritanceFlags": 3, "propagationFlags": 0,
            }]}),
            ("security:audit", 0, {"value": 4}),
            ("security:audit", 0, {"value": -1}),
            ("security:audit", 0, {"value": True}),
            ("security:firewall", 0, {"value": 1}),
            ("security:policy", 0, {"value": 2}),
            ("security:policy", 1, {"value": 599941}),
        ):
            with self.subTest(section=section, changes=changes):
                desired = copy.deepcopy(self.desired)
                desired["sections"][section][index].update(changes)
                role = "WS-01" if section.startswith("security:") else "DC-01"
                observed = self.matching_snapshot(desired, role)
                with self.assertRaises(ValueError):
                    MODULE.compare(desired, observed)
        for section in ("ous", "groups", "users", "shares", "smb:it", "ntfs:it", *MODULE.SECURITY_VALUES):
            with self.subTest(truncated=section):
                desired = copy.deepcopy(self.desired)
                desired["sections"][section] = desired["sections"][section][1:]
                role = "WS-01" if section.startswith("security:") else "DC-01"
                observed = self.matching_snapshot(desired, role)
                with self.assertRaises(ValueError):
                    MODULE.compare(desired, observed)
        for section in ("smb:it", "ntfs:it"):
            with self.subTest(incomplete_acl=section):
                desired = copy.deepcopy(self.desired)
                aces = desired["sections"][section][0]["entries"]
                aces[:] = [ace for ace in aces if ace["principal"] != "sg-it"]
                observed = self.matching_snapshot(desired, "DC-01")
                with self.assertRaises(ValueError):
                    MODULE.compare(desired, observed)
        for key, value in (("domain", "other.test"), ("workstation", "WS-02")):
            with self.subTest(substitution=key):
                observed_key = {"domain": "scope", "workstation": "role"}[key]
                observed = dict(self.snapshot, role="WS-01")
                observed[observed_key] = value
                with self.assertRaises(ValueError):
                    MODULE.compare(dict(self.desired, **{key: value}), observed)

    def test_membership_empty_matches_but_missing_or_contradictory_packets_do_not(self):
        for section in ("direct:sg-it", "recursive:sg-it"):
            self.desired["sections"][section] = []
            self.snapshot["sections"][section]["records"] = []
        self.assertEqual(self.result()[("direct:sg-it", None)], "COMPLIANT")
        self.assertEqual(self.result()[("recursive:sg-it", None)], "COMPLIANT")
        del self.snapshot["sections"]["direct:sg-it"]
        self.assertEqual(self.result()[("direct:sg-it", None)], "NOT_EVALUATED")
        section = "recursive:sg-it"
        for packet in (
            None,
            {"status": "ok"},
            {"status": "ok", "records": [], "error": None},
            {"status": "skipped", "records": [], "error": {"code": "probe_exception"}},
            {"status": "skipped", "records": [{"id": "member", "type": "user"}]},
            {"status": "error", "records": [{"id": "member", "type": "user"}]},
            {"status": "unknown", "records": []},
        ):
            with self.subTest(packet=packet):
                self.snapshot["sections"][section] = packet
                self.assertEqual(self.result()[(section, None)], "COLLECTION_ERROR")

    def test_fail_closed_duplicate_keys_empty_manifest_and_required_sections(self):
        with tempfile.TemporaryDirectory() as directory:
            tmp = Path(directory)
            valid_ws = self.matching_snapshot(self.desired, "WS-01")
            valid_snap_path = tmp / "valid-ws.json"
            valid_snap_path.write_text(json.dumps(valid_ws), encoding="utf-8")

            # Duplicate key in nested snapshot object
            dup_snap = (
                '{"schemaVersion":1,"role":"WS-01","scope":"corp.sentinel.test",'
                '"sections":{"security:firewall":{"status":"error","records":[]},'
                '"security:firewall":{"status":"ok","records":'
                + json.dumps(self.desired["sections"]["security:firewall"])
                + '},"security:policy":{"status":"ok","records":'
                + json.dumps(self.desired["sections"]["security:policy"])
                + '},"security:audit":{"status":"ok","records":'
                + json.dumps(self.desired["sections"]["security:audit"])
                + '}}}'
            )
            dup_snap_path = tmp / "dup-snap.json"
            dup_snap_path.write_text(dup_snap, encoding="utf-8")
            self.assertEqual(
                subprocess.run([sys.executable, str(SCRIPT), str(MANIFEST), str(dup_snap_path)], capture_output=True).returncode,
                2,
            )
            for label, raw_snapshot in (
                ("nested status", json.dumps(valid_ws).replace('"status": "ok"', '"status": "error", "status": "ok"', 1)),
                ("nested ACL", json.dumps(self.snapshot).replace('"rights":', '"rights": 0, "rights":', 1)),
                ("non-finite number", json.dumps(valid_ws).replace('"value": true', '"value": NaN', 1)),
            ):
                with self.subTest(label=label):
                    dup_snap_path.write_text(raw_snapshot, encoding="utf-8")
                    result = subprocess.run(
                        [sys.executable, str(SCRIPT), str(MANIFEST), str(dup_snap_path)], capture_output=True,
                    )
                    self.assertEqual(result.returncode, 2)

            # Duplicate key in manifest
            raw_manifest = MANIFEST.read_text(encoding="utf-8")
            dup_manifest_path = tmp / "dup-manifest.json"
            dup_manifest_path.write_text(
                raw_manifest.replace('"schemaVersion": 1,', '"schemaVersion": 1, "schemaVersion": 1,', 1),
                encoding="utf-8",
            )
            self.assertEqual(
                subprocess.run([sys.executable, str(SCRIPT), str(dup_manifest_path), str(valid_snap_path)], capture_output=True).returncode,
                2,
            )

            # Empty desired-state sections
            empty_manifest = copy.deepcopy(self.desired)
            empty_manifest["sections"] = {}
            empty_manifest_path = tmp / "empty-manifest.json"
            empty_manifest_path.write_text(json.dumps(empty_manifest), encoding="utf-8")
            self.assertEqual(
                subprocess.run([sys.executable, str(SCRIPT), str(empty_manifest_path), str(valid_snap_path)], capture_output=True).returncode,
                2,
            )

            # Empty individual desired-state section
            empty_sec = copy.deepcopy(self.desired)
            empty_sec["sections"]["security:audit"] = []
            with self.assertRaises(ValueError):
                MODULE.compare(empty_sec, valid_ws)

            # Missing required WS-01 section
            missing_ws = copy.deepcopy(self.desired)
            del missing_ws["sections"]["security:audit"]
            with self.assertRaises(ValueError):
                MODULE.compare(missing_ws, valid_ws)

            # Missing required DC-01 share ACL section
            missing_dc = copy.deepcopy(self.desired)
            del missing_dc["sections"]["smb:it"]
            with self.assertRaises(ValueError):
                MODULE.compare(missing_dc, self.snapshot)

            # Colliding controller and workstation roles
            colliding = copy.deepcopy(self.desired)
            colliding["workstation"] = colliding["controller"]
            with self.assertRaises(ValueError):
                MODULE.compare(colliding, self.snapshot)

    def test_ambiguous_identifiers_reject_observed_section(self):
        records = self.snapshot["sections"]["groups"]["records"]
        records.append({"id": records[0]["id"].upper(), "category": "security"})
        self.assertEqual(self.result()[("groups", None)], "COLLECTION_ERROR")

    def test_repeated_execution_and_input_reordering(self):
        original = MODULE.compare(self.desired, self.snapshot)
        for packet in self.snapshot["sections"].values():
            packet["records"].reverse()
            for record in packet["records"]:
                if "entries" in record:
                    record["entries"].reverse()
        self.assertEqual(original, MODULE.compare(self.desired, self.snapshot))
        self.assertEqual(original, MODULE.compare(self.desired, self.snapshot))

    def test_workstation_policy_tracks_drift_and_skipped_audit(self):
        self.snapshot["role"] = "WS-01"
        checks = copy.deepcopy(self.desired["sections"]["security:policy"])
        checks[0]["value"] = 0
        self.snapshot["sections"] = {"security:policy": {"status": "ok", "records": checks}}
        result = self.result()
        self.assertEqual(result[("security:policy", checks[0]["id"])], "INCORRECT")
        self.assertEqual(result[("security:audit", None)], "NOT_EVALUATED")
        self.assertNotIn(("users", None), result)

    def test_cli_drift_and_invalid_input_exit_codes(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "snapshot.json"
            path.write_text(json.dumps(self.snapshot), encoding="utf-8")
            command = [sys.executable, str(SCRIPT), str(MANIFEST), str(path)]
            self.assertEqual(subprocess.run(command, capture_output=True).returncode, 0)
            del self.snapshot["sections"]["shares"]
            path.write_text(json.dumps(self.snapshot), encoding="utf-8")
            drift = subprocess.run(command, capture_output=True, check=False)
            self.assertEqual(drift.returncode, 1)
            self.assertIn(b"NOT_EVALUATED", drift.stdout)
            self.snapshot["scope"] = "outside.test"
            path.write_text(json.dumps(self.snapshot), encoding="utf-8")
            self.assertEqual(subprocess.run(command, capture_output=True).returncode, 2)


if __name__ == "__main__":
    unittest.main()
