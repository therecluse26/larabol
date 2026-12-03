*> ===============================================================
*> WelcomeController    An invokable controller for "/".
*>
*> A route action without "@method" calls the controller with
*> "__invoke", as a single-action controller does in Laravel.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "WelcomeController".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-COUNT             PIC 9(9).
 01 WS-COUNT-EDIT        PIC Z(8)9.
 01 WS-COUNT-TEXT        PIC X(9).
 LINKAGE SECTION.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-ACTION.
     MOVE 0 TO WS-COUNT
     *> The welcome page works before the first migration.
     CALL "Schema::hasTable" USING "entries"
     IF FOUND
         CALL "Model::count" USING "Entry" WS-COUNT
     END-IF
     MOVE WS-COUNT TO WS-COUNT-EDIT
     MOVE FUNCTION TRIM(WS-COUNT-EDIT) TO WS-COUNT-TEXT
     CALL "View::with" USING "entryCount" WS-COUNT-TEXT
     CALL "View::make" USING "welcome"
     GOBACK.
 END PROGRAM "WelcomeController".
