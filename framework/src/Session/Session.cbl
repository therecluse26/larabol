*> ===============================================================
*> Larabol Session.
*>
*> Sessions live in storage/framework/sessions, one text file per
*> session. The browser holds the id in the larabol_session cookie.
*> Flash data lasts for exactly one more request, as in Laravel.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::StartSession PHASE       (middleware, web group)
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::StartSession".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "lb-app.cpy".
 01 WS-COOKIE            PIC X(512).
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-J                 PIC S9(4) COMP-5.
 01 WS-VALID             PIC X.
 01 WS-PATH              PIC X(256).
 01 WS-DIR               PIC X(256).
 01 WS-LINE              PIC X(16384).
 01 WS-AGE               PIC X.
 01 WS-KEY               PIC X(64).
 01 WS-ENC               PIC X(16384).
 01 WS-ENC-LEN           PIC S9(9) COMP-5.
 01 WS-DEC               PIC X(4096).
 01 WS-DEC-LEN           PIC S9(9) COMP-5.
 01 WS-P1                PIC S9(9) COMP-5.
 01 WS-P2                PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-TOKEN             PIC X(40).
 01 WS-HEADER            PIC X(256).
 01 WS-PREV-URL          PIC X(1024).
 01 WS-LIFETIME          PIC X(16).
 01 WS-MAX-AGE           PIC 9(9).
 01 WS-RAND              PIC X(2).
 01 WS-CODE              PIC S9(4) COMP-5.
 01 WS-HI                PIC S9(4) COMP-5.
 01 WS-LO                PIC S9(4) COMP-5.
 01 WS-HEX               PIC X(16) VALUE "0123456789ABCDEF".
 LINKAGE SECTION.
 01 L-PHASE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PHASE.
     PERFORM SET-DIR
     IF L-PHASE = "before"
         PERFORM START-SESSION
     ELSE
         IF SES-STARTED
             PERFORM SAVE-SESSION
         END-IF
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.

 SET-DIR.
     IF APP-RUNNING-TESTS
         MOVE "storage/framework/testing/sessions" TO WS-DIR
     ELSE
         MOVE "storage/framework/sessions" TO WS-DIR
     END-IF.

 START-SESSION.
     INITIALIZE LB-SESSION
     CALL "Request::cookie" USING "larabol_session" WS-COOKIE
     MOVE "N" TO WS-VALID
     IF FUNCTION STORED-CHAR-LENGTH(WS-COOKIE) = 40
         MOVE "Y" TO WS-VALID
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 40
             IF NOT ((WS-COOKIE(WS-I:1) >= "A" AND WS-COOKIE(WS-I:1) <= "Z")
                  OR (WS-COOKIE(WS-I:1) >= "a" AND WS-COOKIE(WS-I:1) <= "z")
                  OR (WS-COOKIE(WS-I:1) >= "0" AND WS-COOKIE(WS-I:1) <= "9"))
                 MOVE "N" TO WS-VALID
             END-IF
         END-PERFORM
     END-IF
     IF WS-VALID = "Y"
         MOVE WS-COOKIE(1:40) TO SES-ID
         PERFORM LOAD-FILE
     ELSE
         CALL "Str::random" USING SES-ID
     END-IF
     *> Last request's new flash becomes this request's old flash.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SES-COUNT
         IF SES-AGE(WS-I) = "N"
             MOVE "O" TO SES-AGE(WS-I)
         END-IF
     END-PERFORM
     SET SES-STARTED TO TRUE
     CALL "Session::get" USING "_token" WS-TOKEN
     IF WS-TOKEN = SPACES
         CALL "Str::random" USING WS-TOKEN
         CALL "Session::put" USING "_token" WS-TOKEN
     END-IF.

 LOAD-FILE.
     PERFORM MAKE-PATH
     CALL "Larabol::text-reader" USING "open" WS-PATH
     IF RETURN-CODE NOT = 0
         EXIT PARAGRAPH
     END-IF
     PERFORM UNTIL SES-COUNT >= 96
         MOVE SPACES TO WS-LINE
         CALL "Larabol::text-reader" USING "line" WS-LINE
         IF RETURN-CODE NOT = 0
             EXIT PERFORM
         END-IF
         *> AGE|KEY|VALUE
         MOVE WS-LINE(1:1) TO WS-AGE
         MOVE 0 TO WS-P2
         INSPECT WS-LINE(3:) TALLYING WS-P2 FOR CHARACTERS BEFORE INITIAL "|"
         IF WS-P2 > 0 AND WS-P2 <= 64
             MOVE SPACES TO WS-KEY
             MOVE WS-LINE(3:WS-P2) TO WS-KEY
             MOVE SPACES TO WS-ENC
             MOVE WS-LINE(WS-P2 + 4:) TO WS-ENC
             MOVE FUNCTION STORED-CHAR-LENGTH(WS-ENC) TO WS-ENC-LEN
             PERFORM DECODE-VALUE
             ADD 1 TO SES-COUNT
             MOVE WS-KEY TO SES-KEY(SES-COUNT)
             MOVE WS-AGE TO SES-AGE(SES-COUNT)
             MOVE SPACES TO SES-VALUE(SES-COUNT)
             IF WS-DEC-LEN > 0
                 MOVE WS-DEC(1:WS-DEC-LEN) TO SES-VALUE(SES-COUNT)
             END-IF
         END-IF
     END-PERFORM
     CALL "Larabol::text-reader" USING "close".

 SAVE-SESSION.
     *> Remember the page, so Redirect::back has somewhere to go.
     IF REQ-REAL-METHOD = "GET" AND RES-STATUS = 200
        AND NOT REQ-WANTS-JSON
         MOVE SPACES TO WS-PREV-URL
         IF REQ-QUERY = SPACES
             MOVE REQ-PATH TO WS-PREV-URL
         ELSE
             STRING FUNCTION TRIM(REQ-PATH) "?" FUNCTION TRIM(REQ-QUERY)
                 DELIMITED BY SIZE INTO WS-PREV-URL
         END-IF
         CALL "Session::put" USING "_previous.url" WS-PREV-URL
     END-IF
     CALL "Larabol::mkdir-p" USING WS-DIR
     PERFORM MAKE-PATH
     CALL "Larabol::text-writer" USING "open" WS-PATH
     IF RETURN-CODE = 0
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SES-COUNT
             *> Old flash data is dropped now.
             IF SES-AGE(WS-I) NOT = "O" AND SES-KEY(WS-I) NOT = SPACES
                 MOVE FUNCTION STORED-CHAR-LENGTH(SES-VALUE(WS-I)) TO WS-LEN
                 PERFORM ENCODE-VALUE
                 MOVE SPACES TO WS-LINE
                 IF WS-ENC-LEN > 0
                     STRING SES-AGE(WS-I) "|" FUNCTION TRIM(SES-KEY(WS-I)) "|"
                            WS-ENC(1:WS-ENC-LEN)
                         DELIMITED BY SIZE INTO WS-LINE
                 ELSE
                     STRING SES-AGE(WS-I) "|" FUNCTION TRIM(SES-KEY(WS-I)) "|"
                         DELIMITED BY SIZE INTO WS-LINE
                 END-IF
                 CALL "Larabol::text-writer" USING "line" WS-LINE
             END-IF
         END-PERFORM
         CALL "Larabol::text-writer" USING "close"
     END-IF
     CALL "Config::get" USING "session.lifetime" WS-LIFETIME
     COMPUTE WS-MAX-AGE = FUNCTION NUMVAL(WS-LIFETIME) * 60
     MOVE SPACES TO WS-HEADER
     STRING "larabol_session=" SES-ID "; Max-Age=" WS-MAX-AGE
            "; Path=/; HttpOnly; SameSite=Lax"
         DELIMITED BY SIZE INTO WS-HEADER
     CALL "Response::header" USING "Set-Cookie" WS-HEADER
     *> Laravel's session lottery: 2 in 100 requests sweep old files.
     CALL "Str::random" USING WS-RAND
     IF WS-RAND(1:1) = "Z" OR WS-RAND(1:1) = "z"
         CALL "Larabol::session-gc" USING WS-DIR WS-LIFETIME
     END-IF.

 MAKE-PATH.
     MOVE SPACES TO WS-PATH
     STRING FUNCTION TRIM(WS-DIR) "/" SES-ID DELIMITED BY SIZE INTO WS-PATH.

 ENCODE-VALUE.
     *> Escapes % and every control byte as %XX, so one entry stays
     *> on one line. GnuCOBOL 3.2 rejects control bytes in a
     *> LINE SEQUENTIAL record.
     MOVE 0 TO WS-ENC-LEN
     MOVE SPACES TO WS-ENC
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-LEN
         COMPUTE WS-CODE = FUNCTION ORD(SES-VALUE(WS-I)(WS-J:1)) - 1
         IF WS-CODE < 32 OR WS-CODE = 37 OR WS-CODE = 127
             MOVE "%" TO WS-ENC(WS-ENC-LEN + 1:1)
             DIVIDE WS-CODE BY 16 GIVING WS-HI REMAINDER WS-LO
             MOVE WS-HEX(WS-HI + 1:1) TO WS-ENC(WS-ENC-LEN + 2:1)
             MOVE WS-HEX(WS-LO + 1:1) TO WS-ENC(WS-ENC-LEN + 3:1)
             ADD 3 TO WS-ENC-LEN
         ELSE
             ADD 1 TO WS-ENC-LEN
             MOVE SES-VALUE(WS-I)(WS-J:1) TO WS-ENC(WS-ENC-LEN:1)
         END-IF
     END-PERFORM.

 DECODE-VALUE.
     MOVE 0 TO WS-DEC-LEN
     MOVE SPACES TO WS-DEC
     MOVE 1 TO WS-P1
     PERFORM UNTIL WS-P1 > WS-ENC-LEN OR WS-DEC-LEN >= 4096
         ADD 1 TO WS-DEC-LEN
         IF WS-ENC(WS-P1:1) = "%" AND WS-P1 + 2 <= WS-ENC-LEN
             MOVE 0 TO WS-HI WS-LO
             INSPECT WS-HEX TALLYING WS-HI FOR CHARACTERS
                 BEFORE INITIAL WS-ENC(WS-P1 + 1:1)
             INSPECT WS-HEX TALLYING WS-LO FOR CHARACTERS
                 BEFORE INITIAL WS-ENC(WS-P1 + 2:1)
             COMPUTE WS-CODE = WS-HI * 16 + WS-LO
             MOVE FUNCTION CHAR(WS-CODE + 1) TO WS-DEC(WS-DEC-LEN:1)
             ADD 3 TO WS-P1
         ELSE
             MOVE WS-ENC(WS-P1:1) TO WS-DEC(WS-DEC-LEN:1)
             ADD 1 TO WS-P1
         END-IF
     END-PERFORM.
 END PROGRAM "Larabol::StartSession".

*> ---------------------------------------------------------------
*> Larabol::session-gc DIR LIFETIME-MINUTES
*> Deletes session files older than the lifetime.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::session-gc".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-dirlist.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-PATH              PIC X(512).
 01 WS-DETAILS.
    05 WS-FSIZE          PIC X(8) COMP-X.
    05 WS-FDAY           PIC X COMP-X.
    05 WS-FMONTH         PIC X COMP-X.
    05 WS-FYEAR          PIC X(2) COMP-X.
    05 WS-FHOUR          PIC X COMP-X.
    05 WS-FMIN           PIC X COMP-X.
    05 WS-FSEC           PIC X COMP-X.
    05 WS-FHUND          PIC X COMP-X.
 01 WS-NOW               PIC X(21).
 01 WS-NOW-MIN           PIC S9(18) COMP-5.
 01 WS-FILE-MIN          PIC S9(18) COMP-5.
 01 WS-DATE              PIC 9(8).
 01 WS-LIMIT             PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-DIR                PIC X ANY LENGTH.
 01 L-LIFETIME           PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-DIR L-LIFETIME.
     COMPUTE WS-LIMIT = FUNCTION NUMVAL(L-LIFETIME)
     MOVE FUNCTION CURRENT-DATE TO WS-NOW
     MOVE WS-NOW(1:8) TO WS-DATE
     COMPUTE WS-NOW-MIN = FUNCTION INTEGER-OF-DATE(WS-DATE) * 1440
             + FUNCTION NUMVAL(WS-NOW(9:2)) * 60 + FUNCTION NUMVAL(WS-NOW(11:2))
     CALL "Larabol::list-dir" USING L-DIR " " DIR-LIST
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > DL-COUNT
         MOVE SPACES TO WS-PATH
         STRING FUNCTION TRIM(L-DIR) "/" FUNCTION TRIM(DL-NAME(WS-I))
             DELIMITED BY SIZE INTO WS-PATH
         CALL "CBL_CHECK_FILE_EXIST" USING WS-PATH WS-DETAILS
         IF RETURN-CODE = 0
             COMPUTE WS-DATE = WS-FYEAR * 10000 + WS-FMONTH * 100 + WS-FDAY
             COMPUTE WS-FILE-MIN = FUNCTION INTEGER-OF-DATE(WS-DATE) * 1440
                     + WS-FHOUR * 60 + WS-FMIN
             IF WS-NOW-MIN - WS-FILE-MIN > WS-LIMIT
                 CALL "Larabol::delete-file" USING WS-PATH
             END-IF
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::session-gc".

*> ---------------------------------------------------------------
*> Larabol::VerifyCsrfToken PHASE     (middleware, web group)
*> POST, PUT, PATCH, and DELETE must send the session token as
*> _token or as the X-CSRF-TOKEN header. Tests skip this check,
*> as Laravel does.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::VerifyCsrfToken".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 COPY "lb-app.cpy".
 01 WS-SENT              PIC X(256).
 01 WS-TOKEN             PIC X(256).
 LINKAGE SECTION.
 01 L-PHASE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PHASE.
     IF L-PHASE NOT = "before" OR APP-RUNNING-TESTS
         GOBACK
     END-IF
     IF REQ-REAL-METHOD = "GET" OR REQ-REAL-METHOD = "HEAD"
        OR REQ-REAL-METHOD = "OPTIONS"
         GOBACK
     END-IF
     CALL "Request::input" USING "_token" WS-SENT
     IF WS-SENT = SPACES
         CALL "Request::header" USING "x-csrf-token" WS-SENT
     END-IF
     CALL "Session::token" USING WS-TOKEN
     IF WS-SENT = SPACES OR WS-SENT NOT = WS-TOKEN
         CALL "App::abort" USING "419" "CSRF token mismatch."
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::VerifyCsrfToken".

*> ===============================================================
*> The Session facade.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::session-find KEY INDEX     INDEX is 0 when missing.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::session-find".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-KEY               PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-INDEX              PIC S9(4) COMP-5.
 PROCEDURE DIVISION USING L-KEY L-INDEX.
     MOVE L-KEY TO WS-KEY
     MOVE 0 TO L-INDEX
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SES-COUNT
         IF SES-KEY(WS-I) = WS-KEY
             MOVE WS-I TO L-INDEX
             GOBACK
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::session-find".

*> ---------------------------------------------------------------
*> Larabol::session-store KEY VALUE AGE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::session-store".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-AGE                PIC X.
 PROCEDURE DIVISION USING L-KEY L-VALUE L-AGE.
     CALL "Larabol::session-find" USING L-KEY WS-I
     IF WS-I = 0
         IF SES-COUNT >= 96
             GOBACK
         END-IF
         ADD 1 TO SES-COUNT
         MOVE SES-COUNT TO WS-I
         MOVE L-KEY TO SES-KEY(WS-I)
     END-IF
     MOVE L-VALUE TO SES-VALUE(WS-I)
     MOVE L-AGE TO SES-AGE(WS-I)
     GOBACK.
 END PROGRAM "Larabol::session-store".

*> ---------------------------------------------------------------
*> Session::get KEY VALUE [DEFAULT]     Sets FOUND or NOT-FOUND.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 COPY "prelude.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-DEFAULT            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE OPTIONAL L-DEFAULT.
     MOVE SPACES TO L-VALUE
     CALL "Larabol::session-find" USING L-KEY WS-I
     IF WS-I > 0
         MOVE SES-VALUE(WS-I) TO L-VALUE
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
         IF NUMBER-OF-CALL-PARAMETERS >= 3
             MOVE L-DEFAULT TO L-VALUE
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Session::get".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::has".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY.
     CALL "Larabol::session-find" USING L-KEY WS-I
     IF WS-I > 0
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Session::has".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::put".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE.
     CALL "Larabol::session-store" USING L-KEY L-VALUE "P"
     GOBACK.
 END PROGRAM "Session::put".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::flash".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY L-VALUE.
     CALL "Larabol::session-store" USING L-KEY L-VALUE "N"
     GOBACK.
 END PROGRAM "Session::flash".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::forget".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY.
     CALL "Larabol::session-find" USING L-KEY WS-I
     IF WS-I > 0
         MOVE SPACES TO SES-KEY(WS-I) SES-VALUE(WS-I)
     END-IF
     GOBACK.
 END PROGRAM "Session::forget".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::token".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-VALUE.
     CALL "Session::get" USING "_token" L-VALUE
     GOBACK.
 END PROGRAM "Session::token".

*> ---------------------------------------------------------------
*> Session::regenerate     New session id, same data.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::regenerate".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 PROCEDURE DIVISION.
     CALL "Str::random" USING SES-ID
     GOBACK.
 END PROGRAM "Session::regenerate".

*> ---------------------------------------------------------------
*> Session::flush          Removes everything except the token.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Session::flush".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 PROCEDURE DIVISION.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SES-COUNT
         IF SES-KEY(WS-I) NOT = "_token"
             MOVE SPACES TO SES-KEY(WS-I) SES-VALUE(WS-I)
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Session::flush".
