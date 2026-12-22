      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CPRSREC -- the call interface of CIPARSE.                      *
      * MOVE a command to CPRS-IN, CALL "CIPARSE" USING CPRS-REC.      *
      *   RUN PAY.PUB;PARM=2;INFO="A,B"                                *
      * is command RUN, then 3 parameters: "PAY.PUB"; PARM = "2";      *
      * INFO = "A,B" (quoted).                                         *
      * Contract: specs/implemented/command-line/SPEC.md               *
      *================================================================*
       01  CPRS-REC.
           05  CPRS-IN                 PIC X(280).
      *    Out: the first word, UPPERCASE; as typed in CPRS-WORD (a
      *    program's path name can be a command: ./tools/check).
           05  CPRS-COMMAND            PIC X(16).
           05  CPRS-WORD               PIC X(280).
      *    Everything after the first word and its blanks.
           05  CPRS-REST               PIC X(280).
           05  CPRS-COUNT              PIC 9(4).
           05  CPRS-PARM OCCURS 20 TIMES.
      *        What came before it: blank (the first), "," or ";".
               10  CPRS-DELIMITER      PIC X.
      *        KEY=, UPPERCASE without the =; blank if none.
               10  CPRS-KEY            PIC X(16).
      *        The value: no blanks around it, no quotes around it.
               10  CPRS-LEN            PIC 9(4).
               10  CPRS-VALUE          PIC X(280).
               10  CPRS-QUOTED         PIC X.
                   88  CPRS-IS-QUOTED      VALUE "Y".
           05  CPRS-STATUS             PIC X(2).
               88  CPRS-OK                 VALUE "00".
      *        Nothing but blanks.
               88  CPRS-EMPTY              VALUE "01".
               88  CPRS-UNTERMINATED       VALUE "16".
               88  CPRS-TOO-MANY           VALUE "19".
