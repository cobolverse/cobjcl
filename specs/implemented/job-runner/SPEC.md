---
id: job-runner
title: Run the jobs of a stream
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [cobjcl]
---

# The job runner

## Problem

HP 3000 job streams outlived the machine. To read one, test one or move one,
something has to run it.

## Behaviour

`cobjcl [--root DIR] [--var NAME=VALUE]... [--char C] JOBFILE` (`-`: stdin)
runs every job in the stream and lists it on stdout, as `$STDLIST` would show
it. What each command does is in [docs/COMMANDS.md](../../../docs/COMMANDS.md),
which is part of this spec.

**A job** is from `!JOB [name,]user.account[,group]` to `!EOJ` or the next
`!JOB`. Its commands run in order, each listed before it runs. An error ends
the job (`REMAINDER OF JOB FLUSHED.`), unless `CONTINUE` was the command before
or `HPAUTOCONT` is TRUE. A warning doesn't. Both set `CIERROR`.

**Files** are under `--root`: `NAME.GROUP.ACCOUNT` is `ACCOUNT/GROUP/NAME`.
Temporary files are gone when the job ends. A file equation with a `DEV` that
isn't a disc makes a spool file, `HPSPOOL/OUT/O<job><nn>`.

**Programs** run in the logon group's directory. Each file equation reaches
them as `DD_<name>`, where GnuCOBOL looks up `ASSIGN TO "<name>"`; `INFO=` is
the argument, `PARM=` the variable `HPPARM`; the lines after the command are
the input. Afterwards `JCW` is 0, `FATAL` plus the exit status, or `SYSTEM`
plus the signal, and anything but 0 is an error.

**Streams** started with `STREAM` run after the current one, in order.

**Job numbers** count up in a root. cobjcl processes that run jobs in one
root at the same time give each job its own number, and so its own
temporary files.

**Exit status:** 0, all jobs ended well; 1, one was flushed or a streamed file
had no job; 2, nothing could run.

**Environment:**

| Variable | Use |
|---|---|
| `COBJCL_COBFLAGS` | extra `cobc` options for `COB85XLK` and `COB85XLG` |
| `COBJCL_CLOCK` | `YYYYMMDDHHMM`: a stopped clock, for tests |
| `COBJCL_RESULT` | a file (from the root) that gets `status`, `jcw`, `cierror` and `vars` |
| `COBJCL_ANNOTATE` | the job file's path in a GitHub annotation for the error |

**Limits:** 5,000 lines of 280 characters in a stream, 50 streams, 50 file
equations, 20 blocks inside each other, 200 variables. Past one, an error,
never a cut line.

**Trust.** A job runs programs, as a shell script does: run only jobs you would
run as a script. What a job writes in a file name or `INFO=` can't become a
shell command.

## Compatibility

New.

## Non-goals

IBM JCL. User names, passwords and security: any `JOB` logs on, and passwords
in it are not listed. TurboIMAGE, VPLUS, MPE file types and record sizes.
