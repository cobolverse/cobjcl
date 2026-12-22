      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CEXPREC -- the call interface of CIEXPR.                       *
      * Set CEXP-TEXT, CALL "CIEXPR" USING CVAR-TABLE CEXP-REC, then   *
      * read CEXP-STATUS and, when CEXP-OK, the typed value.           *
      * Contract: specs/implemented/expressions/SPEC.md                *
      *================================================================*
       01  CEXP-REC.
      *    In: the expression, blank padded.
           05  CEXP-TEXT               PIC X(280).
      *    Out: the value. A number is in CEXP-NUM, TRUE/FALSE is 1/0
      *    there, text is CEXP-STR(1:CEXP-LEN).
           05  CEXP-TYPE               PIC X.
               88  CEXP-INTEGER            VALUE "I".
               88  CEXP-STRING             VALUE "S".
               88  CEXP-BOOLEAN            VALUE "B".
           05  CEXP-NUM                PIC S9(10) SIGN LEADING SEPARATE.
           05  CEXP-LEN                PIC 9(4).
           05  CEXP-STR                PIC X(256).
      *    Out: the column of CEXP-TEXT an error is about.
           05  CEXP-COLUMN             PIC 9(4).
           05  CEXP-STATUS             PIC X(2).
               88  CEXP-OK                 VALUE "00".
      *        Something is missing, extra or misspelled.
               88  CEXP-SYNTAX             VALUE "10".
               88  CEXP-UNDEFINED          VALUE "11".
               88  CEXP-TYPE-MISMATCH      VALUE "12".
               88  CEXP-ZERO-DIVIDE        VALUE "13".
      *        Outside 32 bits, or text over 256 characters.
               88  CEXP-OVERFLOW           VALUE "14".
               88  CEXP-UNBALANCED         VALUE "15".
               88  CEXP-UNTERMINATED       VALUE "16".
               88  CEXP-NO-FUNCTION        VALUE "17".
      *        Wrong number of arguments, or one out of range.
               88  CEXP-BAD-ARGUMENT       VALUE "18".
      *        More than 20 values or 40 operators waiting.
               88  CEXP-TOO-DEEP           VALUE "19".
