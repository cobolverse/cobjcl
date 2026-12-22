---
id: variables
title: The table of job variables
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [CIVAR]
---

# Variables

## Problem

A job has variables and JCWs, which commands set and expressions read.

## Behaviour

`CALL "CIVAR" USING CVAR-TABLE CVOP-REC` sets (`SET`) or deletes (`DEL`) one.
JCWs are integer variables in the same table, as SETJCW and SETVAR see each
other's on MPE/iX.

A name is a letter or `_`, then letters, digits and `_`, 32 characters at
most, any case, kept in upper case. A name that is too long is refused, never
cut. Setting a variable again changes its value and type and keeps its place;
deleting one keeps the others' order. The table holds 200.

| `CVOP-STATUS` | Meaning |
|---|---|
| 00 | done |
| 10 | can't be a name |
| 11 | delete: no such variable |
| 12 | set: 200 already |
| 90 | the action is neither |

## Compatibility

New. MPE/iX allows 255 characters in a name; cobjcl 32.

## Non-goals

Read-only variables: the runner knows which are its own.
