      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CISUBST -- put the values of variables into a command:         *
      *   PURGE REPORT!MONTH     COPY A, !{NAME}X     ECHO ![1+2]      *
      * Component: lib (project.yaml). Pure: no files, no DISPLAY,     *
      * no CALLs: the caller evaluates each ![ ] and calls again.      *
      * Contract: specs/implemented/substitution/SPEC.md               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CISUBST.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CHAR                     PIC X.
       01  WS-QUOTE                    PIC X.
       01  WS-CLOSE                    PIC X.
       01  WS-BANGS                    PIC 9(4).
       01  WS-FROM                     PIC 9(4).
       01  WS-LEN                      PIC 9(4).
       01  WS-I                        PIC 9(4).
       01  WS-FOUND                    PIC 9(4).
       01  WS-NAME                     PIC X(280).
       01  WS-ABSOLUTE                 PIC 9(11).
       01  WS-DIGITS                   PIC X(11).
       LINKAGE SECTION.
       COPY CVARTAB.
       COPY CSUBREC.
       PROCEDURE DIVISION USING CVAR-TABLE CSUB-REC.
       MAIN-LOGIC.
           PERFORM SUBSTITUTE-VALUES
           GOBACK.

       SUBSTITUTE-VALUES.
           IF CSUB-NEEDS-VALUE
               SET CSUB-OK TO TRUE
               PERFORM ADD-VALUE
           ELSE
               MOVE SPACES TO CSUB-OUT
               MOVE 0 TO CSUB-OUT-LEN
               MOVE 1 TO CSUB-POS
               SET CSUB-OK TO TRUE
           END-IF
           MOVE SPACES TO CSUB-EXPR
           PERFORM UNTIL CSUB-POS > 280 OR NOT CSUB-OK
               MOVE CSUB-IN(CSUB-POS:1) TO WS-CHAR
               IF WS-CHAR = "!"
                   PERFORM TAKE-BANGS
               ELSE
                   ADD 1 TO CSUB-POS
                   PERFORM ADD-CHARACTER
               END-IF
           END-PERFORM
           IF CSUB-OK
               PERFORM MEASURE-OUTPUT
           END-IF.

      * CSUB-OUT-LEN counts to the last character that isn't blank.
       MEASURE-OUTPUT.
           MOVE 280 TO CSUB-OUT-LEN
           IF CSUB-OUT = SPACES
               MOVE 0 TO CSUB-OUT-LEN
           ELSE
               PERFORM UNTIL CSUB-OUT(CSUB-OUT-LEN:1) NOT = SPACE
                   SUBTRACT 1 FROM CSUB-OUT-LEN
               END-PERFORM
           END-IF.

      * Blanks past the end don't matter; anything else must fit.
       ADD-CHARACTER.
           ADD 1 TO CSUB-OUT-LEN
           IF CSUB-OUT-LEN <= 280
               MOVE WS-CHAR TO CSUB-OUT(CSUB-OUT-LEN:1)
           ELSE
               IF WS-CHAR NOT = SPACE
                   SET CSUB-TOO-LONG TO TRUE
               END-IF
           END-IF.

      * Every two ! are one that stays; one left over refers to what
      * comes next.
       TAKE-BANGS.
           MOVE 0 TO WS-BANGS
           PERFORM UNTIL CSUB-POS > 280 OR WS-CHAR NOT = "!"
               ADD 1 TO WS-BANGS
               ADD 1 TO CSUB-POS
               IF WS-BANGS = 2
                   PERFORM ADD-CHARACTER
                   MOVE 0 TO WS-BANGS
               END-IF
               IF CSUB-POS <= 280
                   MOVE CSUB-IN(CSUB-POS:1) TO WS-CHAR
               END-IF
           END-PERFORM
           IF WS-BANGS = 1
               PERFORM TAKE-REFERENCE
           END-IF.

      * A ! before anything else is only a !.
       TAKE-REFERENCE.
           IF CSUB-POS > 280
               MOVE SPACE TO WS-CHAR
           END-IF
           EVALUATE TRUE
               WHEN WS-CHAR = "["
                   MOVE "]" TO WS-CLOSE
                   PERFORM TAKE-BRACKETED
                   IF CSUB-OK
                       SET CSUB-NEEDS-VALUE TO TRUE
                   END-IF
               WHEN WS-CHAR = "{"
                   MOVE "}" TO WS-CLOSE
                   PERFORM TAKE-BRACKETED
                   IF CSUB-OK
                       PERFORM ADD-VARIABLE
                   END-IF
               WHEN OTHER
                   PERFORM TAKE-NAME
                   IF WS-LEN > 0
                       PERFORM ADD-VARIABLE
                   ELSE
                       MOVE "!" TO WS-CHAR
                       PERFORM ADD-CHARACTER
                   END-IF
           END-EVALUATE.

      * CSUB-EXPR = what is inside the brackets. A bracket in quotes
      * is text: ![POS("]",X)].
       TAKE-BRACKETED.
           MOVE SPACES TO CSUB-EXPR
           MOVE SPACE TO WS-QUOTE
           ADD 1 TO CSUB-POS
           MOVE CSUB-POS TO WS-FROM
           MOVE SPACE TO WS-CHAR
           PERFORM UNTIL CSUB-POS > 280
                   OR (WS-CHAR = WS-CLOSE AND WS-QUOTE = SPACE)
               MOVE CSUB-IN(CSUB-POS:1) TO WS-CHAR
               PERFORM TRACK-QUOTES
               ADD 1 TO CSUB-POS
           END-PERFORM
           IF WS-CHAR = WS-CLOSE AND WS-QUOTE = SPACE
               COMPUTE WS-LEN = CSUB-POS - WS-FROM - 1
               IF WS-LEN > 0
                   MOVE CSUB-IN(WS-FROM:WS-LEN) TO CSUB-EXPR
               END-IF
           ELSE
               SET CSUB-UNCLOSED TO TRUE
           END-IF.

       TRACK-QUOTES.
           IF WS-QUOTE = SPACE
               IF WS-CHAR = QUOTE OR "'"
                   MOVE WS-CHAR TO WS-QUOTE
               END-IF
           ELSE
               IF WS-CHAR = WS-QUOTE
                   MOVE SPACE TO WS-QUOTE
               END-IF
           END-IF.

      * A name starts with a letter or _: "!5" isn't a reference.
       TAKE-NAME.
           MOVE CSUB-POS TO WS-FROM
           MOVE 0 TO WS-LEN
           MOVE SPACES TO CSUB-EXPR
           IF WS-CHAR >= "0" AND WS-CHAR <= "9"
               MOVE SPACE TO WS-CHAR
           END-IF
           PERFORM UNTIL CSUB-POS > 280 OR WS-CHAR = SPACE
               MOVE CSUB-IN(CSUB-POS:1) TO WS-CHAR
               INSPECT WS-CHAR COPY CIUPPER.
               IF (WS-CHAR >= "A" AND WS-CHAR <= "Z")
                       OR (WS-CHAR >= "0" AND WS-CHAR <= "9")
                       OR WS-CHAR = "_"
                   ADD 1 TO WS-LEN
                   ADD 1 TO CSUB-POS
               ELSE
                   MOVE SPACE TO WS-CHAR
               END-IF
           END-PERFORM
           IF WS-LEN > 0
               MOVE CSUB-IN(WS-FROM:WS-LEN) TO CSUB-EXPR
           END-IF.

      * Text as it is, a number in decimal, TRUE or FALSE.
       ADD-VARIABLE.
           PERFORM FIND-VARIABLE
           IF WS-FOUND = 0
               SET CSUB-UNDEFINED TO TRUE
           ELSE
               EVALUATE CVAR-TYPE(WS-FOUND)
                   WHEN "S"
                       MOVE CVAR-STR(WS-FOUND) TO CSUB-VALUE
                       MOVE CVAR-LEN(WS-FOUND) TO CSUB-VALUE-LEN
                   WHEN "B"
                       MOVE "TRUE" TO CSUB-VALUE
                       MOVE 4 TO CSUB-VALUE-LEN
                       IF CVAR-NUM(WS-FOUND) = 0
                           MOVE "FALSE" TO CSUB-VALUE
                           MOVE 5 TO CSUB-VALUE-LEN
                       END-IF
                   WHEN OTHER
                       PERFORM EDIT-NUMBER
               END-EVALUATE
               PERFORM ADD-VALUE
           END-IF.

       FIND-VARIABLE.
           MOVE CSUB-EXPR TO WS-NAME
           INSPECT WS-NAME COPY CIUPPER.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > CVAR-COUNT
               IF CVAR-NAME(WS-I) = WS-NAME
                   MOVE WS-I TO WS-FOUND
               END-IF
           END-PERFORM.

       EDIT-NUMBER.
           MOVE CVAR-NUM(WS-FOUND) TO WS-ABSOLUTE
           MOVE WS-ABSOLUTE TO WS-DIGITS
           MOVE 2 TO WS-I
           PERFORM UNTIL WS-I = 11 OR WS-DIGITS(WS-I:1) NOT = "0"
               ADD 1 TO WS-I
           END-PERFORM
           IF CVAR-NUM(WS-FOUND) < 0
               SUBTRACT 1 FROM WS-I
               MOVE "-" TO WS-DIGITS(WS-I:1)
           END-IF
           MOVE WS-DIGITS(WS-I:) TO CSUB-VALUE
           COMPUTE CSUB-VALUE-LEN = 12 - WS-I.

       ADD-VALUE.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > CSUB-VALUE-LEN
               MOVE CSUB-VALUE(WS-I:1) TO WS-CHAR
               PERFORM ADD-CHARACTER
           END-PERFORM.
