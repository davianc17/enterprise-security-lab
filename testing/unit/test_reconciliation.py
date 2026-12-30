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
        checks[0]["value"] = False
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
