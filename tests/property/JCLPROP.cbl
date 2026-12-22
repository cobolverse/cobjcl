      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * JCLPROP -- property-based tests for the library.               *
      * Random inputs, then what must hold for all of them:            *
      *   P1  a + b * c with random blanks and parentheses is what     *
      *       COBOL computes                               TC-EXPR-P1  *
      *   P2  any text at all gives a status from the list, and an     *
      *       error a column in the text or one past it    TC-EXPR-P2  *
      *   P3  text without a ! comes through unchanged      TC-SUB-P1  *
      *   P4  the value of a variable comes through whole   TC-SUB-P2  *
      *   P5  a list of words splits into those words       TC-CMD-P1  *
      *   P6  a path that is OK has only letters, digits and . _ - /,  *
      *       and no part that is .. or starts with -      TC-NAME-P1  *
      * PROP_SEED (env) picks the run; PROP_CASES the count. Every     *
      * failure prints the seed and the input, so it can be replayed.  *
      * The generator is a plain LCG, not FUNCTION RANDOM: the same    *
      * seed gives the same cases on every compiler.                   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. JCLPROP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY CVARTAB.
       COPY CEXPREC.
       COPY CSUBREC.
       COPY CPRSREC.
       COPY CNAMREC.
       01  WS-SEED-TXT                 PIC X(9).
       01  WS-SEED                     PIC 9(9) VALUE 0.
       01  WS-CASES-TXT                PIC X(6).
       01  WS-CASES                    PIC 9(6) VALUE 0.
       01  WS-CASE                     PIC 9(6) VALUE 0.
       01  WS-FAILS                    PIC 9(6) VALUE 0.
       01  WS-STATE                    PIC 9(20).
       01  WS-QUOT                     PIC 9(20).
       01  WS-BELOW                    PIC 9(7).
       01  WS-PICK                     PIC 9(7).
       01  WS-PROPERTY                 PIC X(2).
       01  WS-INPUT                    PIC X(280).
       01  WS-A                        PIC S9(5).
       01  WS-B                        PIC S9(5).
       01  WS-C                        PIC S9(5).
       01  WS-WANT                     PIC S9(10).
       01  WS-EDIT                     PIC -(5)9.
       01  WS-PTR                      PIC 9(4).
       01  WS-I                        PIC 9(4).
       01  WS-N                        PIC 9(4).
       01  WS-CHARS.
           05  FILLER                  PIC X(32) VALUE
               "ABCXYZabcxyz019 _.,;()[]{}+-*/^=".
           05  FILLER                  PIC X(32) VALUE
               "<>$%&@#?:'|\~()1N+N OR NOT AND N".
       01  WS-WORDS.
           05  WS-WORD OCCURS 20 TIMES PIC X(8).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ACCEPT WS-SEED-TXT FROM ENVIRONMENT "PROP_SEED"
           IF WS-SEED-TXT NOT = SPACES
               MOVE FUNCTION NUMVAL(WS-SEED-TXT) TO WS-SEED
           ELSE
               MOVE 20261222 TO WS-SEED
           END-IF
           ACCEPT WS-CASES-TXT FROM ENVIRONMENT "PROP_CASES"
           IF WS-CASES-TXT NOT = SPACES
               MOVE FUNCTION NUMVAL(WS-CASES-TXT) TO WS-CASES
           ELSE
               MOVE 5000 TO WS-CASES
           END-IF
           MOVE WS-SEED TO WS-STATE
           MOVE 1 TO CVAR-COUNT
           MOVE "N" TO CVAR-NAME(1)
           MOVE "S" TO CVAR-TYPE(1)
           MOVE 0 TO CVAR-NUM(1)
           PERFORM RUN-CASE
               VARYING WS-CASE FROM 1 BY 1 UNTIL WS-CASE > WS-CASES
           IF WS-FAILS > 0
               DISPLAY "PROPERTIES FAILED: " WS-FAILS " of " WS-CASES
                   " cases, PROP_SEED=" WS-SEED
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PROPERTIES OK: " WS-CASES
                   " cases, PROP_SEED=" WS-SEED
               MOVE 0 TO RETURN-CODE
           END-IF
           STOP RUN.

       RUN-CASE.
           PERFORM CHECK-ARITHMETIC
           PERFORM CHECK-ANY-TEXT
           PERFORM CHECK-PLAIN-TEXT
           PERFORM CHECK-VARIABLE
           PERFORM CHECK-WORDS
           PERFORM CHECK-PATH.

       CHECK-ARITHMETIC.
           MOVE "P1" TO WS-PROPERTY
           PERFORM PICK-NUMBER
           MOVE WS-EDIT TO WS-A
           MOVE SPACES TO WS-INPUT
           MOVE 1 TO WS-PTR
           PERFORM ADD-NUMBER
           STRING "+" DELIMITED BY SIZE INTO WS-INPUT
               WITH POINTER WS-PTR
           END-STRING
           PERFORM PICK-NUMBER
           MOVE WS-EDIT TO WS-B
           PERFORM ADD-NUMBER
           STRING "*" DELIMITED BY SIZE INTO WS-INPUT
               WITH POINTER WS-PTR
           END-STRING
           PERFORM PICK-NUMBER
           MOVE WS-EDIT TO WS-C
           PERFORM ADD-NUMBER
           COMPUTE WS-WANT = WS-A + WS-B * WS-C
           MOVE WS-INPUT TO CEXP-TEXT
           CALL "CIEXPR" USING CVAR-TABLE CEXP-REC
           IF NOT CEXP-OK OR NOT CEXP-INTEGER OR CEXP-NUM NOT = WS-WANT
               PERFORM REPORT-FAILURE
           END-IF.

      * -20000 to 20000: 20000 squared is under 2**31.
       PICK-NUMBER.
           MOVE 40001 TO WS-BELOW
           PERFORM PICK-BELOW
           COMPUTE WS-EDIT = WS-PICK - 20000.

      * WS-EDIT in 0 to 2 pairs of parentheses, blanks around it.
       ADD-NUMBER.
           MOVE 3 TO WS-BELOW
           PERFORM PICK-BELOW
           MOVE WS-PICK TO WS-N
           ADD WS-N TO WS-PTR
           PERFORM WS-N TIMES
               STRING "(" DELIMITED BY SIZE INTO WS-INPUT
                   WITH POINTER WS-PTR
               END-STRING
           END-PERFORM
           STRING WS-EDIT DELIMITED BY SIZE INTO WS-INPUT
               WITH POINTER WS-PTR
           END-STRING
           PERFORM WS-N TIMES
               STRING " )" DELIMITED BY SIZE INTO WS-INPUT
                   WITH POINTER WS-PTR
               END-STRING
           END-PERFORM.

       CHECK-ANY-TEXT.
           MOVE "P2" TO WS-PROPERTY
           MOVE 40 TO WS-BELOW
           PERFORM FILL-INPUT
           MOVE WS-INPUT TO CEXP-TEXT
           MOVE 0 TO CVAR-LEN(1)
           MOVE SPACES TO CVAR-STR(1)
           CALL "CIEXPR" USING CVAR-TABLE CEXP-REC
           EVALUATE TRUE
               WHEN CEXP-OK
                   IF CEXP-COLUMN NOT = 0
                       PERFORM REPORT-FAILURE
                   END-IF
               WHEN CEXP-STATUS >= "10" AND CEXP-STATUS <= "19"
                   IF CEXP-COLUMN < 1 OR CEXP-COLUMN > 281
                           OR CEXP-STR NOT = SPACES
                       PERFORM REPORT-FAILURE
                   END-IF
               WHEN OTHER
                   PERFORM REPORT-FAILURE
           END-EVALUATE.

       CHECK-PLAIN-TEXT.
           MOVE "P3" TO WS-PROPERTY
           MOVE 280 TO WS-BELOW
           PERFORM FILL-INPUT
           MOVE WS-INPUT TO CSUB-IN
           SET CSUB-START TO TRUE
           CALL "CISUBST" USING CVAR-TABLE CSUB-REC
           IF NOT CSUB-OK OR CSUB-OUT NOT = WS-INPUT
               PERFORM REPORT-FAILURE
           END-IF.

      * The value is random text too, and may hold what looks like a
      * reference: it is not read again.
       CHECK-VARIABLE.
           MOVE "P4" TO WS-PROPERTY
           MOVE 200 TO WS-BELOW
           PERFORM FILL-INPUT
           MOVE "!N" TO WS-INPUT(1:2)
           MOVE WS-INPUT TO CVAR-STR(1)
           MOVE 200 TO CVAR-LEN(1)
           MOVE "<!N>" TO CSUB-IN
           SET CSUB-START TO TRUE
           CALL "CISUBST" USING CVAR-TABLE CSUB-REC
           IF NOT CSUB-OK OR CSUB-OUT(2:200) NOT = WS-INPUT(1:200)
                   OR CSUB-OUT(1:1) NOT = "<"
                   OR CSUB-OUT(202:) NOT = ">"
               PERFORM REPORT-FAILURE
           END-IF.

       CHECK-WORDS.
           MOVE "P5" TO WS-PROPERTY
           MOVE "CMD" TO WS-INPUT
           MOVE 5 TO WS-PTR
           MOVE SPACES TO WS-WORDS
           MOVE 20 TO WS-BELOW
           PERFORM PICK-BELOW
           COMPUTE WS-N = WS-PICK + 1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               MOVE 99999 TO WS-BELOW
               PERFORM PICK-BELOW
               STRING "W" WS-PICK DELIMITED BY SIZE INTO WS-WORD(WS-I)
               END-STRING
               IF WS-I > 1
                   MOVE ";" TO WS-INPUT(WS-PTR:1)
                   ADD 1 TO WS-PTR
                   PERFORM ADD-BLANKS
               END-IF
               STRING WS-WORD(WS-I) DELIMITED BY SIZE INTO WS-INPUT
                   WITH POINTER WS-PTR
               END-STRING
           END-PERFORM
           MOVE WS-INPUT TO CPRS-IN
           CALL "CIPARSE" USING CPRS-REC
           IF NOT CPRS-OK OR CPRS-COUNT NOT = WS-N
               PERFORM REPORT-FAILURE
           ELSE
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
                   IF CPRS-VALUE(WS-I) NOT = WS-WORD(WS-I)
                       PERFORM REPORT-FAILURE
                   END-IF
               END-PERFORM
           END-IF.

       ADD-BLANKS.
           MOVE 4 TO WS-BELOW
           PERFORM PICK-BELOW
           ADD WS-PICK TO WS-PTR.

       CHECK-PATH.
           MOVE "P6" TO WS-PROPERTY
           MOVE 12 TO WS-BELOW
           PERFORM FILL-INPUT
           MOVE 2 TO WS-BELOW
           PERFORM PICK-BELOW
           IF WS-PICK = 1
               MOVE "/" TO WS-INPUT(1:1)
           END-IF
           MOVE WS-INPUT TO CNAM-TEXT
           MOVE "G" TO CNAM-HOME-GROUP
           MOVE "A" TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           IF CNAM-OK
               PERFORM CHECK-PATH-CHARACTER
                   VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 279
               IF CNAM-PATH(1:1) = "/" OR "-" OR CNAM-PATH(1:3) = "../"
                   PERFORM REPORT-FAILURE
               END-IF
           END-IF.

       CHECK-PATH-CHARACTER.
           IF CNAM-PATH(WS-I:1) = SPACE OR "." OR "_" OR "-" OR "/"
                   OR (CNAM-PATH(WS-I:1) >= "0"
                   AND CNAM-PATH(WS-I:1) <= "9")
                   OR (FUNCTION UPPER-CASE(CNAM-PATH(WS-I:1)) >= "A"
                   AND FUNCTION UPPER-CASE(CNAM-PATH(WS-I:1)) <= "Z")
               IF CNAM-PATH(WS-I:2) = "/-"
                   PERFORM REPORT-FAILURE
               END-IF
               IF CNAM-PATH(WS-I:) = "/.."
                   PERFORM REPORT-FAILURE
               END-IF
           ELSE
               PERFORM REPORT-FAILURE
           END-IF.

      * WS-INPUT = up to WS-BELOW random characters, no !.
       FILL-INPUT.
           MOVE SPACES TO WS-INPUT
           PERFORM PICK-BELOW
           COMPUTE WS-N = WS-PICK + 1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               MOVE 64 TO WS-BELOW
               PERFORM PICK-BELOW
               MOVE WS-CHARS(WS-PICK + 1:1) TO WS-INPUT(WS-I:1)
           END-PERFORM.

      * WS-PICK = a number from 0 to WS-BELOW - 1. The LCG is glibc's
      * TYPE_0 rand(): state = (state * 1103515245 + 12345) mod 2**31.
       PICK-BELOW.
           COMPUTE WS-STATE = WS-STATE * 1103515245 + 12345
           DIVIDE WS-STATE BY 2147483648 GIVING WS-QUOT
               REMAINDER WS-STATE
           COMPUTE WS-QUOT = WS-STATE * WS-BELOW
           DIVIDE WS-QUOT BY 2147483648 GIVING WS-PICK.

       REPORT-FAILURE.
           ADD 1 TO WS-FAILS
           IF WS-FAILS <= 10
               DISPLAY "FAIL " WS-PROPERTY " case " WS-CASE
                   " input [" FUNCTION TRIM(WS-INPUT TRAILING)
                   "] PROP_SEED=" WS-SEED
           END-IF.
