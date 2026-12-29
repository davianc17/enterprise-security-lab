"""Run the Linux validator against fake guest commands, including on Git Bash."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
BASH = os.environ.get("LAB_TEST_BASH", "bash")
COMMANDS = {
    "hostname": 'printf "%s\\n" "$TEST_HOST"',
    "ip": """
case "$*" in
  "-o -4 addr show dev ens33")
    echo "2: ens33 inet ${TEST_IP}/24 scope global ens33" ;;
  "-4 route show table all default")
    printf "%s" "$TEST_ROUTE" ;;
  "-6 route show table all default") ;;
  *) exit 9 ;;
esac
""",
    "timedatectl": 'echo yes',
    "systemctl": 'if [[ $2 == "$TEST_DOWN" ]]; then echo inactive; exit 3; fi; echo active',
    "ss": 'if [[ $TEST_SS_FAIL == yes ]]; then exit 8; fi; echo "LISTEN 0 128 0.0.0.0:22"',
    "sysctl": 'echo "$TEST_FORWARD"',
}


class LinuxValidationTests(unittest.TestCase):
    def run_validator(self, role, *, interface="ens33", **overrides):
        with tempfile.TemporaryDirectory() as workspace:
            commands = Path(workspace)
            for name, body in COMMANDS.items():
                script = commands / name
                script.write_bytes(("#!/usr/bin/env bash\n" + body + "\n").encode())
                script.chmod(0o755)

            # A Bash wrapper makes the Python executable discoverable on Windows.
            python = commands / "python3"
            python.write_bytes(b'#!/usr/bin/env bash\nexec "$TEST_PYTHON" "$@"\n')
            python.chmod(0o755)
            env = dict(
                os.environ,
                TEST_PYTHON=Path(sys.executable).as_posix(),
                TEST_COMMANDS=commands.as_posix(),
                TEST_HOST=role.lower(),
                TEST_IP="192.168.50.40" if role == "SIEM-01" else "192.168.50.30",
                TEST_ROUTE="default via 192.168.61.2 dev ens34" if role == "SIEM-01" else "",
                TEST_DOWN="",
                TEST_FORWARD="0",
                TEST_SS_FAIL="no",
            )
            env.update(overrides)
            return subprocess.run(
                [BASH, "-c", 'export PATH="$(cd "$TEST_COMMANDS" && pwd):$PATH"; '
                 'exec bash scripts/validation/test-lab-linux.sh "$@"', "--", role, interface],
                cwd=ROOT, env=env, text=True, capture_output=True, timeout=30,
            )

    def assert_report(self, run, exit_code, expected):
        self.assertEqual(run.returncode, exit_code, run.stderr + run.stdout)
        report = json.loads(run.stdout)
        self.assertTrue(report["timestampUtc"].endswith("+00:00"))
        statuses = {check["id"]: check["status"] for check in report["checks"]}
        for key, status in expected.items():
            self.assertEqual(statuses.get(key), status, run.stdout)
        return statuses

    def test_linux_role(self):
        self.assert_report(self.run_validator("LINUX-01"), 0, {
            "corplab-address": "PASS", "default-route": "PASS",
            "ssh-listener": "PASS", "wazuh-agent": "PASS",
        })

    def test_siem_role(self):
        self.assert_report(self.run_validator("SIEM-01"), 0, {
            "wazuh-manager": "PASS", "wazuh-indexer": "PASS", "wazuh-dashboard": "PASS",
            "default-route": "PASS", "net.ipv4.ip_forward": "PASS", "listeners": "SKIP",
        })

    def test_siem_drift_and_down_service(self):
        run = self.run_validator(
            "SIEM-01", TEST_ROUTE="default via 192.168.50.1 dev ens33",
            TEST_FORWARD="1", TEST_DOWN="wazuh-indexer",
        )
        self.assert_report(run, 1, {
            "default-route": "FAIL", "net.ipv4.ip_forward": "FAIL", "wazuh-indexer": "FAIL",
        })

    def test_probe_error(self):
        run = self.run_validator("LINUX-01", TEST_SS_FAIL="yes")
        self.assert_report(run, 1, {"ssh-listener": "ERROR", "wazuh-agent": "PASS"})

    def test_wrong_host_stops_probes(self):
        statuses = self.assert_report(
            self.run_validator("SIEM-01", TEST_HOST="unknown"), 1, {"host": "FAIL"},
        )
        self.assertEqual(len(statuses), 1)

    def test_invalid_arguments(self):
        run = self.run_validator("LINUX-01", interface="invalid name")
        self.assertEqual(run.returncode, 2, run.stderr)
        self.assertFalse(run.stdout)


if __name__ == "__main__":
    unittest.main()
