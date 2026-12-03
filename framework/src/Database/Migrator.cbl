*> ===============================================================
*> Larabol migrations and seeders.
*>
*> A migration is a COBOL source file in database/migrations. Its
*> file name is the migration name, so the files sort by date. Its
*> program gets "up" or "down":
*>
*>   PROCEDURE DIVISION USING L-DIRECTION.
*>       IF L-DIRECTION = "up"
*>           CALL "Schema::create" USING "entries"
*>               CALL "$table->id"
*>               CALL "$table->string" USING "name"
*>               CALL "$table->timestamps"
*>           CALL "Schema::end-create"
*>       ELSE
*>           CALL "Schema::dropIfExists" USING "entries"
*>       END-IF
*>       GOBACK.
*>
*> The migrations table is a text file: <database path>/migrations.txt.
*> Each line is "batch|migration name".
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::migrator OPERATION [QUIET]
*> OPERATION: migrate, rollback, reset, refresh, fresh, status.
*> QUIET "Y" turns off the console output (for tests).
*> RETURN-CODE is 1 when a migration failed.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::migrator".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-blueprint.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-response.cpy".
 COPY "lb-dirlist.cpy".
 COPY "prelude.cpy".
 01 WS-OP                PIC X(16).
 01 WS-QUIET             PIC X.
 01 WS-ALL               PIC X.
 01 MG-FILE-COUNT        PIC S9(4) COMP-5.
 01 MG-FILES.
    05 MG-FILE-NAME      PIC X(128) OCCURS 256.
 01 LG-COUNT             PIC S9(4) COMP-5.
 01 LG-ENTRIES.
    05 LG-ENTRY OCCURS 256.
       10 LG-BATCH       PIC 9(6).
       10 LG-NAME        PIC X(128).
 01 WS-MAX-BATCH         PIC 9(6).
 01 WS-BATCH             PIC 9(6).
 01 WS-NEW-BATCH         PIC 9(6).
 01 WS-BATCH-EDIT        PIC Z(5)9.
 01 WS-LEDGER-PATH       PIC X(512).
 01 WS-LEDGER-EXISTS     PIC X.
 01 WS-LINE              PIC X(256).
 01 WS-BATCH-TEXT        PIC X(16).
 01 WS-NAME              PIC X(128).
 01 WS-PATH              PIC X(512).
 01 WS-PROGRAM           PIC X(31).
 01 WS-DIRECTION         PIC X(4).
 01 WS-T0                PIC S9(18) COMP-5.
 01 WS-T1                PIC S9(18) COMP-5.
 01 WS-ELAPSED           PIC S9(18) COMP-5.
 01 WS-MS                PIC X(32).
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-J                 PIC S9(4) COMP-5.
 01 WS-K                 PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-RAN               PIC X.
 01 WS-FAILED            PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-PENDING           PIC S9(4) COMP-5.
 01 WS-WORK              PIC S9(4) COMP-5.
 01 WS-TABLE             PIC X(32).
 01 WS-DETAIL            PIC X(16).
 LINKAGE SECTION.
 01 L-OP                 PIC X ANY LENGTH.
 01 L-QUIET              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-OP OPTIONAL L-QUIET.
     MOVE L-OP TO WS-OP
     MOVE "N" TO WS-QUIET
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         MOVE L-QUIET TO WS-QUIET
     END-IF
     MOVE "N" TO WS-FAILED
     MOVE SPACES TO WS-LEDGER-PATH
     STRING FUNCTION TRIM(APP-DB-PATH) "/migrations.txt"
         DELIMITED BY SIZE INTO WS-LEDGER-PATH
     EVALUATE WS-OP
         WHEN "migrate"
             PERFORM MIGRATE
         WHEN "rollback"
             MOVE "N" TO WS-ALL
             PERFORM ROLL-BACK
         WHEN "reset"
             MOVE "Y" TO WS-ALL
             PERFORM ROLL-BACK
         WHEN "refresh"
             MOVE "Y" TO WS-ALL
             PERFORM ROLL-BACK
             IF WS-FAILED = "N"
                 PERFORM MIGRATE
             END-IF
         WHEN "fresh"
             PERFORM DROP-ALL-TABLES
             PERFORM MIGRATE
         WHEN "status"
             PERFORM SHOW-STATUS
     END-EVALUATE
     IF WS-FAILED = "Y"
         MOVE 1 TO RETURN-CODE
     ELSE
         MOVE 0 TO RETURN-CODE
     END-IF
     GOBACK.

 MIGRATE.
     PERFORM LOAD-FILES
     PERFORM LOAD-LEDGER
     IF WS-LEDGER-EXISTS = "N"
         IF WS-QUIET = "N"
             CALL "Console::info" USING "Preparing database."
         END-IF
         CALL "Larabol::microtime" USING WS-T0
         PERFORM SAVE-LEDGER
         CALL "Larabol::microtime" USING WS-T1
         IF WS-QUIET = "N"
             PERFORM SHOW-ELAPSED
             CALL "Console::task" USING "Creating migration table" WS-MS "DONE"
         END-IF
     END-IF
     MOVE 0 TO WS-PENDING
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > MG-FILE-COUNT
         PERFORM CHECK-RAN
         IF WS-RAN = "N"
             ADD 1 TO WS-PENDING
         END-IF
     END-PERFORM
     IF WS-PENDING = 0
         IF WS-QUIET = "N"
             CALL "Console::info" USING "Nothing to migrate."
         END-IF
         EXIT PARAGRAPH
     END-IF
     IF WS-QUIET = "N"
         CALL "Console::info" USING "Running migrations."
     END-IF
     *> CHECK-RAN changes WS-BATCH, so the new batch has its own field.
     COMPUTE WS-NEW-BATCH = WS-MAX-BATCH + 1
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > MG-FILE-COUNT OR WS-FAILED = "Y"
         PERFORM CHECK-RAN
         IF WS-RAN = "N" AND LG-COUNT < 256
             MOVE MG-FILE-NAME(WS-I) TO WS-NAME
             MOVE "up" TO WS-DIRECTION
             PERFORM RUN-MIGRATION
             IF WS-FAILED = "N"
                 ADD 1 TO LG-COUNT
                 MOVE WS-NEW-BATCH TO LG-BATCH(LG-COUNT)
                 MOVE WS-NAME TO LG-NAME(LG-COUNT)
                 PERFORM SAVE-LEDGER
             END-IF
         END-IF
     END-PERFORM
     IF WS-QUIET = "N"
         DISPLAY " "
     END-IF.

 ROLL-BACK.
     PERFORM LOAD-LEDGER
     IF LG-COUNT = 0
         IF WS-QUIET = "N"
             CALL "Console::info" USING "Nothing to rollback."
         END-IF
         EXIT PARAGRAPH
     END-IF
     IF WS-QUIET = "N"
         CALL "Console::info" USING "Rolling back migrations."
     END-IF
     PERFORM VARYING WS-I FROM LG-COUNT BY -1
             UNTIL WS-I < 1 OR WS-FAILED = "Y"
         IF WS-ALL = "Y" OR LG-BATCH(WS-I) = WS-MAX-BATCH
             MOVE LG-NAME(WS-I) TO WS-NAME
             MOVE "down" TO WS-DIRECTION
             PERFORM RUN-MIGRATION
             IF WS-FAILED = "N"
                 PERFORM VARYING WS-K FROM WS-I BY 1 UNTIL WS-K >= LG-COUNT
                     MOVE LG-ENTRY(WS-K + 1) TO LG-ENTRY(WS-K)
                 END-PERFORM
                 SUBTRACT 1 FROM LG-COUNT
                 PERFORM SAVE-LEDGER
             END-IF
         END-IF
     END-PERFORM
     IF WS-QUIET = "N"
         DISPLAY " "
     END-IF.

 DROP-ALL-TABLES.
     CALL "Larabol::microtime" USING WS-T0
     CALL "Larabol::schema-find" USING "migrations" WS-T
     MOVE 0 TO WS-WORK
     PERFORM UNTIL SC-TABLE-COUNT = 0 OR WS-WORK > 64
         ADD 1 TO WS-WORK
         MOVE SC-TABLE-NAME(1) TO WS-TABLE
         CALL "Schema::dropIfExists" USING WS-TABLE
     END-PERFORM
     *> Data files without a registry entry go too.
     MOVE 0 TO DL-COUNT
     CALL "Larabol::list-dir" USING APP-DB-PATH ".dat" DIR-LIST
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > DL-COUNT
         MOVE SPACES TO WS-PATH
         STRING FUNCTION TRIM(APP-DB-PATH) "/" FUNCTION TRIM(DL-NAME(WS-J))
             DELIMITED BY SIZE INTO WS-PATH
         CALL "Larabol::delete-file" USING WS-PATH
     END-PERFORM
     CALL "Larabol::delete-file" USING WS-LEDGER-PATH
     CALL "Larabol::microtime" USING WS-T1
     IF WS-QUIET = "N"
         PERFORM SHOW-ELAPSED
         DISPLAY " "
         CALL "Console::task" USING "Dropping all tables" WS-MS "DONE"
     END-IF.

 SHOW-STATUS.
     PERFORM LOAD-FILES
     PERFORM LOAD-LEDGER
     IF MG-FILE-COUNT = 0
         CALL "Console::info" USING "No migrations found."
         EXIT PARAGRAPH
     END-IF
     DISPLAY " "
     CALL "Console::twoColumn" USING "Migration name" "Batch / Status"
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > MG-FILE-COUNT
         PERFORM CHECK-RAN
         IF WS-RAN = "Y"
             MOVE WS-BATCH TO WS-BATCH-EDIT
             MOVE SPACES TO WS-DETAIL
             STRING "[" FUNCTION TRIM(WS-BATCH-EDIT) "]"
                 DELIMITED BY SIZE INTO WS-DETAIL
             CALL "Console::task" USING MG-FILE-NAME(WS-I) WS-DETAIL "Ran"
         ELSE
             CALL "Console::task" USING MG-FILE-NAME(WS-I) " " "Pending"
         END-IF
     END-PERFORM
     DISPLAY " ".

 *> Sets WS-RAN for MG-FILE-NAME(WS-I), and WS-BATCH to its batch.
 CHECK-RAN.
     MOVE "N" TO WS-RAN
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > LG-COUNT
         IF LG-NAME(WS-J) = MG-FILE-NAME(WS-I)
             MOVE "Y" TO WS-RAN
             MOVE LG-BATCH(WS-J) TO WS-BATCH
             EXIT PERFORM
         END-IF
     END-PERFORM.

 RUN-MIGRATION.
     MOVE SPACES TO WS-PATH WS-PROGRAM WS-MESSAGE
     STRING "database/migrations/" FUNCTION TRIM(WS-NAME) ".cbl"
         DELIMITED BY SIZE INTO WS-PATH
     CALL "Larabol::program-id-of" USING WS-PATH WS-PROGRAM
     IF WS-PROGRAM = SPACES
         STRING "Migration not found: " FUNCTION TRIM(WS-PATH)
             DELIMITED BY SIZE INTO WS-MESSAGE
         PERFORM FAIL-MIGRATION
         EXIT PARAGRAPH
     END-IF
     CALL "Larabol::reset-request"
     INITIALIZE LB-BLUEPRINT
     CALL "Larabol::microtime" USING WS-T0
     CALL WS-PROGRAM USING WS-DIRECTION
         ON EXCEPTION
             STRING "Migration [" FUNCTION TRIM(WS-PROGRAM)
                    "] is not compiled into artisan. Run make."
                 DELIMITED BY SIZE INTO WS-MESSAGE
     END-CALL
     CALL "Larabol::microtime" USING WS-T1
     IF WS-MESSAGE = SPACES
         EVALUATE TRUE
             WHEN BP-ERROR NOT = SPACES
                 MOVE BP-ERROR TO WS-MESSAGE
             WHEN BP-ACTIVE
                 MOVE "Schema::create or Schema::table has no Schema::end-create or Schema::end-table."
                   TO WS-MESSAGE
             WHEN HALTED
                 MOVE RES-ERROR-MESSAGE TO WS-MESSAGE
         END-EVALUATE
     END-IF
     IF WS-MESSAGE NOT = SPACES
         PERFORM FAIL-MIGRATION
         EXIT PARAGRAPH
     END-IF
     IF WS-QUIET = "N"
         PERFORM SHOW-ELAPSED
         CALL "Console::task" USING WS-NAME WS-MS "DONE"
     END-IF.

 FAIL-MIGRATION.
     MOVE "Y" TO WS-FAILED
     IF WS-QUIET = "N"
         CALL "Console::task" USING WS-NAME " " "FAIL"
         CALL "Console::error" USING WS-MESSAGE
     ELSE
         DISPLAY "Migration " FUNCTION TRIM(WS-NAME) " failed: "
                 FUNCTION TRIM(WS-MESSAGE) UPON SYSERR
     END-IF.

 SHOW-ELAPSED.
     COMPUTE WS-ELAPSED = WS-T1 - WS-T0
     CALL "Larabol::format-ms" USING WS-ELAPSED WS-MS.

 LOAD-FILES.
     MOVE 0 TO MG-FILE-COUNT DL-COUNT
     CALL "Larabol::list-dir" USING "database/migrations" ".cbl" DIR-LIST
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > DL-COUNT
         MOVE FUNCTION STORED-CHAR-LENGTH(DL-NAME(WS-J)) TO WS-LEN
         IF WS-LEN > 4
             ADD 1 TO MG-FILE-COUNT
             MOVE SPACES TO MG-FILE-NAME(MG-FILE-COUNT)
             MOVE DL-NAME(WS-J)(1:WS-LEN - 4) TO MG-FILE-NAME(MG-FILE-COUNT)
         END-IF
     END-PERFORM.

 LOAD-LEDGER.
     MOVE 0 TO LG-COUNT WS-MAX-BATCH
     MOVE "N" TO WS-LEDGER-EXISTS
     CALL "Larabol::text-reader" USING "open" WS-LEDGER-PATH
     IF RETURN-CODE = 0
         MOVE "Y" TO WS-LEDGER-EXISTS
         PERFORM UNTIL 1 = 0
             MOVE SPACES TO WS-LINE
             CALL "Larabol::text-reader" USING "line" WS-LINE
             IF RETURN-CODE NOT = 0
                 EXIT PERFORM
             END-IF
             IF WS-LINE NOT = SPACES AND WS-LINE(1:1) NOT = "#"
                AND LG-COUNT < 256
                 MOVE SPACES TO WS-BATCH-TEXT WS-NAME
                 UNSTRING WS-LINE DELIMITED BY "|"
                     INTO WS-BATCH-TEXT WS-NAME
                 ADD 1 TO LG-COUNT
                 COMPUTE LG-BATCH(LG-COUNT) = FUNCTION NUMVAL(WS-BATCH-TEXT)
                 MOVE WS-NAME TO LG-NAME(LG-COUNT)
                 IF LG-BATCH(LG-COUNT) > WS-MAX-BATCH
                     MOVE LG-BATCH(LG-COUNT) TO WS-MAX-BATCH
                 END-IF
             END-IF
         END-PERFORM
         CALL "Larabol::text-reader" USING "close"
     END-IF.

 SAVE-LEDGER.
     CALL "Larabol::mkdir-p" USING APP-DB-PATH
     CALL "Larabol::text-writer" USING "open" WS-LEDGER-PATH
     CALL "Larabol::text-writer" USING "line"
          "# Larabol migrations table. One line per migration: batch|migration"
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > LG-COUNT
         MOVE LG-BATCH(WS-J) TO WS-BATCH-EDIT
         MOVE SPACES TO WS-LINE
         STRING FUNCTION TRIM(WS-BATCH-EDIT) "|" FUNCTION TRIM(LG-NAME(WS-J))
             DELIMITED BY SIZE INTO WS-LINE
         CALL "Larabol::text-writer" USING "line" WS-LINE
     END-PERFORM
     CALL "Larabol::text-writer" USING "close".
 END PROGRAM "Larabol::migrator".

*> ---------------------------------------------------------------
*> Larabol::seed [SEEDER] [QUIET]
*> Runs a seeder program. The default is the seeder that
*> bootstrap/app.cbl names, else "DatabaseSeeder".
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::seed".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-response.cpy".
 COPY "prelude.cpy".
 01 WS-PROGRAM           PIC X(31).
 01 WS-QUIET             PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-LABEL             PIC X(80).
 01 WS-T0                PIC S9(18) COMP-5.
 01 WS-T1                PIC S9(18) COMP-5.
 01 WS-ELAPSED           PIC S9(18) COMP-5.
 01 WS-MS                PIC X(32).
 LINKAGE SECTION.
 01 L-SEEDER             PIC X ANY LENGTH.
 01 L-QUIET              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-SEEDER OPTIONAL L-QUIET.
     MOVE APP-SEEDER TO WS-PROGRAM
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         IF L-SEEDER NOT = SPACES
             MOVE L-SEEDER TO WS-PROGRAM
         END-IF
     END-IF
     IF WS-PROGRAM = SPACES
         MOVE "DatabaseSeeder" TO WS-PROGRAM
     END-IF
     MOVE "N" TO WS-QUIET
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         MOVE L-QUIET TO WS-QUIET
     END-IF
     MOVE SPACES TO WS-LABEL WS-MESSAGE
     STRING "Database\Seeders\" FUNCTION TRIM(WS-PROGRAM)
         DELIMITED BY SIZE INTO WS-LABEL
     IF WS-QUIET = "N"
         CALL "Console::info" USING "Seeding database."
     END-IF
     CALL "Larabol::reset-request"
     CALL "Larabol::microtime" USING WS-T0
     CALL WS-PROGRAM
         ON EXCEPTION
             STRING "Seeder [" FUNCTION TRIM(WS-PROGRAM)
                    "] is not compiled into artisan. Run make."
                 DELIMITED BY SIZE INTO WS-MESSAGE
     END-CALL
     CALL "Larabol::microtime" USING WS-T1
     IF WS-MESSAGE = SPACES AND HALTED
         MOVE RES-ERROR-MESSAGE TO WS-MESSAGE
         IF WS-MESSAGE = SPACES
             MOVE "The seeder stopped with abort()." TO WS-MESSAGE
         END-IF
     END-IF
     IF WS-MESSAGE NOT = SPACES
         IF WS-QUIET = "N"
             CALL "Console::task" USING WS-LABEL " " "FAIL"
             CALL "Console::error" USING WS-MESSAGE
         ELSE
             DISPLAY "Seeder failed: " FUNCTION TRIM(WS-MESSAGE) UPON SYSERR
         END-IF
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     IF WS-QUIET = "N"
         COMPUTE WS-ELAPSED = WS-T1 - WS-T0
         CALL "Larabol::format-ms" USING WS-ELAPSED WS-MS
         CALL "Console::task" USING WS-LABEL WS-MS "DONE"
         DISPLAY " "
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::seed".
