*> ===============================================================
*> Larabol storage engine.
*>
*> One table is one indexed (ISAM) file: <database.path>/<table>.dat
*> The record key is the id, PIC 9(18). The other columns share
*> 2030 bytes of fixed-width data, at the offsets in the schema.
*>
*>   string, text   PIC X(n)
*>   integer        PIC S9(18) SIGN LEADING SEPARATE
*>   boolean        PIC X, "1" or "0"
*>   timestamp      PIC X(19), "YYYY-MM-DD HH:MM:SS" in UTC
*>   NULL           the first byte is LOW-VALUE
*>
*> orderBy uses the COBOL SORT verb. The forked server can run many
*> requests at once, so each operation holds an flock on
*> <database.path>/.lock while it uses the file.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::db".
 ENVIRONMENT DIVISION.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT TBL-FILE ASSIGN TO WS-FILE-NAME
         ORGANIZATION IS INDEXED
         ACCESS MODE IS DYNAMIC
         RECORD KEY IS TBL-ID
         FILE STATUS IS WS-FS.
     SELECT SORT-FILE ASSIGN TO "larabol-sort".
 DATA DIVISION.
 FILE SECTION.
 FD TBL-FILE.
 01 TBL-REC.
    05 TBL-ID               PIC 9(18).
    05 TBL-DATA             PIC X(2030).
 SD SORT-FILE.
 01 SORT-REC.
    05 SR-KEY               PIC X(64).
    05 SR-ID                PIC 9(18).
    05 SR-DATA              PIC X(2030).
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-db.cpy".
 COPY "lb-query.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-models.cpy".
 01 WS-FILE-NAME            PIC X(512).
 01 WS-FS                   PIC XX.
 01 WS-OP                   PIC X(16).
 01 WS-T                    PIC S9(9) COMP-5.
 01 WS-SLOT                 PIC S9(9) COMP-5.
 01 WS-W                    PIC S9(4) COMP-5.
 01 WS-WC OCCURS 8          PIC S9(9) COMP-5.
 01 WS-ORDER-C              PIC S9(9) COMP-5.
 01 WS-DESC                 PIC X.
 01 WS-MATCH                PIC X.
 01 WS-LIMIT                PIC S9(9) COMP-5.
 01 WS-SKIP                 PIC S9(9) COMP-5.
 01 WS-TAKEN                PIC S9(9) COMP-5.
 01 WS-EOF                  PIC X.
 01 WS-VAL                  PIC X(2030).
 01 WS-VAL-LEN              PIC S9(9) COMP-5.
 01 WS-NULL                 PIC X.
 01 WS-TYPE                 PIC X(12).
 01 WS-WOP                  PIC X(8).
 01 WS-NUM-FLAG             PIC X.
 01 WS-NA                   PIC S9(18)V9(4).
 01 WS-NB                   PIC S9(18)V9(4).
 01 WS-BOOL                 PIC X.
 01 WS-PAT                  PIC X(256).
 01 WS-PAT-LEN              PIC S9(9) COMP-5.
 01 WS-PS                   PIC S9(9) COMP-5.
 01 WS-CL                   PIC S9(9) COMP-5.
 01 WS-LEAD                 PIC X.
 01 WS-TRAIL                PIC X.
 01 WS-SUBJ                 PIC X(2030).
 01 WS-N                    PIC S9(9) COMP-5.
 01 WS-KEY-NUM              PIC 9(18).
 01 WS-INT                  PIC S9(18).
 01 WS-IDS OCCURS 4096      PIC 9(18).
 01 WS-ID-COUNT             PIC S9(9) COMP-5.
 01 WS-I                    PIC S9(9) COMP-5.
 01 WS-FROM                 PIC S9(9) COMP-5.
 01 WS-MAX-ID               PIC 9(18).
 01 WS-WARNED               PIC X.
 LINKAGE SECTION.
 01 L-OP                    PIC X ANY LENGTH.
 01 L-NUM                   PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-OP OPTIONAL L-NUM.
     MOVE L-OP TO WS-OP
     MOVE "Y" TO DB-OK-FLAG
     MOVE SPACES TO DB-MESSAGE
     MOVE 0 TO DB-AFFECTED
     MOVE 0 TO WS-SLOT WS-FROM
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         MOVE L-NUM TO WS-SLOT WS-FROM
     END-IF
     IF WS-OP = "select" OR WS-OP = "count" OR WS-OP = "delete-where"
         MOVE QB-TABLE TO DB-TABLE
     END-IF
     MOVE SPACES TO WS-FILE-NAME
     STRING FUNCTION TRIM(APP-DB-PATH) "/" FUNCTION TRIM(DB-TABLE) ".dat"
         DELIMITED BY SIZE INTO WS-FILE-NAME
     EVALUATE WS-OP
         WHEN "create-file"
             CALL "Larabol::mkdir-p" USING APP-DB-PATH
             CALL "Larabol::db-lock" USING "ex"
             OPEN OUTPUT TBL-FILE
             IF WS-FS NOT = "00"
                 PERFORM FILE-ERROR
             ELSE
                 CLOSE TBL-FILE
             END-IF
             CALL "Larabol::db-lock" USING "un"
         WHEN "drop-file"
             CALL "Larabol::db-lock" USING "ex"
             CALL "Larabol::delete-file" USING WS-FILE-NAME
             CALL "Larabol::db-lock" USING "un"
         WHEN "select"
         WHEN "count"
             PERFORM PREPARE-QUERY
             IF DB-OK
                 CALL "Larabol::db-lock" USING "sh"
                 OPEN INPUT TBL-FILE
                 IF WS-FS NOT = "00"
                     PERFORM FILE-ERROR
                 ELSE
                     IF WS-OP = "count"
                         PERFORM COUNT-ROWS
                     ELSE
                         PERFORM SELECT-ROWS
                     END-IF
                     CLOSE TBL-FILE
                 END-IF
                 CALL "Larabol::db-lock" USING "un"
             END-IF
         WHEN "delete-where"
             PERFORM PREPARE-QUERY
             IF DB-OK
                 CALL "Larabol::db-lock" USING "ex"
                 OPEN I-O TBL-FILE
                 IF WS-FS NOT = "00"
                     PERFORM FILE-ERROR
                 ELSE
                     PERFORM DELETE-ROWS
                     CLOSE TBL-FILE
                 END-IF
                 CALL "Larabol::db-lock" USING "un"
             END-IF
         WHEN "insert"
         WHEN "update"
         WHEN "delete-id"
         WHEN "find"
         WHEN "backfill"
             IF WS-OP = "find"
                 CALL "Larabol::db-lock" USING "sh"
                 OPEN INPUT TBL-FILE
             ELSE
                 CALL "Larabol::db-lock" USING "ex"
                 OPEN I-O TBL-FILE
             END-IF
             IF WS-FS NOT = "00"
                 PERFORM FILE-ERROR
             ELSE
                 EVALUATE WS-OP
                     WHEN "insert"    PERFORM INSERT-ROW
                     WHEN "update"    PERFORM UPDATE-ROW
                     WHEN "delete-id" PERFORM DELETE-ROW
                     WHEN "find"      PERFORM FIND-ROW
                     WHEN "backfill"  PERFORM BACKFILL
                 END-EVALUATE
                 CLOSE TBL-FILE
             END-IF
             CALL "Larabol::db-lock" USING "un"
         WHEN OTHER
             MOVE "N" TO DB-OK-FLAG
             STRING "Unknown storage operation [" FUNCTION TRIM(WS-OP) "]."
                 DELIMITED BY SIZE INTO DB-MESSAGE
     END-EVALUATE
     MOVE 0 TO RETURN-CODE
     GOBACK.

 FILE-ERROR.
     MOVE "N" TO DB-OK-FLAG
     MOVE SPACES TO DB-MESSAGE
     IF WS-FS = "35"
         STRING "SQLSTATE[42S02]: Base table or view not found: Table ["
                FUNCTION TRIM(DB-TABLE) "] doesn't exist."
                " Did you run ./artisan migrate?"
             DELIMITED BY SIZE INTO DB-MESSAGE
     ELSE
         STRING "The [" FUNCTION TRIM(DB-TABLE) "] file failed with status "
                WS-FS "."
             DELIMITED BY SIZE INTO DB-MESSAGE
     END-IF.

*> ---------------------------------------------------------------
*> Query preparation: look up the table and the columns once.
*> ---------------------------------------------------------------
 PREPARE-QUERY.
     CALL "Larabol::schema-find" USING QB-TABLE WS-T
     MOVE WS-T TO DB-TABLE-INDEX
     IF WS-T = 0
         MOVE "N" TO DB-OK-FLAG
         STRING "SQLSTATE[42S02]: Base table or view not found: Table ["
                FUNCTION TRIM(QB-TABLE) "] doesn't exist."
                " Did you run ./artisan migrate?"
             DELIMITED BY SIZE INTO DB-MESSAGE
         EXIT PARAGRAPH
     END-IF
     PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > QB-WHERE-COUNT
         CALL "Larabol::schema-col" USING WS-T QB-WHERE-COL(WS-W) WS-WC(WS-W)
         IF WS-WC(WS-W) = 0
             PERFORM UNKNOWN-COLUMN
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     MOVE 0 TO WS-ORDER-C
     MOVE "N" TO WS-DESC
     IF QB-ORDER-COL NOT = SPACES
         CALL "Larabol::schema-col" USING WS-T QB-ORDER-COL WS-ORDER-C
         IF WS-ORDER-C = 0
             MOVE QB-ORDER-COL TO QB-WHERE-COL(8)
             MOVE 8 TO WS-W
             PERFORM UNKNOWN-COLUMN
             EXIT PARAGRAPH
         END-IF
         IF FUNCTION LOWER-CASE(QB-ORDER-DIR) = "desc"
             MOVE "Y" TO WS-DESC
         END-IF
     END-IF
     MOVE QB-LIMIT TO WS-LIMIT
     IF WS-LIMIT <= 0 OR WS-LIMIT > 100
         MOVE 100 TO WS-LIMIT
     END-IF
     MOVE QB-OFFSET TO WS-SKIP
     IF WS-SKIP < 0
         MOVE 0 TO WS-SKIP
     END-IF.

 UNKNOWN-COLUMN.
     MOVE "N" TO DB-OK-FLAG
     MOVE SPACES TO DB-MESSAGE
     STRING "SQLSTATE[42S22]: Column not found: Unknown column ["
            FUNCTION TRIM(QB-WHERE-COL(WS-W)) "] in ["
            FUNCTION TRIM(QB-TABLE) "]."
         DELIMITED BY SIZE INTO DB-MESSAGE.

*> ---------------------------------------------------------------
*> Reading rows.
*> ---------------------------------------------------------------
 START-SCAN.
     MOVE "N" TO WS-EOF
     MOVE 0 TO TBL-ID
     START TBL-FILE KEY IS GREATER THAN TBL-ID
     IF WS-FS NOT = "00"
         MOVE "Y" TO WS-EOF
     END-IF.

 READ-NEXT.
     READ TBL-FILE NEXT
     IF WS-FS NOT = "00"
         MOVE "Y" TO WS-EOF
     END-IF.

 COUNT-ROWS.
     PERFORM START-SCAN
     PERFORM UNTIL WS-EOF = "Y"
         PERFORM READ-NEXT
         IF WS-EOF = "N"
             PERFORM ROW-MATCHES
             IF WS-MATCH = "Y"
                 ADD 1 TO DB-AFFECTED
             END-IF
         END-IF
     END-PERFORM.

 SELECT-ROWS.
     MOVE 0 TO MS-ROW-COUNT(WS-SLOT) WS-TAKEN
     MOVE "N" TO WS-WARNED
     IF WS-ORDER-C = 0
         PERFORM START-SCAN
         PERFORM UNTIL WS-EOF = "Y" OR MS-ROW-COUNT(WS-SLOT) >= WS-LIMIT
             PERFORM READ-NEXT
             IF WS-EOF = "N"
                 PERFORM ROW-MATCHES
                 IF WS-MATCH = "Y"
                     MOVE TBL-ID TO SR-ID
                     MOVE TBL-DATA TO SR-DATA
                     PERFORM TAKE-ROW
                 END-IF
             END-IF
         END-PERFORM
     ELSE
         IF WS-DESC = "Y"
             SORT SORT-FILE ON DESCENDING KEY SR-KEY SR-ID
                 INPUT PROCEDURE IS SORT-IN
                 OUTPUT PROCEDURE IS SORT-OUT
         ELSE
             SORT SORT-FILE ON ASCENDING KEY SR-KEY SR-ID
                 INPUT PROCEDURE IS SORT-IN
                 OUTPUT PROCEDURE IS SORT-OUT
         END-IF
     END-IF
     MOVE MS-ROW-COUNT(WS-SLOT) TO DB-AFFECTED
     IF MS-ROW-COUNT(WS-SLOT) > 0
         MOVE "Y" TO MS-EXISTS-FLAG(WS-SLOT)
     ELSE
         MOVE "N" TO MS-EXISTS-FLAG(WS-SLOT)
     END-IF.

 TAKE-ROW.
     *> In: SR-ID and SR-DATA. Skips the offset rows first.
     IF WS-TAKEN < WS-SKIP
         ADD 1 TO WS-TAKEN
         EXIT PARAGRAPH
     END-IF
     IF MS-ROW-COUNT(WS-SLOT) < WS-LIMIT
         ADD 1 TO MS-ROW-COUNT(WS-SLOT)
         MOVE SR-ID TO MS-ROW-ID(WS-SLOT, MS-ROW-COUNT(WS-SLOT))
         MOVE SR-DATA TO MS-ROW-DATA(WS-SLOT, MS-ROW-COUNT(WS-SLOT))
     END-IF.

 SORT-IN.
     PERFORM START-SCAN
     PERFORM UNTIL WS-EOF = "Y"
         PERFORM READ-NEXT
         IF WS-EOF = "N"
             PERFORM ROW-MATCHES
             IF WS-MATCH = "Y"
                 PERFORM BUILD-SORT-KEY
                 MOVE TBL-ID TO SR-ID
                 MOVE TBL-DATA TO SR-DATA
                 RELEASE SORT-REC
             END-IF
         END-IF
     END-PERFORM.

 SORT-OUT.
     MOVE "N" TO WS-EOF
     PERFORM UNTIL WS-EOF = "Y"
         RETURN SORT-FILE
             AT END
                 MOVE "Y" TO WS-EOF
             NOT AT END
                 IF MS-ROW-COUNT(WS-SLOT) < WS-LIMIT
                     PERFORM TAKE-ROW
                 END-IF
         END-RETURN
     END-PERFORM.

 BUILD-SORT-KEY.
     MOVE SPACES TO SR-KEY
     IF SC-COL-OFFSET(WS-T, WS-ORDER-C) = 0
         MOVE TBL-ID TO SR-KEY(1:18)
         EXIT PARAGRAPH
     END-IF
     CALL "Larabol::decode-col" USING WS-T WS-ORDER-C TBL-ID TBL-DATA
          WS-VAL WS-VAL-LEN WS-NULL
     IF WS-NULL = "Y"
         MOVE LOW-VALUES TO SR-KEY
         EXIT PARAGRAPH
     END-IF
     IF SC-COL-TYPE(WS-T, WS-ORDER-C) = "integer"
         COMPUTE WS-KEY-NUM = FUNCTION NUMVAL(WS-VAL(1:WS-VAL-LEN))
                            + 500000000000000000
         MOVE WS-KEY-NUM TO SR-KEY(1:18)
     ELSE
         IF WS-VAL-LEN > 0
             MOVE WS-VAL(1:WS-VAL-LEN) TO SR-KEY
         END-IF
     END-IF.

*> ---------------------------------------------------------------
*> WHERE clauses. All of them must match.
*> ---------------------------------------------------------------
 ROW-MATCHES.
     MOVE "Y" TO WS-MATCH
     PERFORM VARYING WS-W FROM 1 BY 1
             UNTIL WS-W > QB-WHERE-COUNT OR WS-MATCH = "N"
         PERFORM WHERE-MATCHES
     END-PERFORM.

 WHERE-MATCHES.
     CALL "Larabol::decode-col" USING WS-T WS-WC(WS-W) TBL-ID TBL-DATA
          WS-VAL WS-VAL-LEN WS-NULL
     MOVE FUNCTION LOWER-CASE(QB-WHERE-OP(WS-W)) TO WS-WOP
     MOVE SC-COL-TYPE(WS-T, WS-WC(WS-W)) TO WS-TYPE
     EVALUATE TRUE
         WHEN WS-WOP = "null"
             IF WS-NULL = "N"
                 MOVE "N" TO WS-MATCH
             END-IF
             EXIT PARAGRAPH
         WHEN WS-WOP = "notnull"
             IF WS-NULL = "Y"
                 MOVE "N" TO WS-MATCH
             END-IF
             EXIT PARAGRAPH
         WHEN WS-NULL = "Y"
             *> NULL never equals anything, like SQL.
             MOVE "N" TO WS-MATCH
             EXIT PARAGRAPH
     END-EVALUATE
     IF WS-TYPE = "id" OR WS-TYPE = "integer"
         CALL "Larabol::is-numeric" USING QB-WHERE-VALUE(WS-W) WS-NUM-FLAG
         IF WS-NUM-FLAG NOT = "Y"
             IF WS-WOP NOT = "!=" AND WS-WOP NOT = "<>"
                 MOVE "N" TO WS-MATCH
             END-IF
             EXIT PARAGRAPH
         END-IF
         COMPUTE WS-NA = FUNCTION NUMVAL(WS-VAL(1:WS-VAL-LEN))
         COMPUTE WS-NB = FUNCTION NUMVAL(QB-WHERE-VALUE(WS-W))
         EVALUATE WS-WOP
             WHEN "="  IF NOT (WS-NA = WS-NB)  MOVE "N" TO WS-MATCH END-IF
             WHEN "!=" IF WS-NA = WS-NB        MOVE "N" TO WS-MATCH END-IF
             WHEN "<>" IF WS-NA = WS-NB        MOVE "N" TO WS-MATCH END-IF
             WHEN "<"  IF NOT (WS-NA < WS-NB)  MOVE "N" TO WS-MATCH END-IF
             WHEN "<=" IF NOT (WS-NA <= WS-NB) MOVE "N" TO WS-MATCH END-IF
             WHEN ">"  IF NOT (WS-NA > WS-NB)  MOVE "N" TO WS-MATCH END-IF
             WHEN ">=" IF NOT (WS-NA >= WS-NB) MOVE "N" TO WS-MATCH END-IF
             WHEN OTHER MOVE "N" TO WS-MATCH
         END-EVALUATE
         EXIT PARAGRAPH
     END-IF
     IF WS-TYPE = "boolean"
         MOVE FUNCTION LOWER-CASE(FUNCTION TRIM(QB-WHERE-VALUE(WS-W))) TO WS-PAT
         IF WS-PAT = "1" OR WS-PAT = "true" OR WS-PAT = "on" OR WS-PAT = "yes"
             MOVE "1" TO WS-BOOL
         ELSE
             MOVE "0" TO WS-BOOL
         END-IF
         MOVE SPACES TO WS-PAT
         MOVE WS-BOOL TO WS-PAT
         MOVE WS-PAT TO QB-WHERE-VALUE(WS-W)
     END-IF
     IF WS-WOP = "like"
         PERFORM LIKE-MATCH
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO WS-SUBJ
     IF WS-VAL-LEN > 0
         MOVE WS-VAL(1:WS-VAL-LEN) TO WS-SUBJ
     END-IF
     EVALUATE WS-WOP
         WHEN "="  IF NOT (WS-SUBJ = QB-WHERE-VALUE(WS-W))  MOVE "N" TO WS-MATCH END-IF
         WHEN "!=" IF WS-SUBJ = QB-WHERE-VALUE(WS-W)        MOVE "N" TO WS-MATCH END-IF
         WHEN "<>" IF WS-SUBJ = QB-WHERE-VALUE(WS-W)        MOVE "N" TO WS-MATCH END-IF
         WHEN "<"  IF NOT (WS-SUBJ < QB-WHERE-VALUE(WS-W))  MOVE "N" TO WS-MATCH END-IF
         WHEN "<=" IF NOT (WS-SUBJ <= QB-WHERE-VALUE(WS-W)) MOVE "N" TO WS-MATCH END-IF
         WHEN ">"  IF NOT (WS-SUBJ > QB-WHERE-VALUE(WS-W))  MOVE "N" TO WS-MATCH END-IF
         WHEN ">=" IF NOT (WS-SUBJ >= QB-WHERE-VALUE(WS-W)) MOVE "N" TO WS-MATCH END-IF
         WHEN OTHER MOVE "N" TO WS-MATCH
     END-EVALUATE.

 LIKE-MATCH.
     *> "%word%" contains, "word%" starts with, "%word" ends with.
     *> LIKE ignores case, as in MySQL.
     MOVE FUNCTION LOWER-CASE(QB-WHERE-VALUE(WS-W)) TO WS-PAT
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-PAT) TO WS-PAT-LEN
     MOVE SPACES TO WS-SUBJ
     IF WS-VAL-LEN > 0
         MOVE FUNCTION LOWER-CASE(WS-VAL(1:WS-VAL-LEN)) TO WS-SUBJ
     END-IF
     MOVE "N" TO WS-LEAD WS-TRAIL
     MOVE 1 TO WS-PS
     MOVE WS-PAT-LEN TO WS-CL
     IF WS-PAT-LEN > 0 AND WS-PAT(1:1) = "%"
         MOVE "Y" TO WS-LEAD
         MOVE 2 TO WS-PS
         SUBTRACT 1 FROM WS-CL
     END-IF
     IF WS-CL > 0 AND WS-PAT(WS-PAT-LEN:1) = "%"
         MOVE "Y" TO WS-TRAIL
         SUBTRACT 1 FROM WS-CL
     END-IF
     IF WS-CL <= 0
         EXIT PARAGRAPH
     END-IF
     IF WS-CL > WS-VAL-LEN
         MOVE "N" TO WS-MATCH
         EXIT PARAGRAPH
     END-IF
     EVALUATE TRUE
         WHEN WS-LEAD = "Y" AND WS-TRAIL = "Y"
             MOVE 0 TO WS-N
             INSPECT WS-SUBJ(1:WS-VAL-LEN) TALLYING WS-N
                 FOR ALL WS-PAT(WS-PS:WS-CL)
             IF WS-N = 0
                 MOVE "N" TO WS-MATCH
             END-IF
         WHEN WS-LEAD = "Y"
             IF WS-SUBJ(WS-VAL-LEN - WS-CL + 1:WS-CL) NOT = WS-PAT(WS-PS:WS-CL)
                 MOVE "N" TO WS-MATCH
             END-IF
         WHEN WS-TRAIL = "Y"
             IF WS-SUBJ(1:WS-CL) NOT = WS-PAT(WS-PS:WS-CL)
                 MOVE "N" TO WS-MATCH
             END-IF
         WHEN OTHER
             IF WS-CL NOT = WS-VAL-LEN
                OR WS-SUBJ(1:WS-CL) NOT = WS-PAT(WS-PS:WS-CL)
                 MOVE "N" TO WS-MATCH
             END-IF
     END-EVALUATE.

*> ---------------------------------------------------------------
*> Writing rows.
*> ---------------------------------------------------------------
 DELETE-ROWS.
     *> Collect the keys first, then delete them by key.
     PERFORM UNTIL 1 = 0
         MOVE 0 TO WS-ID-COUNT
         PERFORM START-SCAN
         PERFORM UNTIL WS-EOF = "Y" OR WS-ID-COUNT >= 4096
             PERFORM READ-NEXT
             IF WS-EOF = "N"
                 PERFORM ROW-MATCHES
                 IF WS-MATCH = "Y"
                     ADD 1 TO WS-ID-COUNT
                     MOVE TBL-ID TO WS-IDS(WS-ID-COUNT)
                 END-IF
             END-IF
         END-PERFORM
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ID-COUNT
             MOVE WS-IDS(WS-I) TO TBL-ID
             DELETE TBL-FILE
             IF WS-FS = "00"
                 ADD 1 TO DB-AFFECTED
             END-IF
         END-PERFORM
         IF WS-ID-COUNT < 4096
             EXIT PERFORM
         END-IF
     END-PERFORM.

 INSERT-ROW.
     IF DB-ID = 0
         MOVE 999999999999999999 TO TBL-ID
         START TBL-FILE KEY IS LESS THAN OR EQUAL TO TBL-ID
         MOVE 0 TO WS-MAX-ID
         IF WS-FS = "00"
             READ TBL-FILE PREVIOUS
             IF WS-FS = "00"
                 MOVE TBL-ID TO WS-MAX-ID
             END-IF
         END-IF
         COMPUTE DB-ID = WS-MAX-ID + 1
     END-IF
     MOVE DB-ID TO TBL-ID
     MOVE DB-DATA TO TBL-DATA
     WRITE TBL-REC
     EVALUATE WS-FS
         WHEN "00"
             MOVE 1 TO DB-AFFECTED
         WHEN "22"
             MOVE "N" TO DB-OK-FLAG
             MOVE DB-ID TO WS-INT
             STRING "SQLSTATE[23000]: Integrity constraint violation: "
                    "Duplicate entry for key 'PRIMARY' in ["
                    FUNCTION TRIM(DB-TABLE) "]."
                 DELIMITED BY SIZE INTO DB-MESSAGE
         WHEN OTHER
             PERFORM FILE-ERROR
     END-EVALUATE.

 UPDATE-ROW.
     MOVE DB-ID TO TBL-ID
     READ TBL-FILE KEY IS TBL-ID
     IF WS-FS NOT = "00"
         MOVE "N" TO DB-OK-FLAG
         STRING "No row with that id in [" FUNCTION TRIM(DB-TABLE) "]."
             DELIMITED BY SIZE INTO DB-MESSAGE
         EXIT PARAGRAPH
     END-IF
     MOVE DB-DATA TO TBL-DATA
     REWRITE TBL-REC
     IF WS-FS = "00"
         MOVE 1 TO DB-AFFECTED
     ELSE
         PERFORM FILE-ERROR
     END-IF.

 DELETE-ROW.
     MOVE DB-ID TO TBL-ID
     DELETE TBL-FILE
     IF WS-FS = "00"
         MOVE 1 TO DB-AFFECTED
     END-IF.

 FIND-ROW.
     MOVE DB-ID TO TBL-ID
     READ TBL-FILE KEY IS TBL-ID
     IF WS-FS = "00"
         MOVE TBL-DATA TO DB-DATA
         MOVE 1 TO DB-AFFECTED
     ELSE
         MOVE "N" TO DB-OK-FLAG
     END-IF.

 BACKFILL.
     *> Schema::table added columns. Give old rows their defaults.
     MOVE DB-TABLE-INDEX TO WS-T
     MOVE 0 TO WS-ID-COUNT
     PERFORM START-SCAN
     PERFORM UNTIL WS-EOF = "Y" OR WS-ID-COUNT >= 4096
         PERFORM READ-NEXT
         IF WS-EOF = "N"
             ADD 1 TO WS-ID-COUNT
             MOVE TBL-ID TO WS-IDS(WS-ID-COUNT)
         END-IF
     END-PERFORM
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ID-COUNT
         MOVE WS-IDS(WS-I) TO TBL-ID
         READ TBL-FILE KEY IS TBL-ID
         IF WS-FS = "00"
             CALL "Larabol::row-defaults" USING WS-T WS-FROM TBL-DATA
             REWRITE TBL-REC
             ADD 1 TO DB-AFFECTED
         END-IF
     END-PERFORM.
 END PROGRAM "Larabol::db".

*> ---------------------------------------------------------------
*> Larabol::db-lock MODE    "sh" shared, "ex" exclusive, "un" free.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::db-lock".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 01 WS-FD                PIC S9(9) COMP-5 VALUE -1.
 01 WS-PATH              PIC X(512).
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-MODE               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODE.
     EVALUATE L-MODE
         WHEN "sh"
         WHEN "ex"
             IF WS-FD < 0
                 CALL "Larabol::mkdir-p" USING APP-DB-PATH
                 MOVE SPACES TO WS-PATH
                 STRING FUNCTION TRIM(APP-DB-PATH) "/.lock" X"00"
                     DELIMITED BY SIZE INTO WS-PATH
                 *> O_RDWR | O_CREAT, mode 0644
                 CALL "open" USING BY REFERENCE WS-PATH BY VALUE 66
                      BY VALUE 420 RETURNING WS-FD
             END-IF
             IF WS-FD >= 0
                 IF L-MODE = "sh"
                     CALL "flock" USING BY VALUE WS-FD BY VALUE 1
                          RETURNING WS-RC
                 ELSE
                     CALL "flock" USING BY VALUE WS-FD BY VALUE 2
                          RETURNING WS-RC
                 END-IF
             END-IF
         WHEN "un"
             IF WS-FD >= 0
                 CALL "flock" USING BY VALUE WS-FD BY VALUE 8
                      RETURNING WS-RC
                 CALL "close" USING BY VALUE WS-FD RETURNING WS-RC
                 MOVE -1 TO WS-FD
             END-IF
     END-EVALUATE
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::db-lock".

*> ---------------------------------------------------------------
*> Larabol::decode-col TABLE-INDEX COLUMN-INDEX ID DATA
*>                     VALUE VALUE-LEN NULL-FLAG
*> Gives one column of a row as text.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::decode-col".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 01 WS-OFF               PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-INT-FIELD         PIC S9(18) SIGN LEADING SEPARATE.
 01 WS-INT-TEXT REDEFINES WS-INT-FIELD PIC X(19).
 01 WS-INT               PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-T                  PIC S9(9) COMP-5.
 01 L-C                  PIC S9(9) COMP-5.
 01 L-ID                 PIC 9(18).
 01 L-DATA               PIC X(2030).
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-VALUE-LEN          PIC S9(9) COMP-5.
 01 L-NULL               PIC X.
 PROCEDURE DIVISION USING L-T L-C L-ID L-DATA L-VALUE L-VALUE-LEN L-NULL.
     MOVE SPACES TO L-VALUE
     MOVE 0 TO L-VALUE-LEN
     MOVE "N" TO L-NULL
     MOVE SC-COL-OFFSET(L-T, L-C) TO WS-OFF
     MOVE SC-COL-LENGTH(L-T, L-C) TO WS-LEN
     IF WS-OFF = 0
         MOVE L-ID TO WS-INT
         CALL "Larabol::int-text" USING WS-INT L-VALUE L-VALUE-LEN
         GOBACK
     END-IF
     IF WS-OFF < 1 OR WS-OFF + WS-LEN - 1 > 2030
         GOBACK
     END-IF
     IF L-DATA(WS-OFF:1) = LOW-VALUE
         MOVE "Y" TO L-NULL
         GOBACK
     END-IF
     EVALUATE SC-COL-TYPE(L-T, L-C)
         WHEN "integer"
             MOVE L-DATA(WS-OFF:19) TO WS-INT-TEXT
             IF WS-INT-FIELD IS NUMERIC
                 MOVE WS-INT-FIELD TO WS-INT
             ELSE
                 MOVE 0 TO WS-INT
             END-IF
             CALL "Larabol::int-text" USING WS-INT L-VALUE L-VALUE-LEN
         WHEN "boolean"
             IF L-DATA(WS-OFF:1) = "1"
                 MOVE "1" TO L-VALUE
             ELSE
                 MOVE "0" TO L-VALUE
             END-IF
             MOVE 1 TO L-VALUE-LEN
         WHEN OTHER
             MOVE FUNCTION STORED-CHAR-LENGTH(L-DATA(WS-OFF:WS-LEN))
               TO L-VALUE-LEN
             IF L-VALUE-LEN > FUNCTION LENGTH(L-VALUE)
                 MOVE FUNCTION LENGTH(L-VALUE) TO L-VALUE-LEN
             END-IF
             IF L-VALUE-LEN > 0
                 MOVE L-DATA(WS-OFF:L-VALUE-LEN) TO L-VALUE(1:L-VALUE-LEN)
             END-IF
     END-EVALUATE
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::decode-col".

*> ---------------------------------------------------------------
*> Larabol::encode-col TABLE-INDEX COLUMN-INDEX VALUE DATA
*> Stores text in one column of a row. A blank value in a
*> nullable column is NULL, like ConvertEmptyStringsToNull.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::encode-col".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 01 WS-OFF               PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-FLAG              PIC X.
 01 WS-WORD              PIC X(8).
 01 WS-INT-FIELD         PIC S9(18) SIGN LEADING SEPARATE.
 01 WS-INT-TEXT REDEFINES WS-INT-FIELD PIC X(19).
 LINKAGE SECTION.
 01 L-T                  PIC S9(9) COMP-5.
 01 L-C                  PIC S9(9) COMP-5.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DATA               PIC X(2030).
 PROCEDURE DIVISION USING L-T L-C L-VALUE L-DATA.
     MOVE SC-COL-OFFSET(L-T, L-C) TO WS-OFF
     MOVE SC-COL-LENGTH(L-T, L-C) TO WS-LEN
     IF WS-OFF < 1 OR WS-OFF + WS-LEN - 1 > 2030
         GOBACK
     END-IF
     MOVE SPACES TO L-DATA(WS-OFF:WS-LEN)
     IF L-VALUE = SPACES AND SC-COL-NULLABLE(L-T, L-C) = "Y"
         MOVE LOW-VALUE TO L-DATA(WS-OFF:1)
         GOBACK
     END-IF
     EVALUATE SC-COL-TYPE(L-T, L-C)
         WHEN "integer"
             CALL "Larabol::is-numeric" USING L-VALUE WS-FLAG
             IF WS-FLAG = "Y"
                 COMPUTE WS-INT-FIELD = FUNCTION NUMVAL(L-VALUE)
             ELSE
                 MOVE 0 TO WS-INT-FIELD
             END-IF
             MOVE WS-INT-TEXT TO L-DATA(WS-OFF:19)
         WHEN "boolean"
             MOVE FUNCTION LOWER-CASE(FUNCTION TRIM(L-VALUE)) TO WS-WORD
             IF WS-WORD = "1" OR WS-WORD = "true" OR WS-WORD = "on"
                OR WS-WORD = "yes"
                 MOVE "1" TO L-DATA(WS-OFF:1)
             ELSE
                 MOVE "0" TO L-DATA(WS-OFF:1)
             END-IF
         WHEN OTHER
             MOVE L-VALUE TO L-DATA(WS-OFF:WS-LEN)
     END-EVALUATE
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::encode-col".

*> ---------------------------------------------------------------
*> Larabol::row-defaults TABLE-INDEX FROM-COLUMN DATA
*> Gives columns FROM-COLUMN and later their default values.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::row-defaults".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 01 WS-C                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-T                  PIC S9(9) COMP-5.
 01 L-FROM               PIC S9(9) COMP-5.
 01 L-DATA               PIC X(2030).
 PROCEDURE DIVISION USING L-T L-FROM L-DATA.
     IF L-FROM = 1
         MOVE SPACES TO L-DATA
     END-IF
     PERFORM VARYING WS-C FROM L-FROM BY 1 UNTIL WS-C > SC-COL-COUNT(L-T)
         IF SC-COL-OFFSET(L-T, WS-C) > 0
             CALL "Larabol::encode-col" USING L-T WS-C
                  SC-COL-DEFAULT(L-T, WS-C) L-DATA
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::row-defaults".
