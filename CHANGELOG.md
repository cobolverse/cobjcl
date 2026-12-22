# Changelog

All notable changes to this project are documented here. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Created from cobolverse/cob_template.
- `SRCLINE` (`src/lib/`, `src/copy/SMAPREC.cpy`): which COBOL line a line of
  GnuCOBOL C (`cobc -C`) or assembly (`.loc`) comes from.
- `cobolt-map` (`src/app/`): the line map of a whole compiler output.
- The explorer: `explorer/build.py` runs GnuCOBOL, gcobol, cobol2rust and
  ourobol on nine examples, maps and runs them; `site/` shows them side by
  side with line highlighting, runs cobol2rust live, and makes share links;
  `.github/workflows/pages.yml` publishes it; `make site`, `make explore`,
  `scripts/get-compilers.sh`.
- Agent evals about cobolt's own code, one per category.
