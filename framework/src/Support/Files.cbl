*> ===============================================================
*> Larabol Support: files and directories.
*>
*> Byte reads use the CBL_ file routines that ship with GnuCOBOL.
*> Directory listing calls opendir(3) and readdir(3) directly.
*> Text writes and reads use LINE SEQUENTIAL files.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::read-file  PATH BUF LEN
*> RETURN-CODE: 0 ok, 1 not found, 2 truncated to fit BUF.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::read-file".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 01 WS-HANDLE            PIC X(4).
 01 WS-OFFSET            PIC X(8) COMP-X.
 01 WS-COUNT             PIC X(4) COMP-X.
 01 WS-DETAILS.
    05 WS-FSIZE          PIC X(8) COMP-X.
    05 WS-FDATE          PIC X(4) COMP-X.
    05 WS-FTIME          PIC X(4) COMP-X.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-BUF                PIC X ANY LENGTH.
 01 L-LEN                PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-PATH L-BUF L-LEN.
     MOVE 0 TO L-LEN
     MOVE L-PATH TO WS-PATH
     CALL "CBL_CHECK_FILE_EXIST" USING WS-PATH WS-DETAILS
     IF RETURN-CODE NOT = 0
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     CALL "CBL_OPEN_FILE" USING WS-PATH 1 0 0 WS-HANDLE
     IF RETURN-CODE NOT = 0
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     MOVE FUNCTION LENGTH(L-BUF) TO WS-CAP
     MOVE 0 TO WS-RC
     IF WS-FSIZE > WS-CAP
         MOVE WS-CAP TO WS-COUNT
         MOVE 2 TO WS-RC
     ELSE
         MOVE WS-FSIZE TO WS-COUNT
     END-IF
     MOVE 0 TO WS-OFFSET
     IF WS-COUNT > 0
         CALL "CBL_READ_FILE" USING WS-HANDLE WS-OFFSET WS-COUNT 0 L-BUF
     END-IF
     MOVE WS-COUNT TO L-LEN
     CALL "CBL_CLOSE_FILE" USING WS-HANDLE
     MOVE WS-RC TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::read-file".

*> ---------------------------------------------------------------
*> Larabol::file-exists  PATH FLAG    FLAG is "Y" or "N".
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::file-exists".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 01 WS-DETAILS.
    05 WS-FSIZE          PIC X(8) COMP-X.
    05 WS-FDATE          PIC X(4) COMP-X.
    05 WS-FTIME          PIC X(4) COMP-X.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-PATH L-FLAG.
     MOVE L-PATH TO WS-PATH
     CALL "CBL_CHECK_FILE_EXIST" USING WS-PATH WS-DETAILS
     IF RETURN-CODE = 0
         MOVE "Y" TO L-FLAG
     ELSE
         MOVE "N" TO L-FLAG
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::file-exists".

*> ---------------------------------------------------------------
*> Larabol::is-regular-file  PATH FLAG
*> "Y" only for a file that exists and is not a directory. A path
*> that opendir(3) can open is a directory, so it is not a file.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::is-regular-file".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH-Z            PIC X(513).
 01 WS-DIR               USAGE POINTER.
 01 WS-EXISTS            PIC X.
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-PATH L-FLAG.
     MOVE "N" TO L-FLAG
     CALL "Larabol::file-exists" USING L-PATH WS-EXISTS
     IF WS-EXISTS NOT = "Y"
         GOBACK
     END-IF
     MOVE SPACES TO WS-PATH-Z
     STRING FUNCTION TRIM(L-PATH) X"00" DELIMITED BY SIZE INTO WS-PATH-Z
     CALL "opendir" USING BY REFERENCE WS-PATH-Z RETURNING WS-DIR
     IF WS-DIR = NULL
         MOVE "Y" TO L-FLAG
     ELSE
         CALL "closedir" USING BY VALUE WS-DIR RETURNING WS-RC
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::is-regular-file".

*> ---------------------------------------------------------------
*> Larabol::list-dir  PATH SUFFIX DIR-LIST
*> Lists file names in PATH that end with SUFFIX, sorted A-Z.
*> Hidden files are skipped. Pass SPACES as SUFFIX for all files.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::list-dir".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH-Z            PIC X(513).
 01 WS-DIR               USAGE POINTER.
 01 WS-ENT               USAGE POINTER.
 01 WS-NAME              PIC X(256).
 01 WS-NAME-LEN          PIC S9(9) COMP-5.
 01 WS-SUFFIX            PIC X(32).
 01 WS-SUFFIX-LEN        PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-J                 PIC S9(9) COMP-5.
 01 WS-TMP               PIC X(128).
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-SUFFIX             PIC X ANY LENGTH.
 COPY "lb-dirlist.cpy".
 01 L-DIRENT.
    05 FILLER            PIC X(19).
    05 L-D-NAME          PIC X(256).
 PROCEDURE DIVISION USING L-PATH L-SUFFIX DIR-LIST.
     MOVE 0 TO DL-COUNT
     MOVE L-SUFFIX TO WS-SUFFIX
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-SUFFIX) TO WS-SUFFIX-LEN
     MOVE SPACES TO WS-PATH-Z
     STRING FUNCTION TRIM(L-PATH) X"00" DELIMITED BY SIZE INTO WS-PATH-Z
     CALL "opendir" USING BY REFERENCE WS-PATH-Z RETURNING WS-DIR
     IF WS-DIR = NULL
         MOVE 0 TO RETURN-CODE
         GOBACK
     END-IF
     PERFORM UNTIL DL-COUNT >= 256
         CALL "readdir" USING BY VALUE WS-DIR RETURNING WS-ENT
         IF WS-ENT = NULL
             EXIT PERFORM
         END-IF
         SET ADDRESS OF L-DIRENT TO WS-ENT
         MOVE 0 TO WS-NAME-LEN
         INSPECT L-D-NAME TALLYING WS-NAME-LEN
             FOR CHARACTERS BEFORE INITIAL X"00"
         IF WS-NAME-LEN > 0 AND WS-NAME-LEN <= 128
             MOVE SPACES TO WS-NAME
             MOVE L-D-NAME(1:WS-NAME-LEN) TO WS-NAME
             IF WS-NAME(1:1) NOT = "."
                 IF WS-SUFFIX-LEN = 0
                     ADD 1 TO DL-COUNT
                     MOVE WS-NAME TO DL-NAME(DL-COUNT)
                 ELSE
                     IF WS-NAME-LEN > WS-SUFFIX-LEN
                         IF WS-NAME(WS-NAME-LEN - WS-SUFFIX-LEN + 1:WS-SUFFIX-LEN)
                            = WS-SUFFIX(1:WS-SUFFIX-LEN)
                             ADD 1 TO DL-COUNT
                             MOVE WS-NAME TO DL-NAME(DL-COUNT)
                         END-IF
                     END-IF
                 END-IF
             END-IF
         END-IF
     END-PERFORM
     CALL "closedir" USING BY VALUE WS-DIR RETURNING WS-RC
     *> Insertion sort. Directory order is not alphabetical.
     PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > DL-COUNT
         MOVE DL-NAME(WS-I) TO WS-TMP
         MOVE WS-I TO WS-J
         PERFORM UNTIL WS-J <= 1
             IF DL-NAME(WS-J - 1) <= WS-TMP
                 EXIT PERFORM
             END-IF
             MOVE DL-NAME(WS-J - 1) TO DL-NAME(WS-J)
             SUBTRACT 1 FROM WS-J
         END-PERFORM
         MOVE WS-TMP TO DL-NAME(WS-J)
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::list-dir".

*> ---------------------------------------------------------------
*> Larabol::program-id-of  PATH PROGRAM-NAME
*> Reads a COBOL source file and returns its first PROGRAM-ID.
*> Migrations and tests are found this way, so their file names
*> can be longer than COBOL's 31-character program names.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::program-id-of".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-BUF               PIC X(16384).
 01 WS-UPPER             PIC X(16384).
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-POS               PIC S9(9) COMP-5.
 01 WS-END               PIC S9(9) COMP-5.
 01 WS-QUOTE             PIC X.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PATH L-NAME.
     MOVE SPACES TO L-NAME
     MOVE SPACES TO WS-BUF
     CALL "Larabol::read-file" USING L-PATH WS-BUF WS-LEN
     IF RETURN-CODE = 1 OR WS-LEN = 0
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     MOVE FUNCTION UPPER-CASE(WS-BUF) TO WS-UPPER
     MOVE 0 TO WS-POS
     INSPECT WS-UPPER TALLYING WS-POS FOR CHARACTERS
         BEFORE INITIAL "PROGRAM-ID."
     IF WS-POS >= WS-LEN
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     ADD 12 TO WS-POS
     PERFORM UNTIL WS-POS > WS-LEN OR WS-BUF(WS-POS:1) NOT = SPACE
         ADD 1 TO WS-POS
     END-PERFORM
     IF WS-POS > WS-LEN
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     IF WS-BUF(WS-POS:1) = '"' OR WS-BUF(WS-POS:1) = "'"
         MOVE WS-BUF(WS-POS:1) TO WS-QUOTE
         ADD 1 TO WS-POS
         MOVE WS-POS TO WS-END
         PERFORM UNTIL WS-END > WS-LEN OR WS-BUF(WS-END:1) = WS-QUOTE
             ADD 1 TO WS-END
         END-PERFORM
     ELSE
         MOVE WS-POS TO WS-END
         PERFORM UNTIL WS-END > WS-LEN OR WS-BUF(WS-END:1) = SPACE
                    OR WS-BUF(WS-END:1) = "." OR WS-BUF(WS-END:1) = X"0A"
             ADD 1 TO WS-END
         END-PERFORM
     END-IF
     IF WS-END > WS-POS
         MOVE WS-BUF(WS-POS:WS-END - WS-POS) TO L-NAME
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::program-id-of".

*> ---------------------------------------------------------------
*> Larabol::mkdir-p  PATH      Creates PATH and its parents.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::mkdir-p".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 01 WS-PART              PIC X(512).
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PATH.
     MOVE L-PATH TO WS-PATH
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-PATH) TO WS-LEN
     PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > WS-LEN + 1
         IF WS-I > WS-LEN OR WS-PATH(WS-I:1) = "/"
             MOVE SPACES TO WS-PART
             MOVE WS-PATH(1:WS-I - 1) TO WS-PART
             CALL "CBL_CREATE_DIR" USING WS-PART
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::mkdir-p".

*> ---------------------------------------------------------------
*> Larabol::delete-file  PATH
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::delete-file".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PATH.
     MOVE L-PATH TO WS-PATH
     CALL "CBL_DELETE_FILE" USING WS-PATH
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::delete-file".

*> ---------------------------------------------------------------
*> Larabol::text-writer  OP [ARG]
*>   "open"   path    Create or replace a text file.
*>   "append" path    Open a text file to add lines at the end.
*>   "line"   text    Write one line (trailing spaces dropped).
*>   "close"
*> RETURN-CODE is 0 when the operation worked.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::text-writer".
 ENVIRONMENT DIVISION.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT TEXT-OUT ASSIGN TO WS-PATH
         ORGANIZATION IS LINE SEQUENTIAL
         FILE STATUS IS WS-FS.
 DATA DIVISION.
 FILE SECTION.
 FD TEXT-OUT.
 01 TEXT-OUT-REC          PIC X(16384).
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 01 WS-FS                PIC XX.
 01 WS-OPEN              PIC X VALUE "N".
 LINKAGE SECTION.
 01 L-OP                 PIC X ANY LENGTH.
 01 L-ARG                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-OP OPTIONAL L-ARG.
     MOVE 0 TO RETURN-CODE
     EVALUATE L-OP
         WHEN "open"
             IF WS-OPEN = "Y"
                 CLOSE TEXT-OUT
             END-IF
             MOVE L-ARG TO WS-PATH
             OPEN OUTPUT TEXT-OUT
             IF WS-FS = "00"
                 MOVE "Y" TO WS-OPEN
             ELSE
                 MOVE "N" TO WS-OPEN
                 MOVE 1 TO RETURN-CODE
             END-IF
         WHEN "append"
             IF WS-OPEN = "Y"
                 CLOSE TEXT-OUT
             END-IF
             MOVE L-ARG TO WS-PATH
             OPEN EXTEND TEXT-OUT
             IF WS-FS NOT = "00"
                 OPEN OUTPUT TEXT-OUT
             END-IF
             IF WS-FS = "00"
                 MOVE "Y" TO WS-OPEN
             ELSE
                 MOVE "N" TO WS-OPEN
                 MOVE 1 TO RETURN-CODE
             END-IF
         WHEN "line"
             IF WS-OPEN = "Y"
                 MOVE L-ARG TO TEXT-OUT-REC
                 WRITE TEXT-OUT-REC
             ELSE
                 MOVE 1 TO RETURN-CODE
             END-IF
         WHEN "close"
             IF WS-OPEN = "Y"
                 CLOSE TEXT-OUT
                 MOVE "N" TO WS-OPEN
             END-IF
     END-EVALUATE
     GOBACK.
 END PROGRAM "Larabol::text-writer".

*> ---------------------------------------------------------------
*> Larabol::text-reader  OP [ARG]
*>   "open"  path     RETURN-CODE 1 when the file does not exist.
*>   "line"  buffer   RETURN-CODE 1 at end of file.
*>   "close"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::text-reader".
 ENVIRONMENT DIVISION.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT TEXT-IN ASSIGN TO WS-PATH
         ORGANIZATION IS LINE SEQUENTIAL
         FILE STATUS IS WS-FS.
 DATA DIVISION.
 FILE SECTION.
 FD TEXT-IN.
 01 TEXT-IN-REC           PIC X(16384).
 WORKING-STORAGE SECTION.
 01 WS-PATH              PIC X(512).
 01 WS-FS                PIC XX.
 01 WS-OPEN              PIC X VALUE "N".
 LINKAGE SECTION.
 01 L-OP                 PIC X ANY LENGTH.
 01 L-ARG                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-OP OPTIONAL L-ARG.
     MOVE 0 TO RETURN-CODE
     EVALUATE L-OP
         WHEN "open"
             IF WS-OPEN = "Y"
                 CLOSE TEXT-IN
             END-IF
             MOVE L-ARG TO WS-PATH
             OPEN INPUT TEXT-IN
             IF WS-FS = "00"
                 MOVE "Y" TO WS-OPEN
             ELSE
                 MOVE "N" TO WS-OPEN
                 MOVE 1 TO RETURN-CODE
             END-IF
         WHEN "line"
             IF WS-OPEN NOT = "Y"
                 MOVE 1 TO RETURN-CODE
             ELSE
                 MOVE SPACES TO TEXT-IN-REC
                 READ TEXT-IN
                     AT END
                         MOVE 1 TO RETURN-CODE
                     NOT AT END
                         MOVE TEXT-IN-REC TO L-ARG
                 END-READ
             END-IF
         WHEN "close"
             IF WS-OPEN = "Y"
                 CLOSE TEXT-IN
                 MOVE "N" TO WS-OPEN
             END-IF
     END-EVALUATE
     GOBACK.
 END PROGRAM "Larabol::text-reader".
