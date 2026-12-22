# Implementation: job-runner

- **Code:** `src/app/COBJCL.cbl`, `src/app/JCLFILE.cbl`, `src/copy/JFILREC.cpy`.
- **Tests:** `tests/golden/` (`cases.txt` says which proves what). Each job
  runs in an empty directory with a stopped clock.
- **Deviations from the spec:** none.
- **Follow-ups:** user-defined commands (UDCs) and command files; `CHGROUP`;
  `LISTFTEMP`; `STREAM` with a time.
