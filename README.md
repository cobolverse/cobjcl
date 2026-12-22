# cobolt

**The COBOL compiler explorer.** Paste COBOL once and see, side by side, what
each open COBOL compiler makes of it, with every generated line coloured by
the COBOL line it came from, as [Compiler Explorer](https://godbolt.org/)
does for C. Then see whether each compiler's program prints what GnuCOBOL's
does.

**[cobolverse.github.io/cobolt](https://cobolverse.github.io/cobolt/)**

[![CI](https://github.com/cobolverse/cobolt/actions/workflows/ci.yml/badge.svg)](https://github.com/cobolverse/cobolt/actions/workflows/ci.yml)
[![Pages](https://github.com/cobolverse/cobolt/actions/workflows/pages.yml/badge.svg)](https://github.com/cobolverse/cobolt/actions/workflows/pages.yml)

![cobolt: a PERFORM loop's ADD statement, highlighted in the COBOL, in GnuCOBOL's C and in gcobol's assembly](docs/explorer.jpg)

| Compiler | What you see | Coloured by line | Live in the browser |
|---|---|---|---|
| [GnuCOBOL](https://gnucobol.sourceforge.io/) 3.2 | `cobc -C`: the C it hands to gcc | yes (`/* Line: N */`) | no, run when the page is built |
| [gcobol](https://gcc.gnu.org/onlinedocs/gcobol/) 16 (GCC) | `gcobol -S -g -O0`: x86-64 assembly, directives hidden | yes (`.loc`) | no, run when the page is built |
| [cobol2rust](https://github.com/cobolverse/cobol2rust) | the Rust it writes | not yet | **yes**: edit the COBOL and it re-translates (Pyodide) |
| [ourobol](https://github.com/cobolverse/ourobol) | the C from the COBOL compiler written in COBOL | not yet | no |

Each compiler's program is also built and run, and its output compared with
GnuCOBOL's. The first build already found two cobol2rust gaps (a literal
starting with a decimal point, `INSPECT` with several `ALL`s) and showed
ourobol's edited-picture limit: see the decimals and strings examples.

### Your own programs, every compiler

```sh
make setup && scripts/get-compilers.sh   # cobol2rust and ourobol, at the pinned commits
make explore SRC=prog.cbl
python3 -m http.server -d build/explore 8000   # open http://localhost:8000
```

Install `gcobol-16` (Ubuntu 26.04: `apt install gcobol-16`) for the assembly
pane; any compiler that is missing is left out.

## How it works

The part that reads compiler output is COBOL: `SRCLINE` (`src/lib/`) says
which COBOL line one line of generated C or assembly comes from, and
`cobolt-map` (`src/app/`) writes the line map of a whole file:

```console
$ cobc -C hello.cbl && build/cobolt-map C < hello.c | paste - hello.c | sed -n 104,106p
10	    /* Line: 10        : ADD                : hello.cbl */
10	    cob_add_int (&f_18, cob_get_numdisp (b_17, 4), 0);
9	    /* Line: 9         : VARYING            : hello.cbl */
```

`explorer/build.py` runs every installed compiler on `explorer/examples/`,
maps the output with `cobolt-map`, runs the programs and writes
`data/explorer.json`; `site/` is the static page that shows it. The Pages
workflow does all of this on every push to `main`, with the compilers pinned
(`.github/workflows/pages.yml`). Specs: `specs/implemented/`.

## Made from cob_template

cobolt was made from [cob_template](https://github.com/cobolverse/cob_template),
the cobolverse repository template, and keeps all of its checks: `AGENTS.md`
for coding agents, `project.yaml` as the machine-readable architecture,
spec-driven changes, mutation testing, agent evals and run reports.

## Commands

```text
make setup          check the toolchain, install what's missing
make build          compile build/cobolt-map (cobc -Wall -Werror)
make test           unit (cutlass), property (5,000 random cases), golden, explorer
make site           the explorer page, into build/site
make explore SRC=prog.cbl   your program in the explorer, into build/explore
make lint           COBOL lint, compiler warnings, project.yaml, workflows, shellcheck
make validate       everything CI requires, in CI's order
make mutation       do the tests catch wrong code?
make coverage       line/branch/paragraph coverage (cobcov)
make report         write an agent run report
make help           all of them
```

## Layout

```text
AGENTS.md  CLAUDE.md  project.yaml  standard.yaml  STANDARD.md
src/{copy,lib,app}/          SRCLINE and cobolt-map (COBOL)
explorer/                    build.py (runs the compilers) and examples/
site/                        the explorer page (HTML, CSS, JS)
tests/{unit,property,golden,explorer,mutation}/
specs/{_template,proposed,implemented}/
docs/                        product, architecture, decisions, development, testing, glossary, evals, observability
tools/                       the checks (Python) and their tests
scripts/                     shell behind the make targets
evals/tasks/                 agent evaluation tasks
agent-runs/                  agent run reports
.agents/skills/  .github/agents/  .github/instructions/  .claude/
.github/{workflows,rulesets,ISSUE_TEMPLATE}/  .devcontainer/
third_party/cutlass/
```

## Part of cobolverse

Compares [cobol2rust](https://github.com/cobolverse/cobol2rust) and
[ourobol](https://github.com/cobolverse/ourobol) with GnuCOBOL and gcobol;
uses [cutlass](https://github.com/cobolverse/cutlass) for unit tests and
[cobcov](https://github.com/cobolverse/cobcov) for coverage. More at
[cobolverse.github.io](https://cobolverse.github.io).

## License

[MIT](LICENSE).
