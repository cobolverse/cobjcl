# Product

## What cobolt is for

A compiler explorer for COBOL, named after Compiler Explorer (godbolt.org).
Paste COBOL once and see, side by side, what each open COBOL compiler makes
of it, with the generated lines coloured by the COBOL line they came from,
and whether each compiler's program prints what GnuCOBOL's does. It runs on
GitHub Pages: the compilers run when the page is built, and cobol2rust also
runs live in the browser. `make explore SRC=prog.cbl` does the same for your
own programs.

Who it's for: people learning what a COBOL compiler does with a statement;
compiler authors (cobolverse has several) comparing their output and
behaviour with GnuCOBOL's; anyone checking whether a program is portable.

## How the repository is run

cobolt was made from `cobolverse/cob_template`, and keeps its three goals:

1. **Easy for an agent to understand.** Facts live in `project.yaml` and are
   checked against the code, so they can't drift. `AGENTS.md` is the
   onboarding; skills are the procedures.
2. **Hard for an agent to break.** Architecture rules, protected paths,
   warnings-as-errors, pinned actions and the ruleset on `main` are enforced
   by tools, not by asking nicely.
3. **Straightforward to prove a change correct.** One command (`make validate`)
   runs what CI runs. Tests trace to spec cases, mutation testing shows the
   tests would catch wrong code, and every agent writes a run report.

## Out of scope

A compile server (the page is static), compiler options, running GnuCOBOL
or gcobol in the browser (no WebAssembly builds of them yet).
