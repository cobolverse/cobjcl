---
id: github-action
title: Run a job stream as a GitHub Actions step
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [action.yml]
---

# The GitHub Action

## Problem

A job stream should run in CI without anyone installing a COBOL compiler.

## Behaviour

`uses: cobolverse/cobjcl@main` with `job:` installs GnuCOBOL with
[punchcard](https://github.com/cobolverse/punchcard), builds cobjcl once per
runner and runs the stream. Inputs: `job`, `root` (`.`), `vars` (one
`NAME=VALUE` per line), `char`, `cobc-flags`, `summary` (`true`). Outputs:
`status` (`ok` or `flushed`), `jcw`, `cierror`, `vars` (the last job's own
variables as a JSON object of texts), `listing` and `spool` (paths).

The step fails when cobjcl's exit status isn't 0. The error is an annotation on
the job file's line. The listing is in the log and, as escaped text of at most
900,000 bytes, in the job summary.

Variables that would make `vars` longer than a line of 1,024 characters are
left out of it.

## Compatibility

New.

## Non-goals

Windows and macOS runners: punchcard is tested on Linux only.
