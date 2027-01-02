# Changelog

All notable changes to this project are documented here. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- Two cobjcl processes running jobs in one root at the same time could take
  the same job number and share `.cobjcl/J<n>`, so the first to end deleted
  the other's temporary files. A job now claims its number by making that
  directory (TC-JOB-020).

## [0.1.0] - 2026-12-28

### Added

- Created from cobolverse/cob_template.
- `cobjcl`: runs MPE/iX job streams. Jobs, blocks, variables and JCWs, file
  equations, spool files, temporary files, programs, COBOL compiles, streams.
- `src/lib/`: `CIEXPR`, `CIVAR`, `CISUBST`, `CIPARSE` and `MPENAME`.
- The GitHub Action (`action.yml`).
- The page, with cobjcl compiled to WebAssembly.
- `docs/COMMANDS.md`, the command reference.
