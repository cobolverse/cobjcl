# Command reference

What cobjcl does with each part of an MPE/iX job stream. It is part of the
[job-runner spec](../specs/implemented/job-runner/SPEC.md).

Examples start commands with `!`. `--char :` chooses another character.

## The shape of a stream

```text
!JOB NIGHTLY,MGR.ACME,PUB
!COMMENT  A command starts with ! in column 1.
!RUN REPORT;INFO="ALL"
this line is input for REPORT
!EOJ
```

- A line that ends in `&` goes on in the next one.
- Before a command runs, `!NAME`, `!{NAME}` and `![expression]` in it are
  replaced by their values, and `!!` by `!`.
- `ECHO`, `PRINT`, `SHOWVAR` and other commands that list something take
  `> file` and `>> file`.

## The job

| Command | What it does |
|---|---|
| `JOB [name,]user.account[,group]` | Starts a job in ACCOUNT/GROUP (default `PUB`). Any user logs on. Passwords and options such as `OUTCLASS=` are read over; passwords are left out of the listing. |
| `EOJ` | Ends it. |
| `EOD` | Ends the input lines of the program before it. |
| `COMMENT text` | Nothing. |
| `CONTINUE` | An error in the next command doesn't end the job. |
| `ESCAPE [n]` | Ends the job as an error does, with CIERROR n. |
| `STREAM [file][,char]` | Runs the jobs in the file after this one. Without a file, they are the lines that follow: `!STREAM ,#`. |
| `PAUSE n` | Waits n seconds. |
| `TELLOP text` | Writes the text on standard error, the operator's console here. |
| `SHOWTIME` | The date and time. |

## Decisions

`IF expression [THEN]`, `ELSEIF expression [THEN]`, `ELSE`, `ENDIF`,
`WHILE expression [DO]`, `ENDWHILE`, up to 20 inside each other. An `IF` whose
expression has an error counts as false.

## Variables and JCWs

| Command | What it does |
|---|---|
| `SETVAR name expression` | Sets a variable. Text that isn't an expression is kept as text. |
| `SHOWVAR [name[,name...]]` | Shows variables; `@` `?` `#` are patterns. Without a name, those the job made. |
| `DELETEVAR name[,name...]` | Deletes them. |
| `SETJCW name = value` | 0 to 65535. JCWs and variables are one table. |
| `SHOWJCW [name]` | The numbers. |
| `ERRCLEAR` | CIERROR, HPCIERR and HPCIERRMSG as if nothing had happened. |
| `CALC expression` | Shows the value, a number also in hexadecimal and octal, and sets HPRESULT. |
| `INPUT name[;PROMPT=text] [< file]` | One line of the file, or the next line of the stream. |
| `ECHO text` | Lists the text. |

Set by cobjcl: `JCW`, `CIERROR`, `HPCIERR`, `HPCIERRMSG`, `HPRESULT`; and,
read-only, `HPJOBNUM` `HPJOBNAME` `HPUSER` `HPGROUP` `HPACCOUNT` `HPYEAR`
`HPYYYY` `HPMONTH` `HPDATE` `HPDAY` `HPHOUR` `HPMINUTE` `HPINTERACTIVE`. Set
`HPAUTOCONT` to TRUE to have CONTINUE before every command.

The [expressions spec](../specs/implemented/expressions/SPEC.md) has the
operators and functions. The runner adds `FINFO(file,item)` with two items:
0 or `"EXISTS"`, and 19 or `"EOF"` (the number of lines; 0 if there is no such
file).

## Files

`NAME.GROUP.ACCOUNT` is `ROOT/ACCOUNT/GROUP/NAME`. `./x` and `/x` are paths
from the logon group and the root. `$STDIN`, `$STDLIST`, `$NULL`, `$NEWPASS`,
`$OLDPASS` and `*NAME` (through its file equation) work where a file does.

| Command | What it does |
|---|---|
| `FILE name[=file][,domain][;DEV=device][;TEMP]` | A file equation, at most 50. With a `DEV` that isn't `DISC`, each use makes a spool file, `HPSPOOL/OUT/O<job><nn>`. `REC=`, `ACC=` and the like are accepted and do nothing. |
| `RESET name` / `RESET @` | Forgets one, or all. |
| `LISTEQ` | Lists them. |
| `BUILD file[;TEMP]` | Makes an empty file. |
| `COPY from,to[;NO]` | Replaces an existing `to`, unless `NO`. |
| `RENAME old,new[,TEMP]` | |
| `PURGE file[,TEMP]` | Nothing to purge is a warning. |
| `SAVE $OLDPASS,name` / `SAVE name` | Makes a temporary file permanent. |
| `PRINT file[;OUT=file][;START=m][;END=n][;NUM]` | |
| `LISTF [pattern[.group[.account]]]` (`LISTFILE`) | The names of the permanent files. |

## Programs

| Command | What it does |
|---|---|
| `RUN program[;INFO="text"][;PARM=n][;STDIN=file][;STDLIST=file]` (`XEQ`) | Runs it in the logon group's directory. Other options are accepted and do nothing. |
| `program` | The same, for a program in the logon group or `PUB`. |
| `COB85XLK source[,program[,listing]]` | Compiles and links with GnuCOBOL. Without a program, into `$OLDPASS`. |
| `COB85XLG source[,listing]` | And runs it. |

In the program, `SELECT ... ASSIGN TO "EMPIN"` opens what `FILE EMPIN=` names,
`ACCEPT ... FROM COMMAND-LINE` is `INFO`, and the environment variable `HPPARM`
is `PARM`. Any Linux program or script with the execute bit will do; it reads
the variables `DD_<name>` for the paths.

Afterwards `JCW` is 0, 32768 plus the exit status, or 49152 plus the signal.

## Error numbers

`CIERR n` in the listing, `CIERROR` in the job.

Taken from MPE/iX, for the same situation:

| Number | Meaning |
|---|---|
| 383 | PURGE: there was no such file (a warning) |
| 625 | the program can't be loaded |
| 900 | INPUT: no more lines |
| 907 | LISTF: nothing matches |
| 975 | unknown command |
| 976 | the program ended in an error |
| 8122 | too many variables |

All but 383 were checked against HP documentation or listings on the web;
383 is from memory, as is the wording of `*** EXPRESSION TRUE` and
`REMAINDER OF JOB FLUSHED.` Corrections are welcome.

cobjcl's own, from 20000, so that nobody looks one up in an HP manual:

| Number | Meaning |
|---|---|
| 20010 | syntax error in the command |
| 20011 | no such variable |
| 20014 | the command is too long once values are in it |
| 20015 | `]` or `}` missing after `!` |
| 20020 to 20022 | IF and WHILE blocks: too deep, not closed, nothing to close |
| 20023, 20024 | a system variable; not a name for a variable |
| 20025 | ESCAPE without a number |
| 20030 | not a name for a file |
| 20031, 20032 | file equations: more than 50; none of that name |
| 20033, 20034, 20035 | the file isn't there; is already there; the host refused |
| 20040 | the program didn't compile |
| 20041 | more than 50 STREAM commands |
| 20110 to 20119 | an expression error: 20100 plus the status in the expressions spec |

## What is different from MPE/iX

- Accounts, groups and users aren't checked or created with commands: a
  group's directory is made when a file goes into it.
- `BUILD`, `PURGE` and `RENAME` work on permanent files unless `TEMP` is there.
  Everything else takes a temporary file of that name first. `LISTF` shows
  permanent files only, and has no detail levels.
- Files are Linux files: no record size, no limit, no lockwords.
- A program that ends with a nonzero exit status has failed, whatever the
  number. On MPE/iX a program sets JCW itself.
- One cobjcl runs one job at a time, in order. `STREAM ;AT=` and priorities
  do nothing. Several cobjcl processes can run jobs in one root at once; each
  job gets its own number and temporary files.

## What is missing

- User-defined commands (UDCs) and command files, with `RETURN` and `OPTION`.
- `CHGROUP`, `LISTFTEMP`, `SHOWJOB`, `STORE`, `RESTORE`, `FTP`, `EDITOR`,
  `FCOPY`, `SORT` and the other subsystems.
- TurboIMAGE and VPLUS.
- Expression functions `HEX`, `OCTAL`, `CHR`, `ORD`, `TYPEOF`, `SETVAR`,
  `INPUT`, `WORD`, `EDIT`, `REPL`, `XWORD`, `FQUALIFY`, `JINFO`, `PINFO`, and
  the bit operators (`BAND`, `LSL`...).

An unknown command is error 975, never skipped.
