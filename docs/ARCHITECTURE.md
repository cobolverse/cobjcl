# Architecture

The authoritative description is `project.yaml` (`architecture`), and
`make check-architecture` proves the code matches it on every PR. This page
explains it.

## Components

```mermaid
graph TD
    app["app<br/>src/app: COBOLTMAP"] --> lib["lib<br/>src/lib: SRCLINE"]
    app --> copybooks["copybooks<br/>src/copy: SMAPREC"]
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
stdin (generated C or assembly)
  --> COBOLTMAP (app) --SMAP-REC, one line--> SRCLINE (lib) --status, line-->
  --> COBOLTMAP keeps the current line --> stdout (one number per line)
```

`SMAP-REC` (`src/copy/SMAPREC.cpy`) is the only interface between them: a
format and a line of text in, a status and a source line out. SRCLINE keeps
no state; COBOLTMAP carries "the last marker" from line to line.

The explorer sits outside the COBOL components:

```text
explorer/examples/*.cbl --> explorer/build.py --> cobc -C, gcobol -S, cobol2rust, ourobol
                                 |                     (generated text, runs)
                                 +--> build/cobolt-map (line maps)
                                 +--> build/site/data/explorer.json --> site/app.js (the page)
```

`explorer/build.py` is Python because it drives other programs; everything
that reads a COBOL compiler's output is the COBOL above.

## Why this shape

See `docs/DESIGN_DECISIONS.md`. In short: pure subprograms behind copybook
records can be unit tested (cutlass), property tested, mutation tested and
called from any program; I/O at the edge keeps it that way.

## Changing the architecture

A new component or dependency is a design decision: write a spec
(`.agents/skills/spec-writing`), get it approved, then change `project.yaml`
and the code in the same PR. `project.yaml` is a protected path.
