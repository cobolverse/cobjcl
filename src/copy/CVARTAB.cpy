      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CVARTAB -- the job's variables and JCWs.                       *
      * The runner owns one table and passes it to CIEXPR (reads it)   *
      * and CIVAR (changes it). Names are UPPERCASE, first come first  *
      * kept; entries 1 to CVAR-COUNT are in use.                      *
      * Contract: specs/implemented/variables/SPEC.md                  *
      *================================================================*
       01  CVAR-TABLE.
           05  CVAR-COUNT              PIC 9(4).
           05  CVAR-ENTRY OCCURS 200 TIMES.
               10  CVAR-NAME           PIC X(32).
      *        What it holds: a number, text, or TRUE/FALSE (1/0).
               10  CVAR-TYPE           PIC X.
               10  CVAR-NUM            PIC S9(10) SIGN LEADING SEPARATE.
               10  CVAR-LEN            PIC 9(4).
               10  CVAR-STR            PIC X(256).
