# Test cases: job-runner

| ID | Case | Expected | Test |
|---|---|---|---|
| TC-JOB-001 | A job that compiles, runs with file equations, prints and spools | exit 0; examples/payroll.job | tests/golden/payroll |
| TC-JOB-002 | WHILE, CONTINUE, a program that fails, STREAM ,# | the job goes on; the streamed job runs after it | tests/golden/monthend |
| TC-JOB-003 | Input for a program in the job | read up to the next command | tests/golden/inline |
| TC-JOB-004 | IF, ELSEIF, ELSE, WHILE, nested, in text not executed | only the right branches run | tests/golden/blocks |
| TC-JOB-005 | Blocks that don't match, conditions that fail | errors; an IF whose condition failed is false | tests/golden/block_errors |
| TC-JOB-006 | SETVAR, SHOWVAR, DELETEVAR, !NAME, ![ ] | values; errors with their numbers | tests/golden/variables |
| TC-JOB-007 | SETJCW, SHOWJCW, ERRCLEAR, ESCAPE, HPAUTOCONT | 0 to 65535; the job ends at the last ESCAPE | tests/golden/jcws |
| TC-JOB-008 | BUILD, COPY, RENAME, PURGE, SAVE, PRINT, LISTF, > and >> | files as commanded; PURGE of nothing is a warning | tests/golden/files |
| TC-JOB-009 | FILE, RESET, LISTEQ, *NAME, a printer, a loop of equations | a spool file; the loop is an error | tests/golden/equations |
| TC-JOB-010 | RUN with INFO, PARM, STDIN, STDLIST; exit status, signal, no program | INFO reaches the program unread by the shell; JCW says how it ended | tests/golden/programs |
| TC-JOB-011 | COB85XLK, COB85XLG, $NEWPASS, $OLDPASS, a program that doesn't compile | JCW FATAL and an error | tests/golden/compiles |
| TC-JOB-012 | CALC, INPUT, SHOWTIME, FINFO, &, lower case | as documented | tests/golden/text_and_time |
| TC-JOB-013 | STREAM of a file, of lines in the job; streams with no job or a long line | after the job, in order; exit 1 | tests/golden/streams |
| TC-JOB-014 | An error with no CONTINUE; passwords; the result file; the annotation | the job is flushed, exit 1; no password listed | tests/golden/flush |
| TC-JOB-015 | JOB commands, good and bad | a bad one is flushed; the next job runs | tests/golden/logon |
| TC-JOB-016 | No JOB command | exit 2, nothing listed | tests/golden/no_job |
| TC-JOB-017 | --char | another character starts commands; ! is still a reference | tests/golden/colon |
| TC-JOB-018 | Wrong command lines, --version | exit 2; the version | tests/golden/no_root, tests/golden/bad_option, tests/golden/two_files, tests/golden/no_file, tests/golden/version |
| TC-JOB-019 | A line over 280 characters | refused, exit 2; never cut | tests/golden/long_line |
| TC-JOB-020 | Jobs started at the same time in one root, by separate cobjcl processes | each gets its own job number and keeps its temporary files | tests/concurrent/test_concurrent.py |
