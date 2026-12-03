*> ===============================================================
*> Larabol Foundation: the application.
*>
*> bootstrap/app.cbl calls these programs in order:
*>   Application::configure        load .env, set defaults
*>   Application::withConfig       run a config program
*>   Application::withRouting      register a route file
*>   Application::withMiddleware   add middleware to a group
*>   Application::withSeeder       name the database seeder
*>   Application::create           load the routes, boot
*> ===============================================================

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::configure".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-routes.cpy".
 COPY "lb-schema.cpy".
 COPY "lb-test.cpy".
 COPY "prelude.cpy".
 01 WS-LINE              PIC X(1024).
 01 WS-KEY               PIC X(64).
 01 WS-VALUE             PIC X(256).
 01 WS-EQ                PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-VLEN              PIC S9(9) COMP-5.
 01 WS-VALUE-OUT         PIC X(256).
 01 WS-TESTING           PIC X.
 PROCEDURE DIVISION.
     *> Keep the testing flag across a re-configure.
     MOVE APP-TESTING-FLAG TO WS-TESTING
     INITIALIZE LB-APP
     INITIALIZE LB-ROUTES
     INITIALIZE LB-SCHEMA
     IF WS-TESTING NOT = "Y"
         INITIALIZE LB-TEST
     END-IF
     MOVE WS-TESTING TO APP-TESTING-FLAG
     SET NOT-HALTED TO TRUE
     MOVE SPACE TO LB-FOUND-FLAG
     MOVE -1 TO APP-CLIENT-FD
     PERFORM LOAD-DOTENV
     *> Framework defaults. config/app.cbl can override them.
     CALL "Config::env" USING "app.name"  "APP_NAME"  "Larabol"
     CALL "Config::env" USING "app.env"   "APP_ENV"   "production"
     CALL "Config::env" USING "app.debug" "APP_DEBUG" "false"
     CALL "Config::env" USING "app.url"   "APP_URL"   "http://127.0.0.1:8000"
     CALL "Config::env" USING "database.path" "DB_DATABASE" "storage/database"
     CALL "Config::env" USING "session.lifetime" "SESSION_LIFETIME" "120"
     *> The web group gets sessions and CSRF protection.
     CALL "Application::withMiddleware" USING "web" "Larabol::StartSession"
     CALL "Application::withMiddleware" USING "web" "Larabol::VerifyCsrfToken"
     GOBACK.

 LOAD-DOTENV.
     CALL "Larabol::text-reader" USING "open" ".env"
     IF RETURN-CODE NOT = 0
         EXIT PARAGRAPH
     END-IF
     PERFORM UNTIL 1 = 0
         MOVE SPACES TO WS-LINE
         CALL "Larabol::text-reader" USING "line" WS-LINE
         IF RETURN-CODE NOT = 0
             EXIT PERFORM
         END-IF
         MOVE FUNCTION TRIM(WS-LINE) TO WS-LINE
         IF WS-LINE NOT = SPACES AND WS-LINE(1:1) NOT = "#"
             MOVE 0 TO WS-EQ
             INSPECT WS-LINE TALLYING WS-EQ FOR CHARACTERS BEFORE INITIAL "="
             MOVE FUNCTION STORED-CHAR-LENGTH(WS-LINE) TO WS-LEN
             IF WS-EQ > 0 AND WS-EQ < WS-LEN
                 MOVE SPACES TO WS-KEY WS-VALUE
                 MOVE FUNCTION TRIM(WS-LINE(1:WS-EQ)) TO WS-KEY
                 MOVE FUNCTION TRIM(WS-LINE(WS-EQ + 2:)) TO WS-VALUE
                 MOVE FUNCTION STORED-CHAR-LENGTH(WS-VALUE) TO WS-VLEN
                 *> Strip matching quotes: KEY="value"
                 IF WS-VLEN >= 2
                     IF (WS-VALUE(1:1) = '"' AND WS-VALUE(WS-VLEN:1) = '"')
                        OR (WS-VALUE(1:1) = "'" AND WS-VALUE(WS-VLEN:1) = "'")
                         MOVE SPACES TO WS-VALUE-OUT
                         IF WS-VLEN > 2
                             MOVE WS-VALUE(2:WS-VLEN - 2) TO WS-VALUE-OUT
                         END-IF
                         MOVE WS-VALUE-OUT TO WS-VALUE
                     END-IF
                 END-IF
                 IF APP-ENV-COUNT < 64
                     ADD 1 TO APP-ENV-COUNT
                     MOVE WS-KEY TO APP-ENV-KEY(APP-ENV-COUNT)
                     MOVE WS-VALUE TO APP-ENV-VALUE(APP-ENV-COUNT)
                 END-IF
             END-IF
         END-IF
     END-PERFORM
     CALL "Larabol::text-reader" USING "close".
 END PROGRAM "Application::configure".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::withConfig".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PROGRAM           PIC X(31).
 LINKAGE SECTION.
 01 L-PROGRAM            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PROGRAM.
     MOVE L-PROGRAM TO WS-PROGRAM
     CALL WS-PROGRAM
         ON EXCEPTION
             DISPLAY "Larabol: config program [" FUNCTION TRIM(WS-PROGRAM)
                     "] not found." UPON SYSERR
     END-CALL
     GOBACK.
 END PROGRAM "Application::withConfig".

*> ---------------------------------------------------------------
*> Application::withRouting GROUP PROGRAM
*>   GROUP "web" or "api": PROGRAM registers routes.
*>   GROUP "health": PROGRAM is a URI, such as "/up".
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::withRouting".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-routes.cpy".
 LINKAGE SECTION.
 01 L-GROUP              PIC X ANY LENGTH.
 01 L-PROGRAM            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-GROUP L-PROGRAM.
     IF L-GROUP = "health"
         MOVE L-PROGRAM TO RT-HEALTH
         GOBACK
     END-IF
     IF APP-ROUTE-FILE-COUNT < 8
         ADD 1 TO APP-ROUTE-FILE-COUNT
         MOVE L-GROUP TO APP-ROUTE-FILE-GROUP(APP-ROUTE-FILE-COUNT)
         MOVE L-PROGRAM TO APP-ROUTE-FILE-PROGRAM(APP-ROUTE-FILE-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Application::withRouting".

*> ---------------------------------------------------------------
*> Application::withMiddleware GROUP PROGRAM
*>   GROUP is "global", "web", or "api".
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::withMiddleware".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 LINKAGE SECTION.
 01 L-GROUP              PIC X ANY LENGTH.
 01 L-PROGRAM            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-GROUP L-PROGRAM.
     IF APP-MW-COUNT < 32
         ADD 1 TO APP-MW-COUNT
         MOVE L-GROUP TO APP-MW-GROUP(APP-MW-COUNT)
         MOVE L-PROGRAM TO APP-MW-PROGRAM(APP-MW-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Application::withMiddleware".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::withSeeder".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 LINKAGE SECTION.
 01 L-PROGRAM            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PROGRAM.
     MOVE L-PROGRAM TO APP-SEEDER
     GOBACK.
 END PROGRAM "Application::withSeeder".

*> ---------------------------------------------------------------
*> Application::create
*> Runs each route file in its group, then marks the app booted.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Application::create".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-routes.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-PROGRAM           PIC X(31).
 01 WS-VALUE             PIC X(256).
 PROCEDURE DIVISION.
     CALL "Config::get" USING "app.debug" WS-VALUE
     IF FUNCTION LOWER-CASE(WS-VALUE) = "true" OR WS-VALUE = "1"
         SET APP-DEBUG TO TRUE
     ELSE
         MOVE "N" TO APP-DEBUG-FLAG
     END-IF
     CALL "Config::get" USING "database.path" APP-DB-PATH
     MOVE 0 TO RT-COUNT
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-ROUTE-FILE-COUNT
         MOVE APP-ROUTE-FILE-GROUP(WS-I) TO RT-CURRENT-GROUP
         IF RT-CURRENT-GROUP = "api"
             MOVE "/api" TO RT-CURRENT-PREFIX
         ELSE
             MOVE SPACES TO RT-CURRENT-PREFIX
         END-IF
         MOVE APP-ROUTE-FILE-PROGRAM(WS-I) TO WS-PROGRAM
         CALL WS-PROGRAM
             ON EXCEPTION
                 DISPLAY "Larabol: route program [" FUNCTION TRIM(WS-PROGRAM)
                         "] not found." UPON SYSERR
         END-CALL
     END-PERFORM
     MOVE SPACES TO RT-CURRENT-PREFIX
     IF RT-HEALTH NOT = SPACES
         MOVE "web" TO RT-CURRENT-GROUP
         CALL "Route::get" USING RT-HEALTH "Larabol::health"
     END-IF
     MOVE SPACES TO RT-CURRENT-GROUP
     SET APP-BOOTED TO TRUE
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Application::create".

*> ---------------------------------------------------------------
*> Larabol::health    The /up route. Laravel returns a small page.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::health".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-ACTION.
     CALL "Response::make" USING
         "<!DOCTYPE html><html><head><title>Larabol</title></head><body style=""font-family:monospace;padding:2rem""><h1>Application up</h1><p>All 80 columns accounted for.</p></body></html>"
     GOBACK.
 END PROGRAM "Larabol::health".

*> ---------------------------------------------------------------
*> Larabol::reset-request    Clears all per-request state.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::reset-request".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "lb-session.cpy".
 COPY "lb-errors.cpy".
 COPY "lb-view.cpy".
 COPY "lb-models.cpy".
 COPY "lb-query.cpy".
 COPY "prelude.cpy".
 PROCEDURE DIVISION.
     INITIALIZE LB-REQUEST
     INITIALIZE LB-RESPONSE
     MOVE 200 TO RES-STATUS
     INITIALIZE LB-SESSION
     INITIALIZE LB-ERRORS
     INITIALIZE LB-VIEW
     INITIALIZE LB-MODELS
     INITIALIZE LB-QUERY
     SET NOT-HALTED TO TRUE
     MOVE SPACE TO LB-FOUND-FLAG
     GOBACK.
 END PROGRAM "Larabol::reset-request".

*> ===============================================================
*> Env and Config.
*> ===============================================================

*> ---------------------------------------------------------------
*> Env::get KEY VALUE [DEFAULT]
*> The process environment wins over .env, like phpdotenv.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Env::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 01 WS-KEY               PIC X(64).
 01 WS-VALUE             PIC X(256).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE OPTIONAL L-DEFAULT.
     MOVE L-KEY TO WS-KEY
     MOVE SPACES TO WS-VALUE
     ACCEPT WS-VALUE FROM ENVIRONMENT WS-KEY
         ON EXCEPTION
             MOVE SPACES TO WS-VALUE
     END-ACCEPT
     IF WS-VALUE = SPACES
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-ENV-COUNT
             IF APP-ENV-KEY(WS-I) = WS-KEY
                 MOVE APP-ENV-VALUE(WS-I) TO WS-VALUE
                 EXIT PERFORM
             END-IF
         END-PERFORM
     END-IF
     IF WS-VALUE = SPACES AND NUMBER-OF-CALL-PARAMETERS >= 3
         MOVE L-DEFAULT TO WS-VALUE
     END-IF
     MOVE WS-VALUE TO L-VALUE
     GOBACK.
 END PROGRAM "Env::get".

*> ---------------------------------------------------------------
*> Config::env KEY ENV-NAME DEFAULT
*> Sets config KEY from env ENV-NAME, or DEFAULT. Like
*> 'name' => env('APP_NAME', 'Laravel') in config/app.php.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Config::env".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-VALUE             PIC X(256).
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-ENV                PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-ENV L-DEFAULT.
     CALL "Env::get" USING L-ENV WS-VALUE L-DEFAULT
     CALL "Config::set" USING L-KEY WS-VALUE
     GOBACK.
 END PROGRAM "Config::env".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Config::set".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 01 WS-KEY               PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE.
     MOVE L-KEY TO WS-KEY
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-CONFIG-COUNT
         IF APP-CONFIG-KEY(WS-I) = WS-KEY
             MOVE L-VALUE TO APP-CONFIG-VALUE(WS-I)
             GOBACK
         END-IF
     END-PERFORM
     IF APP-CONFIG-COUNT < 64
         ADD 1 TO APP-CONFIG-COUNT
         MOVE WS-KEY TO APP-CONFIG-KEY(APP-CONFIG-COUNT)
         MOVE L-VALUE TO APP-CONFIG-VALUE(APP-CONFIG-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Config::set".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Config::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 01 WS-KEY               PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE OPTIONAL L-DEFAULT.
     MOVE L-KEY TO WS-KEY
     MOVE SPACES TO L-VALUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-CONFIG-COUNT
         IF APP-CONFIG-KEY(WS-I) = WS-KEY
             MOVE APP-CONFIG-VALUE(WS-I) TO L-VALUE
             GOBACK
         END-IF
     END-PERFORM
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         MOVE L-DEFAULT TO L-VALUE
     END-IF
     GOBACK.
 END PROGRAM "Config::get".
