      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * JCLFILE -- file work on the host for cobjcl: find, create,     *
      * copy, rename, delete, claim a directory, and read or add lines.*
      * Component: app (project.yaml).                                 *
      * Contract: specs/implemented/job-runner/SPEC.md                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. JCLFILE.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT IN-FILE ASSIGN TO WS-IN-NAME
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-IN-STATUS.
           SELECT OUT-FILE ASSIGN TO WS-OUT-NAME
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-OUT-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  IN-FILE.
       01  IN-REC                      PIC X(1024).
       FD  OUT-FILE.
       01  OUT-REC                     PIC X(1024).
       WORKING-STORAGE SECTION.
       01  WS-IN-NAME                  PIC X(304).
       01  WS-OUT-NAME                 PIC X(304).
       01  WS-IN-STATUS                PIC X(2).
       01  WS-OUT-STATUS               PIC X(2).
       01  WS-DETAILS                  PIC X(64).
       01  WS-I                        PIC 9(4).
       LINKAGE SECTION.
       COPY JFILREC.
       PROCEDURE DIVISION USING JFIL-REC.
       MAIN-LOGIC.
           SET JFIL-OK TO TRUE
           PERFORM NAME-FILES
           EVALUATE TRUE
               WHEN JFIL-FIND
                   CALL "CBL_CHECK_FILE_EXIST"
                       USING WS-IN-NAME WS-DETAILS
                   PERFORM CHECK-RESULT
               WHEN JFIL-MEASURE
                   PERFORM COUNT-LINES
               WHEN JFIL-MAKE-PLACE
                   PERFORM MAKE-DIRECTORIES
               WHEN JFIL-CLAIM
                   CALL "CBL_CREATE_DIR" USING WS-IN-NAME
                   PERFORM CHECK-RESULT
               WHEN JFIL-CREATE
                   MOVE WS-IN-NAME TO WS-OUT-NAME
                   OPEN OUTPUT OUT-FILE
                   PERFORM CHECK-OUTPUT
                   IF JFIL-OK
                       CLOSE OUT-FILE
                   END-IF
               WHEN JFIL-DELETE
                   CALL "CBL_DELETE_FILE" USING WS-IN-NAME
                   PERFORM CHECK-RESULT
               WHEN JFIL-COPY
                   CALL "CBL_COPY_FILE"
                       USING WS-IN-NAME WS-OUT-NAME
                   PERFORM CHECK-RESULT
               WHEN JFIL-RENAME
                   CALL "CBL_RENAME_FILE"
                       USING WS-IN-NAME WS-OUT-NAME
                   PERFORM CHECK-RESULT
               WHEN JFIL-APPEND
                   PERFORM APPEND-LINE
               WHEN JFIL-OPEN
                   PERFORM OPEN-FOR-READING
               WHEN JFIL-NEXT
                   PERFORM READ-NEXT-LINE
               WHEN JFIL-CLOSE
                   CLOSE IN-FILE
           END-EVALUATE
           MOVE 0 TO RETURN-CODE
           GOBACK.

      * libcob's file routines want a directory in the name.
       NAME-FILES.
           IF NOT JFIL-NEXT AND NOT JFIL-CLOSE
               MOVE JFIL-PATH TO WS-IN-NAME
               IF JFIL-PATH(1:1) NOT = "/"
                   STRING "./" JFIL-PATH DELIMITED BY SIZE
                       INTO WS-IN-NAME
                   END-STRING
               END-IF
               MOVE JFIL-TARGET TO WS-OUT-NAME
               IF JFIL-TARGET(1:1) NOT = "/"
                   STRING "./" JFIL-TARGET DELIMITED BY SIZE
                       INTO WS-OUT-NAME
                   END-STRING
               END-IF
           END-IF.

       CHECK-RESULT.
           IF RETURN-CODE NOT = 0
               SET JFIL-FAILED TO TRUE
           END-IF.

       CHECK-OUTPUT.
           IF WS-OUT-STATUS(1:1) NOT = "0"
               SET JFIL-FAILED TO TRUE
           END-IF.

       MAKE-DIRECTORIES.
           PERFORM VARYING WS-I FROM 3 BY 1 UNTIL WS-I > 300
               IF WS-IN-NAME(WS-I:1) = "/"
                   MOVE WS-IN-NAME(1:WS-I - 1) TO WS-OUT-NAME
                   CALL "CBL_CHECK_FILE_EXIST"
                       USING WS-OUT-NAME WS-DETAILS
                   IF RETURN-CODE NOT = 0
                       CALL "CBL_CREATE_DIR" USING WS-OUT-NAME
                       PERFORM CHECK-RESULT
                   END-IF
               END-IF
           END-PERFORM.

       APPEND-LINE.
           MOVE WS-IN-NAME TO WS-OUT-NAME
           OPEN EXTEND OUT-FILE
           IF WS-OUT-STATUS = "35"
               OPEN OUTPUT OUT-FILE
           END-IF
           PERFORM CHECK-OUTPUT
           IF JFIL-OK
               MOVE JFIL-LINE TO OUT-REC
               WRITE OUT-REC
               CLOSE OUT-FILE
           END-IF.

       COUNT-LINES.
           MOVE 0 TO JFIL-COUNT
           PERFORM OPEN-FOR-READING
           IF JFIL-OK
               PERFORM READ-NEXT-LINE
               PERFORM UNTIL NOT JFIL-OK
                   ADD 1 TO JFIL-COUNT
                   PERFORM READ-NEXT-LINE
               END-PERFORM
               CLOSE IN-FILE
               SET JFIL-OK TO TRUE
           END-IF.

      * A line over 1,024 characters is cut, not made into two.
       OPEN-FOR-READING.
           SET ENVIRONMENT "COB_LS_SPLIT" TO "FALSE"
           OPEN INPUT IN-FILE
           IF WS-IN-STATUS(1:1) NOT = "0"
               SET JFIL-FAILED TO TRUE
           END-IF.

       READ-NEXT-LINE.
           READ IN-FILE
               AT END
                   SET JFIL-AT-END TO TRUE
               NOT AT END
                   MOVE IN-REC TO JFIL-LINE
           END-READ
           IF WS-IN-STATUS(1:1) NOT = "0" AND NOT JFIL-AT-END
               SET JFIL-FAILED TO TRUE
           END-IF.
