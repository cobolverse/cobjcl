# Design: job-runner

`COBJCL` (app) reads the stream, runs the commands and owns the job's state;
`JCLFILE` (app) does host file work, so it can read one file while the listing
goes to another. Everything that can be decided without a file is in `lib`.

Commands go through `CALL "SYSTEM"` (programs, `cobc`, `ls`, `rm` of the job's
own directory). Paths come only from MPENAME, INFO is in single quotes, and
values of `HPPARM` are numbers.

Error numbers below 20000 are MPE/iX's, used only where the meaning is the
same; cobjcl's own start at 20000, so that nobody looks one up in an HP manual.

Considered: translating the job to a shell script (no listing as MPE shows
it, and errors at the wrong line); a fork per job (nothing gained: a batch
queue of one is easier to test).
