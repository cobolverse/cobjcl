      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * JFILREC -- the call interface of JCLFILE, host file work.      *
      * Set JFIL-ACTION and the paths it needs, CALL "JCLFILE" USING   *
      * JFIL-REC, then read JFIL-STATUS. Paths are relative to the     *
      * root directory and come from MPENAME, so they hold no blanks.  *
      * Contract: specs/implemented/job-runner/SPEC.md                 *
      *================================================================*
       01  JFIL-REC.
           05  JFIL-ACTION             PIC X(8).
      *        JFIL-OK if JFIL-PATH is there.
               88  JFIL-FIND               VALUE "FIND".
      *        JFIL-COUNT = its lines.
               88  JFIL-MEASURE            VALUE "MEASURE".
      *        Make every directory JFIL-PATH is in.
               88  JFIL-MAKE-PLACE         VALUE "PLACE".
      *        Make the directory JFIL-PATH; JFIL-FAILED if it is
      *        there already. Making one is atomic, so it claims a name.
               88  JFIL-CLAIM              VALUE "CLAIM".
               88  JFIL-CREATE             VALUE "CREATE".
               88  JFIL-DELETE             VALUE "DELETE".
      *        From JFIL-PATH to JFIL-TARGET.
               88  JFIL-COPY               VALUE "COPY".
               88  JFIL-RENAME             VALUE "RENAME".
      *        Add the line JFIL-LINE to the end.
               88  JFIL-APPEND             VALUE "APPEND".
      *        One line at a time: open, next until JFIL-AT-END, close.
               88  JFIL-OPEN               VALUE "OPEN".
               88  JFIL-NEXT               VALUE "NEXT".
               88  JFIL-CLOSE              VALUE "CLOSE".
           05  JFIL-PATH               PIC X(300).
           05  JFIL-TARGET             PIC X(300).
           05  JFIL-COUNT              PIC 9(9).
           05  JFIL-LINE               PIC X(1024).
           05  JFIL-STATUS             PIC X(2).
               88  JFIL-OK                 VALUE "00".
               88  JFIL-AT-END             VALUE "10".
               88  JFIL-FAILED             VALUE "90".
