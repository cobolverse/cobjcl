      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * MPENAME -- read an MPE/iX file name and say where it is:       *
      *   PAYROLL.DATA in account ACME is ACME/DATA/PAYROLL            *
      * Only letters, digits and . _ - / come out in a path, so a path *
      * needs no quoting anywhere.                                     *
      * Component: lib (project.yaml). Pure: no files, no DISPLAY,     *
      * no CALLs. Contract: specs/implemented/file-names/SPEC.md       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. MPENAME.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-POS                      PIC 9(4).
       01  WS-I                        PIC 9(4).
       01  WS-CHAR                     PIC X.
       01  WS-UPPER                    PIC X.
       01  WS-WORD                     PIC X(8).
       01  WS-WORD-LEN                 PIC 9(4).
       01  WS-TEXT                     PIC X(280).
       01  WS-OUT                      PIC 9(4).
       01  WS-SCAN                     PIC X.
           88  SCANNING                    VALUE "Y".
           88  SCAN-DONE                   VALUE "N".
       LINKAGE SECTION.
       COPY CNAMREC.
       PROCEDURE DIVISION USING CNAM-REC.
       MAIN-LOGIC.
           PERFORM READ-NAME
           GOBACK.

       READ-NAME.
           MOVE SPACES TO CNAM-FILE CNAM-GROUP CNAM-ACCOUNT CNAM-PATH
           SET CNAM-MPE TO TRUE
           SET CNAM-OK TO TRUE
           MOVE CNAM-TEXT TO WS-TEXT
           INSPECT WS-TEXT COPY CIUPPER.
           MOVE 0 TO WS-OUT
           MOVE 2 TO WS-POS
           EVALUATE TRUE
               WHEN CNAM-TEXT = SPACES
                   SET CNAM-EMPTY TO TRUE
               WHEN CNAM-TEXT(1:1) = "/" OR CNAM-TEXT(1:2) = "./"
                   SET CNAM-POSIX TO TRUE
                   PERFORM READ-POSIX-NAME
               WHEN CNAM-TEXT(1:1) = "$"
                   SET CNAM-SYSTEM TO TRUE
                   PERFORM READ-SYSTEM-NAME
               WHEN CNAM-TEXT(1:1) = "*"
                   SET CNAM-BACK-REFERENCE TO TRUE
                   PERFORM TAKE-PART
                   MOVE WS-WORD TO CNAM-FILE
                   PERFORM EXPECT-END
               WHEN OTHER
                   MOVE 1 TO WS-POS
                   PERFORM READ-MPE-NAME
           END-EVALUATE.

       READ-MPE-NAME.
           MOVE CNAM-HOME-GROUP TO CNAM-GROUP
           MOVE CNAM-HOME-ACCOUNT TO CNAM-ACCOUNT
           PERFORM TAKE-PART
           MOVE WS-WORD TO CNAM-FILE
           IF WS-TEXT(WS-POS:1) = "/"
               ADD 1 TO WS-POS
               PERFORM TAKE-PART
           END-IF
           IF WS-TEXT(WS-POS:1) = "."
               ADD 1 TO WS-POS
               PERFORM TAKE-PART
               MOVE WS-WORD TO CNAM-GROUP
               IF WS-TEXT(WS-POS:1) = "."
                   ADD 1 TO WS-POS
                   PERFORM TAKE-PART
                   MOVE WS-WORD TO CNAM-ACCOUNT
               END-IF
           END-IF
           PERFORM EXPECT-END
           IF CNAM-OK
               MOVE CNAM-ACCOUNT TO WS-WORD
               PERFORM ADD-WORD-TO-PATH
               MOVE CNAM-GROUP TO WS-WORD
               PERFORM ADD-WORD-TO-PATH
               MOVE CNAM-FILE TO WS-WORD
               PERFORM ADD-WORD-TO-PATH
           END-IF.

      * A letter, then letters and digits, 8 in all: into WS-WORD.
       TAKE-PART.
           MOVE SPACES TO WS-WORD
           MOVE 0 TO WS-WORD-LEN
           SET SCANNING TO TRUE
           PERFORM UNTIL SCAN-DONE
               MOVE WS-TEXT(WS-POS:1) TO WS-CHAR
               EVALUATE TRUE
                   WHEN (WS-CHAR < "A" OR WS-CHAR > "Z")
                           AND (WS-CHAR < "0" OR WS-CHAR > "9"
                           OR WS-WORD-LEN = 0)
                       SET SCAN-DONE TO TRUE
                   WHEN WS-WORD-LEN = 8
                       SET CNAM-TOO-LONG TO TRUE
                       SET SCAN-DONE TO TRUE
                   WHEN OTHER
                       ADD 1 TO WS-WORD-LEN
                       MOVE WS-CHAR TO WS-WORD(WS-WORD-LEN:1)
                       ADD 1 TO WS-POS
               END-EVALUATE
           END-PERFORM
           IF WS-WORD-LEN = 0
               SET CNAM-BAD-CHARACTER TO TRUE
           END-IF.

      * An error already found is the one to report.
       EXPECT-END.
           IF CNAM-OK AND WS-TEXT(WS-POS:) NOT = SPACES
               SET CNAM-BAD-CHARACTER TO TRUE
           END-IF.

      * Add /WORD to CNAM-PATH, WORD alone if it is empty.
       ADD-WORD-TO-PATH.
           IF WS-OUT > 0
               ADD 1 TO WS-OUT
               MOVE "/" TO CNAM-PATH(WS-OUT:1)
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               IF WS-WORD(WS-I:1) NOT = SPACE
                   ADD 1 TO WS-OUT
                   MOVE WS-WORD(WS-I:1) TO CNAM-PATH(WS-OUT:1)
               END-IF
           END-PERFORM.

       READ-SYSTEM-NAME.
           PERFORM TAKE-PART
           MOVE WS-WORD TO CNAM-FILE
           PERFORM EXPECT-END
           IF CNAM-OK AND CNAM-FILE NOT = "STDIN" AND "STDINX"
                   AND "STDLIST" AND "NULL" AND "NEWPASS"
                   AND "OLDPASS"
               SET CNAM-NOT-SYSTEM TO TRUE
           END-IF.

      * Case matters in these. "." parts and doubled or last slashes
      * are taken out: /./src//pay.cbl is src/pay.cbl.
       READ-POSIX-NAME.
           IF CNAM-TEXT(1:1) = "."
               MOVE CNAM-HOME-ACCOUNT TO WS-WORD
               PERFORM ADD-WORD-TO-PATH
               MOVE CNAM-HOME-GROUP TO WS-WORD
               PERFORM ADD-WORD-TO-PATH
           END-IF
           PERFORM TAKE-PATH-PART
               UNTIL WS-POS > 280 OR NOT CNAM-OK
           IF CNAM-OK AND CNAM-PATH = SPACES
               SET CNAM-EMPTY TO TRUE
           END-IF.

       TAKE-PATH-PART.
           MOVE SPACES TO WS-TEXT
           MOVE 0 TO WS-WORD-LEN
           SET SCANNING TO TRUE
           PERFORM UNTIL SCAN-DONE OR WS-POS > 280
               MOVE CNAM-TEXT(WS-POS:1) TO WS-CHAR
               IF WS-CHAR = "/"
                   SET SCAN-DONE TO TRUE
               ELSE
                   PERFORM TAKE-PATH-CHARACTER
               END-IF
               ADD 1 TO WS-POS
           END-PERFORM
           EVALUATE TRUE
               WHEN NOT CNAM-OK
                   CONTINUE
               WHEN WS-TEXT = SPACES OR "."
                   CONTINUE
               WHEN WS-TEXT = ".." OR WS-TEXT(1:1) = "-"
                   SET CNAM-BAD-PATH TO TRUE
               WHEN OTHER
                   PERFORM ADD-TEXT-TO-PATH
           END-EVALUATE.

      * Blanks may only follow the name.
       TAKE-PATH-CHARACTER.
           MOVE WS-CHAR TO WS-UPPER
           INSPECT WS-UPPER COPY CIUPPER.
           EVALUATE TRUE
               WHEN WS-CHAR = SPACE
                   IF CNAM-TEXT(WS-POS:) NOT = SPACES
                       SET CNAM-BAD-CHARACTER TO TRUE
                   END-IF
               WHEN (WS-UPPER >= "A" AND WS-UPPER <= "Z")
                       OR (WS-CHAR >= "0" AND WS-CHAR <= "9")
                       OR WS-CHAR = "." OR WS-CHAR = "_"
                       OR WS-CHAR = "-"
                   ADD 1 TO WS-WORD-LEN
                   MOVE WS-CHAR TO WS-TEXT(WS-WORD-LEN:1)
               WHEN OTHER
                   SET CNAM-BAD-CHARACTER TO TRUE
           END-EVALUATE.

       ADD-TEXT-TO-PATH.
           IF WS-OUT + WS-WORD-LEN >= 280
               SET CNAM-TOO-LONG TO TRUE
           ELSE
               IF WS-OUT > 0
                   ADD 1 TO WS-OUT
                   MOVE "/" TO CNAM-PATH(WS-OUT:1)
               END-IF
               MOVE WS-TEXT(1:WS-WORD-LEN)
                   TO CNAM-PATH(WS-OUT + 1:WS-WORD-LEN)
               ADD WS-WORD-LEN TO WS-OUT
           END-IF.
