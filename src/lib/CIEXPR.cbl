      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CIEXPR -- evaluate an MPE/iX command interpreter expression:   *
      *   JCW >= FATAL OR POS("ERR", UPS(MSG)) > 0                     *
      * Component: lib (project.yaml). Pure: no files, no DISPLAY,     *
      * no CALLs. Contract: specs/implemented/expressions/SPEC.md      *
      *                                                                *
      * Operator precedence with two stacks: values wait on VS,        *
      * operators and open parentheses on OS. An error in an operand   *
      * is a value too (type E), so AND and OR can discard it: the     *
      * right side of BOUND(X) AND X > 1 may be undefined.             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CIEXPR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      * Constants 1 past the longest name we keep (32) and text (256).
       01  WS-POS                      PIC 9(4).
       01  WS-CHAR                     PIC X.
       01  WS-QUOTE                    PIC X.
       01  WS-AT                       PIC 9(4).
       01  WS-WORD                     PIC X(32).
       01  WS-WORD-LEN                 PIC 9(4).
       01  WS-WANT                     PIC X.
           88  WANT-OPERAND                VALUE "1".
           88  WANT-OPERATOR               VALUE "2".
       01  WS-FAIL                     PIC X(2).
           88  NO-FAILURE                  VALUE "00".
       01  WS-SCAN                     PIC X.
           88  SCANNING                    VALUE "Y".
           88  SCAN-DONE                   VALUE "N".
       01  WS-FOUND                    PIC 9(4).
       01  WS-I                        PIC 9(4).
       01  WS-J                        PIC 9(4).
       01  WS-N                        PIC 9(4).
       01  WS-BASE                     PIC 9(2).
       01  WS-DIGIT                    PIC 9(2).
       01  WS-DIGITS                   PIC X(16) VALUE
           "0123456789ABCDEF".
       01  WS-BIG                      PIC S9(18).
       01  WS-COUNT                    PIC S9(18).
       01  WS-ABSOLUTE                 PIC 9(11).
       01  WS-FACTOR                   PIC 9(11).
       01  WS-DECIMAL                  PIC X(11).
       01  WS-TEMP                     PIC X(256).
      * The value stack.
       01  VS-TOP                      PIC 9(4).
       01  VS-TABLE.
           05  VS-ENTRY OCCURS 21 TIMES.
               10  VS-TYPE             PIC X.
               10  VS-NUM              PIC S9(18).
               10  VS-LEN              PIC 9(4).
               10  VS-STR              PIC X(256).
      * The operator stack. OS-PREC 0 is an open parenthesis; if it
      * opened a function's arguments, OS-FUNC names it and OS-ARGS
      * counts them.
       01  OS-TOP                      PIC 9(4).
       01  OS-TABLE.
           05  OS-ENTRY OCCURS 41 TIMES.
               10  OS-CODE             PIC X(3).
               10  OS-PREC             PIC 9(2).
               10  OS-FUNC             PIC X(8).
               10  OS-ARGS             PIC 9(4).
               10  OS-AT               PIC 9(4).
       01  WS-CODE                     PIC X(3).
       01  WS-PREC                     PIC 9(2).
       01  WS-FUNC                     PIC X(8).
       01  WS-OP-CODE                  PIC X(3).
       01  WS-OP-AT                    PIC 9(4).
       01  WS-ARGS                     PIC 9(4).
      * The operation in hand: A op B, or a function's arguments, which
      * are VS entries WS-A and up.
       01  WS-A                        PIC 9(4).
       01  WS-B                        PIC 9(4).
       01  WS-C                        PIC 9(4).
       01  WS-ORDER                    PIC X.
           88  A-BELOW-B                   VALUE "<".
           88  A-SAME-AS-B                 VALUE "=".
           88  A-ABOVE-B                   VALUE ">".
       01  WS-TRUTH                    PIC 9.
       01  WS-MIN-ARGS                 PIC 9(4).
       01  WS-MAX-ARGS                 PIC 9(4).
       01  WS-SIGNATURE                PIC X(3).
       LINKAGE SECTION.
       COPY CVARTAB.
       COPY CEXPREC.
       PROCEDURE DIVISION USING CVAR-TABLE CEXP-REC.
       MAIN-LOGIC.
           PERFORM EVALUATE-TEXT
           GOBACK.

       EVALUATE-TEXT.
           MOVE 0 TO CEXP-NUM CEXP-LEN CEXP-COLUMN
           MOVE SPACES TO CEXP-STR
           SET CEXP-INTEGER TO TRUE
           MOVE 0 TO VS-TOP OS-TOP
           MOVE 1 TO WS-POS
           SET WANT-OPERAND TO TRUE
           SET NO-FAILURE TO TRUE
           PERFORM SKIP-BLANKS
           PERFORM UNTIL WS-POS > 280 OR NOT NO-FAILURE
               MOVE WS-POS TO WS-AT
               IF WANT-OPERAND
                   PERFORM TAKE-OPERAND
               ELSE
                   PERFORM TAKE-OPERATOR
               END-IF
               PERFORM SKIP-BLANKS
           END-PERFORM
           IF NO-FAILURE
               PERFORM FINISH-EXPRESSION
           END-IF
           IF NO-FAILURE
               PERFORM RETURN-VALUE
           END-IF
           MOVE WS-FAIL TO CEXP-STATUS
           IF NOT CEXP-OK
               MOVE WS-AT TO CEXP-COLUMN
           END-IF.

       SKIP-BLANKS.
           PERFORM UNTIL WS-POS > 280
                   OR CEXP-TEXT(WS-POS:1) NOT = SPACE
               ADD 1 TO WS-POS
           END-PERFORM.

      * The end of the text: apply what is waiting. An operand missing
      * or a parenthesis still open is an error.
       FINISH-EXPRESSION.
           MOVE WS-POS TO WS-AT
           IF WANT-OPERAND
               MOVE "10" TO WS-FAIL
           ELSE
               MOVE 1 TO WS-PREC
               PERFORM APPLY-WAITING
               IF NO-FAILURE AND OS-TOP > 0
                   MOVE OS-AT(OS-TOP) TO WS-AT
                   MOVE "15" TO WS-FAIL
               END-IF
           END-IF.

       RETURN-VALUE.
           IF VS-TYPE(1) = "E"
               MOVE VS-STR(1) TO WS-FAIL
               MOVE VS-NUM(1) TO WS-AT
           ELSE
               MOVE VS-TYPE(1) TO CEXP-TYPE
               MOVE VS-NUM(1) TO CEXP-NUM
               MOVE VS-LEN(1) TO CEXP-LEN
               MOVE VS-STR(1) TO CEXP-STR
           END-IF.

      *----------------------------------------------------------------*
      * Operands: a constant, a variable, or what may come before one. *
      *----------------------------------------------------------------*
       TAKE-OPERAND.
           MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
           EVALUATE TRUE
               WHEN WS-CHAR = "(" OR "+" OR "-"
                   PERFORM TAKE-PREFIX
               WHEN WS-CHAR = QUOTE OR "'"
                   PERFORM TAKE-TEXT
               WHEN WS-CHAR = "$"
                   MOVE 16 TO WS-BASE
                   ADD 1 TO WS-POS
                   PERFORM TAKE-NUMBER
               WHEN WS-CHAR = "%"
                   MOVE 8 TO WS-BASE
                   ADD 1 TO WS-POS
                   PERFORM TAKE-NUMBER
               WHEN WS-CHAR >= "0" AND WS-CHAR <= "9"
                   MOVE 10 TO WS-BASE
                   PERFORM TAKE-NUMBER
               WHEN OTHER
                   PERFORM SCAN-WORD
                   IF WS-WORD-LEN = 0
                       MOVE "10" TO WS-FAIL
                   ELSE
                       PERFORM TAKE-WORD
                   END-IF
           END-EVALUATE.

      * Signs bind tighter than any operator, so -2 ^ 2 is 4.
       TAKE-PREFIX.
           ADD 1 TO WS-POS
           MOVE SPACES TO WS-FUNC
           EVALUATE WS-CHAR
               WHEN "("
                   MOVE "(" TO WS-CODE
                   MOVE 0 TO WS-PREC
               WHEN "-"
                   MOVE "NEG" TO WS-CODE
                   MOVE 9 TO WS-PREC
               WHEN OTHER
                   MOVE "POS" TO WS-CODE
                   MOVE 9 TO WS-PREC
           END-EVALUATE
           PERFORM PUSH-OPERATOR.

      * A quote inside the text is written twice. Text that is too long
      * is read to its end, to tell it from text without one.
       TAKE-TEXT.
           MOVE WS-CHAR TO WS-QUOTE
           PERFORM PUSH-VALUE
           ADD 1 TO WS-POS
           SET SCANNING TO TRUE
           PERFORM UNTIL SCAN-DONE OR NOT NO-FAILURE
               IF WS-POS > 280
                   MOVE "16" TO WS-FAIL
               ELSE
                   PERFORM TAKE-TEXT-CHARACTER
               END-IF
           END-PERFORM.

       TAKE-TEXT-CHARACTER.
           MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
           ADD 1 TO WS-POS
           IF WS-CHAR = WS-QUOTE
               SET SCAN-DONE TO TRUE
               IF WS-POS <= 280
                   IF CEXP-TEXT(WS-POS:1) = WS-QUOTE
                       SET SCANNING TO TRUE
                       ADD 1 TO WS-POS
                   END-IF
               END-IF
           END-IF
           IF SCANNING
               ADD 1 TO VS-LEN(VS-TOP)
               IF VS-LEN(VS-TOP) <= 256
                   MOVE WS-CHAR(1:) TO VS-STR(VS-TOP)(VS-LEN(VS-TOP):1)
               END-IF
           ELSE
               IF VS-LEN(VS-TOP) > 256
                   MOVE "14" TO WS-FAIL
               END-IF
           END-IF.

      * Digits in WS-BASE: 31, $1F and %37 are the same number.
       TAKE-NUMBER.
           PERFORM PUSH-VALUE
           MOVE "I" TO VS-TYPE(VS-TOP)
           MOVE WS-POS TO WS-I
           PERFORM FIND-DIGIT
           PERFORM UNTIL WS-DIGIT >= WS-BASE OR NOT NO-FAILURE
               COMPUTE VS-NUM(VS-TOP) =
                   VS-NUM(VS-TOP) * WS-BASE + WS-DIGIT
               PERFORM CHECK-RANGE
               ADD 1 TO WS-POS
               PERFORM FIND-DIGIT
           END-PERFORM
           IF WS-POS = WS-I AND NO-FAILURE
               MOVE "10" TO WS-FAIL
           END-IF.

      * WS-DIGIT = the value of the character at WS-POS, 16 if none.
       FIND-DIGIT.
           MOVE 16 TO WS-DIGIT
           IF WS-POS <= 280
               MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
               INSPECT WS-CHAR COPY CIUPPER.
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 16
                   IF WS-DIGITS(WS-J:1) = WS-CHAR
                       COMPUTE WS-DIGIT = WS-J - 1
                   END-IF
               END-PERFORM
           END-IF.

      * MPE/iX integers are signed 32-bit.
       CHECK-RANGE.
           IF VS-NUM(VS-TOP) > 2147483647
                   OR VS-NUM(VS-TOP) < -2147483648
               MOVE "14" TO WS-FAIL
           END-IF.

      * A name: letters, digits and underscores, not a digit first
      * (TAKE-OPERAND has seen those). Longer than 32 is cut, and then
      * matches no variable or function.
       SCAN-WORD.
           MOVE SPACES TO WS-WORD
           MOVE 0 TO WS-WORD-LEN
           SET SCANNING TO TRUE
           PERFORM UNTIL SCAN-DONE OR WS-POS > 280
               MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
               INSPECT WS-CHAR COPY CIUPPER.
               IF (WS-CHAR >= "A" AND WS-CHAR <= "Z")
                       OR (WS-CHAR >= "0" AND WS-CHAR <= "9")
                       OR WS-CHAR = "_"
                   ADD 1 TO WS-WORD-LEN
                   IF WS-WORD-LEN <= 32
                       MOVE WS-CHAR TO WS-WORD(WS-WORD-LEN:1)
                   END-IF
                   ADD 1 TO WS-POS
               ELSE
                   SET SCAN-DONE TO TRUE
               END-IF
           END-PERFORM.

       TAKE-WORD.
           PERFORM SKIP-BLANKS
           MOVE SPACE TO WS-CHAR
           IF WS-POS <= 280
               MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
           END-IF
           EVALUATE TRUE
               WHEN WS-WORD = "NOT"
                   MOVE "NOT" TO WS-CODE
                   MOVE 4 TO WS-PREC
                   PERFORM PUSH-OPERATOR
               WHEN WS-CHAR = "("
                   PERFORM OPEN-FUNCTION
               WHEN OTHER
                   PERFORM PUSH-VALUE
                   PERFORM LOOK-UP-WORD
           END-EVALUATE.

      * MOD is an operator as well: 7 MOD 3 or MOD(7,3).
       OPEN-FUNCTION.
           ADD 1 TO WS-POS
           MOVE "(" TO WS-CODE
           MOVE 0 TO WS-PREC
           MOVE WS-WORD TO WS-FUNC
           PERFORM FIND-FUNCTION
           IF WS-WORD-LEN > 8 OR WS-MIN-ARGS = 0
               MOVE "17" TO WS-FAIL
           ELSE
               PERFORM PUSH-OPERATOR
           END-IF.

      * Inside BOUND( ) a name stands for itself. Otherwise: TRUE and
      * FALSE, then the variables, then the JCW words.
       LOOK-UP-WORD.
           IF OS-TOP > 0
               MOVE OS-FUNC(OS-TOP) TO WS-FUNC
           ELSE
               MOVE SPACES TO WS-FUNC
           END-IF
           PERFORM FIND-VARIABLE
           EVALUATE TRUE
               WHEN WS-FUNC = "BOUND"
                   MOVE "B" TO VS-TYPE(VS-TOP)
                   IF WS-FOUND > 0
                       MOVE 1 TO VS-NUM(VS-TOP)
                   END-IF
               WHEN WS-WORD = "TRUE"
                   MOVE "B" TO VS-TYPE(VS-TOP)
                   MOVE 1 TO VS-NUM(VS-TOP)
               WHEN WS-WORD = "FALSE"
                   MOVE "B" TO VS-TYPE(VS-TOP)
               WHEN WS-FOUND > 0
                   MOVE CVAR-TYPE(WS-FOUND) TO VS-TYPE(VS-TOP)
                   MOVE CVAR-NUM(WS-FOUND) TO VS-NUM(VS-TOP)
                   MOVE CVAR-LEN(WS-FOUND) TO VS-LEN(VS-TOP)
                   MOVE CVAR-STR(WS-FOUND) TO VS-STR(VS-TOP)
               WHEN OTHER
                   PERFORM LOOK-UP-JCW-WORD
           END-EVALUATE.

       FIND-VARIABLE.
           MOVE 0 TO WS-FOUND
           IF WS-WORD-LEN <= 32
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > CVAR-COUNT
                   IF CVAR-NAME(WS-J) = WS-WORD
                       MOVE WS-J TO WS-FOUND
                   END-IF
               END-PERFORM
           END-IF.

      * OK, WARN, FATAL and SYSTEM, with a number after them to add:
      * FATAL5 is 32773. Anything else is undefined, which only
      * matters if the value is used.
       LOOK-UP-JCW-WORD.
           MOVE "I" TO VS-TYPE(VS-TOP)
           MOVE 0 TO WS-I
           EVALUATE TRUE
               WHEN WS-WORD(1:2) = "OK"
                   MOVE 3 TO WS-I
               WHEN WS-WORD(1:4) = "WARN"
                   MOVE 5 TO WS-I
                   MOVE 16384 TO VS-NUM(VS-TOP)
               WHEN WS-WORD(1:5) = "FATAL"
                   MOVE 6 TO WS-I
                   MOVE 32768 TO VS-NUM(VS-TOP)
               WHEN WS-WORD(1:6) = "SYSTEM"
                   MOVE 7 TO WS-I
                   MOVE 49152 TO VS-NUM(VS-TOP)
           END-EVALUATE
           IF WS-I = 0 OR WS-WORD-LEN > WS-I + 4
               MOVE 99999 TO WS-BIG
           ELSE
               MOVE 0 TO WS-BIG
               PERFORM ADD-JCW-DIGIT
                   VARYING WS-I FROM WS-I BY 1
                   UNTIL WS-I > WS-WORD-LEN
           END-IF
           IF WS-BIG > 16383
               MOVE "11" TO WS-CODE
               PERFORM MAKE-ERROR-VALUE
           ELSE
               ADD WS-BIG TO VS-NUM(VS-TOP)
           END-IF.

       ADD-JCW-DIGIT.
           MOVE WS-WORD(WS-I:1) TO WS-CHAR
           IF WS-CHAR >= "0" AND WS-CHAR <= "9"
               MOVE WS-CHAR TO WS-DIGIT
               COMPUTE WS-BIG = WS-BIG * 10 + WS-DIGIT
           ELSE
               ADD 99999 TO WS-BIG
           END-IF.

      * The top value becomes error WS-CODE at the current word.
       MAKE-ERROR-VALUE.
           MOVE "E" TO VS-TYPE(VS-TOP)
           MOVE WS-CODE(1:) TO VS-STR(VS-TOP)
           MOVE WS-AT TO VS-NUM(VS-TOP).

      * A new, empty text value; the caller fills it in.
       PUSH-VALUE.
           ADD 1 TO VS-TOP
           IF VS-TOP > 20
               MOVE 20 TO VS-TOP
               MOVE "19" TO WS-FAIL
           END-IF
           MOVE "S" TO VS-TYPE(VS-TOP)
           MOVE 0 TO VS-NUM(VS-TOP) VS-LEN(VS-TOP)
           MOVE SPACES TO VS-STR(VS-TOP)
           SET WANT-OPERATOR TO TRUE.

       PUSH-OPERATOR.
           ADD 1 TO OS-TOP
           IF OS-TOP > 40
               MOVE 40 TO OS-TOP
               MOVE "19" TO WS-FAIL
           END-IF
           MOVE WS-CODE(1:) TO OS-CODE(OS-TOP)
           MOVE WS-PREC TO OS-PREC(OS-TOP)
           MOVE SPACES TO OS-FUNC(OS-TOP)
           IF WS-PREC = 0
               MOVE WS-FUNC(1:) TO OS-FUNC(OS-TOP)
           END-IF
           MOVE 1 TO OS-ARGS(OS-TOP)
           MOVE WS-AT TO OS-AT(OS-TOP)
           SET WANT-OPERAND TO TRUE.

      *----------------------------------------------------------------*
      * Operators, commas and closing parentheses.                     *
      *----------------------------------------------------------------*
       TAKE-OPERATOR.
           MOVE CEXP-TEXT(WS-POS:1) TO WS-CHAR
           EVALUATE WS-CHAR
               WHEN ")"
                   ADD 1 TO WS-POS
                   PERFORM CLOSE-PARENTHESIS
               WHEN ","
                   ADD 1 TO WS-POS
                   PERFORM TAKE-COMMA
               WHEN OTHER
                   PERFORM NAME-OPERATOR
                   IF WS-PREC = 0
                       MOVE "10" TO WS-FAIL
                   ELSE
                       PERFORM APPLY-WAITING
                       PERFORM PUSH-OPERATOR
                   END-IF
           END-EVALUATE.

      * WS-CODE and WS-PREC of the operator at WS-POS; 0 if none.
       NAME-OPERATOR.
           MOVE WS-CHAR TO WS-CODE
           IF (WS-CHAR = "<" OR ">") AND WS-POS < 280
               IF CEXP-TEXT(WS-POS + 1:1) = "="
                       OR CEXP-TEXT(WS-POS:2) = "<>"
                   MOVE CEXP-TEXT(WS-POS:2) TO WS-CODE
               END-IF
           END-IF
           EVALUATE WS-CODE
               WHEN "^"  MOVE 8 TO WS-PREC
               WHEN "*"  MOVE 7 TO WS-PREC
               WHEN "/"  MOVE 7 TO WS-PREC
               WHEN "+"  MOVE 6 TO WS-PREC
               WHEN "-"  MOVE 6 TO WS-PREC
               WHEN "="  MOVE 5 TO WS-PREC
               WHEN "<>" MOVE 5 TO WS-PREC
               WHEN "<"  MOVE 5 TO WS-PREC
               WHEN "<=" MOVE 5 TO WS-PREC
               WHEN ">"  MOVE 5 TO WS-PREC
               WHEN ">=" MOVE 5 TO WS-PREC
               WHEN OTHER
                   PERFORM NAME-WORD-OPERATOR
           END-EVALUATE
           IF WS-CHAR = "<" OR ">" OR "=" OR "+" OR "-" OR "*"
                   OR "/" OR "^"
               ADD 1 TO WS-POS
               IF WS-CODE(2:1) NOT = SPACE
                   ADD 1 TO WS-POS
               END-IF
           END-IF.

       NAME-WORD-OPERATOR.
           PERFORM SCAN-WORD
           MOVE WS-WORD TO WS-CODE
           EVALUATE WS-WORD
               WHEN "MOD" MOVE 7 TO WS-PREC
               WHEN "AND" MOVE 3 TO WS-PREC
               WHEN "XOR" MOVE 2 TO WS-PREC
               WHEN "OR"  MOVE 1 TO WS-PREC
               WHEN OTHER MOVE 0 TO WS-PREC
           END-EVALUATE.

       TAKE-COMMA.
           MOVE 1 TO WS-PREC
           PERFORM APPLY-WAITING
           IF NO-FAILURE
               IF OS-TOP = 0
                   MOVE "10" TO WS-FAIL
               ELSE
                   IF OS-FUNC(OS-TOP) = SPACES
                       MOVE "10" TO WS-FAIL
                   ELSE
                       ADD 1 TO OS-ARGS(OS-TOP)
                       SET WANT-OPERAND TO TRUE
                   END-IF
               END-IF
           END-IF.

       CLOSE-PARENTHESIS.
           MOVE 1 TO WS-PREC
           PERFORM APPLY-WAITING
           IF NO-FAILURE
               IF OS-TOP = 0
                   MOVE "15" TO WS-FAIL
               ELSE
                   MOVE OS-FUNC(OS-TOP) TO WS-FUNC
                   MOVE OS-ARGS(OS-TOP) TO WS-ARGS
                   MOVE OS-AT(OS-TOP) TO WS-AT
                   SUBTRACT 1 FROM OS-TOP
                   IF WS-FUNC NOT = SPACES
                       PERFORM CALL-FUNCTION
                   END-IF
               END-IF
           END-IF.

      * Apply every waiting operator that binds at least as tightly as
      * WS-PREC, down to the nearest open parenthesis.
       APPLY-WAITING.
           MOVE WS-CODE TO WS-OP-CODE
           MOVE WS-AT TO WS-OP-AT
           SET SCANNING TO TRUE
           PERFORM UNTIL SCAN-DONE OR OS-TOP = 0 OR NOT NO-FAILURE
               IF OS-PREC(OS-TOP) >= WS-PREC
                   MOVE OS-CODE(OS-TOP) TO WS-CODE
                   MOVE OS-AT(OS-TOP) TO WS-AT
                   SUBTRACT 1 FROM OS-TOP
                   PERFORM APPLY-OPERATOR
               ELSE
                   SET SCAN-DONE TO TRUE
               END-IF
           END-PERFORM
           IF NO-FAILURE
               MOVE WS-OP-CODE TO WS-CODE
               MOVE WS-OP-AT TO WS-AT
           END-IF.

      *----------------------------------------------------------------*
      * Applying an operator to the top of the value stack.            *
      *----------------------------------------------------------------*
       APPLY-OPERATOR.
           IF WS-CODE = "NEG" OR "POS" OR "NOT"
               PERFORM APPLY-TO-ONE
           ELSE
               COMPUTE WS-A = VS-TOP - 1
               MOVE VS-TOP TO WS-B
               PERFORM APPLY-TO-TWO
               MOVE WS-A TO VS-TOP
           END-IF.

       APPLY-TO-ONE.
           EVALUATE TRUE
               WHEN VS-TYPE(VS-TOP) = "E"
                   CONTINUE
               WHEN WS-CODE = "NOT" AND VS-TYPE(VS-TOP) = "B"
                   COMPUTE VS-NUM(VS-TOP) = 1 - VS-NUM(VS-TOP)
               WHEN WS-CODE = "NOT" OR VS-TYPE(VS-TOP) NOT = "I"
                   MOVE "12" TO WS-FAIL
               WHEN WS-CODE = "NEG"
                   COMPUTE VS-NUM(VS-TOP) = 0 - VS-NUM(VS-TOP)
                   PERFORM CHECK-RANGE
           END-EVALUATE.

      * The result replaces A. AND and OR look at A first, and at B
      * only if A leaves the answer open; that is what lets
      * BOUND(X) AND X > 1 be FALSE when there is no X.
       APPLY-TO-TWO.
           EVALUATE TRUE
               WHEN VS-TYPE(WS-A) = "E"
                   CONTINUE
               WHEN WS-CODE = "AND" AND VS-TYPE(WS-A) = "B"
                       AND VS-NUM(WS-A) = 0
                   CONTINUE
               WHEN WS-CODE = "OR" AND VS-TYPE(WS-A) = "B"
                       AND VS-NUM(WS-A) = 1
                   CONTINUE
               WHEN VS-TYPE(WS-B) = "E"
                   MOVE VS-ENTRY(WS-B) TO VS-ENTRY(WS-A)
               WHEN VS-TYPE(WS-A) NOT = VS-TYPE(WS-B)
                   MOVE "12" TO WS-FAIL
               WHEN WS-CODE = "=" OR "<>" OR "<" OR "<=" OR ">" OR ">="
                   PERFORM COMPARE-VALUES
               WHEN VS-TYPE(WS-A) = "I"
                   PERFORM APPLY-TO-NUMBERS
               WHEN VS-TYPE(WS-A) = "B"
                   PERFORM APPLY-TO-TRUTHS
               WHEN OTHER
                   PERFORM APPLY-TO-TEXTS
           END-EVALUATE.

       COMPARE-VALUES.
           IF VS-TYPE(WS-A) = "B" AND WS-CODE NOT = "=" AND "<>"
               MOVE "12" TO WS-FAIL
           END-IF
           PERFORM ORDER-VALUES
           MOVE 0 TO WS-TRUTH
           EVALUATE WS-CODE
               WHEN "="
                   IF A-SAME-AS-B MOVE 1 TO WS-TRUTH END-IF
               WHEN "<>"
                   IF NOT A-SAME-AS-B MOVE 1 TO WS-TRUTH END-IF
               WHEN "<"
                   IF A-BELOW-B MOVE 1 TO WS-TRUTH END-IF
               WHEN "<="
                   IF NOT A-ABOVE-B MOVE 1 TO WS-TRUTH END-IF
               WHEN ">"
                   IF A-ABOVE-B MOVE 1 TO WS-TRUTH END-IF
               WHEN ">="
                   IF NOT A-BELOW-B MOVE 1 TO WS-TRUTH END-IF
           END-EVALUATE
           MOVE SPACES TO VS-ENTRY(WS-A)
           MOVE "B" TO VS-TYPE(WS-A)
           MOVE 0 TO VS-LEN(WS-A)
           MOVE WS-TRUTH TO VS-NUM(WS-A).

      * Text is ordered by its characters, then the shorter is less:
      * "A" and "A " differ, though COBOL would call them equal.
       ORDER-VALUES.
           SET A-SAME-AS-B TO TRUE
           IF VS-TYPE(WS-A) = "S"
               EVALUATE TRUE
                   WHEN VS-STR(WS-A) < VS-STR(WS-B)
                       SET A-BELOW-B TO TRUE
                   WHEN VS-STR(WS-A) > VS-STR(WS-B)
                       SET A-ABOVE-B TO TRUE
                   WHEN VS-LEN(WS-A) < VS-LEN(WS-B)
                       SET A-BELOW-B TO TRUE
                   WHEN VS-LEN(WS-A) > VS-LEN(WS-B)
                       SET A-ABOVE-B TO TRUE
               END-EVALUATE
           ELSE
               EVALUATE TRUE
                   WHEN VS-NUM(WS-A) < VS-NUM(WS-B)
                       SET A-BELOW-B TO TRUE
                   WHEN VS-NUM(WS-A) > VS-NUM(WS-B)
                       SET A-ABOVE-B TO TRUE
               END-EVALUATE
           END-IF.

      * Division drops the fraction; MOD's result has B's sign, or is
      * 0, as COBOL's FUNCTION MOD.
       APPLY-TO-NUMBERS.
           MOVE WS-A TO VS-TOP
           EVALUATE WS-CODE
               WHEN "+"
                   ADD VS-NUM(WS-B) TO VS-NUM(WS-A)
               WHEN "-"
                   SUBTRACT VS-NUM(WS-B) FROM VS-NUM(WS-A)
               WHEN "*"
                   PERFORM MULTIPLY-NUMBERS
               WHEN "^"
                   PERFORM RAISE-NUMBER
               WHEN "/"
                   PERFORM DIVIDE-NUMBERS
               WHEN "MOD"
                   PERFORM TAKE-REMAINDER
               WHEN OTHER
                   MOVE "12" TO WS-FAIL
           END-EVALUATE
           PERFORM CHECK-RANGE.

      * Two 32-bit factors can need 19 digits and VS-NUM has 18, so a
      * product over 32 bits is refused before it is made.
       MULTIPLY-NUMBERS.
           MOVE VS-NUM(WS-A) TO WS-ABSOLUTE
           MOVE VS-NUM(WS-B) TO WS-FACTOR
           IF WS-ABSOLUTE > 0
               DIVIDE 2147483648 BY WS-ABSOLUTE GIVING WS-ABSOLUTE
               IF WS-FACTOR > WS-ABSOLUTE
                   MOVE "14" TO WS-FAIL
               END-IF
           END-IF
           IF NO-FAILURE
               COMPUTE VS-NUM(WS-A) = VS-NUM(WS-A) * VS-NUM(WS-B)
           END-IF.

      * 1 and -1 to any power, and 0 to one over 0, need no loop; the
      * others leave 32 bits within 31 steps. A negative power is a
      * fraction, so 0.
       RAISE-NUMBER.
           MOVE VS-NUM(WS-A) TO WS-BIG
           MOVE VS-NUM(WS-B) TO WS-ABSOLUTE
           PERFORM TEST-ODD
           EVALUATE TRUE
               WHEN VS-NUM(WS-B) < 0 AND WS-BIG = 0
                   MOVE "13" TO WS-CODE
                   PERFORM MAKE-ERROR-VALUE
               WHEN VS-NUM(WS-B) = 0
                   MOVE 1 TO VS-NUM(WS-A)
               WHEN WS-BIG >= -1 AND WS-BIG <= 1
                   IF WS-TRUTH = 0
                       MULTIPLY WS-BIG BY VS-NUM(WS-A)
                   END-IF
               WHEN VS-NUM(WS-B) < 0
                   MOVE 0 TO VS-NUM(WS-A)
               WHEN OTHER
                   MOVE VS-NUM(WS-B) TO WS-COUNT
                   MOVE WS-BIG TO VS-NUM(WS-B)
                   PERFORM UNTIL WS-COUNT = 1 OR NOT NO-FAILURE
                       PERFORM MULTIPLY-NUMBERS
                       PERFORM CHECK-RANGE
                       SUBTRACT 1 FROM WS-COUNT
                   END-PERFORM
           END-EVALUATE.

       DIVIDE-NUMBERS.
           IF VS-NUM(WS-B) = 0
               MOVE "13" TO WS-CODE
               PERFORM MAKE-ERROR-VALUE
           ELSE
               DIVIDE VS-NUM(WS-A) BY VS-NUM(WS-B)
                   GIVING VS-NUM(WS-A)
           END-IF.

       TAKE-REMAINDER.
           IF VS-NUM(WS-B) = 0
               MOVE "13" TO WS-CODE
               PERFORM MAKE-ERROR-VALUE
           ELSE
               DIVIDE VS-NUM(WS-A) BY VS-NUM(WS-B) GIVING WS-BIG
               COMPUTE WS-BIG =
                   VS-NUM(WS-A) - WS-BIG * VS-NUM(WS-B)
               IF (WS-BIG > 0 AND VS-NUM(WS-B) < 0)
                       OR (WS-BIG < 0 AND VS-NUM(WS-B) > 0)
                   ADD VS-NUM(WS-B) TO WS-BIG
               END-IF
               MOVE WS-BIG TO VS-NUM(WS-A)
           END-IF.

      * WS-TRUTH is 1 if WS-ABSOLUTE is odd.
       TEST-ODD.
           DIVIDE WS-ABSOLUTE BY 2 GIVING WS-FACTOR
           COMPUTE WS-TRUTH = WS-ABSOLUTE - 2 * WS-FACTOR.

       APPLY-TO-TRUTHS.
           EVALUATE WS-CODE
               WHEN "AND"
                   MOVE VS-NUM(WS-B) TO VS-NUM(WS-A)
               WHEN "OR"
                   MOVE VS-NUM(WS-B) TO VS-NUM(WS-A)
               WHEN "XOR"
                   IF VS-NUM(WS-A) = VS-NUM(WS-B)
                       MOVE 0 TO VS-NUM(WS-A)
                   ELSE
                       MOVE 1 TO VS-NUM(WS-A)
                   END-IF
               WHEN OTHER
                   MOVE "12" TO WS-FAIL
           END-EVALUATE.

      * + joins two texts; - takes the first B out of A.
       APPLY-TO-TEXTS.
           EVALUATE WS-CODE
               WHEN "+"
                   PERFORM JOIN-TEXTS
               WHEN "-"
                   MOVE 1 TO WS-N
                   PERFORM FIND-TEXT
                   IF WS-FOUND > 0
                       PERFORM CUT-TEXT
                   END-IF
               WHEN OTHER
                   MOVE "12" TO WS-FAIL
           END-EVALUATE.

       JOIN-TEXTS.
           COMPUTE WS-N = VS-LEN(WS-A) + VS-LEN(WS-B)
           IF WS-N > 256
               MOVE "14" TO WS-FAIL
           ELSE
               IF VS-LEN(WS-B) > 0
                   COMPUTE WS-I = VS-LEN(WS-A) + 1
                   MOVE VS-STR(WS-B) TO VS-STR(WS-A)(WS-I:)
                   MOVE WS-N TO VS-LEN(WS-A)
               END-IF
           END-IF.

      * WS-FOUND = where text B is in text A, looking from WS-N on; 0
      * if it isn't or is empty.
       FIND-TEXT.
           MOVE 0 TO WS-FOUND
           IF VS-LEN(WS-B) > 0
               PERFORM VARYING WS-I FROM WS-N BY 1
                       UNTIL WS-FOUND > 0
                       OR WS-I + VS-LEN(WS-B) > VS-LEN(WS-A) + 1
                   IF VS-STR(WS-A)(WS-I:VS-LEN(WS-B)) =
                           VS-STR(WS-B)(1:VS-LEN(WS-B))
                       MOVE WS-I TO WS-FOUND
                   END-IF
               END-PERFORM
           END-IF.

       CUT-TEXT.
           MOVE SPACES TO WS-TEMP
           COMPUTE WS-I = WS-FOUND + VS-LEN(WS-B)
           IF WS-I <= VS-LEN(WS-A)
               MOVE VS-STR(WS-A)(WS-I:) TO WS-TEMP
           END-IF
           MOVE WS-TEMP(1:) TO VS-STR(WS-A)(WS-FOUND:)
           SUBTRACT VS-LEN(WS-B) FROM VS-LEN(WS-A).

      *----------------------------------------------------------------*
      * Functions.                                                     *
      *----------------------------------------------------------------*
      * How many arguments WS-FUNC takes (none: no such function) and
      * the types of the first three.
       FIND-FUNCTION.
           MOVE 1 TO WS-MIN-ARGS WS-MAX-ARGS
           EVALUATE WS-FUNC
               WHEN "ABS"      MOVE "I" TO WS-SIGNATURE
               WHEN "ODD"      MOVE "I" TO WS-SIGNATURE
               WHEN "DECIMAL"  MOVE "I" TO WS-SIGNATURE
               WHEN "BOUND"    MOVE "B" TO WS-SIGNATURE
               WHEN "LEN"      MOVE "S" TO WS-SIGNATURE
               WHEN "UPS"      MOVE "S" TO WS-SIGNATURE
               WHEN "DWNS"     MOVE "S" TO WS-SIGNATURE
               WHEN "LTRIM"    MOVE "S" TO WS-SIGNATURE
               WHEN "RTRIM"    MOVE "S" TO WS-SIGNATURE
               WHEN "ALPHA"    MOVE "S" TO WS-SIGNATURE
               WHEN "ALPHANUM" MOVE "S" TO WS-SIGNATURE
               WHEN "NUMERIC"  MOVE "S" TO WS-SIGNATURE
               WHEN "MOD"
                   MOVE "II" TO WS-SIGNATURE
                   MOVE 2 TO WS-MIN-ARGS WS-MAX-ARGS
               WHEN "MAX"
                   MOVE "III" TO WS-SIGNATURE
                   MOVE 20 TO WS-MAX-ARGS
               WHEN "MIN"
                   MOVE "III" TO WS-SIGNATURE
                   MOVE 20 TO WS-MAX-ARGS
               WHEN "LFT"
                   MOVE "SI" TO WS-SIGNATURE
                   MOVE 2 TO WS-MIN-ARGS WS-MAX-ARGS
               WHEN "RHT"
                   MOVE "SI" TO WS-SIGNATURE
                   MOVE 2 TO WS-MIN-ARGS WS-MAX-ARGS
               WHEN "RPT"
                   MOVE "SI" TO WS-SIGNATURE
                   MOVE 2 TO WS-MIN-ARGS WS-MAX-ARGS
               WHEN "STR"
                   MOVE "SII" TO WS-SIGNATURE
                   MOVE 3 TO WS-MIN-ARGS WS-MAX-ARGS
               WHEN "POS"
                   MOVE "SSI" TO WS-SIGNATURE
                   MOVE 2 TO WS-MIN-ARGS
                   MOVE 3 TO WS-MAX-ARGS
               WHEN OTHER
                   MOVE 0 TO WS-MIN-ARGS
           END-EVALUATE.

      * The result replaces the first argument, WS-A.
       CALL-FUNCTION.
           PERFORM FIND-FUNCTION
           COMPUTE WS-A = VS-TOP - WS-ARGS + 1
           COMPUTE WS-B = WS-A + 1
           COMPUTE WS-C = WS-A + 2
           MOVE WS-A TO VS-TOP
           IF WS-ARGS < WS-MIN-ARGS OR WS-ARGS > WS-MAX-ARGS
               MOVE "18" TO WS-FAIL
           ELSE
               PERFORM CHECK-ARGUMENTS
               IF NO-FAILURE AND VS-TYPE(WS-A) NOT = "E"
                   PERFORM RUN-FUNCTION
               END-IF
           END-IF.

      * An argument that is an error value makes the result that error.
      * MAX and MIN: every argument after the third is a number too.
       CHECK-ARGUMENTS.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ARGS OR VS-TYPE(WS-A) = "E"
               COMPUTE WS-J = WS-A + WS-I - 1
               MOVE "I" TO WS-CHAR
               IF WS-I <= 3
                   MOVE WS-SIGNATURE(WS-I:1) TO WS-CHAR
               END-IF
               IF VS-TYPE(WS-J) = "E"
                   MOVE VS-ENTRY(WS-J) TO VS-ENTRY(WS-A)
               ELSE
                   IF VS-TYPE(WS-J) NOT = WS-CHAR
                       MOVE "12" TO WS-FAIL
                   END-IF
               END-IF
           END-PERFORM.

       RUN-FUNCTION.
           EVALUATE WS-FUNC
               WHEN "ABS"
                   IF VS-NUM(WS-A) < 0
                       COMPUTE VS-NUM(WS-A) = 0 - VS-NUM(WS-A)
                       PERFORM CHECK-RANGE
                   END-IF
               WHEN "ODD"
                   MOVE VS-NUM(WS-A) TO WS-ABSOLUTE
                   PERFORM TEST-ODD
                   PERFORM RETURN-TRUTH
               WHEN "DECIMAL"
                   PERFORM WRITE-DECIMAL
               WHEN "LEN"
                   MOVE "I" TO VS-TYPE(WS-A)
                   MOVE VS-LEN(WS-A) TO VS-NUM(WS-A)
               WHEN "UPS"
                   MOVE VS-STR(WS-A) TO WS-TEMP
                   INSPECT WS-TEMP COPY CIUPPER.
                   MOVE WS-TEMP(1:) TO VS-STR(WS-A)
               WHEN "DWNS"
                   MOVE VS-STR(WS-A) TO WS-TEMP
                   INSPECT WS-TEMP COPY CILOWER.
                   MOVE WS-TEMP(1:) TO VS-STR(WS-A)
               WHEN "LTRIM"
                   PERFORM TRIM-LEFT
               WHEN "RTRIM"
                   PERFORM TRIM-RIGHT
               WHEN "ALPHA"
                   PERFORM CLASSIFY-TEXT
               WHEN "ALPHANUM"
                   PERFORM CLASSIFY-TEXT
               WHEN "NUMERIC"
                   PERFORM CLASSIFY-TEXT
               WHEN "MOD"
                   PERFORM TAKE-REMAINDER
               WHEN "MAX"
                   PERFORM PICK-EXTREME
               WHEN "MIN"
                   PERFORM PICK-EXTREME
               WHEN "LFT"
                   MOVE 1 TO WS-I
                   MOVE VS-NUM(WS-B) TO WS-BIG
                   PERFORM TAKE-PART
               WHEN "RHT"
                   PERFORM TAKE-RIGHT-PART
               WHEN "STR"
                   PERFORM TAKE-MIDDLE-PART
               WHEN "RPT"
                   PERFORM REPEAT-TEXT
               WHEN "POS"
                   PERFORM FIND-POSITION
           END-EVALUATE.

       RETURN-TRUTH.
           MOVE "B" TO VS-TYPE(WS-A)
           MOVE WS-TRUTH TO VS-NUM(WS-A)
           MOVE 0 TO VS-LEN(WS-A)
           MOVE SPACES TO VS-STR(WS-A).

       WRITE-DECIMAL.
           MOVE VS-NUM(WS-A) TO WS-ABSOLUTE
           MOVE WS-ABSOLUTE TO WS-DECIMAL
           MOVE 2 TO WS-I
           PERFORM UNTIL WS-I = 11 OR WS-DECIMAL(WS-I:1) NOT = "0"
               ADD 1 TO WS-I
           END-PERFORM
           IF VS-NUM(WS-A) < 0
               SUBTRACT 1 FROM WS-I
               MOVE "-" TO WS-DECIMAL(WS-I:1)
           END-IF
           MOVE "S" TO VS-TYPE(WS-A)
           MOVE WS-DECIMAL(WS-I:) TO VS-STR(WS-A)
           COMPUTE VS-LEN(WS-A) = 12 - WS-I.

       TRIM-LEFT.
           PERFORM UNTIL VS-LEN(WS-A) = 0
                   OR VS-STR(WS-A)(1:1) NOT = SPACE
               MOVE VS-STR(WS-A)(2:) TO WS-TEMP
               MOVE WS-TEMP(1:) TO VS-STR(WS-A)
               SUBTRACT 1 FROM VS-LEN(WS-A)
           END-PERFORM.

       TRIM-RIGHT.
           MOVE VS-LEN(WS-A) TO WS-N
           PERFORM UNTIL VS-LEN(WS-A) = 0
                   OR VS-STR(WS-A)(WS-N:1) NOT = SPACE
               SUBTRACT 1 FROM WS-N
               MOVE WS-N TO VS-LEN(WS-A)
               IF WS-N = 0
                   MOVE 1 TO WS-N
               END-IF
           END-PERFORM.

      * ALPHA, NUMERIC, ALPHANUM: is every character one, and is there
      * one at all?
       CLASSIFY-TEXT.
           MOVE 1 TO WS-TRUTH
           IF VS-LEN(WS-A) = 0
               MOVE 0 TO WS-TRUTH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > VS-LEN(WS-A)
               MOVE VS-STR(WS-A)(WS-I:1) TO WS-CHAR
               INSPECT WS-CHAR COPY CIUPPER.
               EVALUATE TRUE
                   WHEN WS-CHAR >= "0" AND WS-CHAR <= "9"
                       IF WS-FUNC = "ALPHA"
                           MOVE 0 TO WS-TRUTH
                       END-IF
                   WHEN WS-CHAR >= "A" AND WS-CHAR <= "Z"
                       IF WS-FUNC = "NUMERIC"
                           MOVE 0 TO WS-TRUTH
                       END-IF
                   WHEN OTHER
                       MOVE 0 TO WS-TRUTH
               END-EVALUATE
           END-PERFORM
           PERFORM RETURN-TRUTH.

       PICK-EXTREME.
           PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > WS-ARGS
               COMPUTE WS-J = WS-A + WS-I - 1
               IF WS-FUNC = "MAX"
                   IF VS-NUM(WS-J) > VS-NUM(WS-A)
                       MOVE VS-NUM(WS-J) TO VS-NUM(WS-A)
                   END-IF
               ELSE
                   IF VS-NUM(WS-J) < VS-NUM(WS-A)
                       MOVE VS-NUM(WS-J) TO VS-NUM(WS-A)
                   END-IF
               END-IF
           END-PERFORM.

      * Text A becomes WS-BIG characters of itself from WS-I on, or as
      * many as there are.
       TAKE-PART.
           IF WS-BIG < 0
               MOVE "18" TO WS-FAIL
           ELSE
               MOVE SPACES TO WS-TEMP
               MOVE 0 TO WS-N
               PERFORM UNTIL WS-BIG = 0 OR WS-I > VS-LEN(WS-A)
                   ADD 1 TO WS-N
                   MOVE VS-STR(WS-A)(WS-I:1) TO WS-TEMP(WS-N:1)
                   ADD 1 TO WS-I
                   SUBTRACT 1 FROM WS-BIG
               END-PERFORM
               MOVE WS-TEMP(1:) TO VS-STR(WS-A)
               MOVE WS-N TO VS-LEN(WS-A)
           END-IF.

       TAKE-RIGHT-PART.
           MOVE VS-NUM(WS-B) TO WS-BIG
           MOVE 1 TO WS-I
           IF WS-BIG >= 0 AND WS-BIG < VS-LEN(WS-A)
               COMPUTE WS-I = VS-LEN(WS-A) - WS-BIG + 1
           END-IF
           PERFORM TAKE-PART.

       TAKE-MIDDLE-PART.
           IF VS-NUM(WS-B) < 1
               MOVE "18" TO WS-FAIL
           ELSE
               MOVE 257 TO WS-I
               IF VS-NUM(WS-B) < 257
                   MOVE VS-NUM(WS-B) TO WS-I
               END-IF
               MOVE VS-NUM(WS-C) TO WS-BIG
               PERFORM TAKE-PART
           END-IF.

       REPEAT-TEXT.
           MOVE VS-NUM(WS-B) TO WS-BIG
           IF WS-BIG < 0
               MOVE "18" TO WS-FAIL
           ELSE
               MOVE VS-ENTRY(WS-A) TO VS-ENTRY(WS-B)
               MOVE SPACES TO VS-STR(WS-A)
               MOVE 0 TO VS-LEN(WS-A)
               PERFORM UNTIL WS-BIG = 0 OR VS-LEN(WS-B) = 0
                       OR NOT NO-FAILURE
                   PERFORM JOIN-TEXTS
                   SUBTRACT 1 FROM WS-BIG
               END-PERFORM
           END-IF.

      * POS(find, text [, start]): where, or 0.
       FIND-POSITION.
           MOVE 1 TO WS-N
           IF WS-ARGS = 3
               IF VS-NUM(WS-C) < 1
                   MOVE "18" TO WS-FAIL
               ELSE
                   MOVE 257 TO WS-N
                   IF VS-NUM(WS-C) < 257
                       MOVE VS-NUM(WS-C) TO WS-N
                   END-IF
               END-IF
           END-IF
           MOVE VS-ENTRY(WS-A) TO VS-ENTRY(WS-C)
           MOVE WS-B TO WS-A
           MOVE WS-C TO WS-B
           PERFORM FIND-TEXT
           COMPUTE WS-A = WS-A - 1
           MOVE WS-FOUND TO VS-NUM(WS-A)
           MOVE "I" TO VS-TYPE(WS-A)
           MOVE 0 TO VS-LEN(WS-A)
           MOVE SPACES TO VS-STR(WS-A).
