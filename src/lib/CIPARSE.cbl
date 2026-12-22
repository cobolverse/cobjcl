      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CIPARSE -- split a command into its name and its parameters.   *
      * Component: lib (project.yaml). Pure: no files, no DISPLAY,     *
      * no CALLs. Contract: specs/implemented/command-line/SPEC.md     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CIPARSE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-POS                      PIC 9(4).
       01  WS-CHAR                     PIC X.
       01  WS-QUOTE                    PIC X.
       01  WS-KEY                      PIC X(16).
       01  WS-KEY-ENDS                 PIC 9(4).
       01  WS-I                        PIC 9(4).
       01  WS-RAW                      PIC X(280).
       01  WS-RAW-LEN                  PIC 9(4).
       01  WS-PART                     PIC X.
           88  IN-PART                     VALUE "Y".
           88  PART-ENDED                  VALUE "N".
       LINKAGE SECTION.
       COPY CPRSREC.
       PROCEDURE DIVISION USING CPRS-REC.
       MAIN-LOGIC.
           PERFORM SPLIT-COMMAND
           GOBACK.

       SPLIT-COMMAND.
           MOVE SPACES TO CPRS-COMMAND CPRS-WORD CPRS-REST
           MOVE 0 TO CPRS-COUNT
           SET CPRS-OK TO TRUE
           MOVE 1 TO WS-POS
           PERFORM SKIP-BLANKS
           IF WS-POS > 280
               SET CPRS-EMPTY TO TRUE
           ELSE
               PERFORM TAKE-COMMAND-NAME
               PERFORM SKIP-BLANKS
               IF WS-POS <= 280
                   MOVE CPRS-IN(WS-POS:) TO CPRS-REST
                   MOVE SPACE TO WS-CHAR
                   PERFORM TAKE-PARAMETER
                       UNTIL WS-POS > 280 OR NOT CPRS-OK
               END-IF
           END-IF.

       SKIP-BLANKS.
           PERFORM UNTIL WS-POS > 280
                   OR CPRS-IN(WS-POS:1) NOT = SPACE
               ADD 1 TO WS-POS
           END-PERFORM.

      * The name ends at a blank or where a parameter could start.
       TAKE-COMMAND-NAME.
           MOVE 0 TO WS-I
           SET IN-PART TO TRUE
           PERFORM UNTIL WS-POS > 280 OR PART-ENDED
               MOVE CPRS-IN(WS-POS:1) TO WS-CHAR
               IF WS-CHAR = SPACE OR "," OR ";" OR "=" OR "("
                       OR QUOTE OR "'"
                   SET PART-ENDED TO TRUE
               ELSE
                   ADD 1 TO WS-I
                   MOVE WS-CHAR TO CPRS-WORD(WS-I:1)
                   ADD 1 TO WS-POS
               END-IF
           END-PERFORM
           IF WS-I <= 16
               MOVE CPRS-WORD TO CPRS-COMMAND
               INSPECT CPRS-COMMAND COPY CIUPPER.
           END-IF.

      * One parameter: up to a comma or semicolon outside quotes.
      * WS-CHAR is the delimiter before it.
       TAKE-PARAMETER.
           IF CPRS-COUNT = 20
               SET CPRS-TOO-MANY TO TRUE
           ELSE
               ADD 1 TO CPRS-COUNT
               MOVE WS-CHAR(1:) TO CPRS-DELIMITER(CPRS-COUNT)
               PERFORM COLLECT-PARAMETER
               IF WS-QUOTE NOT = SPACE
                   SET CPRS-UNTERMINATED TO TRUE
               ELSE
                   PERFORM STORE-PARAMETER
               END-IF
           END-IF.

      * Blanks after a delimiter are skipped at once, so the ; in
      * "RUN PAY; " ends the command and starts nothing.
      * WS-KEY-ENDS is the first = outside quotes, 0 if there is none.
       COLLECT-PARAMETER.
           MOVE SPACES TO WS-RAW
           MOVE 0 TO WS-RAW-LEN WS-KEY-ENDS
           MOVE SPACE TO WS-QUOTE
           SET IN-PART TO TRUE
           PERFORM UNTIL WS-POS > 280 OR PART-ENDED
               MOVE CPRS-IN(WS-POS:1) TO WS-CHAR
               ADD 1 TO WS-POS
               IF WS-QUOTE = SPACE AND (WS-CHAR = "," OR ";")
                   SET PART-ENDED TO TRUE
                   PERFORM SKIP-BLANKS
               ELSE
                   ADD 1 TO WS-RAW-LEN
                   MOVE WS-CHAR TO WS-RAW(WS-RAW-LEN:1)
                   PERFORM NOTICE-CHARACTER
               END-IF
           END-PERFORM.

       NOTICE-CHARACTER.
           EVALUATE TRUE
               WHEN WS-QUOTE NOT = SPACE
                   IF WS-CHAR = WS-QUOTE
                       MOVE SPACE TO WS-QUOTE
                   END-IF
               WHEN WS-CHAR = QUOTE OR "'"
                   MOVE WS-CHAR TO WS-QUOTE
               WHEN WS-CHAR = "=" AND WS-KEY-ENDS = 0
                   MOVE WS-RAW-LEN TO WS-KEY-ENDS
           END-EVALUATE.

       STORE-PARAMETER.
           MOVE SPACES TO CPRS-KEY(CPRS-COUNT)
           IF WS-KEY-ENDS > 1 AND WS-KEY-ENDS <= 17
               COMPUTE WS-I = WS-KEY-ENDS - 1
               MOVE WS-RAW(1:WS-I) TO WS-KEY
               INSPECT WS-KEY COPY CIUPPER.
               MOVE WS-KEY(1:) TO CPRS-KEY(CPRS-COUNT)
               MOVE WS-RAW(1:) TO CPRS-VALUE(CPRS-COUNT)
               COMPUTE WS-I = WS-KEY-ENDS + 1
               MOVE CPRS-VALUE(CPRS-COUNT)(WS-I:) TO WS-RAW
           END-IF
           PERFORM TRIM-VALUE
           PERFORM TAKE-OFF-QUOTES.

      * WS-RAW without the blanks around it, WS-RAW-LEN long.
       TRIM-VALUE.
           MOVE 0 TO WS-RAW-LEN
           IF WS-RAW NOT = SPACES
               PERFORM UNTIL WS-RAW(1:1) NOT = SPACE
                   MOVE WS-RAW(2:) TO CPRS-VALUE(CPRS-COUNT)
                   MOVE CPRS-VALUE(CPRS-COUNT) TO WS-RAW
               END-PERFORM
               MOVE 280 TO WS-RAW-LEN
               PERFORM UNTIL WS-RAW(WS-RAW-LEN:1) NOT = SPACE
                   SUBTRACT 1 FROM WS-RAW-LEN
               END-PERFORM
           END-IF.

      * "A ""B""" is the text A "B". Quotes only count when they are
      * around the whole value.
       TAKE-OFF-QUOTES.
           MOVE "N" TO CPRS-QUOTED(CPRS-COUNT)
           MOVE WS-RAW(1:) TO CPRS-VALUE(CPRS-COUNT)
           MOVE WS-RAW-LEN TO CPRS-LEN(CPRS-COUNT)
           IF WS-RAW-LEN >= 2
               MOVE WS-RAW(1:1) TO WS-QUOTE
               IF (WS-QUOTE = QUOTE OR "'")
                       AND WS-RAW(WS-RAW-LEN:1) = WS-QUOTE
                   SET CPRS-IS-QUOTED(CPRS-COUNT) TO TRUE
                   PERFORM COPY-INSIDE-QUOTES
               END-IF
           END-IF.

       COPY-INSIDE-QUOTES.
           MOVE SPACES TO CPRS-VALUE(CPRS-COUNT)
           MOVE 0 TO CPRS-LEN(CPRS-COUNT)
           MOVE 2 TO WS-I
           PERFORM UNTIL WS-I >= WS-RAW-LEN
               ADD 1 TO CPRS-LEN(CPRS-COUNT)
               MOVE WS-RAW(WS-I:1)
                   TO CPRS-VALUE(CPRS-COUNT)(CPRS-LEN(CPRS-COUNT):1)
               IF WS-RAW(WS-I:1) = WS-QUOTE
                   ADD 1 TO WS-I
               END-IF
               ADD 1 TO WS-I
           END-PERFORM.
