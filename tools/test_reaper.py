#!/usr/bin/env python3
"""Unit tests for tools/reaper.py."""
import io
import json
import sys
import unittest
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import reaper


def run_reaper(payload: dict) -> tuple[int, str]:
    buf = io.StringIO()
    old_stdin = sys.stdin
    try:
        sys.stdin = io.StringIO(json.dumps(payload))
        with redirect_stdout(buf):
            rc = reaper.main()
    finally:
        sys.stdin = old_stdin
    return rc, buf.getvalue()


class ReaperTests(unittest.TestCase):
    def test_empty_list(self) -> None:
        rc, out = run_reaper({"ResourceTagMappingList": []})
        self.assertEqual(rc, 0)
        self.assertIn("No resources are tagged `ephemeral=true`.", out)

    def test_stator_project_not_flagged_and_account_hidden(self) -> None:
        acct = "1111" + "2222" + "3333"
        arn = f"arn:aws:ec2:us-east-1:{acct}:instance/i-0abc123"
        rc, out = run_reaper({
            "ResourceTagMappingList": [{
                "ResourceARN": arn,
                "Tags": [
                    {"Key": "ephemeral", "Value": "true"},
                    {"Key": "lab", "Value": "03"},
                    {"Key": "project", "Value": "stator"},
                ],
            }]
        })
        self.assertEqual(rc, 0)
        self.assertNotIn(acct, out)
        self.assertIn("(account)", out)
        self.assertNotIn("lack `project=stator`", out)

    def test_non_stator_project_flagged_as_stray(self) -> None:
        acct = "1111" + "2222" + "3333"
        rc, out = run_reaper({
            "ResourceTagMappingList": [
                {
                    "ResourceARN": f"arn:aws:s3:::example-bucket",
                    "Tags": [{"Key": "project", "Value": "runway"}],
                },
                {
                    "ResourceARN": f"arn:aws:ec2:us-east-1:{acct}:vpc/vpc-1",
                    "Tags": [{"Key": "project", "Value": "stator"}],
                },
            ]
        })
        self.assertEqual(rc, 0)
        self.assertIn("1 of them lack `project=stator`. The reaper must never delete those.", out)


if __name__ == "__main__":
    unittest.main()
