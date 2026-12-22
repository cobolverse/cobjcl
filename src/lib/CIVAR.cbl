      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CIVAR -- set or delete a job variable in the variable table.   *
      * Component: lib (project.yaml). Pure: no files, no DISPLAY,     *
      * no CALLs. Contract: specs/implemented/variables/SPEC.md        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CIVAR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-NAME                     PIC X(40).
       01  WS-I                        PIC 9(4).
       01  WS-FOUND                    PIC 9(4).
       01  WS-CHAR                     PIC X.
       LINKAGE SECTION.
       COPY CVARTAB.
       COPY CVOPREC.
       PROCEDURE DIVISION USING CVAR-TABLE CVOP-REC.
       MAIN-LOGIC.
           PERFORM CHANGE-TABLE
           GOBACK.

       CHANGE-TABLE.
           SET CVOP-OK TO TRUE
           MOVE CVOP-NAME TO WS-NAME
           INSPECT WS-NAME COPY CIUPPER.
           PERFORM CHECK-NAME
           IF CVOP-OK
               PERFORM FIND-VARIABLE
               EVALUATE TRUE
                   WHEN CVOP-SET
                       PERFORM SET-VARIABLE
                   WHEN CVOP-DELETE
                       PERFORM DELETE-VARIABLE
                   WHEN OTHER
                       SET CVOP-BAD-ACTION TO TRUE
               END-EVALUATE
           END-IF.

      * A letter or underscore, then letters, digits and underscores;
      * 32 at most.
       CHECK-NAME.
           IF WS-NAME(33:) NOT = SPACES
                   OR (WS-NAME(1:1) >= "0" AND WS-NAME(1:1) <= "9")
                   OR WS-NAME(1:1) = SPACE
               SET CVOP-BAD-NAME TO TRUE
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 32
               MOVE WS-NAME(WS-I:1) TO WS-CHAR
               IF WS-CHAR = SPACE
                   IF WS-NAME(WS-I:) NOT = SPACES
                       SET CVOP-BAD-NAME TO TRUE
                   END-IF
               ELSE
                   PERFORM CHECK-CHARACTER
               END-IF
           END-PERFORM.

       CHECK-CHARACTER.
           IF (WS-CHAR >= "A" AND WS-CHAR <= "Z")
                   OR (WS-CHAR >= "0" AND WS-CHAR <= "9")
                   OR WS-CHAR = "_"
               CONTINUE
           ELSE
               SET CVOP-BAD-NAME TO TRUE
           END-IF.

       FIND-VARIABLE.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > CVAR-COUNT
               IF CVAR-NAME(WS-I) = WS-NAME
                   MOVE WS-I TO WS-FOUND
               END-IF
           END-PERFORM.

       SET-VARIABLE.
           IF WS-FOUND = 0 AND CVAR-COUNT < 200
               ADD 1 TO CVAR-COUNT
               MOVE CVAR-COUNT TO WS-FOUND
           END-IF
           IF WS-FOUND = 0
               SET CVOP-FULL TO TRUE
           ELSE
      * The (1:)s are for cobol2rust (coverage), which can't move all of
      * a text item into a table twice.
               MOVE WS-NAME(1:) TO CVAR-NAME(WS-FOUND)
               MOVE CVOP-TYPE(1:) TO CVAR-TYPE(WS-FOUND)
               MOVE CVOP-NUM TO CVAR-NUM(WS-FOUND)
               MOVE CVOP-LEN TO CVAR-LEN(WS-FOUND)
               MOVE CVOP-STR(1:) TO CVAR-STR(WS-FOUND)
           END-IF.

      * The variables after it move up one, so SHOWVAR keeps the order
      * they were set in.
       DELETE-VARIABLE.
           IF WS-FOUND = 0
               SET CVOP-NOT-FOUND TO TRUE
           ELSE
               SUBTRACT 1 FROM CVAR-COUNT
               PERFORM VARYING WS-I FROM WS-FOUND BY 1
                       UNTIL WS-I > CVAR-COUNT
                   MOVE CVAR-ENTRY(WS-I + 1) TO CVAR-ENTRY(WS-I)
               END-PERFORM
           END-IF.
