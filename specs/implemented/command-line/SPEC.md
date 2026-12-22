---
id: command-line
title: Split a command into its name and parameters
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [CIPARSE]
---

# Command line

## Problem

`RUN PAY.PUB;PARM=2;INFO="A,B"` is a command, a positional parameter and two
keyword parameters.

## Behaviour

`CALL "CIPARSE" USING CPRS-REC`. The first word ends at a blank or at
`, ; = ( " '`. It comes back as typed (`CPRS-WORD`) and, if it has 16
characters or fewer, in upper case (`CPRS-COMMAND`). `CPRS-REST` is everything
after it, for commands that read their own text (`SETVAR`, `ECHO`, `IF`).

The rest is split at commas and semicolons outside quotes. Each parameter has
the delimiter before it, its `KEY=` (upper case, at most 16 characters, up to
the first `=` outside quotes) and its value, without the blanks and quotes
around it; a doubled quote inside is one. Quotes in the middle of a value stay.
A separator with nothing after it starts no parameter; an empty one between
two separators counts.

| `CPRS-STATUS` | Meaning |
|---|---|
| 00 | OK |
| 01 | nothing but blanks |
| 16 | a quote isn't closed |
| 19 | more than 20 parameters |

## Compatibility

New.

## Non-goals

Knowing which parameters a command has.
