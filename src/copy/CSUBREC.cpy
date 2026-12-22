      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CSUBREC -- the call interface of CISUBST.                      *
      * MOVE a command to CSUB-IN, SET CSUB-START TO TRUE and CALL     *
      * "CISUBST" USING CVAR-TABLE CSUB-REC. While CSUB-NEEDS-VALUE,   *
      * evaluate CSUB-EXPR (CIEXPR), put its text in CSUB-VALUE and    *
      * CSUB-VALUE-LEN, and CALL again. CSUB-OK: CSUB-OUT is ready.    *
      * Contract: specs/implemented/substitution/SPEC.md               *
      *================================================================*
       01  CSUB-REC.
           05  CSUB-IN                 PIC X(280).
           05  CSUB-OUT                PIC X(280).
           05  CSUB-OUT-LEN            PIC 9(4).
      *    The next column of CSUB-IN to read.
           05  CSUB-POS                PIC 9(4).
      *    ![...]: the expression, and the text you say it is.
           05  CSUB-EXPR               PIC X(280).
           05  CSUB-VALUE              PIC X(256).
           05  CSUB-VALUE-LEN          PIC 9(4).
           05  CSUB-STATUS             PIC X(2).
               88  CSUB-START              VALUE SPACES.
               88  CSUB-OK                 VALUE "00".
               88  CSUB-NEEDS-VALUE        VALUE "01".
      *        No variable of that name; CSUB-EXPR is the name.
               88  CSUB-UNDEFINED          VALUE "11".
      *        The command would be over 280 characters.
               88  CSUB-TOO-LONG           VALUE "14".
      *        ![ without its ] or !{ without its }.
               88  CSUB-UNCLOSED           VALUE "15".
