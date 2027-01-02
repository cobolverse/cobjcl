# Implementation: job-runner

- **Code:** `src/app/COBJCL.cbl`, `src/app/JCLFILE.cbl`, `src/copy/JFILREC.cpy`.
- **Tests:** `tests/golden/` (`cases.txt` says which proves what). Each job
  runs in an empty directory with a stopped clock. `tests/concurrent/`
  starts jobs in one root at the same time (TC-JOB-020).
- **Job numbers:** a job claims its number by making `.cobjcl/J<n>`, which
  fails if another process has it; `.cobjcl/jobnum` is where the search
  starts, replaced by a rename.
- **Deviations from the spec:** none.
- **Follow-ups:** user-defined commands (UDCs) and command files; `CHGROUP`;
  `LISTFTEMP`; `STREAM` with a time.
