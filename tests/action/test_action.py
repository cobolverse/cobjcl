# SPDX-License-Identifier: MIT
"""Tests of bin/cobjcl-action, which is all action.yml does once GnuCOBOL is
there: run it as a runner would and read what it leaves for GitHub.
.github/workflows/action.yml runs the action itself."""

import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TMP = tempfile.TemporaryDirectory()  # one build of cobjcl for every test


class ActionTest(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.dir)
        shutil.copytree(ROOT / "examples", self.dir / "root")

    def run_action(self, job: str, text: str | None = None, **inputs):
        if text is not None:
            (self.dir / job).write_text(text)
        env = {**os.environ, "RUNNER_TEMP": TMP.name,
               "GITHUB_OUTPUT": str(self.dir / "output"),
               "GITHUB_STEP_SUMMARY": str(self.dir / "summary"),
               "COBJCL_JOB": job, "COBJCL_ROOT": "root", **inputs}
        res = subprocess.run([ROOT / "bin/cobjcl-action"], cwd=self.dir,
                             env=env, capture_output=True, text=True)
        out = self.dir / "output"
        lines = out.read_text().splitlines() if out.exists() else []
        self.outputs = dict(ln.split("=", 1) for ln in lines)
        return res

    def test_a_job_that_ends_well(self):
        """TC-ACT-001: outputs, variables, summary, spool file."""
        res = self.run_action("root/payroll.job")
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertEqual(self.outputs["status"], "ok")
        self.assertEqual(self.outputs["jcw"], "0")
        self.assertEqual(json.loads(self.outputs["vars"])["WEEK"], "51")
        spool = Path(self.outputs["spool"]) / "O101"
        self.assertIn("PRINTED COPY, WEEK 51", spool.read_text())
        self.assertEqual(Path(self.outputs["listing"]).read_text(),
                         res.stdout)
        summary = (self.dir / "summary").read_text()
        self.assertIn("PAYCOMP: 0004 PAID, TOTAL 13,295.00", summary)

    def test_an_error_fails_the_step(self):
        """TC-ACT-002: exit 1, status flushed, an annotation on the line."""
        res = self.run_action("bad.job",
                              "!JOB BAD,MGR.ACME\n!RUN NOSUCH\n!EOJ\n")
        self.assertEqual(res.returncode, 1)
        self.assertEqual(self.outputs["status"], "flushed")
        self.assertEqual(self.outputs["cierror"], "625")
        self.assertIn("::error file=bad.job,line=2::", res.stdout)
        self.assertNotIn("::error", (self.dir / "summary").read_text())

    def test_variables(self):
        """TC-ACT-003: one per line, a value may hold blanks and =."""
        res = self.run_action(
            "v.job", "!JOB V,MGR.ACME\n!ECHO [!A][!B]\n!EOJ\n",
            COBJCL_VARS="A=1\n\nB=x = y\r\n")
        self.assertIn("[1][x = y]", res.stdout)

    def test_the_summary_is_text(self):
        """TC-ACT-004: markup in a listing is escaped; summary can be off."""
        text = "!JOB V,MGR.ACME\n!ECHO </pre><img src=x> &amp;\n!EOJ\n"
        self.run_action("m.job", text)
        summary = (self.dir / "summary").read_text()
        self.assertIn("&lt;/pre>&lt;img src=x> &amp;amp;", summary)
        self.assertNotIn("<img", summary)
        (self.dir / "summary").unlink()
        self.run_action("m.job", text, COBJCL_SUMMARY="false")
        self.assertFalse((self.dir / "summary").exists())

    def test_wrong_inputs(self):
        """TC-ACT-005: no job file, no root: exit 2 with an error."""
        res = self.run_action("nothere.job")
        self.assertEqual(res.returncode, 2)
        self.assertIn("::error title=cobjcl::There is no job file", res.stdout)
        res = self.run_action("root/payroll.job", COBJCL_ROOT="nowhere")
        self.assertEqual(res.returncode, 2)

    def test_another_character_and_flags(self):
        """TC-ACT-006: char and cobc-flags reach the runner."""
        src = self.dir / "root/ACME/SOURCE/FREE"
        src.write_text("identification division.\nprogram-id. f.\n"
                       "procedure division.\ndisplay 'free'.\n")
        res = self.run_action(
            "c.job", ":JOB C,MGR.ACME\n:COB85XLG FREE.SOURCE\n:EOJ\n",
            COBJCL_CHAR=":", COBJCL_COBFLAGS="-free")
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn("free", res.stdout)


if __name__ == "__main__":
    unittest.main()
