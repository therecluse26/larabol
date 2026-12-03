*> ===============================================================
*> Larabol Schema builder.
*>
*> A migration describes a table like this:
*>
*>   CALL "Schema::create" USING "entries"
*>       CALL "$table->id"
*>       CALL "$table->string" USING "name" "100"
*>       CALL "$table->text" USING "message"
*>       CALL "$table->string" USING "website"
*>       CALL "$column->nullable"
*>       CALL "$table->timestamps"
*>   CALL "Schema::end-create"
*>
*> COBOL has no closures, so the blueprint ends with END-CREATE,
*> the same way IF ends with END-IF.
*>
*> The schema registry lives in <database.path>/schema.txt. Each
*> line is one column: table|column|type|length|offset|nullable|
*> default. Each migration also writes a copybook for its table to
*> database/schema/<table>.cpy, so COBOL code can use a typed
*> record layout.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::schema-load    Reads schema.txt once per process.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::schema-load".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-schema.cpy".
 01 WS-PATH              PIC X(512).
 01 WS-LINE              PIC X(1024).
 01 WS-F-TABLE           PIC X(32).
 01 WS-F-COL             PIC X(32).
 01 WS-F-TYPE            PIC X(12).
 01 WS-F-LENGTH          PIC X(8).
 01 WS-F-OFFSET          PIC X(8).
 01 WS-F-NULLABLE        PIC X.
 01 WS-F-DEFAULT         PIC X(64).
 01 WS-T                 PIC S9(4) COMP-5.
 01 WS-C                 PIC S9(4) COMP-5.
 01 WS-END               PIC S9(4) COMP-5.
 PROCEDURE DIVISION.
     IF SC-LOADED
         MOVE 0 TO RETURN-CODE
         GOBACK
     END-IF
     INITIALIZE LB-SCHEMA
     SET SC-LOADED TO TRUE
     MOVE SPACES TO WS-PATH
     STRING FUNCTION TRIM(APP-DB-PATH) "/schema.txt"
         DELIMITED BY SIZE INTO WS-PATH
     CALL "Larabol::text-reader" USING "open" WS-PATH
     IF RETURN-CODE NOT = 0
         MOVE 0 TO RETURN-CODE
         GOBACK
     END-IF
     PERFORM UNTIL 1 = 0
         MOVE SPACES TO WS-LINE
         CALL "Larabol::text-reader" USING "line" WS-LINE
         IF RETURN-CODE NOT = 0
             EXIT PERFORM
         END-IF
         IF WS-LINE NOT = SPACES AND WS-LINE(1:1) NOT = "#"
             PERFORM ADD-LINE
         END-IF
     END-PERFORM
     CALL "Larabol::text-reader" USING "close"
     MOVE 0 TO RETURN-CODE
     GOBACK.

 ADD-LINE.
     MOVE SPACES TO WS-F-TABLE WS-F-COL WS-F-TYPE WS-F-LENGTH
                    WS-F-OFFSET WS-F-NULLABLE WS-F-DEFAULT
     UNSTRING WS-LINE DELIMITED BY "|"
         INTO WS-F-TABLE WS-F-COL WS-F-TYPE WS-F-LENGTH WS-F-OFFSET
              WS-F-NULLABLE WS-F-DEFAULT
     END-UNSTRING
     PERFORM VARYING WS-T FROM 1 BY 1 UNTIL WS-T > SC-TABLE-COUNT
         IF SC-TABLE-NAME(WS-T) = WS-F-TABLE
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF WS-T > SC-TABLE-COUNT
         IF SC-TABLE-COUNT >= 32
             EXIT PARAGRAPH
         END-IF
         ADD 1 TO SC-TABLE-COUNT
         MOVE SC-TABLE-COUNT TO WS-T
         MOVE WS-F-TABLE TO SC-TABLE-NAME(WS-T)
         MOVE 0 TO SC-COL-COUNT(WS-T) SC-ROW-WIDTH(WS-T)
     END-IF
     IF SC-COL-COUNT(WS-T) >= 32
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO SC-COL-COUNT(WS-T)
     MOVE SC-COL-COUNT(WS-T) TO WS-C
     MOVE WS-F-COL TO SC-COL-NAME(WS-T, WS-C)
     MOVE WS-F-TYPE TO SC-COL-TYPE(WS-T, WS-C)
     COMPUTE SC-COL-LENGTH(WS-T, WS-C) = FUNCTION NUMVAL(WS-F-LENGTH)
     COMPUTE SC-COL-OFFSET(WS-T, WS-C) = FUNCTION NUMVAL(WS-F-OFFSET)
     MOVE WS-F-NULLABLE TO SC-COL-NULLABLE(WS-T, WS-C)
     MOVE WS-F-DEFAULT TO SC-COL-DEFAULT(WS-T, WS-C)
     IF SC-COL-OFFSET(WS-T, WS-C) > 0
         COMPUTE WS-END = SC-COL-OFFSET(WS-T, WS-C)
                        + SC-COL-LENGTH(WS-T, WS-C) - 1
         IF WS-END > SC-ROW-WIDTH(WS-T)
             MOVE WS-END TO SC-ROW-WIDTH(WS-T)
         END-IF
     END-IF.
 END PROGRAM "Larabol::schema-load".

*> ---------------------------------------------------------------
*> Larabol::schema-save    Writes the registry back to schema.txt.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::schema-save".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-schema.cpy".
 01 WS-PATH              PIC X(512).
 01 WS-LINE              PIC X(1024).
 01 WS-T                 PIC S9(4) COMP-5.
 01 WS-C                 PIC S9(4) COMP-5.
 01 WS-NUM               PIC Z(4)9.
 01 WS-NUM2              PIC Z(4)9.
 PROCEDURE DIVISION.
     CALL "Larabol::mkdir-p" USING APP-DB-PATH
     MOVE SPACES TO WS-PATH
     STRING FUNCTION TRIM(APP-DB-PATH) "/schema.txt"
         DELIMITED BY SIZE INTO WS-PATH
     CALL "Larabol::text-writer" USING "open" WS-PATH
     CALL "Larabol::text-writer" USING "line"
         "# Larabol schema registry. ./artisan migrate keeps it."
     CALL "Larabol::text-writer" USING "line"
         "# table|column|type|length|offset|nullable|default"
     PERFORM VARYING WS-T FROM 1 BY 1 UNTIL WS-T > SC-TABLE-COUNT
         PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > SC-COL-COUNT(WS-T)
             MOVE SC-COL-LENGTH(WS-T, WS-C) TO WS-NUM
             MOVE SC-COL-OFFSET(WS-T, WS-C) TO WS-NUM2
             MOVE SPACES TO WS-LINE
             STRING FUNCTION TRIM(SC-TABLE-NAME(WS-T)) "|"
                    FUNCTION TRIM(SC-COL-NAME(WS-T, WS-C)) "|"
                    FUNCTION TRIM(SC-COL-TYPE(WS-T, WS-C)) "|"
                    FUNCTION TRIM(WS-NUM) "|"
                    FUNCTION TRIM(WS-NUM2) "|"
                    SC-COL-NULLABLE(WS-T, WS-C) "|"
                    FUNCTION TRIM(SC-COL-DEFAULT(WS-T, WS-C))
                 DELIMITED BY SIZE INTO WS-LINE
             CALL "Larabol::text-writer" USING "line" WS-LINE
         END-PERFORM
     END-PERFORM
     CALL "Larabol::text-writer" USING "close"
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::schema-save".

*> ---------------------------------------------------------------
*> Larabol::schema-find TABLE INDEX    INDEX is 0 when not found.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::schema-find".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 01 WS-NAME              PIC X(32).
 01 WS-T                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-INDEX              PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-TABLE L-INDEX.
     CALL "Larabol::schema-load"
     MOVE L-TABLE TO WS-NAME
     MOVE 0 TO L-INDEX
     PERFORM VARYING WS-T FROM 1 BY 1 UNTIL WS-T > SC-TABLE-COUNT
         IF SC-TABLE-NAME(WS-T) = WS-NAME AND WS-NAME NOT = SPACES
             MOVE WS-T TO L-INDEX
             EXIT PERFORM
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::schema-find".

*> ---------------------------------------------------------------
*> Larabol::schema-col TABLE-INDEX COLUMN COLUMN-INDEX
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::schema-col".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 01 WS-NAME              PIC X(32).
 01 WS-C                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE-INDEX        PIC S9(9) COMP-5.
 01 L-COLUMN             PIC X ANY LENGTH.
 01 L-INDEX              PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-TABLE-INDEX L-COLUMN L-INDEX.
     MOVE 0 TO L-INDEX
     MOVE FUNCTION TRIM(L-COLUMN) TO WS-NAME
     IF L-TABLE-INDEX >= 1 AND L-TABLE-INDEX <= SC-TABLE-COUNT
         PERFORM VARYING WS-C FROM 1 BY 1
                 UNTIL WS-C > SC-COL-COUNT(L-TABLE-INDEX)
             IF SC-COL-NAME(L-TABLE-INDEX, WS-C) = WS-NAME
                 MOVE WS-C TO L-INDEX
                 EXIT PERFORM
             END-IF
         END-PERFORM
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::schema-col".

*> ---------------------------------------------------------------
*> Larabol::schema-forget    The database path changed. Reload.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::schema-forget".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-schema.cpy".
 PROCEDURE DIVISION.
     INITIALIZE LB-SCHEMA
     GOBACK.
 END PROGRAM "Larabol::schema-forget".

*> ===============================================================
*> The Schema facade.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::create".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE.
     MOVE SPACES TO BP-TABLE
     MOVE FUNCTION TRIM(L-TABLE) TO BP-TABLE
     MOVE "create" TO BP-MODE
     MOVE 0 TO BP-COL-COUNT
     MOVE 1 TO BP-FIRST-NEW
     SET BP-ACTIVE TO TRUE
     GOBACK.
 END PROGRAM "Schema::create".

*> ---------------------------------------------------------------
*> Schema::table TABLE    Adds columns to a table that exists.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::table".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 COPY "lb-schema.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE.
     MOVE SPACES TO BP-TABLE
     MOVE FUNCTION TRIM(L-TABLE) TO BP-TABLE
     MOVE "table" TO BP-MODE
     MOVE 0 TO BP-COL-COUNT
     SET BP-ACTIVE TO TRUE
     CALL "Larabol::schema-find" USING BP-TABLE WS-T
     IF WS-T = 0
         MOVE SPACES TO BP-ERROR
         STRING "Table [" FUNCTION TRIM(BP-TABLE) "] does not exist."
             DELIMITED BY SIZE INTO BP-ERROR
         MOVE 1 TO BP-FIRST-NEW
         GOBACK
     END-IF
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > SC-COL-COUNT(WS-T)
         ADD 1 TO BP-COL-COUNT
         MOVE SC-COL-NAME(WS-T, WS-C) TO BP-COL-NAME(BP-COL-COUNT)
         MOVE SC-COL-TYPE(WS-T, WS-C) TO BP-COL-TYPE(BP-COL-COUNT)
         MOVE SC-COL-LENGTH(WS-T, WS-C) TO BP-COL-LENGTH(BP-COL-COUNT)
         MOVE SC-COL-NULLABLE(WS-T, WS-C) TO BP-COL-NULLABLE(BP-COL-COUNT)
         MOVE SC-COL-DEFAULT(WS-T, WS-C) TO BP-COL-DEFAULT(BP-COL-COUNT)
     END-PERFORM
     COMPUTE BP-FIRST-NEW = BP-COL-COUNT + 1
     GOBACK.
 END PROGRAM "Schema::table".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::end-create".
 PROCEDURE DIVISION.
     CALL "Larabol::blueprint-commit"
     GOBACK.
 END PROGRAM "Schema::end-create".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::end-table".
 PROCEDURE DIVISION.
     CALL "Larabol::blueprint-commit"
     GOBACK.
 END PROGRAM "Schema::end-table".

*> ---------------------------------------------------------------
*> Larabol::blueprint-commit    Stores the finished blueprint.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::blueprint-commit".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-db.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(4) COMP-5.
 01 WS-HAS-ID            PIC X.
 01 WS-OFFSET            PIC S9(4) COMP-5.
 01 WS-FROM              PIC S9(9) COMP-5.
 01 WS-WIDTH-TEXT        PIC Z(4)9.
 PROCEDURE DIVISION.
     IF NOT BP-ACTIVE
         MOVE "END-CREATE without Schema::create." TO BP-ERROR
         GOBACK
     END-IF
     MOVE "N" TO BP-ACTIVE-FLAG
     IF BP-ERROR NOT = SPACES
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING BP-TABLE WS-T
     IF BP-MODE = "create"
         IF WS-T > 0
             STRING "Table [" FUNCTION TRIM(BP-TABLE) "] already exists."
                 DELIMITED BY SIZE INTO BP-ERROR
             GOBACK
         END-IF
         IF SC-TABLE-COUNT >= 32
             MOVE "A database can have 32 tables at most." TO BP-ERROR
             GOBACK
         END-IF
         PERFORM ENSURE-ID
     ELSE
         IF WS-T = 0
             GOBACK
         END-IF
     END-IF
     *> Lay out the row. The id is the record key (offset 0).
     MOVE 1 TO WS-OFFSET
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > BP-COL-COUNT
         IF BP-COL-TYPE(WS-C) NOT = "id"
             ADD BP-COL-LENGTH(WS-C) TO WS-OFFSET
         END-IF
     END-PERFORM
     IF WS-OFFSET - 1 > 2030
         COMPUTE WS-WIDTH-TEXT = WS-OFFSET - 1
         STRING "The [" FUNCTION TRIM(BP-TABLE) "] row needs "
                FUNCTION TRIM(WS-WIDTH-TEXT)
                " bytes. A row has 2030 bytes. Use shorter strings."
             DELIMITED BY SIZE INTO BP-ERROR
         GOBACK
     END-IF
     IF WS-T = 0
         ADD 1 TO SC-TABLE-COUNT
         MOVE SC-TABLE-COUNT TO WS-T
     END-IF
     MOVE BP-TABLE TO SC-TABLE-NAME(WS-T)
     MOVE BP-COL-COUNT TO SC-COL-COUNT(WS-T)
     MOVE 1 TO WS-OFFSET
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > BP-COL-COUNT
         MOVE BP-COL-NAME(WS-C) TO SC-COL-NAME(WS-T, WS-C)
         MOVE BP-COL-TYPE(WS-C) TO SC-COL-TYPE(WS-T, WS-C)
         MOVE BP-COL-LENGTH(WS-C) TO SC-COL-LENGTH(WS-T, WS-C)
         MOVE BP-COL-NULLABLE(WS-C) TO SC-COL-NULLABLE(WS-T, WS-C)
         MOVE BP-COL-DEFAULT(WS-C) TO SC-COL-DEFAULT(WS-T, WS-C)
         IF BP-COL-TYPE(WS-C) = "id"
             MOVE 0 TO SC-COL-OFFSET(WS-T, WS-C)
         ELSE
             MOVE WS-OFFSET TO SC-COL-OFFSET(WS-T, WS-C)
             ADD BP-COL-LENGTH(WS-C) TO WS-OFFSET
         END-IF
     END-PERFORM
     COMPUTE SC-ROW-WIDTH(WS-T) = WS-OFFSET - 1
     CALL "Larabol::schema-save"
     MOVE BP-TABLE TO DB-TABLE
     MOVE WS-T TO DB-TABLE-INDEX
     IF BP-MODE = "create"
         CALL "Larabol::db" USING "create-file"
     ELSE
         IF BP-FIRST-NEW <= BP-COL-COUNT
             MOVE BP-FIRST-NEW TO WS-FROM
             CALL "Larabol::db" USING "backfill" WS-FROM
         END-IF
     END-IF
     IF NOT DB-OK
         MOVE DB-MESSAGE TO BP-ERROR
         GOBACK
     END-IF
     CALL "Larabol::write-copybook" USING WS-T
     GOBACK.

 ENSURE-ID.
     MOVE "N" TO WS-HAS-ID
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > BP-COL-COUNT
         IF BP-COL-TYPE(WS-C) = "id"
             MOVE "Y" TO WS-HAS-ID
         END-IF
     END-PERFORM
     IF WS-HAS-ID = "N" AND BP-COL-COUNT < 32
         *> Every table needs a key. Add one in front.
         PERFORM VARYING WS-C FROM BP-COL-COUNT BY -1 UNTIL WS-C < 1
             MOVE BP-COL(WS-C) TO BP-COL(WS-C + 1)
         END-PERFORM
         ADD 1 TO BP-COL-COUNT
         MOVE "id" TO BP-COL-NAME(1)
         MOVE "id" TO BP-COL-TYPE(1)
         MOVE 18 TO BP-COL-LENGTH(1)
         MOVE "N" TO BP-COL-NULLABLE(1)
         MOVE SPACES TO BP-COL-DEFAULT(1)
     END-IF.
 END PROGRAM "Larabol::blueprint-commit".

*> ---------------------------------------------------------------
*> Schema::drop TABLE and Schema::dropIfExists TABLE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::drop".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-db.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-IF-EXISTS          PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE OPTIONAL L-IF-EXISTS.
     CALL "Larabol::schema-find" USING L-TABLE WS-T
     IF WS-T = 0
         IF NUMBER-OF-CALL-PARAMETERS < 2
             MOVE SPACES TO BP-ERROR
             STRING "Table [" FUNCTION TRIM(L-TABLE) "] does not exist."
                 DELIMITED BY SIZE INTO BP-ERROR
         END-IF
         *> The file can exist without a registry entry. Remove it.
         MOVE SPACES TO DB-TABLE
         MOVE FUNCTION TRIM(L-TABLE) TO DB-TABLE
         CALL "Larabol::db" USING "drop-file"
         GOBACK
     END-IF
     MOVE SC-TABLE-NAME(WS-T) TO DB-TABLE
     CALL "Larabol::db" USING "drop-file"
     PERFORM VARYING WS-I FROM WS-T BY 1 UNTIL WS-I >= SC-TABLE-COUNT
         MOVE SC-TABLE(WS-I + 1) TO SC-TABLE(WS-I)
     END-PERFORM
     INITIALIZE SC-TABLE(SC-TABLE-COUNT)
     SUBTRACT 1 FROM SC-TABLE-COUNT
     CALL "Larabol::schema-save"
     GOBACK.
 END PROGRAM "Schema::drop".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::dropIfExists".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE.
     CALL "Schema::drop" USING L-TABLE "if-exists"
     GOBACK.
 END PROGRAM "Schema::dropIfExists".

*> ---------------------------------------------------------------
*> Schema::hasTable TABLE    Sets FOUND or NOT-FOUND.
*> Schema::hasColumn TABLE COLUMN
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::hasTable".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE.
     CALL "Larabol::schema-find" USING L-TABLE WS-T
     IF WS-T > 0
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Schema::hasTable".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Schema::hasColumn".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-COLUMN             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE L-COLUMN.
     CALL "Larabol::schema-find" USING L-TABLE WS-T
     MOVE 0 TO WS-C
     IF WS-T > 0
         CALL "Larabol::schema-col" USING WS-T L-COLUMN WS-C
     END-IF
     IF WS-C > 0
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Schema::hasColumn".

*> ===============================================================
*> The blueprint: $table->id, $table->string, and the rest.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::blueprint-add NAME TYPE LENGTH
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::blueprint-add".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 01 WS-NAME              PIC X(32).
 01 WS-C                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-TYPE               PIC X ANY LENGTH.
 01 L-LENGTH             PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-NAME L-TYPE L-LENGTH.
     IF NOT BP-ACTIVE
         MOVE "A $table-> call must come after Schema::create or Schema::table."
           TO BP-ERROR
         GOBACK
     END-IF
     MOVE FUNCTION TRIM(L-NAME) TO WS-NAME
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > BP-COL-COUNT
         IF BP-COL-NAME(WS-C) = WS-NAME
             MOVE SPACES TO BP-ERROR
             STRING "Column [" FUNCTION TRIM(WS-NAME) "] already exists in ["
                    FUNCTION TRIM(BP-TABLE) "]."
                 DELIMITED BY SIZE INTO BP-ERROR
             GOBACK
         END-IF
     END-PERFORM
     IF BP-COL-COUNT >= 32
         MOVE "A table can have 32 columns at most." TO BP-ERROR
         GOBACK
     END-IF
     IF L-LENGTH < 1 OR L-LENGTH > 2030
         MOVE SPACES TO BP-ERROR
         STRING "Column [" FUNCTION TRIM(WS-NAME)
                "] needs a length from 1 to 2030."
             DELIMITED BY SIZE INTO BP-ERROR
         GOBACK
     END-IF
     ADD 1 TO BP-COL-COUNT
     MOVE WS-NAME TO BP-COL-NAME(BP-COL-COUNT)
     MOVE L-TYPE TO BP-COL-TYPE(BP-COL-COUNT)
     MOVE L-LENGTH TO BP-COL-LENGTH(BP-COL-COUNT)
     MOVE "N" TO BP-COL-NULLABLE(BP-COL-COUNT)
     MOVE SPACES TO BP-COL-DEFAULT(BP-COL-COUNT)
     GOBACK.
 END PROGRAM "Larabol::blueprint-add".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->id".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5 VALUE 18.
 PROCEDURE DIVISION.
     CALL "Larabol::blueprint-add" USING "id" "id" WS-LEN
     GOBACK.
 END PROGRAM "$table->id".

*> $table->string NAME [LENGTH]    The length is 255 by default.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->string".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-LENGTH             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME OPTIONAL L-LENGTH.
     MOVE 255 TO WS-LEN
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         COMPUTE WS-LEN = FUNCTION NUMVAL(L-LENGTH)
     END-IF
     CALL "Larabol::blueprint-add" USING L-NAME "string" WS-LEN
     GOBACK.
 END PROGRAM "$table->string".

*> $table->text NAME [LENGTH]    1000 bytes by default.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->text".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-LENGTH             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME OPTIONAL L-LENGTH.
     MOVE 1000 TO WS-LEN
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         COMPUTE WS-LEN = FUNCTION NUMVAL(L-LENGTH)
     END-IF
     CALL "Larabol::blueprint-add" USING L-NAME "text" WS-LEN
     GOBACK.
 END PROGRAM "$table->text".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->integer".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5 VALUE 19.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Larabol::blueprint-add" USING L-NAME "integer" WS-LEN
     GOBACK.
 END PROGRAM "$table->integer".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->bigInteger".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "$table->integer" USING L-NAME
     GOBACK.
 END PROGRAM "$table->bigInteger".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->foreignId".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "$table->integer" USING L-NAME
     GOBACK.
 END PROGRAM "$table->foreignId".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->boolean".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5 VALUE 1.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Larabol::blueprint-add" USING L-NAME "boolean" WS-LEN
     GOBACK.
 END PROGRAM "$table->boolean".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->timestamp".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5 VALUE 19.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Larabol::blueprint-add" USING L-NAME "timestamp" WS-LEN
     GOBACK.
 END PROGRAM "$table->timestamp".

*> $table->timestamps    created_at and updated_at, both nullable.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$table->timestamps".
 PROCEDURE DIVISION.
     CALL "$table->timestamp" USING "created_at"
     CALL "$column->nullable"
     CALL "$table->timestamp" USING "updated_at"
     CALL "$column->nullable"
     GOBACK.
 END PROGRAM "$table->timestamps".

*> $column->nullable    The last column can hold NULL.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$column->nullable".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 PROCEDURE DIVISION.
     IF BP-ACTIVE AND BP-COL-COUNT > 0
         MOVE "Y" TO BP-COL-NULLABLE(BP-COL-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "$column->nullable".

*> $column->default VALUE    The value of the last column in a new row.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "$column->default".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blueprint.cpy".
 LINKAGE SECTION.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-VALUE.
     IF BP-ACTIVE AND BP-COL-COUNT > 0
         MOVE L-VALUE TO BP-COL-DEFAULT(BP-COL-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "$column->default".

*> ---------------------------------------------------------------
*> Larabol::write-copybook TABLE-INDEX
*> Writes database/schema/<table>.cpy. The file changes only when
*> the table changes, so make does not rebuild without a reason.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::write-copybook".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-schema.cpy".
 01 WS-PATH              PIC X(512).
 01 WS-PREFIX            PIC X(32).
 01 WS-FIELD             PIC X(64).
 01 WS-PIC               PIC X(48).
 01 WS-LINE              PIC X(128).
 01 WS-NUM               PIC Z(4)9.
 01 WS-C                 PIC S9(4) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-USED              PIC S9(4) COMP-5.
 01 WS-NEW               PIC X(16384).
 01 WS-NEW-LEN           PIC S9(9) COMP-5.
 01 WS-OLD               PIC X(16384).
 01 WS-OLD-LEN           PIC S9(9) COMP-5.
 01 WS-LINE-LEN          PIC S9(9) COMP-5.
 01 WS-LINES-AREA.
    05 WS-LINES OCCURS 48 PIC X(128).
 01 WS-LINE-COUNT        PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-T                  PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-T.
     IF APP-RUNNING-TESTS
         GOBACK
     END-IF
     MOVE FUNCTION UPPER-CASE(SC-TABLE-NAME(L-T)) TO WS-PREFIX
     INSPECT WS-PREFIX REPLACING ALL "_" BY "-"
     MOVE 0 TO WS-LINE-COUNT
     MOVE "*> ---------------------------------------------------------------"
       TO WS-LINE
     PERFORM ADD-LINE
     MOVE SPACES TO WS-LINE
     STRING "*> The " FUNCTION TRIM(SC-TABLE-NAME(L-T)) " table. ./artisan migrate"
            " wrote this copybook." DELIMITED BY SIZE INTO WS-LINE
     PERFORM ADD-LINE
     MOVE "*> Do not edit it. Change the table with a new migration." TO WS-LINE
     PERFORM ADD-LINE
     MOVE "*>" TO WS-LINE
     PERFORM ADD-LINE
     MOVE SPACES TO WS-LINE
     STRING "*>   COPY """ FUNCTION TRIM(SC-TABLE-NAME(L-T)) ".cpy""."
         DELIMITED BY SIZE INTO WS-LINE
     PERFORM ADD-LINE
     MOVE SPACES TO WS-LINE
     STRING "*>   CALL ""Model::row"" USING ""slot"" " FUNCTION TRIM(WS-PREFIX)
            "-ROW" DELIMITED BY SIZE INTO WS-LINE
     PERFORM ADD-LINE
     MOVE "*> A NULL column starts with LOW-VALUE." TO WS-LINE
     PERFORM ADD-LINE
     MOVE "*> ---------------------------------------------------------------"
       TO WS-LINE
     PERFORM ADD-LINE
     MOVE SPACES TO WS-LINE
     STRING " 01 " FUNCTION TRIM(WS-PREFIX) "-ROW." DELIMITED BY SIZE INTO WS-LINE
     PERFORM ADD-LINE
     MOVE 0 TO WS-USED
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > SC-COL-COUNT(L-T)
         IF SC-COL-OFFSET(L-T, WS-C) = 0
             MOVE SPACES TO WS-FIELD
             STRING FUNCTION TRIM(WS-PREFIX) "-ID" DELIMITED BY SIZE INTO WS-FIELD
             MOVE "PIC 9(18)." TO WS-PIC
             MOVE SPACES TO WS-LINE
             STRING "    05 " WS-FIELD(1:36) WS-PIC DELIMITED BY SIZE INTO WS-LINE
             PERFORM ADD-LINE
             MOVE SPACES TO WS-LINE
             STRING "    05 " FUNCTION TRIM(WS-PREFIX) "-DATA."
                 DELIMITED BY SIZE INTO WS-LINE
             PERFORM ADD-LINE
         END-IF
     END-PERFORM
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > SC-COL-COUNT(L-T)
         IF SC-COL-OFFSET(L-T, WS-C) > 0
             PERFORM COLUMN-LINE
         END-IF
     END-PERFORM
     IF WS-USED < 2030
         COMPUTE WS-NUM = 2030 - WS-USED
         MOVE SPACES TO WS-LINE
         STRING "       10 FILLER                           PIC X("
                FUNCTION TRIM(WS-NUM) ")." DELIMITED BY SIZE INTO WS-LINE
         PERFORM ADD-LINE
     END-IF
     *> Build the file text and compare it with the file on disk.
     MOVE SPACES TO WS-NEW
     MOVE 0 TO WS-NEW-LEN
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LINE-COUNT
         MOVE FUNCTION STORED-CHAR-LENGTH(WS-LINES(WS-I)) TO WS-LINE-LEN
         IF WS-LINE-LEN > 0
             MOVE WS-LINES(WS-I)(1:WS-LINE-LEN)
               TO WS-NEW(WS-NEW-LEN + 1:WS-LINE-LEN)
             ADD WS-LINE-LEN TO WS-NEW-LEN
         END-IF
         ADD 1 TO WS-NEW-LEN
         MOVE X"0A" TO WS-NEW(WS-NEW-LEN:1)
     END-PERFORM
     MOVE SPACES TO WS-PATH
     STRING "database/schema/" FUNCTION TRIM(SC-TABLE-NAME(L-T)) ".cpy"
         DELIMITED BY SIZE INTO WS-PATH
     CALL "Larabol::read-file" USING WS-PATH WS-OLD WS-OLD-LEN
     IF RETURN-CODE = 0 AND WS-OLD-LEN = WS-NEW-LEN
         IF WS-OLD(1:WS-OLD-LEN) = WS-NEW(1:WS-NEW-LEN)
             MOVE 0 TO RETURN-CODE
             GOBACK
         END-IF
     END-IF
     CALL "Larabol::mkdir-p" USING "database/schema"
     CALL "Larabol::text-writer" USING "open" WS-PATH
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LINE-COUNT
         CALL "Larabol::text-writer" USING "line" WS-LINES(WS-I)
     END-PERFORM
     CALL "Larabol::text-writer" USING "close"
     MOVE 0 TO RETURN-CODE
     GOBACK.

 COLUMN-LINE.
     MOVE SPACES TO WS-FIELD
     MOVE FUNCTION UPPER-CASE(SC-COL-NAME(L-T, WS-C)) TO WS-FIELD
     INSPECT WS-FIELD REPLACING ALL "_" BY "-"
     MOVE SPACES TO WS-LINE
     STRING FUNCTION TRIM(WS-PREFIX) "-" FUNCTION TRIM(WS-FIELD)
         DELIMITED BY SIZE INTO WS-LINE
     MOVE WS-LINE TO WS-FIELD
     MOVE SPACES TO WS-PIC
     EVALUATE SC-COL-TYPE(L-T, WS-C)
         WHEN "integer"
             MOVE "PIC S9(18) SIGN LEADING SEPARATE." TO WS-PIC
         WHEN OTHER
             MOVE SC-COL-LENGTH(L-T, WS-C) TO WS-NUM
             STRING "PIC X(" FUNCTION TRIM(WS-NUM) ")."
                 DELIMITED BY SIZE INTO WS-PIC
     END-EVALUATE
     MOVE SPACES TO WS-LINE
     STRING "       10 " WS-FIELD(1:33) WS-PIC DELIMITED BY SIZE INTO WS-LINE
     PERFORM ADD-LINE
     IF SC-COL-TYPE(L-T, WS-C) = "boolean"
         MOVE SPACES TO WS-LINE
         STRING "          88 " FUNCTION TRIM(WS-FIELD) "-YES VALUE ""1""."
             DELIMITED BY SIZE INTO WS-LINE
         PERFORM ADD-LINE
     END-IF
     ADD SC-COL-LENGTH(L-T, WS-C) TO WS-USED.

 ADD-LINE.
     IF WS-LINE-COUNT < 48
         ADD 1 TO WS-LINE-COUNT
         MOVE WS-LINE TO WS-LINES(WS-LINE-COUNT)
     END-IF
     MOVE SPACES TO WS-LINE.
 END PROGRAM "Larabol::write-copybook".
