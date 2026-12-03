*> ===============================================================
*>  _                     _           _
*> | |    __ _ _ __ __ _| |__   ___ | |
*> | |   / _` | '__/ _` | '_ \ / _ \| |
*> | |__| (_| | | | (_| | |_) | (_) | |
*> |_____\__,_|_|  \__,_|_.__/ \___/|_|
*>
*> The COBOL Framework for Web Artisans.
*>
*> This is the entry point. `make` links it with the framework and
*> your application into one executable: ./artisan
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. artisan.
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-blade.cpy".
 COPY "lb-blueprint.cpy".
 COPY "lb-db.cpy".
 COPY "lb-errors.cpy".
 COPY "lb-models.cpy".
 COPY "lb-query.cpy".
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "lb-routes.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-session.cpy".
 COPY "lb-test.cpy".
 COPY "lb-view.cpy".
 COPY "prelude.cpy".
 01 WS-COMMAND           PIC X(64).
 01 WS-RC                PIC S9(9) COMP-5.
 01 WS-SIG-DFL           PIC S9(18) COMP-5 VALUE 0.
 PROCEDURE DIVISION.
     *> EXTERNAL records start with no defined value.
     INITIALIZE LB-APP LB-BLADE LB-BLUEPRINT LB-DB LB-ERRORS LB-MODELS
                LB-QUERY LB-REQUEST LB-RESPONSE LB-ROUTES LB-SCHEMA
                LB-SESSION LB-TEST LB-VIEW
     *> SIGPIPE ends the process quietly, as it does for cat or grep.
     *> Without this, "./artisan route:list | head" prints a libcob
     *> crash report, and a closed browser tab does the same in serve.
     CALL "signal" USING BY VALUE 13 BY VALUE WS-SIG-DFL
     SET NOT-HALTED TO TRUE
     MOVE SPACE TO LB-FOUND-FLAG
     MOVE SPACES TO WS-COMMAND
     ACCEPT WS-COMMAND FROM ARGUMENT-VALUE
     IF WS-COMMAND = "test"
         SET APP-RUNNING-TESTS TO TRUE
     END-IF
     CALL "Bootstrap::app"
     CALL "Artisan::handle"
     MOVE RETURN-CODE TO WS-RC
     STOP RUN RETURNING WS-RC.
