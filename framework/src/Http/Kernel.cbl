*> ===============================================================
*> Larabol HTTP kernel.
*>
*> Larabol::handle takes the parsed LB-REQUEST and builds
*> LB-RESPONSE:
*>   1. Match a route (404 or 405 when nothing matches).
*>   2. Run middleware "before": global, then group, then route.
*>   3. Call the action: Controller@method, view:, or redirect:.
*>   4. Render an error page for a 4xx or 5xx with no body.
*>   5. Run middleware "after", in reverse order.
*>
*> COBOL has no closures, so middleware is not an onion of
*> $next callbacks. Each middleware program is called twice,
*> with "before" and with "after". A "before" call that sets
*> HALTED or sends a response stops the request. The "after"
*> calls of the middleware that ran still run.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::handle".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "lb-routes.cpy".
 COPY "lb-app.cpy".
 COPY "prelude.cpy".
 01 WS-RC                PIC S9(9) COMP-5.
 01 WS-MW-COUNT          PIC S9(4) COMP-5.
 01 WS-MW OCCURS 40      PIC X(31).
 01 WS-MW-RAN            PIC S9(4) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-ROUTE-MW          PIC X(128).
 01 WS-PTR               PIC S9(4) COMP-5.
 01 WS-ONE-MW            PIC X(31).
 01 WS-ACTION            PIC X(128).
 01 WS-PROGRAM           PIC X(31).
 01 WS-METHOD            PIC X(64).
 01 WS-AT                PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(4) COMP-5.
 01 WS-MESSAGE           PIC X(512).
 PROCEDURE DIVISION.
     SET NOT-HALTED TO TRUE
     MOVE 0 TO WS-MW-COUNT WS-MW-RAN
     CALL "Larabol::match-route"
     MOVE RETURN-CODE TO WS-RC
     IF WS-RC = 1 AND RT-FALLBACK NOT = SPACES
         MOVE 0 TO WS-RC
         MOVE RT-FALLBACK TO REQ-ROUTE-ACTION
         MOVE "web" TO REQ-ROUTE-GROUP
         MOVE 0 TO REQ-ROUTE-INDEX
     END-IF
     IF REQ-ROUTE-GROUP = "api" OR REQ-PATH(1:5) = "/api/"
        OR REQ-PATH = "/api"
         SET REQ-WANTS-JSON TO TRUE
     END-IF
     EVALUATE WS-RC
         WHEN 1
             CALL "App::abort" USING "404"
         WHEN 2
             CALL "App::abort" USING "405"
     END-EVALUATE
     IF WS-RC = 0
         PERFORM COLLECT-MIDDLEWARE
         *> A "before" call that sends a response (a redirect, a view,
         *> abort) ends the request there, like a Laravel middleware
         *> that returns without calling $next.
         PERFORM VARYING WS-I FROM 1 BY 1
                 UNTIL WS-I > WS-MW-COUNT OR HALTED OR RES-IS-SET
             ADD 1 TO WS-MW-RAN
             CALL WS-MW(WS-I) USING "before"
                 ON EXCEPTION
                     MOVE SPACES TO WS-MESSAGE
                     STRING "Middleware [" FUNCTION TRIM(WS-MW(WS-I))
                            "] is not compiled into artisan."
                         DELIMITED BY SIZE INTO WS-MESSAGE
                     CALL "App::abort" USING "500" WS-MESSAGE
             END-CALL
         END-PERFORM
         IF NOT HALTED AND NOT RES-IS-SET
             PERFORM DISPATCH
         END-IF
     END-IF
     IF RES-STATUS >= 400 AND RES-BODY-LEN = 0
         CALL "Larabol::render-error"
     END-IF
     PERFORM VARYING WS-I FROM WS-MW-RAN BY -1 UNTIL WS-I < 1
         CALL WS-MW(WS-I) USING "after"
             ON EXCEPTION
                 CONTINUE
         END-CALL
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.

 COLLECT-MIDDLEWARE.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-MW-COUNT
         IF APP-MW-GROUP(WS-I) = "global"
             ADD 1 TO WS-MW-COUNT
             MOVE APP-MW-PROGRAM(WS-I) TO WS-MW(WS-MW-COUNT)
         END-IF
     END-PERFORM
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > APP-MW-COUNT
         IF APP-MW-GROUP(WS-I) = REQ-ROUTE-GROUP
            AND REQ-ROUTE-GROUP NOT = SPACES
             ADD 1 TO WS-MW-COUNT
             MOVE APP-MW-PROGRAM(WS-I) TO WS-MW(WS-MW-COUNT)
         END-IF
     END-PERFORM
     IF REQ-ROUTE-INDEX > 0
         MOVE RT-MIDDLEWARE(REQ-ROUTE-INDEX) TO WS-ROUTE-MW
         MOVE 1 TO WS-PTR
         PERFORM UNTIL WS-PTR > 128 OR WS-MW-COUNT >= 40
             MOVE SPACES TO WS-ONE-MW
             UNSTRING WS-ROUTE-MW DELIMITED BY ","
                 INTO WS-ONE-MW WITH POINTER WS-PTR
             END-UNSTRING
             IF WS-ONE-MW = SPACES
                 EXIT PERFORM
             END-IF
             ADD 1 TO WS-MW-COUNT
             MOVE FUNCTION TRIM(WS-ONE-MW) TO WS-MW(WS-MW-COUNT)
         END-PERFORM
     END-IF.

 DISPATCH.
     MOVE REQ-ROUTE-ACTION TO WS-ACTION
     EVALUATE TRUE
         WHEN WS-ACTION(1:5) = "view:"
             CALL "View::make" USING WS-ACTION(6:123)
         WHEN WS-ACTION(1:9) = "redirect:"
             CALL "Redirect::to" USING WS-ACTION(10:119)
         WHEN OTHER
             MOVE 0 TO WS-AT
             INSPECT WS-ACTION TALLYING WS-AT FOR CHARACTERS BEFORE INITIAL "@"
             MOVE FUNCTION STORED-CHAR-LENGTH(WS-ACTION) TO WS-LEN
             MOVE SPACES TO WS-PROGRAM WS-METHOD
             IF WS-AT < WS-LEN
                 MOVE WS-ACTION(1:WS-AT) TO WS-PROGRAM
                 MOVE WS-ACTION(WS-AT + 2:) TO WS-METHOD
             ELSE
                 *> An invokable controller, like __invoke in PHP.
                 MOVE WS-ACTION TO WS-PROGRAM
                 MOVE "__invoke" TO WS-METHOD
             END-IF
             CALL WS-PROGRAM USING WS-METHOD
                 ON EXCEPTION
                     MOVE SPACES TO WS-MESSAGE
                     STRING "Controller [" FUNCTION TRIM(WS-PROGRAM)
                            "] is not compiled into artisan. Did you run make?"
                         DELIMITED BY SIZE INTO WS-MESSAGE
                     CALL "App::abort" USING "500" WS-MESSAGE
             END-CALL
     END-EVALUATE.
 END PROGRAM "Larabol::handle".

*> ---------------------------------------------------------------
*> Larabol::render-error
*> JSON requests get {"message": "..."}. HTML requests get the
*> view errors.<status> when it exists, else a built-in page.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::render-error".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "lb-app.cpy".
 COPY "prelude.cpy".
 01 WS-REASON            PIC X(40).
 01 WS-MESSAGE           PIC X(512).
 01 WS-ESC               PIC X(2048).
 01 WS-ESC-LEN           PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-VIEW              PIC X(64).
 01 WS-VIEW-PATH         PIC X(256).
 01 WS-EXISTS            PIC X.
 01 WS-STATUS-TEXT       PIC X(3).
 01 WS-PAGE              PIC X(4096).
 PROCEDURE DIVISION.
     CALL "Larabol::status-text" USING RES-STATUS WS-REASON
     MOVE RES-STATUS TO WS-STATUS-TEXT
     IF RES-ERROR-MESSAGE NOT = SPACES
        AND (APP-DEBUG OR RES-STATUS < 500)
         MOVE RES-ERROR-MESSAGE TO WS-MESSAGE
     ELSE
         IF RES-STATUS >= 500
             MOVE "Server Error" TO WS-MESSAGE
         ELSE
             MOVE WS-REASON TO WS-MESSAGE
         END-IF
     END-IF
     MOVE 0 TO RES-BODY-LEN
     IF REQ-WANTS-JSON
         CALL "Response::header" USING "Content-Type" "application/json"
         MOVE FUNCTION STORED-CHAR-LENGTH(WS-MESSAGE) TO WS-LEN
         CALL "Larabol::escape-json" USING WS-MESSAGE WS-LEN WS-ESC WS-ESC-LEN
         CALL "Larabol::response-append" USING '{"message":"'
         IF WS-ESC-LEN > 0
             CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
         END-IF
         CALL "Larabol::response-append" USING '"}'
         GOBACK
     END-IF
     MOVE SPACES TO WS-VIEW WS-VIEW-PATH
     STRING "errors." WS-STATUS-TEXT DELIMITED BY SIZE INTO WS-VIEW
     STRING "resources/views/errors/" WS-STATUS-TEXT ".blade.cbl"
         DELIMITED BY SIZE INTO WS-VIEW-PATH
     CALL "Larabol::file-exists" USING WS-VIEW-PATH WS-EXISTS
     IF WS-EXISTS = "Y"
         CALL "View::with" USING "status" WS-STATUS-TEXT
         CALL "View::with" USING "message" WS-MESSAGE
         *> The error view must render even after HALTED was set.
         SET NOT-HALTED TO TRUE
         CALL "View::make" USING WS-VIEW
         SET HALTED TO TRUE
         IF RES-BODY-LEN > 0
             GOBACK
         END-IF
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-MESSAGE) TO WS-LEN
     CALL "Larabol::escape-html" USING WS-MESSAGE WS-LEN WS-ESC WS-ESC-LEN
     MOVE SPACES TO WS-PAGE
     STRING
         "<!DOCTYPE html><html lang=""en""><head><meta charset=""utf-8"">"
         "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">"
         "<title>" FUNCTION TRIM(WS-REASON) "</title>"
         "<style>body{margin:0;font-family:ui-monospace,monospace;"
         "background:#f3f4f6;color:#6b7280;display:flex;align-items:center;"
         "justify-content:center;min-height:100vh}"
         ".e{display:flex;align-items:center;font-size:1.125rem}"
         ".c{padding-right:1.5rem;border-right:1px solid #9ca3af;"
         "letter-spacing:.05em}.m{padding-left:1.5rem;"
         "text-transform:uppercase;letter-spacing:.05em}"
         "@media (prefers-color-scheme:dark){body{background:#111827;"
         "color:#9ca3af}}</style></head><body><div class=""e"">"
         "<div class=""c"">" WS-STATUS-TEXT "</div><div class=""m"">"
         DELIMITED BY SIZE INTO WS-PAGE
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-PAGE) TO WS-LEN
     CALL "Larabol::response-append" USING WS-PAGE(1:WS-LEN)
     IF WS-ESC-LEN > 0
         CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
     END-IF
     CALL "Larabol::response-append" USING "</div></div></body></html>"
     GOBACK.
 END PROGRAM "Larabol::render-error".
