# SPDX-License-Identifier: MIT
"""Jobs that run at the same time in one root (TC-JOB-020).

Each cobjcl process runs one job that keeps a temporary file across a
pause. Started together, they must get different job numbers and keep
their own temporary files. Before job numbers were claimed, two processes
could read the same counter, take the same number and share
.cobjcl/J<n>, and the first to end deleted the other's files.
"""

import os
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COBJCL = os.path.join(ROOT, "build", "cobjcl")

JOB = """\
!JOB TOGETHER,MGR.ACME,PUB
!ECHO MINE IS !WHO > KEEP
!PAUSE 1
!PRINT KEEP
!EOJ
"""


class ConcurrentJobs(unittest.TestCase):
    def test_tc_job_020_jobs_at_the_same_time(self):
        """TC-JOB-020: sixteen jobs at once in one root, four times over."""
        self.assertTrue(os.access(COBJCL, os.X_OK), "make build first")
        work = tempfile.mkdtemp(prefix="cobjcl-concurrent-")
        self.addCleanup(shutil.rmtree, work, True)
        shutil.copytree(os.path.join(ROOT, "examples"), os.path.join(work, "root"))
        for _ in range(4):
            self.run_together(work, 16)

    def run_together(self, work, count):
        env = dict(os.environ, COBJCL_CLOCK="202612220900")
        procs = []
        for who in range(count):
            procs.append(subprocess.Popen(
                [COBJCL, "--root", "root", "--var", f"WHO={who}", "-"],
                cwd=work, env=env, stdin=subprocess.PIPE,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
            self.addCleanup(procs[-1].stdout.close)
        for p in procs:
            p.stdin.write(JOB)
            p.stdin.close()
        numbers = []
        for who, p in enumerate(procs):
            out = p.stdout.read()
            self.assertEqual(p.wait(), 0, out)
            self.assertIn(f"MINE IS {who}", out.splitlines(), out)
            numbers.append(re.search(r"JOB NUMBER = #J(\d+)", out).group(1))
        self.assertEqual(len(set(numbers)), count, numbers)
        # a job's temporary directory is gone when it ends
        left = [n for n in os.listdir(os.path.join(work, "root", ".cobjcl"))
                if re.fullmatch(r"J\d+", n)]
        self.assertEqual(left, [])


if __name__ == "__main__":
    unittest.main()
