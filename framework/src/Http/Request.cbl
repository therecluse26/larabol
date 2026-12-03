*> ===============================================================
*> Larabol HTTP: the Request facade.
*>
*>   CALL "Request::input" USING "name" WS-NAME
*>   CALL "Request::route" USING "entry" WS-ID
*>
*> Lookups set FOUND or NOT-FOUND (see prelude.cpy).
*> ===============================================================

*> ---------------------------------------------------------------
*> Request::input NAME VALUE [DEFAULT]
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::input".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE OPTIONAL L-DEFAULT.
     MOVE L-NAME TO WS-NAME
     MOVE SPACES TO L-VALUE
     SET NOT-FOUND TO TRUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-INPUT-COUNT
         IF REQ-INPUT-NAME(WS-I) = WS-NAME
             MOVE REQ-INPUT-VALUE(WS-I) TO L-VALUE
             SET FOUND TO TRUE
             GOBACK
         END-IF
     END-PERFORM
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         MOVE L-DEFAULT TO L-VALUE
     END-IF
     GOBACK.
 END PROGRAM "Request::input".

*> ---------------------------------------------------------------
*> Request::query NAME VALUE [DEFAULT]   Same store as input.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::query".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE OPTIONAL L-DEFAULT.
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         CALL "Request::input" USING L-NAME L-VALUE L-DEFAULT
     ELSE
         CALL "Request::input" USING L-NAME L-VALUE
     END-IF
     GOBACK.
 END PROGRAM "Request::query".

*> ---------------------------------------------------------------
*> Request::has NAME        Sets FOUND when the input is present.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::has".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-VALUE             PIC X(8).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Request::input" USING L-NAME WS-VALUE
     GOBACK.
 END PROGRAM "Request::has".

*> ---------------------------------------------------------------
*> Request::filled NAME     Sets FOUND when the input is not blank.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::filled".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-VALUE             PIC X(4096).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Request::input" USING L-NAME WS-VALUE
     IF WS-VALUE = SPACES
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Request::filled".

*> ---------------------------------------------------------------
*> Request::route NAME VALUE     A route parameter, like {entry}.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::route".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 01 WS-NAME              PIC X(32).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE L-NAME TO WS-NAME
     MOVE SPACES TO L-VALUE
     SET NOT-FOUND TO TRUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-PARAM-COUNT
         IF REQ-PARAM-NAME(WS-I) = WS-NAME
             MOVE REQ-PARAM-VALUE(WS-I) TO L-VALUE
             SET FOUND TO TRUE
             GOBACK
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Request::route".

*> ---------------------------------------------------------------
*> Request::header NAME VALUE    Header names are case-insensitive.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::header".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE FUNCTION LOWER-CASE(L-NAME) TO WS-NAME
     MOVE SPACES TO L-VALUE
     SET NOT-FOUND TO TRUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-HEADER-COUNT
         IF REQ-HEADER-NAME(WS-I) = WS-NAME
             MOVE REQ-HEADER-VALUE(WS-I) TO L-VALUE
             SET FOUND TO TRUE
             GOBACK
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Request::header".

*> ---------------------------------------------------------------
*> Request::cookie NAME VALUE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::cookie".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE L-NAME TO WS-NAME
     MOVE SPACES TO L-VALUE
     SET NOT-FOUND TO TRUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-COOKIE-COUNT
         IF REQ-COOKIE-NAME(WS-I) = WS-NAME
             MOVE REQ-COOKIE-VALUE(WS-I) TO L-VALUE
             SET FOUND TO TRUE
             GOBACK
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Request::cookie".

*> ---------------------------------------------------------------
*> Request::method VALUE     The method after _method spoofing.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::method".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 LINKAGE SECTION.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-VALUE.
     MOVE REQ-METHOD TO L-VALUE
     GOBACK.
 END PROGRAM "Request::method".

*> ---------------------------------------------------------------
*> Request::path VALUE      "guestbook/1" (no leading slash), or "/"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::path".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 LINKAGE SECTION.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-VALUE.
     IF REQ-PATH = "/"
         MOVE "/" TO L-VALUE
     ELSE
         MOVE REQ-PATH(2:) TO L-VALUE
     END-IF
     GOBACK.
 END PROGRAM "Request::path".

*> ---------------------------------------------------------------
*> Request::ip VALUE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::ip".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 LINKAGE SECTION.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-VALUE.
     MOVE REQ-CLIENT-IP TO L-VALUE
     GOBACK.
 END PROGRAM "Request::ip".

*> ---------------------------------------------------------------
*> Request::wantsJson       Sets FOUND for API and JSON requests.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::wantsJson".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 PROCEDURE DIVISION.
     IF REQ-WANTS-JSON
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Request::wantsJson".
