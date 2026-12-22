      *================================================================*
      * SPDX-License-Identifier: MIT                                   *
      * CNAMREC -- the call interface of MPENAME.                      *
      * Set CNAM-TEXT and the logon CNAM-HOME-GROUP and -ACCOUNT, CALL *
      * "MPENAME" USING CNAM-REC, then read CNAM-STATUS and the rest.  *
      * Contract: specs/implemented/file-names/SPEC.md                 *
      *================================================================*
       01  CNAM-REC.
           05  CNAM-TEXT               PIC X(280).
           05  CNAM-HOME-GROUP         PIC X(8).
           05  CNAM-HOME-ACCOUNT       PIC X(8).
           05  CNAM-KIND               PIC X.
      *        NAME[/LOCKWORD][.GROUP[.ACCOUNT]]
               88  CNAM-MPE                VALUE "M".
      *        ./x (from the logon group) or /x (from the root).
               88  CNAM-POSIX              VALUE "P".
      *        $STDIN, $STDINX, $STDLIST, $NULL, $NEWPASS, $OLDPASS.
               88  CNAM-SYSTEM             VALUE "$".
      *        *NAME: what the file equation for NAME says.
               88  CNAM-BACK-REFERENCE     VALUE "*".
      *    MPE: the three parts. System and back reference: CNAM-FILE.
           05  CNAM-FILE               PIC X(8).
           05  CNAM-GROUP              PIC X(8).
           05  CNAM-ACCOUNT            PIC X(8).
      *    MPE and POSIX: where it is, under the root directory.
           05  CNAM-PATH               PIC X(280).
           05  CNAM-STATUS             PIC X(2).
               88  CNAM-OK                 VALUE "00".
               88  CNAM-EMPTY              VALUE "01".
      *        A character that can't be there, or a part missing.
               88  CNAM-BAD-CHARACTER      VALUE "10".
      *        A part over 8 characters.
               88  CNAM-TOO-LONG           VALUE "11".
      *        $ and a name that isn't one of the six.
               88  CNAM-NOT-SYSTEM         VALUE "12".
      *        POSIX: a part that is .. or starts with -.
               88  CNAM-BAD-PATH           VALUE "13".
