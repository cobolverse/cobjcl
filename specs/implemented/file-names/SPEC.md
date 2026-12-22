---
id: file-names
title: Read a file name and say where the file is
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [MPENAME]
---

# File names

## Problem

On the HP 3000 a file is `NAME.GROUP.ACCOUNT`. On the host it needs a path,
and that path goes into a shell command, so it must be safe there.

## Behaviour

`CALL "MPENAME" USING CNAM-REC` with a name and the logon group and account:

| Name | Kind | Where |
|---|---|---|
| `NAME`, `NAME.GROUP`, `NAME.GROUP.ACCOUNT`, with `/LOCKWORD` after NAME | M | `ACCOUNT/GROUP/NAME`, upper case; what is missing is the logon's |
| `/path`, `./path` | P | under the root; under the logon group. Case is kept |
| `$STDIN` `$STDINX` `$STDLIST` `$NULL` `$NEWPASS` `$OLDPASS` | $ | `CNAM-FILE` is the name |
| `*NAME` | * | `CNAM-FILE` is the name to look up among the file equations |

Each part of an MPE name is a letter, then letters and digits, 8 at most. A
path has only letters, digits, `.`, `_`, `-` and `/`; no part is `..` or starts
with `-`. So no name leaves the root, and none needs quoting.

| `CNAM-STATUS` | Meaning |
|---|---|
| 00 | OK |
| 01 | no name |
| 10 | a character that can't be there, or a part missing |
| 11 | a part over 8 characters, or a path over 280 |
| 12 | `$` and not one of the six |
| 13 | a path with `..` or a leading `-` |

## Compatibility

New. On MPE/iX `/x` starts at the system's root; here at `--root`.

## Non-goals

Checking lockwords; saying whether the file is there. A symbolic link under
the root is followed: whoever made the tree decides.
