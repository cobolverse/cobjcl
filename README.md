# cobjcl

**Runs HP 3000 job streams.** Give it an MPE/iX job, `!JOB` to `!EOJ`, and it
compiles the COBOL, runs the programs, follows the file equations and the
JCWs, and prints the listing. It runs on Linux, as a GitHub Action, and in the
browser. The runner is itself a COBOL program.

**[Try it: cobolverse.github.io/cobjcl](https://cobolverse.github.io/cobjcl/)**

[![CI](https://github.com/cobolverse/cobjcl/actions/workflows/ci.yml/badge.svg)](https://github.com/cobolverse/cobjcl/actions/workflows/ci.yml)
[![Pages](https://github.com/cobolverse/cobjcl/actions/workflows/pages.yml/badge.svg)](https://github.com/cobolverse/cobjcl/actions/workflows/pages.yml)

![A payroll job in the page's editor and its listing beside it](docs/page.png)

This is about the HP 3000's job language, not IBM's JCL (`//STEP EXEC`).

## On your machine

```sh
git clone https://github.com/cobolverse/cobjcl && cd cobjcl
make setup build                # GnuCOBOL 3.2; Ubuntu 26.04 has it
build/cobjcl --root examples examples/payroll.job
```

```text
!JOB PAYROLL,MGR.ACME,PUB;OUTCLASS=LP,1
!SETVAR WEEK 51
!IF NOT FINFO("PAYPROG","EXISTS") THEN
!  COB85XLK PAYCOMP.SOURCE,PAYPROG
!ENDIF
!FILE EMPIN=EMPWK!WEEK.DATA
!FILE PAYRPT=PAY!WEEK.DATA,NEW
!RUN PAYPROG;INFO="ACME PAYROLL, WEEK !WEEK"
!PRINT PAY!WEEK.DATA
!EOJ
```

`EMPWK51.DATA.ACME` is the file `examples/ACME/DATA/EMPWK51`. A program finds
its files with plain COBOL: `SELECT EMP-FILE ASSIGN TO "EMPIN"` opens what the
job's `FILE EMPIN=` names.

```text
cobjcl [--root DIR] [--var NAME=VALUE]... [--char C] JOBFILE    (- is stdin)
```

It exits with 0 if every job ended well, 1 if an error flushed one, and 2 if
nothing could run. **[docs/COMMANDS.md](docs/COMMANDS.md)** has every command,
the error numbers, and what differs from MPE/iX.

A job runs programs, as a shell script does. Only run jobs you trust.

## In GitHub Actions

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: cobolverse/cobjcl@main
    id: payroll
    with:
      job: jobs/payroll.job
      root: hp3000            # hp3000/ACME/DATA/EMPWK51
      vars: |
        WEEK=51
  - run: echo "JCW was ${{ steps.payroll.outputs.jcw }}"
```

The action installs GnuCOBOL with
[punchcard](https://github.com/cobolverse/punchcard). If a job is flushed, the
step fails and the error is an annotation on the job's line. The listing is in
the job summary.

| Input | |
|---|---|
| `job` | the job stream (required) |
| `root` | the directory with the accounts; `.` |
| `vars` | variables, one `NAME=VALUE` per line |
| `char` | the command character; `!` |
| `cobc-flags` | for the compile commands, such as `-free` |
| `summary` | `false` keeps the listing out of the job summary |

Outputs: `status` (`ok` or `flushed`), `jcw`, `cierror`, `vars` (JSON),
`listing` and `spool` (paths).

## How it is built

| Path | |
|---|---|
| `src/lib/` | the command interpreter's rules, with no I/O: `CIEXPR` (expressions), `CIVAR` (variables), `CISUBST` (`!NAME`), `CIPARSE` (the command line), `MPENAME` (file names) |
| `src/app/` | `COBJCL` runs the commands, `JCLFILE` does the file work |
| `site/` | the page. `site/build.sh` compiles the same COBOL to WebAssembly |
| `specs/implemented/` | what each part must do, and which test proves it |

`make help` lists the commands and `make validate` runs what CI requires. The
repository was made from
[cob_template](https://github.com/cobolverse/cob_template): `AGENTS.md`,
`project.yaml`, specs, mutation testing and evals come from there.

HP 3000 and MPE/iX were Hewlett-Packard's. This project isn't connected with HP.

## License

[MIT](LICENSE). Part of [cobolverse](https://cobolverse.github.io).
