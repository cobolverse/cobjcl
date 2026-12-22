# Architecture

The authoritative description is `project.yaml` (`architecture`), and
`make check-architecture` proves the code matches it on every PR. This page
explains it.

## Components

```mermaid
graph TD
    app["app<br/>src/app: COBJCL, JCLFILE"] --> lib["lib<br/>src/lib: CIEXPR, CIVAR, CISUBST, CIPARSE, MPENAME"]
    app --> copybooks["copybooks<br/>src/copy: one record per interface"]
    lib --> copybooks
    tests["tests"] --> lib
    tests --> app
    tests --> copybooks
```

`docs/architecture.mmd` is the same graph generated from `project.yaml`
(`make docs`); the one above is written by hand for reading.

| Component | Path | Kind | Rule |
|---|---|---|---|
| copybooks | `src/copy` | record layouts | depend on nothing |
| lib | `src/lib` | subprograms | no I/O: no DISPLAY, ACCEPT, OPEN, READ, WRITE, STOP RUN |
| app | `src/app` | main programs | all I/O lives here |
| tests | `tests` | tests | may use anything |

## How dependencies are found

`tools/check_architecture.py` reads every COBOL source, strips comments and
literals, and records each `COPY name` (an edge to the component owning
`name.cpy`) and each `CALL "NAME"` (an edge to the component with that
`PROGRAM-ID`). An edge `project.yaml` doesn't declare, a constraint broken
(`lib` may not depend on `app`; copybooks depend on nothing; no cycles; no
`GO TO`), or a forbidden statement fails the check with the file and line.

## Data flow

```text
job stream --> COBJCL: one line
                 --> CISUBST   !NAME and ![expr] replaced (CIEXPR for the latter)
                 --> CIPARSE   command and parameters
                 --> the command's paragraph
                       --> CIEXPR, CIVAR     expressions, variables
                       --> MPENAME           NAME.GROUP.ACCOUNT --> path
                       --> JCLFILE           reads and writes host files
                       --> CALL "SYSTEM"     programs, cobc, ls, rm
listing <-- COBJCL
```

COBJCL owns all state: the stream's lines, the variables (`CVAR-TABLE`), the
file equations, the blocks. The library programs keep none between calls.

## What reaches the shell

COBJCL is the only program that calls `SYSTEM`, in four places. A path in a
command comes from MPENAME, which lets through only letters, digits and
`. _ - /`. `INFO=` is in single quotes with its own quotes escaped. `PARM=` is a
number. `$COBJCL_COBFLAGS` is the user's own.

## The page

```text
page.mjs (editor, listing) <--> worker.mjs --> runner.mjs --> cobjcl.wasm
                                                  |              | CALL "SYSTEM"
                                                  +-- host.mjs <-+
                                                        +--> paycomp.wasm
```

`site/wasm/build.sh` has cobc translate the COBOL to C, and Emscripten compile
it with GnuCOBOL's runtime. `host.mjs` does what the shell would on an
in-memory disk. Each program run is a new WebAssembly instance; its files are
copied in and out. `site/test/golden.mjs` holds the page to the listings in
`tests/golden/`.

## Why this shape

See `docs/DESIGN_DECISIONS.md`. In short: pure subprograms behind copybook
records can be unit tested (cutlass), property tested, mutation tested and
called from any program; I/O at the edge keeps it that way.

## Changing the architecture

A new component or dependency is a design decision: write a spec
(`.agents/skills/spec-writing`), get it approved, then change `project.yaml`
and the code in the same PR. `project.yaml` is a protected path.
