*> ===============================================================
*> Larabol HTTP: responses, redirects, and abort.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::response-append  TEXT
*> Appends TEXT (its full length) to the response body.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::response-append".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT.
     MOVE FUNCTION LENGTH(L-TEXT) TO WS-LEN
     IF RES-BODY-LEN + WS-LEN > 262144
         COMPUTE WS-LEN = 262144 - RES-BODY-LEN
     END-IF
     IF WS-LEN > 0
         MOVE L-TEXT(1:WS-LEN) TO RES-BODY(RES-BODY-LEN + 1:WS-LEN)
         ADD WS-LEN TO RES-BODY-LEN
     END-IF
     SET RES-IS-SET TO TRUE
     GOBACK.
 END PROGRAM "Larabol::response-append".

*> ---------------------------------------------------------------
*> Response::header NAME VALUE
*> Replaces a header with the same name. Set-Cookie is added.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::header".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE L-NAME TO WS-NAME
     IF FUNCTION LOWER-CASE(WS-NAME) NOT = "set-cookie"
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RES-HEADER-COUNT
             IF FUNCTION LOWER-CASE(RES-HEADER-NAME(WS-I))
                = FUNCTION LOWER-CASE(WS-NAME)
                 MOVE L-VALUE TO RES-HEADER-VALUE(WS-I)
                 GOBACK
             END-IF
         END-PERFORM
     END-IF
     IF RES-HEADER-COUNT < 24
         ADD 1 TO RES-HEADER-COUNT
         MOVE WS-NAME TO RES-HEADER-NAME(RES-HEADER-COUNT)
         MOVE L-VALUE TO RES-HEADER-VALUE(RES-HEADER-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Response::header".

*> ---------------------------------------------------------------
*> Response::status CODE        CALL "Response::status" USING "201"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::status".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 LINKAGE SECTION.
 01 L-CODE               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-CODE.
     MOVE FUNCTION NUMVAL(L-CODE) TO RES-STATUS
     GOBACK.
 END PROGRAM "Response::status".

*> ---------------------------------------------------------------
*> Response::make BODY [STATUS] [CONTENT-TYPE]
*> Replaces the body. Trailing spaces of BODY are dropped.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::make".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 COPY "lb-response.cpy".
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-BODY               PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 01 L-TYPE               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-BODY OPTIONAL L-STATUS OPTIONAL L-TYPE.
     IF HALTED
         GOBACK
     END-IF
     MOVE 0 TO RES-BODY-LEN
     MOVE FUNCTION STORED-CHAR-LENGTH(L-BODY) TO WS-LEN
     IF WS-LEN > 0
         CALL "Larabol::response-append" USING L-BODY(1:WS-LEN)
     END-IF
     SET RES-IS-SET TO TRUE
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Response::status" USING L-STATUS
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         CALL "Response::header" USING "Content-Type" L-TYPE
     END-IF
     GOBACK.
 END PROGRAM "Response::make".

*> ---------------------------------------------------------------
*> Response::json SLOT [STATUS]
*> Sends a model or a collection as JSON. Hidden attributes are
*> left out, as $hidden does in Laravel.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::json".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 COPY "lb-response.cpy".
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT OPTIONAL L-STATUS.
     IF HALTED
         GOBACK
     END-IF
     MOVE 0 TO RES-BODY-LEN
     CALL "Response::header" USING "Content-Type" "application/json"
     CALL "Larabol::slot-json" USING L-SLOT
     SET RES-IS-SET TO TRUE
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Response::status" USING L-STATUS
     END-IF
     GOBACK.
 END PROGRAM "Response::json".

*> ---------------------------------------------------------------
*> Response::jsonRaw TEXT [STATUS]     Sends TEXT as JSON as-is.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::jsonRaw".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT OPTIONAL L-STATUS.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Response::make" USING L-TEXT L-STATUS "application/json"
     ELSE
         CALL "Response::make" USING L-TEXT "200" "application/json"
     END-IF
     GOBACK.
 END PROGRAM "Response::jsonRaw".

*> ---------------------------------------------------------------
*> Response::jsonMessage TEXT [STATUS]    {"message": "TEXT"}
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::jsonMessage".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 COPY "lb-response.cpy".
 01 WS-ESC               PIC X(8192).
 01 WS-ESC-LEN           PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT OPTIONAL L-STATUS.
     IF HALTED
         GOBACK
     END-IF
     MOVE 0 TO RES-BODY-LEN
     CALL "Response::header" USING "Content-Type" "application/json"
     MOVE FUNCTION STORED-CHAR-LENGTH(L-TEXT) TO WS-LEN
     CALL "Larabol::escape-json" USING L-TEXT WS-LEN WS-ESC WS-ESC-LEN
     CALL "Larabol::response-append" USING '{"message":"'
     IF WS-ESC-LEN > 0
         CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
     END-IF
     CALL "Larabol::response-append" USING '"}'
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Response::status" USING L-STATUS
     END-IF
     GOBACK.
 END PROGRAM "Response::jsonMessage".

*> ---------------------------------------------------------------
*> Response::noContent             204 with an empty body.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Response::noContent".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 COPY "lb-response.cpy".
 PROCEDURE DIVISION.
     IF HALTED
         GOBACK
     END-IF
     MOVE 204 TO RES-STATUS
     MOVE 0 TO RES-BODY-LEN
     SET RES-IS-SET TO TRUE
     GOBACK.
 END PROGRAM "Response::noContent".

*> ---------------------------------------------------------------
*> Redirect::to URL [STATUS]
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Redirect::to".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 COPY "lb-response.cpy".
 01 WS-URL               PIC X(1024).
 LINKAGE SECTION.
 01 L-URL                PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URL OPTIONAL L-STATUS.
     IF HALTED
         GOBACK
     END-IF
     MOVE FUNCTION TRIM(L-URL) TO WS-URL
     IF WS-URL = SPACES
         MOVE "/" TO WS-URL
     END-IF
     MOVE 302 TO RES-STATUS
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Response::status" USING L-STATUS
     END-IF
     MOVE 0 TO RES-BODY-LEN
     CALL "Response::header" USING "Location" WS-URL
     SET RES-IS-SET TO TRUE
     GOBACK.
 END PROGRAM "Redirect::to".

*> ---------------------------------------------------------------
*> Redirect::route NAME [PARAM]
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Redirect::route".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-URL               PIC X(512).
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-PARAM              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME OPTIONAL L-PARAM.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::route-url" USING L-NAME L-PARAM WS-URL
     ELSE
         CALL "Larabol::route-url" USING L-NAME " " WS-URL
     END-IF
     IF RETURN-CODE NOT = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Route [" FUNCTION TRIM(L-NAME) "] not defined."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "App::abort" USING "500" WS-MESSAGE
         GOBACK
     END-IF
     CALL "Redirect::to" USING WS-URL
     GOBACK.
 END PROGRAM "Redirect::route".

*> ---------------------------------------------------------------
*> Redirect::back
*> Goes to the previous URL kept in the session, then to the
*> Referer header, then to "/".
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Redirect::back".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-URL               PIC X(1024).
 PROCEDURE DIVISION.
     MOVE SPACES TO WS-URL
     CALL "Session::get" USING "_previous.url" WS-URL
     IF WS-URL = SPACES
         CALL "Request::header" USING "referer" WS-URL
     END-IF
     IF WS-URL = SPACES
         MOVE "/" TO WS-URL
     END-IF
     CALL "Redirect::to" USING WS-URL
     GOBACK.
 END PROGRAM "Redirect::back".

*> ---------------------------------------------------------------
*> Redirect::with KEY VALUE     Flashes data for the next request.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Redirect::with".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE.
     CALL "Session::flash" USING L-KEY L-VALUE
     GOBACK.
 END PROGRAM "Redirect::with".

*> ---------------------------------------------------------------
*> App::abort STATUS [MESSAGE]      CALL "App::abort" USING "404"
*> Sets the status, and sets HALTED so the caller can GOBACK.
*> The kernel renders the error page.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "App::abort".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-STATUS             PIC X ANY LENGTH.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-STATUS OPTIONAL L-MESSAGE.
     MOVE FUNCTION NUMVAL(L-STATUS) TO RES-STATUS
     MOVE 0 TO RES-BODY-LEN
     MOVE SPACES TO RES-ERROR-MESSAGE
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         MOVE L-MESSAGE TO RES-ERROR-MESSAGE
     END-IF
     SET RES-IS-SET TO TRUE
     SET HALTED TO TRUE
     IF RES-STATUS >= 500 AND RES-ERROR-MESSAGE NOT = SPACES
         CALL "Log::error" USING RES-ERROR-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "App::abort".
