---
id: substitution
title: Put the values of variables into a command
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [CISUBST]
---

# Substitution

## Problem

Before a command runs, `!NAME`, `!{NAME}` and `![expression]` in it are
replaced by their values.

## Behaviour

`CALL "CISUBST" USING CVAR-TABLE CSUB-REC` reads `CSUB-IN` once, left to right:

- `!NAME` is the variable's value: text as it is, a number in decimal, TRUE or
  FALSE. The name is as long as letters, digits and `_` go on.
- `!{NAME}` is the same where a letter follows: `!{MONTH}TH`.
- `![expression]` stops with status 01 and the expression in `CSUB-EXPR`; the
  caller puts its text in `CSUB-VALUE` and calls again. A bracket in quotes
  is text.
- Every two `!` are one `!`: `!!X` is `!X`, `!!!X` is `!` and X's value.
- A `!` before anything else stays.

A value is not read again: a `!` in it is text.

| `CSUB-STATUS` | Meaning |
|---|---|
| 00 | `CSUB-OUT` is the command |
| 01 | tell me the value of `CSUB-EXPR` |
| 11 | no variable `CSUB-EXPR` |
| 14 | longer than 280 characters |
| 15 | `]` or `}` is missing |

## Compatibility

New. On MPE/iX a value that is itself a reference is followed; here it isn't.

## Non-goals

Evaluating expressions (CIEXPR does).
