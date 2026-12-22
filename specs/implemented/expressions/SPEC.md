---
id: expressions
title: Evaluate a command interpreter expression
status: implemented
owner: "@iladin"
approved_by: "@iladin asked for cobjcl on 2026-12-22; merging the pull request approves this text"
interfaces: [CIEXPR]
---

# Expressions

## Problem

`IF`, `ELSEIF`, `WHILE`, `SETVAR`, `SETJCW`, `CALC` and `![...]` all take an
expression over the job's variables: `JCW >= FATAL OR POS("ERR", MSG) > 0`.

## Behaviour

`CALL "CIEXPR" USING CVAR-TABLE CEXP-REC`. In: `CEXP-TEXT` (280 columns) and
the variables. Out, set on every call: a typed value, or a status and the
column it is about.

**Values** are integers (signed, 32 bits), text (up to 256 characters) and
TRUE/FALSE. Integers are decimal, `$1F` hexadecimal or `%37` octal. Text is
in `"` or `'`; the same quote inside is written twice.

**Names** are looked up in any case: `TRUE` and `FALSE`, then the variables,
then the JCW words `OK` (0), `WARN` (16384), `FATAL` (32768) and `SYSTEM`
(49152), each with up to five digits after it to add (`FATAL5` is 32773; at
most 16383).

**Operators**, tightest first; those on one line apply left to right:

| Operators | On |
|---|---|
| `+` `-` before a value | integers |
| `^` | integers; a negative power is 0, unless the base is 1 or -1 |
| `*` `/` `MOD` | integers; `/` drops the fraction, `MOD` has the divisor's sign |
| `+` `-` | integers; text: `+` joins, `-` takes out the first occurrence |
| `=` `<>` `<` `<=` `>` `>=` | two integers or two texts; TRUE/FALSE only `=` and `<>` |
| `NOT` | TRUE/FALSE |
| `AND` | TRUE/FALSE |
| `XOR` | TRUE/FALSE |
| `OR` | TRUE/FALSE |

Texts are compared by character, then by length: `"a"` is less than `"a "`.
`FALSE AND x` and `TRUE OR x` don't use x, so an undefined variable or a
division by zero in it does no harm (it must still be well formed).

**Functions:** `ABS(n)` `ODD(n)` `DECIMAL(n)` `MOD(n,d)` `MAX(n,...)`
`MIN(n,...)` `LEN(s)` `UPS(s)` `DWNS(s)` `LTRIM(s)` `RTRIM(s)` `ALPHA(s)`
`NUMERIC(s)` `ALPHANUM(s)` `LFT(s,n)` `RHT(s,n)` `STR(s,start,n)` `RPT(s,n)`
`POS(find,s[,start])` `BOUND(name)`. Asking for more characters than there
are gives what there is; `POS` is 0 when the text isn't there or is empty.
`FINFO` is answered by the runner (job-runner spec), which has the files.

**Status:**

| `CEXP-STATUS` | Meaning |
|---|---|
| 00 | OK |
| 10 | something is missing, extra or misspelled |
| 11 | no variable of that name |
| 12 | the types don't go together |
| 13 | division by zero |
| 14 | outside 32 bits, or text over 256 characters |
| 15 | a parenthesis doesn't match |
| 16 | text without its closing quote |
| 17 | no function of that name |
| 18 | wrong number of arguments, or one out of range |
| 19 | more than 20 values or 40 operators waiting |

`CEXP-COLUMN` is where: the operator, name or parenthesis at fault, 281 for
"the text ended too soon", 0 when OK.

## Compatibility

New. The operators and functions are MPE/iX's; docs/COMMANDS.md lists what
MPE/iX has and this doesn't (bit operators, `HEX`, `INPUT`, `WORD` and other
later functions).

## Non-goals

Compound variables (`MYVAR` holding another reference).
