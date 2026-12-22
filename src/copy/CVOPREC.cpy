      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CVOPREC -- the call interface of CIVAR.                        *
      * Set CVOP-ACTION, CVOP-NAME and, to set, the value; CALL        *
      * "CIVAR" USING CVAR-TABLE CVOP-REC, then read CVOP-STATUS.      *
      * Contract: specs/implemented/variables/SPEC.md                  *
      *================================================================*
       01  CVOP-REC.
           05  CVOP-ACTION             PIC X(3).
               88  CVOP-SET                VALUE "SET".
               88  CVOP-DELETE             VALUE "DEL".
      *    Any case; longer than 32 is refused, never cut.
           05  CVOP-NAME               PIC X(40).
      *    The value, as in CEXPREC.
           05  CVOP-TYPE               PIC X.
           05  CVOP-NUM                PIC S9(10) SIGN LEADING SEPARATE.
           05  CVOP-LEN                PIC 9(4).
           05  CVOP-STR                PIC X(256).
           05  CVOP-STATUS             PIC X(2).
               88  CVOP-OK                 VALUE "00".
      *        Not a letter or _ first, a bad character, or too long.
               88  CVOP-BAD-NAME           VALUE "10".
      *        Delete: there is no such variable.
               88  CVOP-NOT-FOUND          VALUE "11".
      *        Set: 200 variables already.
               88  CVOP-FULL               VALUE "12".
               88  CVOP-BAD-ACTION         VALUE "90".
