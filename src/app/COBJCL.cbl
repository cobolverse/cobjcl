      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * COBJCL -- run HP 3000 (MPE/iX) job streams:                    *
      *   build/cobjcl [options] JOBFILE                               *
      * Reads the job stream, runs its commands and writes the job's   *
      * listing ($STDLIST) on stdout. Exit status 0: every job ended   *
      * normally; 1: one was flushed; 2: no job could be run.          *
      * Component: app (project.yaml).                                 *
      * Contract: specs/implemented/job-runner/SPEC.md                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. COBJCL.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JOB-FILE ASSIGN TO WS-JOB-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-JOB-STATUS.
           SELECT KEY-FILE ASSIGN TO KEYBOARD
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-JOB-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  JOB-FILE.
       01  JOB-REC                     PIC X(1024).
       FD  KEY-FILE.
       01  KEY-REC                     PIC X(1024).
       WORKING-STORAGE SECTION.
       COPY CVARTAB.
       COPY CVOPREC.
       COPY CEXPREC.
       COPY CSUBREC.
       COPY CPRSREC.
       COPY CNAMREC.
       COPY JFILREC.
      * Command line and exit.
       01  WS-VERSION                  PIC X(5) VALUE "0.1.0".
       01  WS-ARG                      PIC X(1024).
       01  WS-ARGS                     PIC 9(4).
       01  WS-ARG-NO                   PIC 9(4).
       01  WS-ROOT                     PIC X(1024) VALUE SPACES.
       01  WS-JOB-PATH                 PIC X(1024) VALUE SPACES.
       01  WS-RESULT-PATH              PIC X(300) VALUE SPACES.
       01  WS-ANNOTATE                 PIC X(300) VALUE SPACES.
       01  WS-CLOCK                    PIC X(12) VALUE SPACES.
       01  WS-JOB-STATUS               PIC X(2).
       01  WS-EXIT                     PIC 9 VALUE 0.
       01  WS-REFUSED                  PIC X VALUE "N".
           88  STREAM-REFUSED              VALUE "Y".
       01  WS-STARTED                  PIC X VALUE "N".
           88  OPTIONS-FINE                VALUE "Y".
      * Variables given with --var, set at the start of each job.
       01  WS-GIVEN-COUNT              PIC 9(4) VALUE 0.
       01  WS-GIVEN OCCURS 50 TIMES    PIC X(280).
      * The job stream, and the streams waiting for their turn.
       01  LN-COUNT                    PIC 9(5).
       01  LN-TABLE.
           05  LN-TEXT OCCURS 5000 TIMES PIC X(280).
       01  LN-NOW                      PIC 9(5).
       01  LN-FIRST                    PIC 9(5).
       01  WS-MARK                     PIC X VALUE "!".
       01  ST-COUNT                    PIC 9(4) VALUE 0.
       01  ST-NOW                      PIC 9(4) VALUE 0.
       01  ST-ENTRY OCCURS 50 TIMES.
           05  ST-PATH                 PIC X(300).
           05  ST-MARK                 PIC X.
      * The job being run.
       01  JB-NUMBER                   PIC 9(6).
       01  JB-NUMBER-TEXT              PIC X(8).
       01  JB-CLAIMED                  PIC X.
       01  JB-TRIES                    PIC 9(4).
       01  JB-NAME                     PIC X(8).
       01  JB-LONG-NAME                PIC X(280).
       01  JB-USER                     PIC X(8).
       01  JB-ACCOUNT                  PIC X(8).
       01  JB-GROUP                    PIC X(8).
       01  JB-TEMP                     PIC X(40).
       01  JB-HOME                     PIC X(20).
       01  JB-STATE                    PIC X.
           88  JOB-RUNNING                 VALUE "R".
           88  JOB-FLUSHED                 VALUE "F".
           88  JOB-ENDED                   VALUE "E".
       01  JB-SPOOLS                   PIC 9(4).
       01  JB-LISTS                    PIC 9(4).
       01  JB-PASSED                   PIC X.
           88  NEWPASS-MADE                VALUE "Y".
       01  JB-START                    PIC 9(9).
       01  JB-CONTINUE                 PIC X.
           88  CONTINUE-NEXT               VALUE "N".
           88  CONTINUE-NOW                VALUE "Y".
           88  CONTINUE-OFF                VALUE "-".
      * IF and WHILE blocks. A block's commands run in state T only: F
      * waits for a true ELSEIF or an ELSE, D has had its turn, S is
      * inside something that isn't running.
       01  CT-DEPTH                    PIC 9(4).
       01  CT-ENTRY OCCURS 20 TIMES.
           05  CT-KIND                 PIC X.
           05  CT-STATE                PIC X.
           05  CT-LINE                 PIC 9(5).
       01  WS-OUTER                    PIC X.
      * File equations.
       01  FQ-COUNT                    PIC 9(4).
       01  FQ-ENTRY OCCURS 51 TIMES.
           05  FQ-NAME                 PIC X(8).
           05  FQ-TARGET               PIC X(280).
           05  FQ-DOMAIN               PIC X(8).
           05  FQ-DEVICE               PIC X(16).
           05  FQ-IMAGE                PIC X(280).
       01  FQ-I                        PIC 9(4).
       01  FQ-FOUND                    PIC 9(4).
      * One file, found by RESOLVE-FILE.
       01  RF-NAME                     PIC X(280).
       01  RF-DOMAIN                   PIC X(8).
       01  RF-KIND                     PIC X.
           88  RF-FILE                     VALUE "F".
           88  RF-STDLIST                  VALUE "L".
           88  RF-STDIN                    VALUE "I".
           88  RF-NULL                     VALUE "N".
           88  RF-FAILED                   VALUE "?".
       01  RF-PATH                     PIC X(300).
       01  RF-CHASE                    PIC 9(4).
       01  WS-FROM-PATH                PIC X(300).
      * The command in hand.
       01  CM-LINE                     PIC X(280).
       01  CM-ECHO                     PIC X(281).
       01  CM-LEN                      PIC 9(4).
       01  CM-PART                     PIC X(280).
       01  CM-KEY                      PIC X(16).
       01  CM-VALUE                    PIC X(280).
       01  CM-AT                       PIC 9(4).
       01  CM-FLAG                     PIC X.
       01  OT-PATH                     PIC X(300).
       01  OT-LINE                     PIC X(1024).
       01  IN-NAME                     PIC X(280).
       01  OT-NAME                     PIC X(280).
       01  OT-ADD                      PIC X.
       01  ER-NUMBER                   PIC 9(5).
       01  ER-TEXT                     PIC X(200).
       01  ER-SHOWN                    PIC X(240).
       01  EX-TEXT                     PIC X(280).
       01  EX-HEAD                     PIC X(280).
       01  EX-TAIL                     PIC X(280).
       01  EX-ARG                      PIC X(280).
       01  EX-ITEM                     PIC X(280).
       01  EX-DEPTH                    PIC S9(4).
       01  EX-COMMA                    PIC 9(4).
       01  EX-KEEP                     PIC X(280).
      * The host command that runs a program.
       01  HC-TEXT                     PIC X(16384).
       01  HC-PTR                      PIC 9(6).
       01  HC-PROGRAM                  PIC X(280).
       01  HC-INFO                     PIC X(280).
       01  HC-INFO-LEN                 PIC 9(4).
       01  HC-PARM                     PIC X(12).
       01  HC-STDIN                    PIC X(300).
       01  HC-STDLIST                  PIC X(300).
       01  HC-LIST-FROM                PIC 9(4).
       01  HC-RESULT                   PIC S9(9).
       01  CC-SOURCE                   PIC X(280).
       01  CC-PROGRAM                  PIC X(280).
       01  CC-LIST                     PIC X(280).
       01  CC-GO                       PIC X.
      * Dates and scratch.
       01  DT-NOW                      PIC X(21).
       01  DT-DATE                     PIC 9(8).
       01  DT-PARTS REDEFINES DT-DATE.
           05  DT-YEAR                 PIC 9(4).
           05  DT-MONTH                PIC 9(2).
           05  DT-DAY                  PIC 9(2).
       01  DT-HOUR                     PIC 9(2).
       01  DT-MINUTE                   PIC 9(2).
       01  DT-SECOND                   PIC 9(2).
       01  DT-WEEKDAY                  PIC 9.
       01  DT-SECONDS                  PIC 9(9).
       01  DT-SHOWN                    PIC X(40).
       01  DT-DAYS                     PIC X(21) VALUE
           "SUNMONTUEWEDTHUFRISAT".
       01  DT-MONTHS                   PIC X(36) VALUE
           "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC".
       01  DT-HOUR-12                  PIC 9(2).
       01  DT-EDIT-DAY                 PIC Z9.
       01  DT-EDIT-HOUR                PIC Z9.
       01  WS-I                        PIC 9(5).
       01  WS-J                        PIC 9(5).
       01  WS-K                        PIC 9(5).
       01  WS-P                        PIC 9(5).
       01  WS-NUM                      PIC S9(10).
       01  WS-EDIT                     PIC -(10)9.
       01  WS-NUM-TEXT                 PIC X(12).
       01  WS-CHAR                     PIC X.
       01  WS-QUOTE                    PIC X.
       01  WS-NAME                     PIC X(40).
       01  WS-WORK                     PIC X(1024).
       01  WS-WORK-2                   PIC X(1024).
       01  WS-DONE                     PIC X.
       01  WS-SHOWN                    PIC 9(9).
       01  WS-FIRST-LINE               PIC 9(9).
       01  WS-LAST-LINE                PIC 9(9).
       01  WS-NUMBERED                 PIC X.
       01  WS-LINE-NO                  PIC Z(7)9.
       01  WS-DIGITS                   PIC X(16) VALUE
           "0123456789ABCDEF".
       01  WS-BASE                     PIC 9(2).
       01  WS-BIG                      PIC 9(10).
       01  WS-DIGIT                    PIC 9(2).
       01  WS-RADIX-TEXT               PIC X(12).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM READ-OPTIONS
           IF OPTIONS-FINE
               PERFORM RUN-STREAMS
               PERFORM WRITE-RESULT
           END-IF
           MOVE WS-EXIT TO RETURN-CODE
           STOP RUN.

      *----------------------------------------------------------------*
      * The command line.                                              *
      *----------------------------------------------------------------*
       READ-OPTIONS.
           ACCEPT WS-RESULT-PATH FROM ENVIRONMENT "COBJCL_RESULT"
           ACCEPT WS-ANNOTATE FROM ENVIRONMENT "COBJCL_ANNOTATE"
           ACCEPT WS-CLOCK FROM ENVIRONMENT "COBJCL_CLOCK"
           ACCEPT WS-ARGS FROM ARGUMENT-NUMBER
           SET OPTIONS-FINE TO TRUE
           MOVE 1 TO WS-ARG-NO
           PERFORM UNTIL WS-ARG-NO > WS-ARGS OR NOT OPTIONS-FINE
               PERFORM NEXT-ARGUMENT
               EVALUATE TRUE
                   WHEN WS-ARG = "--root"
                       PERFORM NEXT-ARGUMENT
                       MOVE WS-ARG TO WS-ROOT
                   WHEN WS-ARG = "--char"
                       PERFORM NEXT-ARGUMENT
                       MOVE WS-ARG TO WS-MARK
                   WHEN WS-ARG = "--var"
                       PERFORM NEXT-ARGUMENT
                       PERFORM KEEP-GIVEN-VARIABLE
                   WHEN WS-ARG = "--version"
                       DISPLAY "cobjcl " WS-VERSION
                       MOVE "N" TO WS-STARTED
                   WHEN WS-ARG(1:2) = "--"
                       PERFORM SHOW-USAGE
                   WHEN WS-JOB-PATH NOT = SPACES
                       PERFORM SHOW-USAGE
                   WHEN OTHER
                       MOVE WS-ARG TO WS-JOB-PATH
               END-EVALUATE
           END-PERFORM
           IF OPTIONS-FINE AND WS-JOB-PATH = SPACES
               PERFORM SHOW-USAGE
           END-IF.

       NEXT-ARGUMENT.
           MOVE SPACES TO WS-ARG
           IF WS-ARG-NO <= WS-ARGS
               ACCEPT WS-ARG FROM ARGUMENT-VALUE
           END-IF
           ADD 1 TO WS-ARG-NO.

       KEEP-GIVEN-VARIABLE.
           IF WS-GIVEN-COUNT = 50
               PERFORM SHOW-USAGE
           ELSE
               ADD 1 TO WS-GIVEN-COUNT
               MOVE WS-ARG TO WS-GIVEN(WS-GIVEN-COUNT)
           END-IF.

       SHOW-USAGE.
           DISPLAY "usage: cobjcl [--root DIR] [--var NAME=VALUE]..."
               " [--char C] JOBFILE" UPON SYSERR
           DISPLAY "       JOBFILE - reads the job from stdin"
               UPON SYSERR
           MOVE "N" TO WS-STARTED
           MOVE 2 TO WS-EXIT.

      *----------------------------------------------------------------*
      * Streams: the one on the command line, then every one that a    *
      * job put in the queue with STREAM.                              *
      *----------------------------------------------------------------*
       RUN-STREAMS.
           PERFORM LOAD-FIRST-STREAM
           IF WS-JOB-STATUS(1:1) = "0" AND WS-ROOT NOT = SPACES
               CALL "CBL_CHANGE_DIR" USING WS-ROOT
               IF RETURN-CODE NOT = 0
                   DISPLAY "cobjcl: no directory "
                       FUNCTION TRIM(WS-ROOT) UPON SYSERR
                   MOVE 2 TO WS-EXIT
                   MOVE "90" TO WS-JOB-STATUS
               END-IF
           END-IF
           IF WS-JOB-STATUS(1:1) = "0"
               PERFORM RUN-LOADED-JOBS
               PERFORM UNTIL ST-NOW = ST-COUNT
                   ADD 1 TO ST-NOW
                   PERFORM LOAD-QUEUED-STREAM
                   PERFORM RUN-LOADED-JOBS
               END-PERFORM
           END-IF.

       LOAD-FIRST-STREAM.
           MOVE 0 TO LN-COUNT
           MOVE "N" TO WS-REFUSED
           MOVE "00" TO WS-JOB-STATUS
           SET ENVIRONMENT "COB_LS_SPLIT" TO "FALSE"
           IF WS-JOB-PATH = "-"
               OPEN INPUT KEY-FILE
               PERFORM UNTIL WS-JOB-STATUS(1:1) NOT = "0"
                   READ KEY-FILE
                       AT END MOVE "10" TO WS-JOB-STATUS
                       NOT AT END
                           MOVE KEY-REC TO WS-WORK
                           PERFORM KEEP-LINE
                   END-READ
               END-PERFORM
               CLOSE KEY-FILE
           ELSE
               OPEN INPUT JOB-FILE
               IF WS-JOB-STATUS(1:1) NOT = "0"
                   DISPLAY "cobjcl: can't read "
                       FUNCTION TRIM(WS-JOB-PATH) UPON SYSERR
                   MOVE 2 TO WS-EXIT
               ELSE
                   PERFORM UNTIL WS-JOB-STATUS(1:1) NOT = "0"
                       READ JOB-FILE
                           AT END MOVE "10" TO WS-JOB-STATUS
                           NOT AT END
                               MOVE JOB-REC TO WS-WORK
                               PERFORM KEEP-LINE
                       END-READ
                   END-PERFORM
                   CLOSE JOB-FILE
                   MOVE "00" TO WS-JOB-STATUS
               END-IF
           END-IF.

       LOAD-QUEUED-STREAM.
           MOVE 0 TO LN-COUNT
           MOVE "N" TO WS-REFUSED
           MOVE ST-MARK(ST-NOW) TO WS-MARK
           MOVE ST-PATH(ST-NOW) TO JFIL-PATH
           SET JFIL-OPEN TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               SET JFIL-NEXT TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               PERFORM UNTIL NOT JFIL-OK
                   MOVE JFIL-LINE TO WS-WORK
                   PERFORM KEEP-LINE
                   CALL "JCLFILE" USING JFIL-REC
               END-PERFORM
               SET JFIL-CLOSE TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF JFIL-PATH(1:9) = ".cobjcl/S"
                   SET JFIL-DELETE TO TRUE
                   CALL "JCLFILE" USING JFIL-REC
               END-IF
           END-IF.

      * A line that would be cut is an error, not a different line.
       KEEP-LINE.
           IF STREAM-REFUSED
               CONTINUE
           ELSE
               IF LN-COUNT = 5000 OR WS-WORK(281:) NOT = SPACES
                   COMPUTE WS-NUM = LN-COUNT + 1
                   PERFORM WRITE-NUMBER
                   DISPLAY "cobjcl: line " FUNCTION TRIM(WS-NUM-TEXT)
                       ": a stream is at most 5000 lines of 280"
                       " characters" UPON SYSERR
                   PERFORM REFUSE-STREAM
               ELSE
                   ADD 1 TO LN-COUNT
                   MOVE WS-WORK TO LN-TEXT(LN-COUNT)
               END-IF
           END-IF.

      * Exit 2 if it is the stream on the command line: nothing ran.
      * A queued one counts like a job that failed.
       REFUSE-STREAM.
           SET STREAM-REFUSED TO TRUE
           IF ST-NOW = 0
               MOVE 2 TO WS-EXIT
           ELSE
               MOVE 1 TO WS-EXIT
           END-IF.

      * A stream can hold several jobs, each from !JOB to !EOJ or the
      * next !JOB.
       RUN-LOADED-JOBS.
           MOVE 1 TO LN-NOW
           IF NOT STREAM-REFUSED
               PERFORM FIND-JOB-COMMAND
               IF LN-NOW > LN-COUNT
                   DISPLAY "cobjcl: there is no " WS-MARK
                       "JOB command" UPON SYSERR
                   PERFORM REFUSE-STREAM
               END-IF
               PERFORM UNTIL LN-NOW > LN-COUNT
                   PERFORM RUN-JOB
                   PERFORM FIND-JOB-COMMAND
               END-PERFORM
           END-IF.

       FIND-JOB-COMMAND.
           MOVE "N" TO WS-DONE
           PERFORM UNTIL LN-NOW > LN-COUNT OR WS-DONE = "Y"
               PERFORM CHECK-FOR-JOB-COMMAND
               IF WS-DONE = "N"
                   ADD 1 TO LN-NOW
               END-IF
           END-PERFORM.

       CHECK-FOR-JOB-COMMAND.
           MOVE "N" TO WS-DONE
           IF LN-TEXT(LN-NOW)(1:1) = WS-MARK
               MOVE LN-TEXT(LN-NOW)(2:) TO CPRS-IN
               CALL "CIPARSE" USING CPRS-REC
               IF CPRS-COMMAND = "JOB"
                   MOVE "Y" TO WS-DONE
               END-IF
           END-IF.

      *----------------------------------------------------------------*
      * One job.                                                       *
      *----------------------------------------------------------------*
       RUN-JOB.
           MOVE 0 TO CT-DEPTH FQ-COUNT JB-SPOOLS JB-LISTS CVAR-COUNT
           MOVE "N" TO JB-PASSED
           SET CONTINUE-OFF TO TRUE
           SET JOB-RUNNING TO TRUE
           MOVE SPACES TO OT-PATH JB-NAME JB-USER JB-GROUP JB-ACCOUNT
               JB-LONG-NAME ER-SHOWN
           PERFORM READ-CLOCK
           MOVE DT-SECONDS TO JB-START
           PERFORM TAKE-JOB-NUMBER
           PERFORM COLLECT-COMMAND
           PERFORM HIDE-PASSWORDS
           PERFORM START-JOB
           PERFORM UNTIL NOT JOB-RUNNING
               PERFORM RUN-NEXT-LINE
           END-PERFORM
           PERFORM END-JOB.

      * A job's number is claimed by making its temporary directory,
      * .cobjcl/J<n>: making a directory fails when it is there, so
      * two cobjcl processes in one root never take the same number
      * or share temporary files. .cobjcl/jobnum says where to start
      * looking; it is replaced whole (written aside, then renamed),
      * so a job that reads it never sees it half written.
       TAKE-JOB-NUMBER.
           MOVE 0 TO JB-NUMBER
           MOVE ".cobjcl/jobnum" TO JFIL-PATH
           SET JFIL-MAKE-PLACE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           SET JFIL-OPEN TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               SET JFIL-NEXT TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF JFIL-OK
                   MOVE FUNCTION NUMVAL(JFIL-LINE(1:6)) TO JB-NUMBER
               END-IF
               SET JFIL-CLOSE TO TRUE
               CALL "JCLFILE" USING JFIL-REC
           END-IF
           MOVE "N" TO JB-CLAIMED
           PERFORM CLAIM-NEXT-NUMBER VARYING JB-TRIES FROM 1 BY 1
               UNTIL JB-CLAIMED = "Y" OR JB-TRIES > 999
           MOVE SPACES TO JFIL-PATH
           STRING ".cobjcl/jobnum." WS-NUM-TEXT DELIMITED BY SPACE
               INTO JFIL-PATH
           END-STRING
           SET JFIL-CREATE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE JB-NUMBER TO JFIL-LINE
           SET JFIL-APPEND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE ".cobjcl/jobnum" TO JFIL-TARGET
           SET JFIL-RENAME TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE SPACES TO JB-NUMBER-TEXT JB-TEMP
           STRING "#J" WS-NUM-TEXT DELIMITED BY SPACE
               INTO JB-NUMBER-TEXT
           END-STRING
           STRING ".cobjcl/J" WS-NUM-TEXT DELIMITED BY SPACE
               INTO JB-TEMP
           END-STRING.

       CLAIM-NEXT-NUMBER.
           ADD 1 TO JB-NUMBER
           MOVE JB-NUMBER TO WS-NUM
           PERFORM WRITE-NUMBER
           MOVE SPACES TO JFIL-PATH
           STRING ".cobjcl/J" WS-NUM-TEXT DELIMITED BY SPACE
               INTO JFIL-PATH
           END-STRING
           SET JFIL-CLAIM TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               MOVE "Y" TO JB-CLAIMED
           END-IF.

      * The JOB command is listed without its passwords.
       HIDE-PASSWORDS.
           MOVE SPACES TO CM-ECHO
           MOVE 0 TO WS-J
           MOVE "N" TO CM-FLAG
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 280
               MOVE CM-LINE(WS-I:1) TO WS-CHAR
               EVALUATE TRUE
                   WHEN CM-FLAG = ";"
                       CONTINUE
                   WHEN WS-CHAR = ";"
                       MOVE ";" TO CM-FLAG
                   WHEN WS-CHAR = "/"
                       MOVE "Y" TO CM-FLAG
                   WHEN WS-CHAR = "." OR "," OR SPACE
                       MOVE "N" TO CM-FLAG
               END-EVALUATE
               IF CM-FLAG NOT = "Y"
                   ADD 1 TO WS-J
                   MOVE WS-CHAR TO CM-ECHO(WS-J:1)
               END-IF
           END-PERFORM
           MOVE CM-ECHO TO CM-LINE
           PERFORM ECHO-COMMAND.

      * JOB [name,]user.account[,group][;options]. What cobjcl has no
      * use for (PRI, OUTCLASS, passwords...) is read over.
       START-JOB.
           MOVE CM-LINE TO CPRS-IN
           CALL "CIPARSE" USING CPRS-REC
           MOVE 1 TO WS-I
           IF CPRS-COUNT >= 2 AND CPRS-DELIMITER(2) = ","
               INSPECT CPRS-VALUE(1) TALLYING WS-I FOR ALL "."
               IF WS-I = 1
                   MOVE CPRS-VALUE(1) TO JB-LONG-NAME
                   MOVE 2 TO WS-I
               ELSE
                   MOVE 1 TO WS-I
               END-IF
           END-IF
           MOVE SPACES TO CNAM-TEXT
           IF WS-I <= CPRS-COUNT
               MOVE CPRS-VALUE(WS-I) TO CNAM-TEXT
           END-IF
           MOVE SPACES TO CNAM-HOME-GROUP CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           IF CNAM-ACCOUNT NOT = SPACES OR NOT CNAM-MPE
               SET CNAM-BAD-CHARACTER TO TRUE
           END-IF
           MOVE CNAM-FILE TO JB-USER
           MOVE CNAM-GROUP TO JB-ACCOUNT
           MOVE "PUB" TO JB-GROUP
           IF CNAM-OK AND WS-I < CPRS-COUNT
                   AND CPRS-DELIMITER(WS-I + 1) = ","
               MOVE CPRS-VALUE(WS-I + 1) TO CNAM-TEXT
               CALL "MPENAME" USING CNAM-REC
               MOVE CNAM-FILE TO JB-GROUP
               IF CNAM-GROUP NOT = SPACES OR NOT CNAM-MPE
                   SET CNAM-BAD-CHARACTER TO TRUE
               END-IF
           END-IF
           IF CNAM-OK AND JB-LONG-NAME NOT = SPACES
               MOVE JB-LONG-NAME TO CNAM-TEXT
               CALL "MPENAME" USING CNAM-REC
               MOVE CNAM-FILE TO JB-NAME
               IF CNAM-GROUP NOT = SPACES OR NOT CNAM-MPE
                   SET CNAM-BAD-CHARACTER TO TRUE
               END-IF
           END-IF
           IF NOT CNAM-OK OR JB-ACCOUNT = SPACES
               MOVE "Syntax error in the JOB command:" TO OT-LINE
               PERFORM WRITE-LINE
               MOVE "JOB [name,]user.account[,group]"
                   TO OT-LINE ER-SHOWN
               PERFORM WRITE-LINE
               PERFORM ANNOTATE-ERROR
               SET JOB-FLUSHED TO TRUE
               ADD 1 TO LN-NOW
           ELSE
               PERFORM LOG-ON
           END-IF.

       LOG-ON.
           MOVE SPACES TO JB-HOME
           STRING JB-ACCOUNT DELIMITED BY SPACE "/" DELIMITED BY SIZE
               JB-GROUP DELIMITED BY SPACE INTO JB-HOME
           END-STRING
           MOVE SPACES TO JFIL-PATH
           STRING JB-HOME DELIMITED BY SPACE "/X" DELIMITED BY SIZE
               INTO JFIL-PATH
           END-STRING
           SET JFIL-MAKE-PLACE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE SPACES TO JFIL-PATH
           STRING JB-TEMP DELIMITED BY SPACE "/X" DELIMITED BY SIZE
               INTO JFIL-PATH
           END-STRING
           CALL "JCLFILE" USING JFIL-REC
           PERFORM SET-STARTING-VARIABLES
           MOVE SPACES TO OT-LINE
           STRING "JOB NUMBER = " JB-NUMBER-TEXT DELIMITED BY SIZE
               INTO OT-LINE
           END-STRING
           PERFORM WRITE-LINE
           MOVE DT-SHOWN TO OT-LINE
           PERFORM WRITE-LINE
           MOVE SPACES TO OT-LINE
           STRING "cobjcl " WS-VERSION
               ": MPE/iX job streams, run by COBOL"
               DELIMITED BY SIZE INTO OT-LINE
           END-STRING
           PERFORM WRITE-LINE
           ADD 1 TO LN-NOW
           PERFORM SET-GIVEN-VARIABLE
               VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-GIVEN-COUNT
               OR NOT JOB-RUNNING.

       SET-STARTING-VARIABLES.
           MOVE 0 TO WS-NUM
           MOVE "JCW" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE "CIERROR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE "HPCIERR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE JB-NUMBER TO WS-NUM
           MOVE "HPJOBNUM" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE DT-YEAR TO WS-NUM
           MOVE "HPYYYY" TO WS-NAME
           PERFORM SET-NUMBER
           COMPUTE WS-NUM = FUNCTION MOD(DT-YEAR 100)
           MOVE "HPYEAR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE DT-MONTH TO WS-NUM
           MOVE "HPMONTH" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE DT-DAY TO WS-NUM
           MOVE "HPDATE" TO WS-NAME
           PERFORM SET-NUMBER
           COMPUTE WS-NUM = DT-WEEKDAY + 1
           MOVE "HPDAY" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE DT-HOUR TO WS-NUM
           MOVE "HPHOUR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE DT-MINUTE TO WS-NUM
           MOVE "HPMINUTE" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE JB-NAME TO WS-WORK
           MOVE "HPJOBNAME" TO WS-NAME
           PERFORM SET-TEXT
           MOVE JB-USER TO WS-WORK
           MOVE "HPUSER" TO WS-NAME
           PERFORM SET-TEXT
           MOVE JB-GROUP TO WS-WORK
           MOVE "HPGROUP" TO WS-NAME
           PERFORM SET-TEXT
           MOVE JB-ACCOUNT TO WS-WORK
           MOVE "HPACCOUNT" TO WS-NAME
           PERFORM SET-TEXT
           MOVE SPACES TO WS-WORK
           MOVE "HPCIERRMSG" TO WS-NAME
           PERFORM SET-TEXT
           MOVE 0 TO WS-NUM
           MOVE "HPINTERACTIVE" TO WS-NAME
           PERFORM SET-TRUTH
           MOVE "HPAUTOCONT" TO WS-NAME
           PERFORM SET-TRUTH.

      * --var NAME=VALUE is SETVAR NAME VALUE.
       SET-GIVEN-VARIABLE.
           MOVE WS-GIVEN(WS-K) TO CPRS-REST
           INSPECT CPRS-REST REPLACING FIRST "=" BY SPACE
           PERFORM DO-SETVAR.

       END-JOB.
           MOVE SPACES TO OT-PATH
           PERFORM READ-CLOCK
           IF JOB-FLUSHED
               MOVE 1 TO WS-EXIT
               MOVE "REMAINDER OF JOB FLUSHED." TO OT-LINE
               PERFORM WRITE-LINE
           END-IF
           COMPUTE WS-NUM = DT-SECONDS - JB-START
           IF WS-NUM < 0
               ADD 86400 TO WS-NUM
           END-IF
           PERFORM WRITE-NUMBER
           MOVE SPACES TO OT-LINE
           STRING "END OF JOB " DELIMITED BY SIZE
               JB-NUMBER-TEXT DELIMITED BY SPACE
               ".  ELAPSED SEC. = " DELIMITED BY SIZE
               WS-NUM-TEXT DELIMITED BY SPACE
               ".  " DT-SHOWN DELIMITED BY SIZE INTO OT-LINE
           END-STRING
           PERFORM WRITE-LINE
           IF JB-USER NOT = SPACES
               MOVE SPACES TO HC-TEXT
               STRING "rm -rf " JB-TEMP DELIMITED BY SIZE
                   INTO HC-TEXT
               END-STRING
               CALL "SYSTEM" USING HC-TEXT
           END-IF.

      *----------------------------------------------------------------*
      * One command.                                                   *
      *----------------------------------------------------------------*
       RUN-NEXT-LINE.
           IF LN-NOW > LN-COUNT
               PERFORM REACH-END
           ELSE
               IF LN-TEXT(LN-NOW)(1:1) NOT = WS-MARK
      *            Input that no program read.
                   ADD 1 TO LN-NOW
               ELSE
                   PERFORM CHECK-FOR-JOB-COMMAND
                   IF WS-DONE = "Y"
                       PERFORM REACH-END
                   ELSE
                       PERFORM RUN-COMMAND-LINE
                   END-IF
               END-IF
           END-IF.

       REACH-END.
           SET JOB-ENDED TO TRUE
           IF CT-DEPTH > 0
               IF CT-KIND(CT-DEPTH) = "I"
                   MOVE "IF WITHOUT ENDIF" TO ER-TEXT
               ELSE
                   MOVE "WHILE WITHOUT ENDWHILE" TO ER-TEXT
               END-IF
               MOVE 20021 TO ER-NUMBER
               SET CONTINUE-OFF TO TRUE
               SET JOB-RUNNING TO TRUE
               PERFORM RAISE-ERROR
               SET JOB-FLUSHED TO TRUE
           END-IF.

       RUN-COMMAND-LINE.
           PERFORM COLLECT-COMMAND
           PERFORM ECHO-COMMAND
           ADD 1 TO LN-NOW
           IF CONTINUE-NEXT
               SET CONTINUE-NOW TO TRUE
           ELSE
               SET CONTINUE-OFF TO TRUE
           END-IF
           MOVE CM-LINE TO CPRS-IN
           CALL "CIPARSE" USING CPRS-REC
           PERFORM RUN-CONTROL-COMMAND
           MOVE SPACES TO OT-PATH.

      * CM-LINE = the command from LN-NOW on, without its !. A last &
      * joins the next line, which starts with ! too.
       COLLECT-COMMAND.
           MOVE LN-NOW TO LN-FIRST
           MOVE LN-TEXT(LN-NOW)(2:) TO CM-LINE
           MOVE CM-LINE TO CM-PART
           PERFORM MEASURE-PART
           PERFORM UNTIL CM-LEN = 0 OR LN-NOW >= LN-COUNT
                   OR CM-LINE(CM-LEN:1) NOT = "&"
               ADD 1 TO LN-NOW
               MOVE LN-TEXT(LN-NOW) TO CM-PART
               IF CM-PART(1:1) = WS-MARK
                   MOVE CM-PART(2:) TO WS-WORK
                   MOVE WS-WORK TO CM-PART
               END-IF
               MOVE CM-PART TO CM-LINE(CM-LEN:)
               MOVE CM-LINE TO CM-PART
               PERFORM MEASURE-PART
           END-PERFORM.

      * CM-LEN = the length of CM-PART.
       MEASURE-PART.
           MOVE 280 TO CM-LEN
           IF CM-PART = SPACES
               MOVE 0 TO CM-LEN
           ELSE
               PERFORM UNTIL CM-PART(CM-LEN:1) NOT = SPACE
                   SUBTRACT 1 FROM CM-LEN
               END-PERFORM
           END-IF.

       ECHO-COMMAND.
           MOVE SPACES TO OT-LINE
           STRING ":" CM-LINE DELIMITED BY SIZE INTO OT-LINE
           END-STRING
           PERFORM WRITE-LINE.

      * IF and WHILE are followed even where nothing runs, to know
      * which ENDIF or ENDWHILE is whose.
       RUN-CONTROL-COMMAND.
           EVALUATE CPRS-COMMAND
               WHEN "IF"
                   PERFORM START-IF
               WHEN "ELSEIF"
                   PERFORM TRY-ELSEIF
               WHEN "ELSE"
                   PERFORM TAKE-ELSE
               WHEN "ENDIF"
                   PERFORM END-IF-BLOCK
               WHEN "WHILE"
                   PERFORM START-WHILE
               WHEN "ENDWHILE"
                   PERFORM END-WHILE-BLOCK
               WHEN OTHER
                   PERFORM CHECK-RUNNING
                   IF WS-OUTER = "T"
                       PERFORM RUN-PLAIN-COMMAND
                   END-IF
           END-EVALUATE.

      * WS-OUTER is T if commands here run.
       CHECK-RUNNING.
           MOVE "T" TO WS-OUTER
           IF CT-DEPTH > 0
               MOVE CT-STATE(CT-DEPTH) TO WS-OUTER
           END-IF.

       OPEN-BLOCK.
           IF CT-DEPTH = 20
               MOVE "MORE THAN 20 IFS AND WHILES INSIDE EACH OTHER"
                   TO ER-TEXT
               MOVE 20020 TO ER-NUMBER
               PERFORM RAISE-ERROR
               SET JOB-FLUSHED TO TRUE
           ELSE
               ADD 1 TO CT-DEPTH
               MOVE LN-FIRST TO CT-LINE(CT-DEPTH)
               MOVE "S" TO CT-STATE(CT-DEPTH)
           END-IF.

       START-IF.
           PERFORM CHECK-RUNNING
           PERFORM OPEN-BLOCK
           MOVE "I" TO CT-KIND(CT-DEPTH)
           IF WS-OUTER = "T" AND JOB-RUNNING
               PERFORM TEST-CONDITION
           END-IF.

      * CT-STATE = T or F. A condition that can't be evaluated is an
      * error; under CONTINUE it counts as false.
       TEST-CONDITION.
           MOVE "F" TO CT-STATE(CT-DEPTH)
           PERFORM SUBSTITUTE-COMMAND
           IF CM-FLAG = "Y"
               MOVE CPRS-REST TO CM-PART
               PERFORM DROP-LAST-WORD
               MOVE CM-PART TO EX-TEXT
               PERFORM EVALUATE-EXPRESSION
               IF CEXP-OK AND NOT CEXP-BOOLEAN
                   SET CEXP-TYPE-MISMATCH TO TRUE
                   MOVE 1 TO CEXP-COLUMN
               END-IF
               IF NOT CEXP-OK
                   PERFORM RAISE-EXPRESSION-ERROR
               ELSE
                   IF CEXP-NUM = 1
                       MOVE "T" TO CT-STATE(CT-DEPTH)
                   END-IF
                   PERFORM SHOW-CONDITION
               END-IF
           END-IF.

       SHOW-CONDITION.
           IF CT-KIND(CT-DEPTH) = "I"
               IF CT-STATE(CT-DEPTH) = "T"
                   MOVE SPACES TO OT-LINE
                   STRING "*** EXPRESSION TRUE:  COMMANDS EXECUTED"
                       " UNTIL MATCHING ELSE OR ENDIF"
                       DELIMITED BY SIZE INTO OT-LINE
                   END-STRING
               ELSE
                   MOVE SPACES TO OT-LINE
                   STRING "*** EXPRESSION FALSE:  COMMANDS IGNORED"
                       " UNTIL MATCHING ELSE OR ENDIF"
                       DELIMITED BY SIZE INTO OT-LINE
                   END-STRING
               END-IF
               PERFORM WRITE-LINE
           END-IF.

      * IF ... THEN, WHILE ... DO: the last word is optional.
       DROP-LAST-WORD.
           PERFORM MEASURE-PART
           MOVE FUNCTION UPPER-CASE(CM-PART) TO WS-WORK
           IF CM-LEN > 5
               IF WS-WORK(CM-LEN - 4:5) = " THEN" OR ")THEN"
                   MOVE SPACES TO CM-PART(CM-LEN - 3:)
               END-IF
           END-IF
           IF CM-LEN > 3
               IF WS-WORK(CM-LEN - 2:3) = " DO" OR ")DO"
                   MOVE SPACES TO CM-PART(CM-LEN - 1:)
               END-IF
           END-IF.

       TRY-ELSEIF.
           PERFORM CHECK-IN-IF
           IF CM-FLAG = "Y"
               EVALUATE CT-STATE(CT-DEPTH)
                   WHEN "T"
                       MOVE "D" TO CT-STATE(CT-DEPTH)
                   WHEN "F"
                       PERFORM TEST-CONDITION
               END-EVALUATE
           END-IF.

       TAKE-ELSE.
           PERFORM CHECK-IN-IF
           IF CM-FLAG = "Y"
               EVALUATE CT-STATE(CT-DEPTH)
                   WHEN "T"
                       MOVE "D" TO CT-STATE(CT-DEPTH)
                       MOVE SPACES TO OT-LINE
                       STRING "*** COMMANDS IGNORED UNTIL MATCHING"
                           " ENDIF" DELIMITED BY SIZE INTO OT-LINE
                       END-STRING
                       PERFORM WRITE-LINE
                   WHEN "F"
                       MOVE "T" TO CT-STATE(CT-DEPTH)
                       MOVE "*** RESUME EXECUTION OF COMMANDS"
                           TO OT-LINE
                       PERFORM WRITE-LINE
               END-EVALUATE
           END-IF.

       CHECK-IN-IF.
           MOVE "N" TO CM-FLAG
           IF CT-DEPTH > 0
               IF CT-KIND(CT-DEPTH) = "I"
                   MOVE "Y" TO CM-FLAG
               END-IF
           END-IF
           IF CM-FLAG = "N"
               PERFORM RAISE-UNMATCHED
           END-IF.

       RAISE-UNMATCHED.
           MOVE SPACES TO ER-TEXT
           STRING CPRS-COMMAND DELIMITED BY SPACE
               " WITHOUT ITS IF OR WHILE" DELIMITED BY SIZE
               INTO ER-TEXT
           END-STRING
           MOVE 20022 TO ER-NUMBER
           PERFORM RAISE-ERROR.

       END-IF-BLOCK.
           PERFORM CHECK-IN-IF
           IF CM-FLAG = "Y"
               IF CT-STATE(CT-DEPTH) = "F" OR "D"
                   MOVE "*** RESUME EXECUTION OF COMMANDS" TO OT-LINE
                   PERFORM WRITE-LINE
               END-IF
               SUBTRACT 1 FROM CT-DEPTH
           END-IF.

       START-WHILE.
           PERFORM CHECK-RUNNING
           PERFORM OPEN-BLOCK
           MOVE "W" TO CT-KIND(CT-DEPTH)
           IF WS-OUTER = "T" AND JOB-RUNNING
               PERFORM TEST-CONDITION
           END-IF.

      * Back to the WHILE line, which is listed and tested again.
       END-WHILE-BLOCK.
           MOVE "N" TO CM-FLAG
           IF CT-DEPTH > 0
               IF CT-KIND(CT-DEPTH) = "W"
                   MOVE "Y" TO CM-FLAG
               END-IF
           END-IF
           IF CM-FLAG = "N"
               PERFORM RAISE-UNMATCHED
           ELSE
               IF CT-STATE(CT-DEPTH) = "T"
                   MOVE CT-LINE(CT-DEPTH) TO LN-NOW
               END-IF
               SUBTRACT 1 FROM CT-DEPTH
           END-IF.

      * Put the variables in, then split the command again. CM-FLAG is
      * Y if that went well.
       SUBSTITUTE-COMMAND.
           MOVE "Y" TO CM-FLAG
           MOVE CM-LINE TO CSUB-IN
           SET CSUB-START TO TRUE
           CALL "CISUBST" USING CVAR-TABLE CSUB-REC
           PERFORM UNTIL NOT CSUB-NEEDS-VALUE
               MOVE CSUB-EXPR TO EX-TEXT
               PERFORM EVALUATE-EXPRESSION
               IF CEXP-OK
                   PERFORM WRITE-VALUE
                   MOVE WS-WORK TO CSUB-VALUE
                   MOVE WS-I TO CSUB-VALUE-LEN
                   CALL "CISUBST" USING CVAR-TABLE CSUB-REC
               ELSE
                   PERFORM RAISE-EXPRESSION-ERROR
                   MOVE "N" TO CM-FLAG
                   SET CSUB-OK TO TRUE
               END-IF
           END-PERFORM
           IF CM-FLAG = "Y"
               IF CSUB-OK
                   MOVE CSUB-OUT TO CPRS-IN
                   CALL "CIPARSE" USING CPRS-REC
               ELSE
                   MOVE "N" TO CM-FLAG
                   PERFORM RAISE-SUBSTITUTION-ERROR
               END-IF
           END-IF.

       RAISE-SUBSTITUTION-ERROR.
           MOVE SPACES TO ER-TEXT
           EVALUATE TRUE
               WHEN CSUB-UNDEFINED
                   STRING "THERE IS NO VARIABLE " DELIMITED BY SIZE
                       CSUB-EXPR DELIMITED BY SPACE INTO ER-TEXT
                   END-STRING
                   MOVE 20011 TO ER-NUMBER
               WHEN CSUB-TOO-LONG
                   MOVE "WITH ITS VARIABLES, THE COMMAND IS TOO LONG"
                       TO ER-TEXT
                   MOVE 20014 TO ER-NUMBER
               WHEN OTHER
                   MOVE "MISSING ] OR } AFTER !" TO ER-TEXT
                   MOVE 20015 TO ER-NUMBER
           END-EVALUATE
           PERFORM RAISE-ERROR.

       RUN-PLAIN-COMMAND.
           IF CPRS-COMMAND NOT = "COMMENT" AND CPRS-COMMAND NOT = "TELL"
               PERFORM SUBSTITUTE-COMMAND
               IF CM-FLAG = "Y"
                   PERFORM TAKE-REDIRECTION
               END-IF
               IF CM-FLAG = "Y"
                   PERFORM DISPATCH-COMMAND
               END-IF
           END-IF.

       DISPATCH-COMMAND.
           EVALUATE CPRS-COMMAND
               WHEN "SETVAR"    PERFORM DO-SETVAR
               WHEN "DELETEVAR" PERFORM DO-DELETEVAR
               WHEN "SHOWVAR"   PERFORM DO-SHOWVAR
               WHEN "SETJCW"    PERFORM DO-SETJCW
               WHEN "SHOWJCW"   PERFORM DO-SHOWVAR
               WHEN "ERRCLEAR"  PERFORM DO-ERRCLEAR
               WHEN "CONTINUE"  SET CONTINUE-NEXT TO TRUE
               WHEN "ESCAPE"    PERFORM DO-ESCAPE
               WHEN "ECHO"      PERFORM DO-ECHO
               WHEN "CALC"      PERFORM DO-CALC
               WHEN "INPUT"     PERFORM DO-INPUT
               WHEN "PAUSE"     PERFORM DO-PAUSE
               WHEN "SHOWTIME"  PERFORM DO-SHOWTIME
               WHEN "TELLOP"    PERFORM DO-TELLOP
               WHEN "FILE"      PERFORM DO-FILE
               WHEN "RESET"     PERFORM DO-RESET
               WHEN "LISTEQ"    PERFORM DO-LISTEQ
               WHEN "BUILD"     PERFORM DO-BUILD
               WHEN "PURGE"     PERFORM DO-PURGE
               WHEN "RENAME"    PERFORM DO-RENAME
               WHEN "COPY"      PERFORM DO-COPY
               WHEN "SAVE"      PERFORM DO-SAVE
               WHEN "PRINT"     PERFORM DO-PRINT
               WHEN "LISTF"     PERFORM DO-LISTF
               WHEN "LISTFILE"  PERFORM DO-LISTF
               WHEN "RUN"       PERFORM DO-RUN
               WHEN "XEQ"       PERFORM DO-RUN
               WHEN "COB85XLK"  PERFORM DO-COMPILE
               WHEN "COB85XLG"  PERFORM DO-COMPILE
               WHEN "STREAM"    PERFORM DO-STREAM
               WHEN "EOD"       CONTINUE
               WHEN "EOJ"       PERFORM REACH-END
               WHEN OTHER       PERFORM DO-IMPLIED-RUN
           END-EVALUATE.

      * ECHO and the commands that list things can send what they
      * write to a file, > or >>, and INPUT can read one, <. In quotes
      * or after a ! they are only characters. A new file is temporary.
       TAKE-REDIRECTION.
           MOVE SPACES TO IN-NAME OT-NAME OT-PATH
           IF CPRS-COMMAND = "ECHO" OR "INPUT" OR "SHOWVAR" OR "SHOWJCW"
                   OR "PRINT" OR "LISTF" OR "LISTFILE" OR "LISTEQ"
                   OR "SHOWTIME"
               PERFORM FIND-REDIRECTION
               IF OT-NAME NOT = SPACES
                   PERFORM OPEN-REDIRECTION
               END-IF
           END-IF.

       FIND-REDIRECTION.
           MOVE CSUB-OUT TO CM-LINE
           MOVE SPACE TO WS-QUOTE
           MOVE 0 TO CM-AT
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 280 OR CM-AT > 0
               MOVE CM-LINE(WS-I:1) TO WS-CHAR
               EVALUATE TRUE
                   WHEN WS-QUOTE NOT = SPACE
                       IF WS-CHAR = WS-QUOTE
                           MOVE SPACE TO WS-QUOTE
                       END-IF
                   WHEN WS-CHAR = QUOTE
                       MOVE WS-CHAR TO WS-QUOTE
                   WHEN WS-CHAR = "<" OR ">"
                       MOVE WS-I TO CM-AT
               END-EVALUATE
           END-PERFORM
           IF CM-AT > 1
               MOVE CM-LINE(CM-AT + 1:) TO CM-PART
               MOVE "N" TO OT-ADD
               IF CM-LINE(CM-AT:2) = ">>"
                   MOVE "Y" TO OT-ADD
                   MOVE CM-LINE(CM-AT + 2:) TO CM-PART
               END-IF
               MOVE FUNCTION TRIM(CM-PART) TO CM-VALUE
               IF CM-LINE(CM-AT:1) = "<"
                   MOVE CM-VALUE TO IN-NAME
               ELSE
                   MOVE CM-VALUE TO OT-NAME
               END-IF
               MOVE SPACES TO CM-LINE(CM-AT:)
               MOVE CM-LINE TO CPRS-IN
               CALL "CIPARSE" USING CPRS-REC
           END-IF.

       OPEN-REDIRECTION.
           MOVE OT-NAME TO RF-NAME
           MOVE "TEMP" TO RF-DOMAIN
           PERFORM RESOLVE-FILE
           IF RF-FAILED
               MOVE "N" TO CM-FLAG
           END-IF
           IF RF-FILE
               IF OT-ADD = "N"
                   MOVE RF-PATH TO JFIL-PATH
                   PERFORM CREATE-FILE
               END-IF
               MOVE RF-PATH TO OT-PATH
           END-IF.

      *----------------------------------------------------------------*
      * Variables.                                                     *
      *----------------------------------------------------------------*
      * SETVAR name value. What isn't an expression is text, so
      * SETVAR HPPATH A,B works without quotes.
       DO-SETVAR.
           MOVE SPACES TO WS-NAME
           MOVE CPRS-REST TO CM-PART
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 280
                   OR CM-PART(WS-I:1) = SPACE OR "," OR ";" OR "="
               CONTINUE
           END-PERFORM
           IF WS-I > 1 AND WS-I <= 280
               MOVE CM-PART(1:WS-I - 1) TO WS-NAME
               MOVE FUNCTION TRIM(CM-PART(WS-I + 1:) LEADING)
                   TO EX-TEXT
               MOVE EX-TEXT TO EX-KEEP
               PERFORM EVALUATE-EXPRESSION
               IF CEXP-SYNTAX OR CEXP-UNDEFINED OR CEXP-NO-FUNCTION
                   IF EX-KEEP(1:1) NOT = QUOTE AND NOT = "("
                       MOVE EX-KEEP TO CEXP-STR
                       MOVE EX-KEEP TO CM-PART
                       PERFORM MEASURE-PART
                       MOVE FUNCTION MIN(CM-LEN 256) TO CEXP-LEN
                       MOVE 0 TO CEXP-NUM
                       SET CEXP-STRING TO TRUE
                       SET CEXP-OK TO TRUE
                   END-IF
               END-IF
               IF CEXP-OK
                   MOVE CEXP-TYPE TO CVOP-TYPE
                   MOVE CEXP-NUM TO CVOP-NUM
                   MOVE CEXP-LEN TO CVOP-LEN
                   MOVE CEXP-STR TO CVOP-STR
                   PERFORM CHECK-READ-ONLY
                   IF CM-FLAG = "Y"
                       PERFORM CHANGE-VARIABLE
                   END-IF
               ELSE
                   PERFORM RAISE-EXPRESSION-ERROR
               END-IF
           ELSE
               PERFORM RAISE-SYNTAX-ERROR
           END-IF.

      * MPE/iX's own variables can be read, and three can be set.
       CHECK-READ-ONLY.
           MOVE FUNCTION UPPER-CASE(WS-NAME) TO WS-NAME
           MOVE "Y" TO CM-FLAG
           IF WS-NAME = "HPJOBNUM" OR "HPYYYY" OR "HPYEAR" OR "HPMONTH"
                   OR "HPDATE" OR "HPDAY" OR "HPHOUR" OR "HPMINUTE"
                   OR "HPJOBNAME" OR "HPUSER" OR "HPGROUP"
                   OR "HPACCOUNT" OR "HPINTERACTIVE"
               MOVE "N" TO CM-FLAG
               MOVE SPACES TO ER-TEXT
               STRING FUNCTION TRIM(WS-NAME)
                   " IS A SYSTEM VARIABLE: IT CAN'T BE CHANGED"
                   DELIMITED BY SIZE INTO ER-TEXT
               END-STRING
               MOVE 20023 TO ER-NUMBER
               PERFORM RAISE-ERROR
           END-IF.

       CHANGE-VARIABLE.
           MOVE WS-NAME TO CVOP-NAME
           SET CVOP-SET TO TRUE
           CALL "CIVAR" USING CVAR-TABLE CVOP-REC
           EVALUATE TRUE
               WHEN CVOP-BAD-NAME
                   MOVE SPACES TO ER-TEXT
                   STRING FUNCTION TRIM(WS-NAME)
                       " CAN'T BE THE NAME OF A VARIABLE"
                       DELIMITED BY SIZE INTO ER-TEXT
                   END-STRING
                   MOVE 20024 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               WHEN CVOP-FULL
                   MOVE "Symbol table full: addition failed."
                       TO ER-TEXT
                   MOVE 8122 TO ER-NUMBER
                   PERFORM RAISE-ERROR
           END-EVALUATE.

      * cobjcl's own variables: WS-NAME = WS-NUM, or WS-WORK trimmed.
       SET-NUMBER.
           MOVE "I" TO CVOP-TYPE
           PERFORM STORE-NUMBER.

       SET-TRUTH.
           MOVE "B" TO CVOP-TYPE
           PERFORM STORE-NUMBER.

       STORE-NUMBER.
           MOVE WS-NUM TO CVOP-NUM
           MOVE 0 TO CVOP-LEN
           MOVE SPACES TO CVOP-STR
           PERFORM CHANGE-VARIABLE.

       SET-TEXT.
           MOVE "S" TO CVOP-TYPE
           MOVE 0 TO CVOP-NUM
           MOVE WS-WORK TO CVOP-STR CM-PART
           PERFORM MEASURE-PART
           MOVE FUNCTION MIN(CM-LEN 256) TO CVOP-LEN
           PERFORM CHANGE-VARIABLE.

       DO-DELETEVAR.
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CPRS-COUNT
               MOVE CPRS-VALUE(WS-K) TO WS-NAME
               PERFORM CHECK-READ-ONLY
               IF CM-FLAG = "Y"
                   MOVE CPRS-VALUE(WS-K) TO CVOP-NAME
                   SET CVOP-DELETE TO TRUE
                   CALL "CIVAR" USING CVAR-TABLE CVOP-REC
                   IF NOT CVOP-OK
                       MOVE SPACES TO ER-TEXT
                       STRING "THERE IS NO VARIABLE "
                           FUNCTION TRIM(CVOP-NAME)
                           DELIMITED BY SIZE INTO ER-TEXT
                       END-STRING
                       MOVE 20011 TO ER-NUMBER
                       PERFORM RAISE-WARNING
                   END-IF
               END-IF
           END-PERFORM.

      * SHOWVAR [name or @ pattern]: without one, the variables that
      * the job made. SHOWJCW: the numbers.
       DO-SHOWVAR.
           MOVE SPACES TO CM-VALUE
           IF CPRS-COUNT = 0
               PERFORM SHOW-MATCHING-VARIABLES
           END-IF
           PERFORM VARYING WS-P FROM 1 BY 1 UNTIL WS-P > CPRS-COUNT
               MOVE FUNCTION UPPER-CASE(CPRS-VALUE(WS-P)) TO CM-VALUE
               MOVE 0 TO WS-I
               INSPECT CM-VALUE TALLYING WS-I
                   FOR CHARACTERS BEFORE INITIAL SPACE
               IF WS-I < CPRS-LEN(WS-P)
                   PERFORM RAISE-SYNTAX-ERROR
               ELSE
                   PERFORM SHOW-MATCHING-VARIABLES
               END-IF
           END-PERFORM.

       SHOW-MATCHING-VARIABLES.
           MOVE "N" TO CM-FLAG
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CVAR-COUNT
               MOVE CVAR-NAME(WS-K) TO CM-PART
               PERFORM MATCH-PATTERN
               IF CM-VALUE = SPACES AND CM-PART(1:2) NOT = "HP"
                   MOVE "Y" TO WS-DONE
               END-IF
               IF CPRS-COMMAND = "SHOWJCW"
                       AND CVAR-TYPE(WS-K) NOT = "I"
                   MOVE "N" TO WS-DONE
               END-IF
               IF WS-DONE = "Y"
                   MOVE "Y" TO CM-FLAG
                   PERFORM SHOW-VARIABLE
               END-IF
           END-PERFORM
           IF CM-FLAG = "N" AND CM-VALUE NOT = SPACES
               MOVE SPACES TO ER-TEXT
               STRING "THERE IS NO VARIABLE " FUNCTION TRIM(CM-VALUE)
                   DELIMITED BY SIZE INTO ER-TEXT
               END-STRING
               MOVE 20011 TO ER-NUMBER
               PERFORM RAISE-WARNING
           END-IF.

       SHOW-VARIABLE.
           MOVE CVAR-TYPE(WS-K) TO CEXP-TYPE
           MOVE CVAR-NUM(WS-K) TO CEXP-NUM
           MOVE CVAR-LEN(WS-K) TO CEXP-LEN
           MOVE CVAR-STR(WS-K) TO CEXP-STR
           PERFORM WRITE-VALUE
           MOVE SPACES TO OT-LINE
           STRING CVAR-NAME(WS-K) DELIMITED BY SPACE
               " = " WS-WORK(1:300) DELIMITED BY SIZE INTO OT-LINE
           END-STRING
           PERFORM WRITE-LINE.

      * WS-DONE = Y if CM-PART matches the pattern CM-VALUE: @ is any
      * characters, ? one, # one digit. WS-I and WS-J walk the two;
      * after a mismatch, the last @ takes one character more.
       MATCH-PATTERN.
           MOVE "Y" TO WS-DONE
           MOVE 1 TO WS-I WS-J
           MOVE 0 TO CM-AT CM-LEN
           PERFORM UNTIL CM-PART(WS-I:1) = SPACE OR WS-DONE = "N"
               MOVE CM-PART(WS-I:1) TO WS-CHAR
               EVALUATE TRUE
                   WHEN CM-VALUE(WS-J:1) = "@"
                       MOVE WS-J TO CM-AT
                       MOVE WS-I TO CM-LEN
                       ADD 1 TO WS-J
                   WHEN CM-VALUE(WS-J:1) = WS-CHAR OR "?"
                       ADD 1 TO WS-I WS-J
                   WHEN CM-VALUE(WS-J:1) = "#" AND WS-CHAR >= "0"
                           AND WS-CHAR <= "9"
                       ADD 1 TO WS-I WS-J
                   WHEN CM-AT > 0
                       ADD 1 TO CM-LEN
                       MOVE CM-LEN TO WS-I
                       COMPUTE WS-J = CM-AT + 1
                   WHEN OTHER
                       MOVE "N" TO WS-DONE
               END-EVALUATE
           END-PERFORM
           PERFORM UNTIL CM-VALUE(WS-J:1) NOT = "@"
               ADD 1 TO WS-J
           END-PERFORM
           IF CM-VALUE(WS-J:1) NOT = SPACE
               MOVE "N" TO WS-DONE
           END-IF.

      * SETJCW name = value, also with a comma or a blank: 0 to 65535.
       DO-SETJCW.
           MOVE CPRS-REST TO CM-PART
           MOVE SPACES TO WS-NAME
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 280
                   OR CM-PART(WS-I:1) = SPACE OR "," OR "=" OR "/"
                   OR ";"
               CONTINUE
           END-PERFORM
           IF WS-I = 1 OR WS-I > 40
               PERFORM RAISE-SYNTAX-ERROR
           ELSE
               MOVE CM-PART(1:WS-I - 1) TO WS-NAME
               MOVE CM-PART(WS-I:) TO EX-TEXT
               MOVE FUNCTION TRIM(EX-TEXT) TO CM-PART
               IF CM-PART(1:1) = "=" OR "," OR "/" OR ";"
                   MOVE SPACE TO CM-PART(1:1)
               END-IF
               MOVE FUNCTION TRIM(CM-PART LEADING) TO EX-TEXT
               PERFORM EVALUATE-EXPRESSION
               IF CEXP-OK AND CEXP-INTEGER
                       AND CEXP-NUM >= 0 AND CEXP-NUM <= 65535
                   MOVE CEXP-NUM TO WS-NUM
                   PERFORM CHECK-READ-ONLY
                   IF CM-FLAG = "Y"
                       PERFORM SET-NUMBER
                   END-IF
               ELSE
                   IF CEXP-OK
                       SET CEXP-BAD-ARGUMENT TO TRUE
                       MOVE 1 TO CEXP-COLUMN
                   END-IF
                   PERFORM RAISE-EXPRESSION-ERROR
               END-IF
           END-IF.

       DO-ERRCLEAR.
           MOVE 0 TO WS-NUM
           MOVE "CIERROR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE "HPCIERR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE SPACES TO WS-WORK
           MOVE "HPCIERRMSG" TO WS-NAME
           PERFORM SET-TEXT.

      * ESCAPE [n]: end the job as if a command had failed with n.
       DO-ESCAPE.
           MOVE 0 TO WS-NUM
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO EX-TEXT
               PERFORM EVALUATE-EXPRESSION
               IF CEXP-OK AND CEXP-INTEGER
                   MOVE FUNCTION ABS(CEXP-NUM) TO WS-NUM
               END-IF
           END-IF
           IF WS-NUM > 0 AND WS-NUM < 100000
               MOVE WS-NUM TO ER-NUMBER
           ELSE
               MOVE 20025 TO ER-NUMBER
           END-IF
           MOVE "THE JOB USED ESCAPE" TO ER-TEXT
           PERFORM RAISE-ERROR.

      *----------------------------------------------------------------*
      * Text, time, input.                                             *
      *----------------------------------------------------------------*
       DO-ECHO.
           MOVE CPRS-REST TO OT-LINE
           PERFORM WRITE-LINE.

      * The operator's console is standard error.
       DO-TELLOP.
           MOVE JB-NUMBER TO WS-NUM
           PERFORM WRITE-NUMBER
           DISPLAY "#J" FUNCTION TRIM(WS-NUM-TEXT) "/"
               FUNCTION TRIM(JB-NAME) ": "
               FUNCTION TRIM(CPRS-REST TRAILING) UPON SYSERR.

      * A number is shown in decimal, hexadecimal ($) and octal (%).
       DO-CALC.
           MOVE CPRS-REST TO EX-TEXT
           PERFORM EVALUATE-EXPRESSION
           IF CEXP-OK
               PERFORM WRITE-VALUE
               MOVE SPACES TO OT-LINE
               MOVE WS-WORK TO OT-LINE
               IF CEXP-INTEGER
                   PERFORM ADD-RADIXES
               END-IF
               PERFORM WRITE-LINE
               MOVE CEXP-TYPE TO CVOP-TYPE
               MOVE CEXP-NUM TO CVOP-NUM
               MOVE CEXP-LEN TO CVOP-LEN
               MOVE CEXP-STR TO CVOP-STR
               MOVE "HPRESULT" TO WS-NAME
               PERFORM CHANGE-VARIABLE
           ELSE
               PERFORM RAISE-EXPRESSION-ERROR
           END-IF.

       ADD-RADIXES.
           MOVE WS-WORK TO WS-WORK-2
           MOVE 16 TO WS-BASE
           PERFORM WRITE-RADIX
           MOVE SPACES TO OT-LINE
           STRING WS-WORK-2 DELIMITED BY SPACE ", $" DELIMITED BY SIZE
               WS-RADIX-TEXT DELIMITED BY SPACE INTO OT-LINE
           END-STRING
           MOVE OT-LINE TO WS-WORK-2
           MOVE 8 TO WS-BASE
           PERFORM WRITE-RADIX
           MOVE SPACES TO OT-LINE
           STRING FUNCTION TRIM(WS-WORK-2) ", %" DELIMITED BY SIZE
               WS-RADIX-TEXT DELIMITED BY SPACE INTO OT-LINE
           END-STRING.

      * CEXP-NUM's 32 bits in WS-BASE; a negative one is two's
      * complement.
       WRITE-RADIX.
           IF CEXP-NUM < 0
               COMPUTE WS-BIG = 4294967296 + CEXP-NUM
           ELSE
               MOVE CEXP-NUM TO WS-BIG
           END-IF
           MOVE SPACES TO WS-RADIX-TEXT
           MOVE 12 TO WS-I
           PERFORM WITH TEST AFTER UNTIL WS-BIG = 0
               DIVIDE WS-BIG BY WS-BASE GIVING WS-BIG
                   REMAINDER WS-DIGIT
               MOVE WS-DIGITS(WS-DIGIT + 1:1) TO WS-RADIX-TEXT(WS-I:1)
               SUBTRACT 1 FROM WS-I
           END-PERFORM
           MOVE FUNCTION TRIM(WS-RADIX-TEXT) TO WS-WORK
           MOVE WS-WORK TO WS-RADIX-TEXT.

      * INPUT [NAME=]var [;PROMPT=text] [< file]: one line, from the
      * file or from the job stream itself.
       DO-INPUT.
           MOVE SPACES TO WS-NAME CM-VALUE
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO WS-NAME
           END-IF
           PERFORM VARYING WS-K FROM 2 BY 1 UNTIL WS-K > CPRS-COUNT
               IF CPRS-KEY(WS-K) = "PROMPT"
                       OR (WS-K = 2 AND CPRS-KEY(2) = SPACES)
                   MOVE CPRS-VALUE(WS-K) TO OT-LINE
                   PERFORM WRITE-LINE
               END-IF
           END-PERFORM
           MOVE "N" TO WS-DONE
           IF IN-NAME NOT = SPACES
               MOVE IN-NAME TO RF-NAME
               PERFORM RESOLVE-EXISTING
               IF RF-FILE
                   PERFORM READ-FIRST-LINE
               END-IF
           ELSE
               SET RF-STDIN TO TRUE
               IF LN-NOW <= LN-COUNT
                   IF LN-TEXT(LN-NOW)(1:1) NOT = WS-MARK
                       MOVE LN-TEXT(LN-NOW) TO WS-WORK
                       ADD 1 TO LN-NOW
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
           END-IF
           IF NOT RF-FAILED
               IF WS-DONE = "Y"
                   PERFORM CHECK-READ-ONLY
                   IF CM-FLAG = "Y"
                       PERFORM SET-TEXT
                   END-IF
               ELSE
                   MOVE "End of file on input." TO ER-TEXT
                   MOVE 900 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               END-IF
           END-IF.

       READ-FIRST-LINE.
           MOVE RF-PATH TO JFIL-PATH
           SET JFIL-OPEN TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               SET JFIL-NEXT TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF JFIL-OK
                   MOVE JFIL-LINE TO WS-WORK
                   MOVE "Y" TO WS-DONE
               END-IF
               SET JFIL-CLOSE TO TRUE
               CALL "JCLFILE" USING JFIL-REC
           END-IF.

       DO-PAUSE.
           MOVE CPRS-REST TO EX-TEXT
           PERFORM EVALUATE-EXPRESSION
           IF CEXP-OK AND CEXP-INTEGER AND CEXP-NUM >= 0
               MOVE CEXP-NUM TO WS-SHOWN
               CALL "C$SLEEP" USING WS-SHOWN
           ELSE
               PERFORM RAISE-SYNTAX-ERROR
           END-IF.

       DO-SHOWTIME.
           PERFORM READ-CLOCK
           MOVE DT-SHOWN TO OT-LINE
           PERFORM WRITE-LINE.

      *----------------------------------------------------------------*
      * Files.                                                         *
      *----------------------------------------------------------------*
      * FILE name[=file][,domain][;DEV=device][;TEMP][;...]. The
      * options that set record sizes and access are accepted; the
      * program that opens the file decides those here.
       DO-FILE.
           MOVE SPACES TO CM-KEY CM-VALUE
           IF CPRS-COUNT > 0
               MOVE CPRS-KEY(1) TO CM-KEY
               MOVE CPRS-VALUE(1) TO CM-VALUE
               IF CM-KEY = SPACES
                   MOVE FUNCTION UPPER-CASE(CPRS-VALUE(1)) TO CM-KEY
                   MOVE SPACES TO CM-VALUE
               END-IF
           END-IF
           MOVE CM-KEY TO CNAM-TEXT
           MOVE JB-GROUP TO CNAM-HOME-GROUP
           MOVE JB-ACCOUNT TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           IF NOT CNAM-OK OR NOT CNAM-MPE OR CNAM-FILE NOT = CM-KEY
               PERFORM RAISE-SYNTAX-ERROR
           ELSE
               PERFORM FIND-EQUATION
               IF FQ-FOUND = 0 AND FQ-COUNT = 50
                   MOVE "MORE THAN 50 FILE EQUATIONS" TO ER-TEXT
                   MOVE 20031 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               ELSE
                   IF FQ-FOUND = 0
                       ADD 1 TO FQ-COUNT
                       MOVE FQ-COUNT TO FQ-FOUND
                   END-IF
                   PERFORM STORE-EQUATION
               END-IF
           END-IF.

       STORE-EQUATION.
           MOVE CM-KEY TO FQ-NAME(FQ-FOUND)
           MOVE CM-VALUE TO FQ-TARGET(FQ-FOUND)
           MOVE SPACES TO FQ-DOMAIN(FQ-FOUND) FQ-DEVICE(FQ-FOUND)
           MOVE CPRS-REST TO FQ-IMAGE(FQ-FOUND)
           PERFORM VARYING WS-K FROM 2 BY 1 UNTIL WS-K > CPRS-COUNT
               MOVE FUNCTION UPPER-CASE(CPRS-VALUE(WS-K)) TO CM-VALUE
               IF CPRS-KEY(WS-K) = "DEV"
                   MOVE CM-VALUE TO FQ-DEVICE(FQ-FOUND)
               END-IF
               IF CPRS-KEY(WS-K) = SPACES
                       AND (CM-VALUE = "TEMP" OR "OLDTEMP")
                   MOVE "TEMP" TO FQ-DOMAIN(FQ-FOUND)
               END-IF
           END-PERFORM.

      * FQ-FOUND = the equation for CM-KEY, or 0.
       FIND-EQUATION.
           MOVE 0 TO FQ-FOUND
           PERFORM VARYING FQ-I FROM 1 BY 1 UNTIL FQ-I > FQ-COUNT
               IF FQ-NAME(FQ-I) = CM-KEY
                   MOVE FQ-I TO FQ-FOUND
               END-IF
           END-PERFORM.

       DO-RESET.
           EVALUATE TRUE
               WHEN CPRS-COUNT = 0
                   PERFORM RAISE-SYNTAX-ERROR
               WHEN CPRS-VALUE(1) = "@"
                   MOVE 0 TO FQ-COUNT
               WHEN OTHER
                   MOVE FUNCTION UPPER-CASE(CPRS-VALUE(1)) TO CM-KEY
                   PERFORM FIND-EQUATION
                   IF FQ-FOUND = 0
                       PERFORM RAISE-NO-EQUATION
                   ELSE
                       SUBTRACT 1 FROM FQ-COUNT
                       PERFORM VARYING FQ-I FROM FQ-FOUND BY 1
                               UNTIL FQ-I > FQ-COUNT
                           MOVE FQ-ENTRY(FQ-I + 1) TO FQ-ENTRY(FQ-I)
                       END-PERFORM
                   END-IF
           END-EVALUATE.

       RAISE-NO-EQUATION.
           MOVE SPACES TO ER-TEXT
           STRING "THERE IS NO FILE EQUATION FOR " DELIMITED BY SIZE
               CM-KEY DELIMITED BY SPACE INTO ER-TEXT
           END-STRING
           MOVE 20032 TO ER-NUMBER
           PERFORM RAISE-ERROR.

       DO-LISTEQ.
           IF FQ-COUNT = 0
               MOVE "NO FILE EQUATIONS" TO OT-LINE
               PERFORM WRITE-LINE
           END-IF
           PERFORM VARYING FQ-I FROM 1 BY 1 UNTIL FQ-I > FQ-COUNT
               MOVE SPACES TO OT-LINE
               STRING "FILE " FQ-IMAGE(FQ-I) DELIMITED BY SIZE
                   INTO OT-LINE
               END-STRING
               PERFORM WRITE-LINE
           END-PERFORM.

      * Where the file RF-NAME is: RF-KIND, and RF-PATH if that is F.
      * A name is looked for among the job's temporary files, then the
      * permanent ones; if it is nowhere, RF-DOMAIN says where it goes.
      * *NAME follows its file equation.
       RESOLVE-FILE.
           MOVE 0 TO RF-CHASE
           MOVE SPACES TO RF-PATH
           MOVE SPACE TO RF-KIND
           PERFORM RESOLVE-ONE-NAME
               UNTIL RF-KIND NOT = SPACE.

       RESOLVE-ONE-NAME.
           MOVE RF-NAME TO CNAM-TEXT
           MOVE JB-GROUP TO CNAM-HOME-GROUP
           MOVE JB-ACCOUNT TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           ADD 1 TO RF-CHASE
           EVALUATE TRUE
               WHEN CNAM-EMPTY
                   SET RF-FAILED TO TRUE
                   PERFORM RAISE-SYNTAX-ERROR
               WHEN NOT CNAM-OK OR RF-CHASE > 10
                   SET RF-FAILED TO TRUE
                   MOVE SPACES TO ER-TEXT
                   STRING FUNCTION TRIM(RF-NAME)
                       " CAN'T BE THE NAME OF A FILE"
                       DELIMITED BY SIZE INTO ER-TEXT
                   END-STRING
                   MOVE 20030 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               WHEN CNAM-BACK-REFERENCE
                   MOVE CNAM-FILE TO CM-KEY
                   PERFORM FIND-EQUATION
                   IF FQ-FOUND = 0
                       SET RF-FAILED TO TRUE
                       PERFORM RAISE-NO-EQUATION
                   ELSE
                       PERFORM FOLLOW-EQUATION
                   END-IF
               WHEN CNAM-SYSTEM
                   PERFORM RESOLVE-SYSTEM-FILE
               WHEN OTHER
                   SET RF-FILE TO TRUE
                   PERFORM CHOOSE-DOMAIN
           END-EVALUATE.

      * A printer or tape is a new spool file each time.
       FOLLOW-EQUATION.
           IF FQ-DEVICE(FQ-FOUND) NOT = SPACES AND NOT = "DISC"
                   AND NOT = "DISK"
               ADD 1 TO JB-SPOOLS
               MOVE SPACES TO RF-PATH
               STRING "HPSPOOL/OUT/O" DELIMITED BY SIZE
                   JB-NUMBER-TEXT(3:) DELIMITED BY SPACE
                   JB-SPOOLS(3:2) DELIMITED BY SIZE INTO RF-PATH
               END-STRING
               SET RF-FILE TO TRUE
           ELSE
               IF FQ-DOMAIN(FQ-FOUND) NOT = SPACES
                   MOVE FQ-DOMAIN(FQ-FOUND) TO RF-DOMAIN
               END-IF
               MOVE FQ-TARGET(FQ-FOUND) TO RF-NAME
               IF RF-NAME = SPACES
                   MOVE FQ-NAME(FQ-FOUND) TO RF-NAME
               END-IF
           END-IF.

       RESOLVE-SYSTEM-FILE.
           EVALUATE CNAM-FILE
               WHEN "STDLIST"
                   SET RF-STDLIST TO TRUE
               WHEN "NULL"
                   SET RF-NULL TO TRUE
               WHEN "STDIN"
                   SET RF-STDIN TO TRUE
               WHEN "STDINX"
                   SET RF-STDIN TO TRUE
               WHEN OTHER
                   SET RF-FILE TO TRUE
                   MOVE SPACES TO RF-PATH
                   STRING JB-TEMP DELIMITED BY SPACE
                       "/" DELIMITED BY SIZE
                       CNAM-FILE DELIMITED BY SPACE INTO RF-PATH
                   END-STRING
           END-EVALUATE.

       CHOOSE-DOMAIN.
           MOVE SPACES TO RF-PATH
           STRING JB-TEMP DELIMITED BY SPACE "/T/" DELIMITED BY SIZE
               CNAM-PATH DELIMITED BY SPACE INTO RF-PATH
           END-STRING
           IF RF-DOMAIN NOT = "TEMP"
               MOVE RF-PATH TO JFIL-PATH
               SET JFIL-FIND TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF NOT JFIL-OK OR RF-DOMAIN = "PERM"
                   MOVE CNAM-PATH TO RF-PATH
               END-IF
           END-IF.

      * RESOLVE-FILE for a file that must be there.
       RESOLVE-EXISTING.
           MOVE SPACES TO RF-DOMAIN
           MOVE RF-NAME TO CM-VALUE
           PERFORM RESOLVE-FILE
           IF RF-FILE
               MOVE RF-PATH TO JFIL-PATH
               SET JFIL-FIND TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF NOT JFIL-OK
                   SET RF-FAILED TO TRUE
                   PERFORM RAISE-NO-FILE
               END-IF
           END-IF.

       RAISE-NO-FILE.
           MOVE SPACES TO ER-TEXT
           STRING "FILE " FUNCTION TRIM(CM-VALUE) " NOT FOUND"
               DELIMITED BY SIZE INTO ER-TEXT
           END-STRING
           MOVE 20033 TO ER-NUMBER
           PERFORM RAISE-ERROR.

      * JFIL-PATH: an empty file, its directory made if need be.
       CREATE-FILE.
           SET JFIL-MAKE-PLACE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           SET JFIL-CREATE TO TRUE
           CALL "JCLFILE" USING JFIL-REC.

      * Y in WS-DONE if one of the parameters from 2 on is TEMP.
       CHECK-FOR-TEMP.
           MOVE "N" TO WS-DONE
           PERFORM VARYING WS-K FROM 2 BY 1 UNTIL WS-K > CPRS-COUNT
               IF FUNCTION UPPER-CASE(CPRS-VALUE(WS-K)) = "TEMP"
                       AND CPRS-KEY(WS-K) = SPACES
                   MOVE "Y" TO WS-DONE
               END-IF
           END-PERFORM.

      * TEMP names the temporary file, otherwise it's the permanent
      * one: PURGE X never takes a temporary X by surprise.
       RESOLVE-FIRST-FILE.
           PERFORM CHECK-FOR-TEMP
           MOVE "PERM" TO RF-DOMAIN
           IF WS-DONE = "Y"
               MOVE "TEMP" TO RF-DOMAIN
           END-IF
           MOVE SPACES TO RF-NAME
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO RF-NAME
           END-IF
           MOVE RF-NAME TO CM-VALUE
           PERFORM RESOLVE-FILE
           IF RF-FILE
               MOVE RF-PATH TO JFIL-PATH
               SET JFIL-FIND TO TRUE
               CALL "JCLFILE" USING JFIL-REC
           END-IF.

       DO-BUILD.
           PERFORM RESOLVE-FIRST-FILE
           IF RF-FILE
               IF JFIL-OK
                   PERFORM RAISE-DUPLICATE
               ELSE
                   PERFORM CREATE-FILE
                   PERFORM CHECK-FILE-WORK
               END-IF
           END-IF.

       RAISE-DUPLICATE.
           MOVE SPACES TO ER-TEXT
           STRING "FILE " FUNCTION TRIM(CM-VALUE) " IS ALREADY THERE"
               DELIMITED BY SIZE INTO ER-TEXT
           END-STRING
           MOVE 20034 TO ER-NUMBER
           PERFORM RAISE-ERROR.

       CHECK-FILE-WORK.
           IF NOT JFIL-OK
               MOVE SPACES TO ER-TEXT
               STRING "THE HOST REFUSED THIS FOR FILE "
                   FUNCTION TRIM(CM-VALUE)
                   DELIMITED BY SIZE INTO ER-TEXT
               END-STRING
               MOVE 20035 TO ER-NUMBER
               PERFORM RAISE-ERROR
           END-IF.

      * Nothing to purge is a warning: the job goes on.
       DO-PURGE.
           PERFORM RESOLVE-FIRST-FILE
           IF RF-FILE
               IF JFIL-OK
                   SET JFIL-DELETE TO TRUE
                   CALL "JCLFILE" USING JFIL-REC
                   PERFORM CHECK-FILE-WORK
               ELSE
                   MOVE SPACES TO ER-TEXT
                   STRING "FILE " FUNCTION TRIM(CM-VALUE)
                       " NOT FOUND, NO PURGE DONE"
                       DELIMITED BY SIZE INTO ER-TEXT
                   END-STRING
                   MOVE 383 TO ER-NUMBER
                   PERFORM RAISE-WARNING
               END-IF
           END-IF.

      * SAVE $OLDPASS,NAME or SAVE TEMPNAME: make it permanent.
       DO-SAVE.
           MOVE SPACES TO RF-NAME
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO RF-NAME
           END-IF
           MOVE RF-NAME TO CM-VALUE
           MOVE "TEMP" TO RF-DOMAIN
           PERFORM RESOLVE-FILE
           IF RF-FILE
               MOVE RF-PATH TO WS-FROM-PATH
               IF CPRS-COUNT > 1
                   MOVE CPRS-VALUE(2) TO RF-NAME
               ELSE
                   MOVE CPRS-VALUE(1) TO RF-NAME
               END-IF
               MOVE "PERM" TO RF-DOMAIN
               PERFORM MOVE-FILE
           END-IF.

      * RENAME old,new[,TEMP].
       DO-RENAME.
           PERFORM RESOLVE-FIRST-FILE
           IF RF-FILE
               MOVE RF-PATH TO WS-FROM-PATH
               IF CPRS-COUNT < 2
                   PERFORM RAISE-SYNTAX-ERROR
               ELSE
                   MOVE CPRS-VALUE(2) TO RF-NAME
                   PERFORM MOVE-FILE
               END-IF
           END-IF.

      * WS-FROM-PATH (called CM-VALUE) becomes RF-NAME, a new file.
       MOVE-FILE.
           MOVE WS-FROM-PATH TO JFIL-PATH
           SET JFIL-FIND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF NOT JFIL-OK
               PERFORM RAISE-NO-FILE
           ELSE
               MOVE RF-NAME TO CM-VALUE
               PERFORM RESOLVE-FILE
               IF RF-FILE
                   MOVE RF-PATH TO JFIL-PATH
                   CALL "JCLFILE" USING JFIL-REC
                   IF JFIL-OK
                       PERFORM RAISE-DUPLICATE
                   ELSE
                       SET JFIL-MAKE-PLACE TO TRUE
                       CALL "JCLFILE" USING JFIL-REC
                       MOVE WS-FROM-PATH TO JFIL-PATH
                       MOVE RF-PATH TO JFIL-TARGET
                       SET JFIL-RENAME TO TRUE
                       CALL "JCLFILE" USING JFIL-REC
                       PERFORM CHECK-FILE-WORK
                   END-IF
               END-IF
           END-IF.

      * COPY [FROM=]a[,;][TO=]b[;YES|;NO]. An existing b is replaced
      * unless NO: a job can't be asked.
       DO-COPY.
           MOVE SPACES TO CC-SOURCE CC-PROGRAM
           MOVE "Y" TO CC-GO
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CPRS-COUNT
               MOVE FUNCTION UPPER-CASE(CPRS-VALUE(WS-K)) TO CM-KEY
               EVALUATE TRUE
                   WHEN CPRS-KEY(WS-K) = "FROM"
                       MOVE CPRS-VALUE(WS-K) TO CC-SOURCE
                   WHEN CPRS-KEY(WS-K) = "TO"
                       MOVE CPRS-VALUE(WS-K) TO CC-PROGRAM
                   WHEN CC-SOURCE = SPACES
                       MOVE CPRS-VALUE(WS-K) TO CC-SOURCE
                   WHEN CC-PROGRAM = SPACES
                       MOVE CPRS-VALUE(WS-K) TO CC-PROGRAM
                   WHEN CM-KEY = "NO"
                       MOVE "N" TO CC-GO
               END-EVALUATE
           END-PERFORM
           MOVE CC-SOURCE TO RF-NAME
           PERFORM RESOLVE-EXISTING
           IF RF-FILE
               MOVE RF-PATH TO WS-FROM-PATH
               MOVE CC-PROGRAM TO RF-NAME CM-VALUE
               IF CC-PROGRAM = SPACES
                   PERFORM RAISE-SYNTAX-ERROR
               ELSE
                   PERFORM RESOLVE-FILE
                   IF RF-FILE
                       PERFORM COPY-FILE
                   END-IF
               END-IF
           END-IF.

       COPY-FILE.
           MOVE RF-PATH TO JFIL-PATH
           SET JFIL-FIND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK AND CC-GO = "N"
               PERFORM RAISE-DUPLICATE
           ELSE
               SET JFIL-MAKE-PLACE TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               MOVE WS-FROM-PATH TO JFIL-PATH
               MOVE RF-PATH TO JFIL-TARGET
               SET JFIL-COPY TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               PERFORM CHECK-FILE-WORK
           END-IF.

      * PRINT file[;OUT=file][;START=m][;END=n][;NUM].
       DO-PRINT.
           MOVE SPACES TO RF-NAME OT-NAME
           MOVE 1 TO WS-FIRST-LINE
           MOVE 999999999 TO WS-LAST-LINE
           MOVE "N" TO WS-NUMBERED
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CPRS-COUNT
               MOVE CPRS-VALUE(WS-K) TO CM-VALUE
               EVALUATE TRUE
                   WHEN WS-K = 1 OR CPRS-KEY(WS-K) = "FILE"
                       MOVE CM-VALUE TO RF-NAME
                   WHEN CPRS-KEY(WS-K) = "OUT"
                       MOVE CM-VALUE TO OT-NAME
                   WHEN CPRS-KEY(WS-K) = "START"
                       MOVE FUNCTION NUMVAL(CM-VALUE(1:10))
                           TO WS-FIRST-LINE
                   WHEN CPRS-KEY(WS-K) = "END"
                       MOVE FUNCTION NUMVAL(CM-VALUE(1:10))
                           TO WS-LAST-LINE
                   WHEN FUNCTION UPPER-CASE(CM-VALUE) = "NUM"
                       MOVE "Y" TO WS-NUMBERED
               END-EVALUATE
           END-PERFORM
           PERFORM RESOLVE-EXISTING
           IF RF-FILE
               MOVE RF-PATH TO WS-FROM-PATH
               IF OT-NAME NOT = SPACES
                   MOVE "N" TO OT-ADD
                   PERFORM OPEN-REDIRECTION
               END-IF
               IF NOT RF-FAILED
                   PERFORM LIST-FILE
               END-IF
           END-IF.

      * The lines of WS-FROM-PATH. They go to OT-PATH, which JCLFILE
      * can write while it reads another.
       LIST-FILE.
           MOVE WS-FROM-PATH TO JFIL-PATH
           SET JFIL-OPEN TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE 0 TO WS-SHOWN
           PERFORM UNTIL NOT JFIL-OK OR WS-SHOWN >= WS-LAST-LINE
               SET JFIL-NEXT TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               ADD 1 TO WS-SHOWN
               IF JFIL-OK AND WS-SHOWN >= WS-FIRST-LINE
                   MOVE JFIL-LINE TO OT-LINE
                   IF WS-NUMBERED = "Y"
                       MOVE WS-SHOWN TO WS-LINE-NO
                       MOVE SPACES TO OT-LINE
                       STRING WS-LINE-NO " " JFIL-LINE
                           DELIMITED BY SIZE INTO OT-LINE
                       END-STRING
                   END-IF
                   PERFORM WRITE-LINE
               END-IF
           END-PERFORM
           SET JFIL-CLOSE TO TRUE
           CALL "JCLFILE" USING JFIL-REC.

      * LISTF [pattern[.group[.account]]]: the names, sorted. @ is any
      * characters, ? one, # a digit, in the file part only.
       DO-LISTF.
           MOVE "@" TO CM-VALUE
           IF CPRS-COUNT > 0
               MOVE FUNCTION UPPER-CASE(CPRS-VALUE(1)) TO CM-VALUE
           END-IF
           MOVE SPACES TO CNAM-TEXT
           MOVE "X" TO CNAM-TEXT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 280
                   OR CM-VALUE(WS-I:1) = "." OR SPACE
               CONTINUE
           END-PERFORM
           IF WS-I < 280
               MOVE CM-VALUE(WS-I:) TO CNAM-TEXT(2:)
               MOVE SPACES TO CM-VALUE(WS-I:)
           END-IF
           MOVE JB-GROUP TO CNAM-HOME-GROUP
           MOVE JB-ACCOUNT TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           IF CNAM-OK
               PERFORM LIST-GROUP
           ELSE
               PERFORM RAISE-SYNTAX-ERROR
           END-IF.

       LIST-GROUP.
           MOVE SPACES TO HC-TEXT
           STRING "ls -1p " DELIMITED BY SIZE
               CNAM-ACCOUNT DELIMITED BY SPACE "/" DELIMITED BY SIZE
               CNAM-GROUP DELIMITED BY SPACE " > " DELIMITED BY SIZE
               JB-TEMP DELIMITED BY SPACE
               "/LIST 2> /dev/null" DELIMITED BY SIZE INTO HC-TEXT
           END-STRING
           CALL "SYSTEM" USING HC-TEXT
           MOVE SPACES TO JFIL-PATH
           STRING JB-TEMP DELIMITED BY SPACE "/LIST" DELIMITED BY SIZE
               INTO JFIL-PATH
           END-STRING
           MOVE "N" TO CM-FLAG
           SET JFIL-OPEN TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           SET JFIL-NEXT TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           PERFORM UNTIL NOT JFIL-OK
               PERFORM LIST-ONE-FILE
               SET JFIL-NEXT TO TRUE
               CALL "JCLFILE" USING JFIL-REC
           END-PERFORM
           SET JFIL-CLOSE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF CM-FLAG = "N"
               MOVE "NO FILES FOUND IN FILE-SET" TO ER-TEXT
               MOVE 907 TO ER-NUMBER
               PERFORM RAISE-ERROR
           END-IF.

      * Only names MPE/iX could have; LISTF shows no others.
       LIST-ONE-FILE.
           MOVE JFIL-LINE TO CNAM-TEXT CM-PART
           CALL "MPENAME" USING CNAM-REC
           IF CNAM-OK AND CNAM-MPE AND CNAM-FILE = CM-PART
               PERFORM MATCH-PATTERN
               IF WS-DONE = "Y"
                   IF CM-FLAG = "N"
                       MOVE "FILENAME" TO OT-LINE
                       PERFORM WRITE-LINE
                       MOVE SPACES TO OT-LINE
                       PERFORM WRITE-LINE
                       MOVE "Y" TO CM-FLAG
                   END-IF
                   MOVE JFIL-LINE TO OT-LINE
                   PERFORM WRITE-LINE
               END-IF
           END-IF.

      *----------------------------------------------------------------*
      * Programs.                                                      *
      *----------------------------------------------------------------*
      * RUN program[;INFO=text][;PARM=n][;STDIN=file][;STDLIST=file].
      * The options about memory, libraries and priority are accepted.
       DO-RUN.
           MOVE SPACES TO HC-PROGRAM
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO HC-PROGRAM
           END-IF
           IF HC-PROGRAM = SPACES
               PERFORM RAISE-SYNTAX-ERROR
           ELSE
               PERFORM TAKE-RUN-OPTIONS
               PERFORM RUN-PROGRAM
           END-IF.

      * PAYROLL is RUN PAYROLL, for a program in the logon group or
      * PUB; XEQ's short forms PROGRAM info,parm aren't here.
       DO-IMPLIED-RUN.
           MOVE CPRS-WORD TO CNAM-TEXT
           MOVE JB-GROUP TO CNAM-HOME-GROUP
           MOVE JB-ACCOUNT TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           MOVE "N" TO WS-DONE
           IF CNAM-OK AND (CNAM-MPE OR CNAM-POSIX)
               MOVE CPRS-WORD TO HC-PROGRAM
               PERFORM CHECK-PROGRAM
               IF WS-DONE = "N" AND CNAM-MPE AND CPRS-COMMAND
                       = CNAM-FILE
                   MOVE "PUB" TO CNAM-HOME-GROUP
                   CALL "MPENAME" USING CNAM-REC
                   MOVE SPACES TO HC-PROGRAM
                   STRING CNAM-FILE DELIMITED BY SPACE
                       ".PUB" DELIMITED BY SIZE INTO HC-PROGRAM
                   END-STRING
                   PERFORM CHECK-PROGRAM
               END-IF
           END-IF
           IF WS-DONE = "Y"
               PERFORM TAKE-RUN-OPTIONS
               PERFORM RUN-PROGRAM
           ELSE
               MOVE "UNKNOWN COMMAND NAME." TO ER-TEXT
               MOVE 975 TO ER-NUMBER
               PERFORM RAISE-ERROR
           END-IF.

       CHECK-PROGRAM.
           MOVE CNAM-PATH TO JFIL-PATH
           SET JFIL-FIND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               MOVE "Y" TO WS-DONE
           END-IF.

       TAKE-RUN-OPTIONS.
           MOVE SPACES TO HC-INFO HC-PARM HC-STDIN HC-STDLIST
           MOVE 0 TO HC-INFO-LEN
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CPRS-COUNT
               EVALUATE CPRS-KEY(WS-K)
                   WHEN "INFO"
                       MOVE CPRS-VALUE(WS-K) TO HC-INFO
                       MOVE CPRS-LEN(WS-K) TO HC-INFO-LEN
                   WHEN "PARM"
                       MOVE CPRS-VALUE(WS-K) TO EX-TEXT
                       PERFORM EVALUATE-EXPRESSION
                       IF CEXP-OK AND CEXP-INTEGER
                           PERFORM WRITE-VALUE
                           MOVE WS-WORK TO HC-PARM
                       END-IF
                   WHEN "STDIN"
                       MOVE CPRS-VALUE(WS-K) TO HC-STDIN
                   WHEN "STDLIST"
                       MOVE CPRS-VALUE(WS-K) TO HC-STDLIST
               END-EVALUATE
           END-PERFORM.

      * The program runs in the logon group's directory, two below the
      * root, so its paths start ../../. Every file equation is an
      * environment variable DD_name, which is where GnuCOBOL looks up
      * SELECT ... ASSIGN TO "name".
       RUN-PROGRAM.
           PERFORM COLLECT-INPUT
           MOVE HC-PROGRAM TO RF-NAME CM-VALUE
           MOVE SPACES TO RF-DOMAIN
           PERFORM RESOLVE-FILE
           IF RF-FILE
               MOVE RF-PATH TO JFIL-PATH
               SET JFIL-FIND TO TRUE
               CALL "JCLFILE" USING JFIL-REC
               IF NOT JFIL-OK
                   PERFORM RAISE-UNLOADABLE
               ELSE
                   MOVE RF-PATH TO WS-FROM-PATH
                   PERFORM BUILD-HOST-COMMAND
                   IF CM-FLAG = "Y"
                       PERFORM CALL-HOST
                       PERFORM LIST-CAPTURED-FILES
                       PERFORM JUDGE-PROGRAM
                   END-IF
               END-IF
           ELSE
               IF NOT RF-FAILED
                   PERFORM RAISE-UNLOADABLE
               END-IF
           END-IF.

       RAISE-UNLOADABLE.
           MOVE "Unable to load program to be run." TO ER-TEXT
           MOVE 625 TO ER-NUMBER
           PERFORM RAISE-ERROR.

      * The lines after the command, up to the next one, are the
      * program's $STDIN, unless STDIN= says otherwise.
       COLLECT-INPUT.
           MOVE SPACES TO JFIL-PATH
           STRING JB-TEMP DELIMITED BY SPACE "/STDIN"
               DELIMITED BY SIZE INTO JFIL-PATH
           END-STRING
           PERFORM COLLECT-LINES.

       COLLECT-LINES.
           SET JFIL-CREATE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE "N" TO WS-DONE
           PERFORM UNTIL LN-NOW > LN-COUNT OR WS-DONE = "Y"
               IF LN-TEXT(LN-NOW)(1:1) = WS-MARK
                   MOVE "Y" TO WS-DONE
               ELSE
                   MOVE LN-TEXT(LN-NOW) TO JFIL-LINE
                   SET JFIL-APPEND TO TRUE
                   CALL "JCLFILE" USING JFIL-REC
                   ADD 1 TO LN-NOW
               END-IF
           END-PERFORM.

       BUILD-HOST-COMMAND.
           MOVE "Y" TO CM-FLAG
           MOVE JB-LISTS TO HC-LIST-FROM
           PERFORM START-HOST-COMMAND
           PERFORM ADD-EQUATION
               VARYING WS-K FROM 1 BY 1 UNTIL WS-K > FQ-COUNT
               OR CM-FLAG = "N"
           IF HC-PARM NOT = SPACES
               STRING "HPPARM=" HC-PARM DELIMITED BY SPACE
                   " " DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
           END-IF
           STRING "exec ../../" DELIMITED BY SIZE
               WS-FROM-PATH DELIMITED BY SPACE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING
           PERFORM ADD-INFO
           PERFORM ADD-STDIN
           PERFORM ADD-STDLIST.

       START-HOST-COMMAND.
           MOVE SPACES TO HC-TEXT
           MOVE 1 TO HC-PTR
           STRING "cd " DELIMITED BY SIZE
               JB-HOME DELIMITED BY SPACE
               " && " DELIMITED BY SIZE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING.

       ADD-EQUATION.
           MOVE SPACES TO RF-NAME
           STRING "*" FQ-NAME(WS-K) DELIMITED BY SPACE INTO RF-NAME
           END-STRING
           MOVE SPACES TO RF-DOMAIN
           PERFORM RESOLVE-FILE
           PERFORM CAPTURE-STDLIST
           IF RF-FAILED
               MOVE "N" TO CM-FLAG
           ELSE
               STRING "DD_" FQ-NAME(WS-K) DELIMITED BY SPACE
                   "=" DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
               PERFORM ADD-RESOLVED-PATH
               ADD 1 TO HC-PTR
           END-IF.

      * A file that is $STDLIST is written to one side and listed when
      * the program ends: opening the listing twice would lose text.
       CAPTURE-STDLIST.
           IF RF-STDLIST
               ADD 1 TO JB-LISTS
               PERFORM NAME-CAPTURED-FILE
               SET RF-FILE TO TRUE
           END-IF.

       NAME-CAPTURED-FILE.
           MOVE JB-LISTS TO WS-NUM
           PERFORM WRITE-NUMBER
           MOVE SPACES TO RF-PATH
           STRING JB-TEMP DELIMITED BY SPACE "/L" DELIMITED BY SIZE
               WS-NUM-TEXT DELIMITED BY SPACE INTO RF-PATH
           END-STRING.

       ADD-RESOLVED-PATH.
           EVALUATE TRUE
               WHEN RF-NULL
                   STRING "/dev/null" DELIMITED BY SIZE
                       INTO HC-TEXT WITH POINTER HC-PTR
                   END-STRING
               WHEN RF-STDIN
                   STRING "/dev/stdin" DELIMITED BY SIZE
                       INTO HC-TEXT WITH POINTER HC-PTR
                   END-STRING
               WHEN OTHER
                   STRING "../../" DELIMITED BY SIZE
                       RF-PATH DELIMITED BY SPACE
                       INTO HC-TEXT WITH POINTER HC-PTR
                   END-STRING
                   MOVE RF-PATH TO JFIL-PATH
                   SET JFIL-MAKE-PLACE TO TRUE
                   CALL "JCLFILE" USING JFIL-REC
           END-EVALUATE.

      * INFO= is the program's one argument, in single quotes so that
      * the shell reads nothing in it.
       ADD-INFO.
           IF HC-INFO-LEN > 0
               STRING " '" DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > HC-INFO-LEN
                   IF HC-INFO(WS-I:1) = "'"
                       STRING "'\''" DELIMITED BY SIZE
                           INTO HC-TEXT WITH POINTER HC-PTR
                       END-STRING
                   ELSE
                       MOVE HC-INFO(WS-I:1) TO HC-TEXT(HC-PTR:1)
                       ADD 1 TO HC-PTR
                   END-IF
               END-PERFORM
               STRING "'" DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
           END-IF.

       ADD-STDIN.
           STRING " < " DELIMITED BY SIZE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING
           SET RF-STDIN TO TRUE
           IF HC-STDIN NOT = SPACES
               MOVE HC-STDIN TO RF-NAME
               PERFORM RESOLVE-EXISTING
           END-IF
           EVALUATE TRUE
               WHEN RF-FAILED
                   MOVE "N" TO CM-FLAG
               WHEN RF-STDIN OR RF-STDLIST
                   STRING "../../" DELIMITED BY SIZE
                       JB-TEMP DELIMITED BY SPACE
                       "/STDIN" DELIMITED BY SIZE
                       INTO HC-TEXT WITH POINTER HC-PTR
                   END-STRING
               WHEN OTHER
                   PERFORM ADD-RESOLVED-PATH
           END-EVALUATE.

       ADD-STDLIST.
           SET RF-STDLIST TO TRUE
           IF HC-STDLIST NOT = SPACES
               MOVE HC-STDLIST TO RF-NAME
               MOVE SPACES TO RF-DOMAIN
               PERFORM RESOLVE-FILE
           END-IF
           IF RF-FAILED
               MOVE "N" TO CM-FLAG
           END-IF
           IF RF-FILE OR RF-NULL
               STRING " > " DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
               PERFORM ADD-RESOLVED-PATH
           END-IF
           STRING " 2>&1" DELIMITED BY SIZE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING.

      * HC-RESULT is the wait status: 256 times the exit status, or
      * the signal that ended the program.
       CALL-HOST.
           CALL "SYSTEM" USING HC-TEXT
           MOVE RETURN-CODE TO HC-RESULT
           MOVE 0 TO RETURN-CODE.

       LIST-CAPTURED-FILES.
           PERFORM UNTIL HC-LIST-FROM = JB-LISTS
               ADD 1 TO HC-LIST-FROM
               MOVE SPACES TO WS-FROM-PATH
               MOVE HC-LIST-FROM TO WS-NUM
               PERFORM WRITE-NUMBER
               STRING JB-TEMP DELIMITED BY SPACE "/L"
                   DELIMITED BY SIZE WS-NUM-TEXT DELIMITED BY SPACE
                   INTO WS-FROM-PATH
               END-STRING
               MOVE 1 TO WS-FIRST-LINE
               MOVE 999999999 TO WS-LAST-LINE
               MOVE "N" TO WS-NUMBERED
               PERFORM LIST-FILE
           END-PERFORM.

      * JCW says how the program ended: 0, FATAL plus its exit status,
      * or SYSTEM plus the signal.
       JUDGE-PROGRAM.
           EVALUATE TRUE
               WHEN HC-RESULT = 0
                   MOVE 0 TO WS-NUM
               WHEN HC-RESULT = 32256 OR HC-RESULT = 32512
                   MOVE -1 TO WS-NUM
               WHEN HC-RESULT > 255
                   COMPUTE WS-NUM = 32768 + HC-RESULT / 256
               WHEN OTHER
                   COMPUTE WS-NUM = 49152 + FUNCTION MOD(HC-RESULT 128)
           END-EVALUATE
           IF WS-NUM < 0
               PERFORM RAISE-UNLOADABLE
           ELSE
               MOVE WS-NUM TO WS-K
               MOVE "JCW" TO WS-NAME
               PERFORM SET-NUMBER
               IF WS-K = 0
                   MOVE "END OF PROGRAM" TO OT-LINE
                   PERFORM WRITE-LINE
               ELSE
                   MOVE "Program terminated in an error state."
                       TO ER-TEXT
                   MOVE 976 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               END-IF
           END-IF.

      * COB85XLK source[,program[,listing]]: compile and link with
      * GnuCOBOL. COB85XLG source[,listing]: and run it.
       DO-COMPILE.
           MOVE SPACES TO CC-SOURCE CC-LIST
           MOVE "$NEWPASS" TO CC-PROGRAM
           MOVE "N" TO CC-GO
           IF CPRS-COMMAND = "COB85XLG"
               MOVE "Y" TO CC-GO
           END-IF
           IF CPRS-COUNT > 0
               MOVE CPRS-VALUE(1) TO CC-SOURCE
           END-IF
           IF CPRS-COUNT > 1 AND CPRS-DELIMITER(2) = ","
               IF CC-GO = "Y"
                   MOVE CPRS-VALUE(2) TO CC-LIST
               ELSE
                   IF CPRS-LEN(2) > 0
                       MOVE CPRS-VALUE(2) TO CC-PROGRAM
                   END-IF
               END-IF
           END-IF
           IF CPRS-COUNT > 2 AND CPRS-DELIMITER(3) = ","
                   AND CC-GO = "N"
               MOVE CPRS-VALUE(3) TO CC-LIST
           END-IF
           MOVE CC-SOURCE TO RF-NAME
           PERFORM RESOLVE-EXISTING
           IF RF-FILE
               MOVE RF-PATH TO WS-FROM-PATH
               MOVE CC-PROGRAM TO RF-NAME
               MOVE SPACES TO RF-DOMAIN
               PERFORM RESOLVE-FILE
               IF RF-FILE
                   PERFORM COMPILE-PROGRAM
               END-IF
           END-IF.

      * $COBJCL_COBFLAGS is the user's: extra cobc options, such as
      * -free.
       COMPILE-PROGRAM.
           PERFORM START-HOST-COMMAND
           STRING "COB_CFLAGS=${COB_CFLAGS:--pipe} cobc -x"
               " $COBJCL_COBFLAGS -I . -o ../../" DELIMITED BY SIZE
               RF-PATH DELIMITED BY SPACE
               " ../../" DELIMITED BY SIZE
               WS-FROM-PATH DELIMITED BY SPACE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING
           MOVE RF-PATH TO JFIL-PATH
           SET JFIL-MAKE-PLACE TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE "Y" TO CM-FLAG
           MOVE CC-LIST TO HC-STDLIST
           PERFORM ADD-STDLIST
           IF CM-FLAG = "Y"
               PERFORM CALL-HOST
               PERFORM JUDGE-COMPILE
           END-IF.

       JUDGE-COMPILE.
           IF HC-RESULT NOT = 0
               MOVE 32768 TO WS-NUM
               MOVE "JCW" TO WS-NAME
               PERFORM SET-NUMBER
               MOVE "THE PROGRAM DID NOT COMPILE." TO ER-TEXT
               MOVE 20040 TO ER-NUMBER
               PERFORM RAISE-ERROR
           ELSE
               MOVE "END OF COMPILE" TO OT-LINE
               PERFORM WRITE-LINE
               IF CC-PROGRAM = "$NEWPASS"
                   PERFORM PASS-PROGRAM
               END-IF
               IF CC-GO = "Y"
                   MOVE "$OLDPASS" TO HC-PROGRAM
                   MOVE SPACES TO HC-INFO HC-PARM HC-STDIN HC-STDLIST
                   MOVE 0 TO HC-INFO-LEN
                   PERFORM RUN-PROGRAM
               END-IF
           END-IF.

      * What was $NEWPASS is $OLDPASS for the commands that follow.
       PASS-PROGRAM.
           MOVE SPACES TO JFIL-PATH JFIL-TARGET
           STRING JB-TEMP DELIMITED BY SPACE "/NEWPASS"
               DELIMITED BY SIZE INTO JFIL-PATH
           END-STRING
           STRING JB-TEMP DELIMITED BY SPACE "/OLDPASS"
               DELIMITED BY SIZE INTO JFIL-TARGET
           END-STRING
           SET JFIL-RENAME TO TRUE
           CALL "JCLFILE" USING JFIL-REC.

      * STREAM file[,char]: the job waits its turn, after this one.
       DO-STREAM.
           MOVE "$STDIN" TO RF-NAME
           IF CPRS-COUNT > 0
               IF CPRS-VALUE(1) NOT = SPACES
                   MOVE CPRS-VALUE(1) TO RF-NAME
               END-IF
           END-IF
           PERFORM RESOLVE-EXISTING
           IF RF-STDIN
               PERFORM KEEP-INLINE-STREAM
           END-IF
           IF RF-FILE
               IF ST-COUNT = 50
                   MOVE "MORE THAN 50 STREAM COMMANDS" TO ER-TEXT
                   MOVE 20041 TO ER-NUMBER
                   PERFORM RAISE-ERROR
               ELSE
                   ADD 1 TO ST-COUNT
                   MOVE RF-PATH TO ST-PATH(ST-COUNT)
                   MOVE "!" TO ST-MARK(ST-COUNT)
                   IF CPRS-COUNT > 1 AND CPRS-DELIMITER(2) = ","
                       MOVE CPRS-VALUE(2) TO ST-MARK(ST-COUNT)
                   END-IF
               END-IF
           END-IF.

      * A stream typed into the job itself. Its file outlives the job's
      * own temporary files; LOAD-QUEUED-STREAM deletes it.
       KEEP-INLINE-STREAM.
           COMPUTE WS-SHOWN = ST-COUNT + 1
           MOVE SPACES TO RF-PATH
           STRING ".cobjcl/S" WS-SHOWN DELIMITED BY SIZE INTO RF-PATH
           END-STRING
           MOVE RF-PATH TO JFIL-PATH
           PERFORM COLLECT-LINES
           SET RF-FILE TO TRUE.

      *----------------------------------------------------------------*
      * Expressions. FINFO is answered here, as it needs the files,    *
      * and its answer put in its place; CIEXPR does the rest.         *
      *----------------------------------------------------------------*
       EVALUATE-EXPRESSION.
           MOVE "Y" TO WS-DONE
           PERFORM ANSWER-FINFO UNTIL WS-DONE NOT = "Y"
           MOVE EX-TEXT TO CEXP-TEXT
           CALL "CIEXPR" USING CVAR-TABLE CEXP-REC.

      * One FINFO( ) outside quotes, the last one first so that its
      * arguments hold no other.
       ANSWER-FINFO.
           MOVE "N" TO WS-DONE
           MOVE 0 TO CM-AT
           MOVE SPACE TO WS-QUOTE
           MOVE FUNCTION UPPER-CASE(EX-TEXT) TO WS-WORK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 274
               PERFORM TRACK-QUOTE
               IF WS-QUOTE = SPACE AND WS-WORK(WS-I:6) = "FINFO("
                   MOVE WS-I TO CM-AT
               END-IF
           END-PERFORM
           IF CM-AT > 0
               PERFORM SPLIT-FINFO
               IF EX-DEPTH = 0 AND EX-COMMA > 0
                   PERFORM LOOK-UP-FINFO
               END-IF
           END-IF.

       TRACK-QUOTE.
           MOVE WS-WORK(WS-I:1) TO WS-CHAR
           IF WS-QUOTE = SPACE
               IF WS-CHAR = QUOTE OR "'"
                   MOVE WS-CHAR TO WS-QUOTE
               END-IF
           ELSE
               IF WS-CHAR = WS-QUOTE
                   MOVE SPACE TO WS-QUOTE
               END-IF
           END-IF.

      * EX-HEAD FINFO(EX-ARG,EX-ITEM) EX-TAIL.
       SPLIT-FINFO.
           MOVE SPACES TO EX-HEAD EX-TAIL EX-ARG EX-ITEM
           IF CM-AT > 1
               MOVE EX-TEXT(1:CM-AT - 1) TO EX-HEAD
           END-IF
           MOVE 1 TO EX-DEPTH
           MOVE 0 TO EX-COMMA
           MOVE SPACE TO WS-QUOTE
           PERFORM VARYING WS-I FROM CM-AT BY 1
                   UNTIL WS-I > 280 OR EX-DEPTH = 0
               PERFORM TRACK-QUOTE
               IF WS-QUOTE = SPACE AND WS-I > CM-AT + 5
                   EVALUATE WS-CHAR
                       WHEN "(" ADD 1 TO EX-DEPTH
                       WHEN ")" SUBTRACT 1 FROM EX-DEPTH
                       WHEN ","
                           IF EX-DEPTH = 1
                               MOVE WS-I TO EX-COMMA
                           END-IF
                   END-EVALUATE
               END-IF
           END-PERFORM
           IF EX-DEPTH = 0 AND EX-COMMA > CM-AT + 6
                   AND WS-I > EX-COMMA + 2
               COMPUTE WS-J = EX-COMMA - CM-AT - 6
               MOVE EX-TEXT(CM-AT + 6:WS-J) TO EX-ARG
               COMPUTE WS-J = WS-I - EX-COMMA - 2
               MOVE EX-TEXT(EX-COMMA + 1:WS-J) TO EX-ITEM
               IF WS-I <= 280
                   MOVE EX-TEXT(WS-I:) TO EX-TAIL
               END-IF
           ELSE
               MOVE 0 TO EX-COMMA
           END-IF.

      * FINFO(file,0 or "EXISTS"): is it there? 19 or "EOF": how many
      * lines. An item we don't have is left for CIEXPR to refuse.
       LOOK-UP-FINFO.
           MOVE EX-ARG TO CEXP-TEXT
           CALL "CIEXPR" USING CVAR-TABLE CEXP-REC
           IF CEXP-OK AND CEXP-STRING
               MOVE CEXP-STR TO RF-NAME
               MOVE EX-ITEM TO CEXP-TEXT
               CALL "CIEXPR" USING CVAR-TABLE CEXP-REC
               MOVE SPACES TO CM-KEY
               EVALUATE TRUE
                   WHEN CEXP-OK AND CEXP-INTEGER AND CEXP-NUM = 0
                       MOVE "EXISTS" TO CM-KEY
                   WHEN CEXP-OK AND CEXP-INTEGER AND CEXP-NUM = 19
                       MOVE "EOF" TO CM-KEY
                   WHEN CEXP-OK AND CEXP-STRING
                       MOVE FUNCTION UPPER-CASE(CEXP-STR) TO CM-KEY
               END-EVALUATE
               IF CM-KEY = "EXISTS" OR "EOF"
                   MOVE CM-KEY TO EX-ITEM
                   PERFORM ANSWER-ITEM
               END-IF
           END-IF.

       ANSWER-ITEM.
           MOVE SPACES TO RF-DOMAIN
           MOVE "FALSE" TO WS-WORK
           IF EX-ITEM = "EOF"
               MOVE "0" TO WS-WORK
           END-IF
           MOVE RF-NAME TO CNAM-TEXT
           MOVE JB-GROUP TO CNAM-HOME-GROUP
           MOVE JB-ACCOUNT TO CNAM-HOME-ACCOUNT
           CALL "MPENAME" USING CNAM-REC
           IF CNAM-OK
               MOVE WS-WORK TO WS-WORK-2
               PERFORM RESOLVE-FILE
               MOVE WS-WORK-2 TO WS-WORK
               IF RF-FILE
                   MOVE RF-PATH TO JFIL-PATH
                   PERFORM MEASURE-FILE
               END-IF
           END-IF
           MOVE SPACES TO WS-WORK-2
           MOVE 1 TO WS-J
           MOVE EX-HEAD TO CM-PART
           PERFORM MEASURE-PART
           IF CM-LEN > 0
               MOVE EX-HEAD TO WS-WORK-2
               COMPUTE WS-J = CM-LEN + 1
           END-IF
           STRING " " FUNCTION TRIM(WS-WORK) " " EX-TAIL
               DELIMITED BY SIZE INTO WS-WORK-2 WITH POINTER WS-J
           END-STRING
           MOVE WS-WORK-2 TO EX-TEXT
           MOVE "Y" TO WS-DONE.

       MEASURE-FILE.
           SET JFIL-FIND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           IF JFIL-OK
               MOVE "TRUE" TO WS-WORK
               IF EX-ITEM = "EOF"
                   SET JFIL-MEASURE TO TRUE
                   CALL "JCLFILE" USING JFIL-REC
                   MOVE JFIL-COUNT TO WS-NUM
                   PERFORM WRITE-NUMBER
                   MOVE WS-NUM-TEXT TO WS-WORK
               END-IF
           END-IF.

      * WS-WORK(1:WS-I) = the value in CEXP as text.
       WRITE-VALUE.
           MOVE SPACES TO WS-WORK
           EVALUATE TRUE
               WHEN CEXP-STRING
                   MOVE CEXP-STR TO WS-WORK
                   MOVE CEXP-LEN TO WS-I
               WHEN CEXP-BOOLEAN AND CEXP-NUM = 1
                   MOVE "TRUE" TO WS-WORK
                   MOVE 4 TO WS-I
               WHEN CEXP-BOOLEAN
                   MOVE "FALSE" TO WS-WORK
                   MOVE 5 TO WS-I
               WHEN OTHER
                   MOVE CEXP-NUM TO WS-NUM
                   PERFORM WRITE-NUMBER
                   MOVE WS-NUM-TEXT TO WS-WORK CM-PART
                   PERFORM MEASURE-PART
                   MOVE CM-LEN TO WS-I
           END-EVALUATE.

      * WS-NUM-TEXT = WS-NUM, without blanks before it.
       WRITE-NUMBER.
           MOVE WS-NUM TO WS-EDIT
           MOVE SPACES TO WS-NUM-TEXT
           MOVE FUNCTION TRIM(WS-EDIT) TO WS-NUM-TEXT.

      *----------------------------------------------------------------*
      * Errors. Numbers from 20000 are cobjcl's own; the others are    *
      * MPE/iX's (docs/COMMANDS.md).                                   *
      *----------------------------------------------------------------*
       RAISE-SYNTAX-ERROR.
           MOVE SPACES TO ER-TEXT
           STRING "SYNTAX ERROR IN " DELIMITED BY SIZE
               CPRS-COMMAND DELIMITED BY SPACE INTO ER-TEXT
           END-STRING
           MOVE 20010 TO ER-NUMBER
           PERFORM RAISE-ERROR.

       RAISE-EXPRESSION-ERROR.
           EVALUATE TRUE
               WHEN CEXP-SYNTAX
                   MOVE "EXPRESSION: SOMETHING IS MISSING OR EXTRA"
                       TO ER-TEXT
               WHEN CEXP-UNDEFINED
                   MOVE "EXPRESSION: THERE IS NO VARIABLE OF THIS NAME"
                       TO ER-TEXT
               WHEN CEXP-TYPE-MISMATCH
                   MOVE "EXPRESSION: THE TYPES DON'T GO TOGETHER"
                       TO ER-TEXT
               WHEN CEXP-ZERO-DIVIDE
                   MOVE "EXPRESSION: DIVISION BY ZERO" TO ER-TEXT
               WHEN CEXP-OVERFLOW
                   MOVE "EXPRESSION: A VALUE IS TOO BIG" TO ER-TEXT
               WHEN CEXP-UNBALANCED
                   MOVE "EXPRESSION: THE PARENTHESES DON'T MATCH"
                       TO ER-TEXT
               WHEN CEXP-UNTERMINATED
                   MOVE "EXPRESSION: THE TEXT HAS NO CLOSING QUOTE"
                       TO ER-TEXT
               WHEN CEXP-NO-FUNCTION
                   MOVE "EXPRESSION: THERE IS NO FUNCTION OF THIS NAME"
                       TO ER-TEXT
               WHEN CEXP-BAD-ARGUMENT
                   MOVE "EXPRESSION: AN ARGUMENT ISN'T ALLOWED"
                       TO ER-TEXT
               WHEN OTHER
                   MOVE "EXPRESSION: TOO COMPLICATED" TO ER-TEXT
           END-EVALUATE
           MOVE CEXP-STATUS TO WS-DIGIT
           COMPUTE ER-NUMBER = 20100 + WS-DIGIT
           PERFORM SHOW-EXPRESSION-COLUMN
           PERFORM RAISE-ERROR.

      * The expression and a ^ under the place, as MPE/iX points.
       SHOW-EXPRESSION-COLUMN.
           MOVE OT-PATH TO WS-WORK-2
           MOVE SPACES TO OT-PATH
           MOVE EX-TEXT TO OT-LINE CM-PART
           PERFORM WRITE-LINE
           PERFORM MEASURE-PART
           MOVE SPACES TO OT-LINE
           IF CEXP-COLUMN > 0
               MOVE FUNCTION MIN(CEXP-COLUMN CM-LEN + 1) TO WS-I
               MOVE "^" TO OT-LINE(WS-I:1)
           END-IF
           PERFORM WRITE-LINE
           MOVE WS-WORK-2 TO OT-PATH.

      * ER-TEXT and ER-NUMBER: tell, remember, and end the job unless
      * CONTINUE came before the command.
       RAISE-ERROR.
           MOVE ER-NUMBER TO WS-NUM
           PERFORM WRITE-NUMBER
           MOVE SPACES TO ER-SHOWN
           STRING FUNCTION TRIM(ER-TEXT) " (CIERR " DELIMITED BY SIZE
               WS-NUM-TEXT DELIMITED BY SPACE ")" DELIMITED BY SIZE
               INTO ER-SHOWN
           END-STRING
           PERFORM REMEMBER-ERROR
           MOVE "HPAUTOCONT" TO CEXP-TEXT
           CALL "CIEXPR" USING CVAR-TABLE CEXP-REC
           IF CONTINUE-NOW OR (CEXP-OK AND CEXP-BOOLEAN
                   AND CEXP-NUM = 1)
               CONTINUE
           ELSE
               PERFORM ANNOTATE-ERROR
               SET JOB-FLUSHED TO TRUE
           END-IF
           SET CEXP-SYNTAX TO TRUE
           SET CVOP-OK TO TRUE.

       RAISE-WARNING.
           MOVE ER-NUMBER TO WS-NUM
           PERFORM WRITE-NUMBER
           MOVE SPACES TO ER-SHOWN
           STRING FUNCTION TRIM(ER-TEXT) " (CIWARN " DELIMITED BY SIZE
               WS-NUM-TEXT DELIMITED BY SPACE ")" DELIMITED BY SIZE
               INTO ER-SHOWN
           END-STRING
           PERFORM REMEMBER-ERROR
           COMPUTE WS-NUM = 0 - ER-NUMBER
           MOVE "HPCIERR" TO WS-NAME
           PERFORM SET-NUMBER.

      * Errors go to the listing even when the output is redirected.
       REMEMBER-ERROR.
           MOVE SPACES TO OT-PATH
           MOVE ER-SHOWN TO OT-LINE
           PERFORM WRITE-LINE
           MOVE ER-NUMBER TO WS-NUM
           MOVE "CIERROR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE "HPCIERR" TO WS-NAME
           PERFORM SET-NUMBER
           MOVE ER-TEXT TO WS-WORK
           MOVE "HPCIERRMSG" TO WS-NAME
           PERFORM SET-TEXT.

      * A GitHub Actions annotation on the job file's line, when the
      * action asks for one with COBJCL_ANNOTATE=path.
       ANNOTATE-ERROR.
           IF WS-ANNOTATE NOT = SPACES AND ST-NOW = 0
               MOVE LN-FIRST TO WS-NUM
               PERFORM WRITE-NUMBER
               MOVE SPACES TO OT-LINE
               STRING "::error file=" FUNCTION TRIM(WS-ANNOTATE)
                   ",line=" DELIMITED BY SIZE
                   WS-NUM-TEXT DELIMITED BY SPACE
                   "::" ER-SHOWN DELIMITED BY SIZE INTO OT-LINE
               END-STRING
               DISPLAY FUNCTION TRIM(OT-LINE TRAILING)
           END-IF.

      *----------------------------------------------------------------*
      * The listing, the clock, the result.                            *
      *----------------------------------------------------------------*
       WRITE-LINE.
           IF OT-PATH = SPACES
               IF OT-LINE = SPACES
                   DISPLAY " "
               ELSE
                   DISPLAY FUNCTION TRIM(OT-LINE TRAILING)
               END-IF
           ELSE
               PERFORM APPEND-TO-REDIRECTION
           END-IF.

       APPEND-TO-REDIRECTION.
           MOVE JFIL-PATH TO WS-WORK
           MOVE JFIL-LINE TO WS-WORK-2
           MOVE OT-PATH TO JFIL-PATH
           MOVE OT-LINE TO JFIL-LINE
           SET JFIL-APPEND TO TRUE
           CALL "JCLFILE" USING JFIL-REC
           MOVE WS-WORK TO JFIL-PATH
           MOVE WS-WORK-2 TO JFIL-LINE.

      * COBJCL_CLOCK=YYYYMMDDHHMM stops the clock, for tests.
       READ-CLOCK.
           MOVE FUNCTION CURRENT-DATE TO DT-NOW
           IF WS-CLOCK NOT = SPACES
               MOVE WS-CLOCK TO DT-NOW(1:12)
               MOVE "00" TO DT-NOW(13:2)
           END-IF
           MOVE DT-NOW(1:8) TO DT-DATE
           MOVE DT-NOW(9:2) TO DT-HOUR
           MOVE DT-NOW(11:2) TO DT-MINUTE
           MOVE DT-NOW(13:2) TO DT-SECOND
           COMPUTE DT-SECONDS =
               DT-HOUR * 3600 + DT-MINUTE * 60 + DT-SECOND
      *    Day 1, 1 January 1601, was a Monday.
           COMPUTE DT-WEEKDAY =
               FUNCTION MOD(FUNCTION INTEGER-OF-DATE(DT-DATE) 7)
           MOVE DT-DAY TO DT-EDIT-DAY
           COMPUTE DT-HOUR-12 = FUNCTION MOD(DT-HOUR + 11 12) + 1
           MOVE DT-HOUR-12 TO DT-EDIT-HOUR
           MOVE SPACES TO DT-SHOWN
           STRING DT-DAYS(DT-WEEKDAY * 3 + 1:3) ", "
               DT-MONTHS(DT-MONTH * 3 - 2:3) " " DT-EDIT-DAY ", "
               DT-YEAR ", " DT-EDIT-HOUR ":" DT-MINUTE
               DELIMITED BY SIZE INTO DT-SHOWN
           END-STRING
           IF DT-HOUR < 12
               MOVE " AM" TO DT-SHOWN(25:3)
           ELSE
               MOVE " PM" TO DT-SHOWN(25:3)
           END-IF.

      * COBJCL_RESULT=file gets name=value lines for the action:
      * status, jcw, cierror, and the job's own variables as JSON.
       WRITE-RESULT.
           IF WS-RESULT-PATH NOT = SPACES AND WS-EXIT NOT = 2
               MOVE WS-RESULT-PATH TO OT-PATH
               MOVE "status=ok" TO OT-LINE
               IF WS-EXIT = 1
                   MOVE "status=flushed" TO OT-LINE
               END-IF
               PERFORM WRITE-LINE
               MOVE SPACES TO HC-TEXT
               MOVE 1 TO HC-PTR
               STRING "vars={" DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
               PERFORM WRITE-JSON-VARIABLE
                   VARYING WS-K FROM 1 BY 1 UNTIL WS-K > CVAR-COUNT
               STRING "}" DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
               MOVE HC-TEXT TO OT-LINE
               PERFORM WRITE-LINE
           END-IF.

      * A line can be 1,024 characters: variables that would pass that
      * are left out.
       WRITE-JSON-VARIABLE.
           MOVE CVAR-TYPE(WS-K) TO CEXP-TYPE
           MOVE CVAR-NUM(WS-K) TO CEXP-NUM
           MOVE CVAR-LEN(WS-K) TO CEXP-LEN
           MOVE CVAR-STR(WS-K) TO CEXP-STR
           PERFORM WRITE-VALUE
           IF CVAR-NAME(WS-K) = "JCW" OR "CIERROR"
               MOVE SPACES TO OT-LINE
               STRING FUNCTION LOWER-CASE(CVAR-NAME(WS-K))
                   DELIMITED BY SPACE "=" DELIMITED BY SIZE
                   WS-WORK DELIMITED BY SPACE INTO OT-LINE
               END-STRING
               PERFORM WRITE-LINE
           END-IF
           IF CVAR-NAME(WS-K)(1:2) NOT = "HP"
                   AND HC-PTR + WS-I * 2 + 40 < 1020
               PERFORM ADD-JSON-VARIABLE
           END-IF.

       ADD-JSON-VARIABLE.
           IF HC-PTR > 7
               STRING "," DELIMITED BY SIZE
                   INTO HC-TEXT WITH POINTER HC-PTR
               END-STRING
           END-IF
           STRING QUOTE DELIMITED BY SIZE
               CVAR-NAME(WS-K) DELIMITED BY SPACE
               QUOTE ":" QUOTE DELIMITED BY SIZE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING
           PERFORM WRITE-VALUE
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-I
               IF WS-WORK(WS-J:1) = QUOTE OR "\"
                   MOVE "\" TO HC-TEXT(HC-PTR:1)
                   ADD 1 TO HC-PTR
               END-IF
               MOVE WS-WORK(WS-J:1) TO HC-TEXT(HC-PTR:1)
               IF WS-WORK(WS-J:1) < SPACE
                   MOVE SPACE TO HC-TEXT(HC-PTR:1)
               END-IF
               ADD 1 TO HC-PTR
           END-PERFORM
           STRING QUOTE DELIMITED BY SIZE
               INTO HC-TEXT WITH POINTER HC-PTR
           END-STRING.
