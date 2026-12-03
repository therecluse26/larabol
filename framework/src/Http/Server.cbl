*> ===============================================================
*> Larabol development server: ./artisan serve
*>
*> PHP has `php -S`. COBOL has the C library. This server calls
*> socket(2), bind(2), listen(2), and accept(2), then forks one
*> child per connection, like a pre-2000 CGI server. The child
*> parses the request, runs the kernel, sends the response, and
*> exits. Children are reaped by the kernel (SIGCHLD is ignored).
*>
*> Files in public/ are sent as-is, like Laravel's server.php.
*> This server is for development. It is also for production, if
*> your production is a meme.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::serve".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 01 WS-HOST              PIC X(64).
 01 WS-HOST-Z            PIC X(65).
 01 WS-PORT              PIC 9(5).
 01 WS-PORT-EDIT         PIC Z(4)9.
 01 WS-TRY-PORTS         PIC X.
 01 WS-TRIES             PIC S9(4) COMP-5.
 01 WS-BOUND             PIC X.
 01 WS-LISTEN-FD         PIC S9(9) COMP-5.
 01 WS-CLIENT-FD         PIC S9(9) COMP-5.
 01 WS-RC                PIC S9(9) COMP-5.
 01 WS-PID               PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 01 WS-INT-SIZE          PIC S9(9) COMP-5 VALUE 4.
 01 WS-TV-SIZE           PIC S9(9) COMP-5 VALUE 16.
 01 WS-SIG-IGN           PIC S9(18) COMP-5 VALUE 1.
 01 WS-SIG-DFL           PIC S9(18) COMP-5 VALUE 0.
 01 WS-NULL-PTR          USAGE POINTER VALUE NULL.
 01 WS-ADDR.
    05 WS-ADDR-FAMILY    PIC X(2) VALUE X"0200".
    05 WS-ADDR-PORT      PIC X(2).
    05 WS-ADDR-IP        PIC X(4).
    05 FILLER            PIC X(8) VALUE LOW-VALUES.
 01 WS-PEER.
    05 FILLER            PIC X(4).
    05 WS-PEER-ADDR      PIC X(4).
    05 FILLER            PIC X(8).
 01 WS-PEER-LEN          PIC S9(9) COMP-5.
 01 WS-PEER-IP           PIC X(46).
 01 WS-TIMEVAL.
    05 WS-TV-SEC         PIC S9(18) COMP-5 VALUE 5.
    05 WS-TV-USEC        PIC S9(18) COMP-5 VALUE 0.
 01 WS-IN                PIC X(98304).
 01 WS-IN-LEN            PIC S9(9) COMP-5.
 01 WS-ROOM              PIC S9(18) COMP-5.
 01 WS-N                 PIC S9(9) COMP-5.
 01 WS-HEAD-END          PIC S9(9) COMP-5.
 01 WS-EXPECT            PIC S9(9) COMP-5.
 01 WS-HEAD-LOWER        PIC X(16384).
 01 WS-POS               PIC S9(9) COMP-5.
 01 WS-CL-TEXT           PIC X(20).
 01 WS-CL                PIC S9(9) COMP-5.
 01 WS-TOO-LARGE         PIC X.
 01 WS-OUT               PIC X(300000).
 01 WS-OUT-LEN           PIC S9(9) COMP-5.
 01 WS-SENT              PIC S9(9) COMP-5.
 01 WS-LEFT              PIC S9(18) COMP-5.
 01 WS-SEND-FLAGS        PIC S9(9) COMP-5 VALUE 16384.
 01 WS-HEAD-ONLY         PIC X.
 01 WS-T0                PIC S9(18) COMP-5.
 01 WS-T1                PIC S9(18) COMP-5.
 01 WS-ELAPSED           PIC S9(18) COMP-5.
 01 WS-MS                PIC X(32).
 01 WS-STATUS-TEXT       PIC 9(3).
 01 WS-NOW               PIC X(21).
 01 WS-LOG-LEFT          PIC X(200).
 01 WS-LOG-RIGHT         PIC X(64).
 01 WS-MESSAGE           PIC X(256).
 01 WS-STATIC            PIC X.
 01 WS-STATIC-PATH       PIC X(1100).
 01 WS-IS-FILE           PIC X.
 01 WS-EXT               PIC X(16).
 01 WS-DOT               PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-HITS              PIC S9(9) COMP-5.
 01 WS-TYPE              PIC X(64).
 LINKAGE SECTION.
 01 L-HOST               PIC X ANY LENGTH.
 01 L-PORT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-HOST OPTIONAL L-PORT.
     MOVE "127.0.0.1" TO WS-HOST
     MOVE 8000 TO WS-PORT
     MOVE "Y" TO WS-TRY-PORTS
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         IF L-HOST NOT = SPACES
             MOVE L-HOST TO WS-HOST
         END-IF
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         IF L-PORT NOT = SPACES
             COMPUTE WS-PORT = FUNCTION NUMVAL(L-PORT)
             MOVE "N" TO WS-TRY-PORTS
         END-IF
     END-IF
     IF WS-HOST = "localhost"
         MOVE "127.0.0.1" TO WS-HOST
     END-IF
     SET APP-SERVING TO TRUE

     MOVE SPACES TO WS-HOST-Z
     STRING FUNCTION TRIM(WS-HOST) X"00" DELIMITED BY SIZE INTO WS-HOST-Z
     CALL "inet_pton" USING BY VALUE 2 BY REFERENCE WS-HOST-Z
          BY REFERENCE WS-ADDR-IP RETURNING WS-RC
     IF WS-RC NOT = 1
         MOVE SPACES TO WS-MESSAGE
         STRING "The host [" FUNCTION TRIM(WS-HOST)
                "] is not an IPv4 address." DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF

     *> Ctrl+C ends the server at once. Children are reaped for us.
     CALL "signal" USING BY VALUE 2 BY VALUE WS-SIG-DFL
     CALL "signal" USING BY VALUE 15 BY VALUE WS-SIG-DFL
     CALL "signal" USING BY VALUE 17 BY VALUE WS-SIG-IGN

     MOVE "N" TO WS-BOUND
     PERFORM VARYING WS-TRIES FROM 1 BY 1
             UNTIL WS-TRIES > 10 OR WS-BOUND = "Y"
         PERFORM OPEN-LISTENER
         IF WS-BOUND = "N"
             IF WS-TRY-PORTS = "N"
                 EXIT PERFORM
             END-IF
             ADD 1 TO WS-PORT
         END-IF
     END-PERFORM
     IF WS-BOUND = "N"
         MOVE WS-PORT TO WS-PORT-EDIT
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed to listen on " FUNCTION TRIM(WS-HOST) ":"
                FUNCTION TRIM(WS-PORT-EDIT) " (reason: Address already in use)."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF

     MOVE WS-PORT TO WS-PORT-EDIT
     MOVE SPACES TO WS-MESSAGE
     STRING "Server running on [http://" FUNCTION TRIM(WS-HOST) ":"
            FUNCTION TRIM(WS-PORT-EDIT) "]."
         DELIMITED BY SIZE INTO WS-MESSAGE
     CALL "Console::info" USING WS-MESSAGE
     DISPLAY "  Press Ctrl+C to stop the server"
     DISPLAY " "
     CALL "fflush" USING BY VALUE WS-NULL-PTR

     PERFORM UNTIL 1 = 0
         MOVE 16 TO WS-PEER-LEN
         CALL "accept" USING BY VALUE WS-LISTEN-FD BY REFERENCE WS-PEER
              BY REFERENCE WS-PEER-LEN RETURNING WS-CLIENT-FD
         IF WS-CLIENT-FD >= 0
             CALL "fflush" USING BY VALUE WS-NULL-PTR
             CALL "fork" RETURNING WS-PID
             EVALUATE TRUE
                 WHEN WS-PID = 0
                     CALL "close" USING BY VALUE WS-LISTEN-FD
                     PERFORM HANDLE-CONNECTION
                     CALL "close" USING BY VALUE WS-CLIENT-FD
                     CALL "fflush" USING BY VALUE WS-NULL-PTR
                     CALL "_exit" USING BY VALUE 0
                 WHEN WS-PID < 0
                     *> No fork: serve it in this process.
                     PERFORM HANDLE-CONNECTION
                     CALL "close" USING BY VALUE WS-CLIENT-FD
                 WHEN OTHER
                     CALL "close" USING BY VALUE WS-CLIENT-FD
             END-EVALUATE
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.

 OPEN-LISTENER.
     CALL "socket" USING BY VALUE 2 BY VALUE 1 BY VALUE 0
          RETURNING WS-LISTEN-FD
     IF WS-LISTEN-FD < 0
         EXIT PARAGRAPH
     END-IF
     CALL "setsockopt" USING BY VALUE WS-LISTEN-FD BY VALUE 1 BY VALUE 2
          BY REFERENCE WS-ONE BY VALUE WS-INT-SIZE RETURNING WS-RC
     MOVE FUNCTION CHAR(FUNCTION INTEGER(WS-PORT / 256) + 1)
       TO WS-ADDR-PORT(1:1)
     MOVE FUNCTION CHAR(FUNCTION MOD(WS-PORT, 256) + 1)
       TO WS-ADDR-PORT(2:1)
     CALL "bind" USING BY VALUE WS-LISTEN-FD BY REFERENCE WS-ADDR
          BY VALUE 16 RETURNING WS-RC
     IF WS-RC NOT = 0
         CALL "close" USING BY VALUE WS-LISTEN-FD
         EXIT PARAGRAPH
     END-IF
     CALL "listen" USING BY VALUE WS-LISTEN-FD BY VALUE 128 RETURNING WS-RC
     IF WS-RC NOT = 0
         CALL "close" USING BY VALUE WS-LISTEN-FD
         EXIT PARAGRAPH
     END-IF
     MOVE "Y" TO WS-BOUND.

 HANDLE-CONNECTION.
     CALL "Larabol::microtime" USING WS-T0
     CALL "setsockopt" USING BY VALUE WS-CLIENT-FD BY VALUE 1 BY VALUE 20
          BY REFERENCE WS-TIMEVAL BY VALUE WS-TV-SIZE RETURNING WS-RC
     PERFORM READ-REQUEST
     IF WS-IN-LEN = 0
         EXIT PARAGRAPH
     END-IF
     CALL "Larabol::reset-request"
     MOVE SPACES TO WS-PEER-IP
     CALL "inet_ntop" USING BY VALUE 2 BY REFERENCE WS-PEER-ADDR
          BY REFERENCE WS-PEER-IP BY VALUE 46
     INSPECT WS-PEER-IP REPLACING ALL X"00" BY SPACE
     MOVE WS-PEER-IP TO REQ-CLIENT-IP
     EVALUATE TRUE
         WHEN WS-TOO-LARGE = "Y"
             MOVE "GET" TO REQ-METHOD REQ-REAL-METHOD
             MOVE "/" TO REQ-PATH
             CALL "App::abort" USING "413"
             CALL "Larabol::render-error"
         WHEN OTHER
             CALL "Larabol::parse-request" USING WS-IN WS-IN-LEN
             IF RETURN-CODE NOT = 0
                 CALL "App::abort" USING "400"
                 CALL "Larabol::render-error"
             ELSE
                 PERFORM TRY-STATIC
                 IF WS-STATIC = "N"
                     CALL "Larabol::handle"
                 END-IF
             END-IF
     END-EVALUATE
     MOVE "N" TO WS-HEAD-ONLY
     IF REQ-REAL-METHOD = "HEAD"
         MOVE "Y" TO WS-HEAD-ONLY
     END-IF
     CALL "Larabol::serialize-response" USING WS-OUT WS-OUT-LEN WS-HEAD-ONLY
     PERFORM SEND-RESPONSE
     CALL "Larabol::microtime" USING WS-T1
     PERFORM LOG-REQUEST.

 READ-REQUEST.
     MOVE 0 TO WS-IN-LEN
     MOVE -1 TO WS-EXPECT
     MOVE "N" TO WS-TOO-LARGE
     PERFORM UNTIL 1 = 0
         COMPUTE WS-ROOM = LENGTH OF WS-IN - WS-IN-LEN
         IF WS-ROOM <= 0
             IF WS-EXPECT < 0 OR WS-IN-LEN < WS-EXPECT
                 MOVE "Y" TO WS-TOO-LARGE
             END-IF
             EXIT PERFORM
         END-IF
         CALL "recv" USING BY VALUE WS-CLIENT-FD
              BY REFERENCE WS-IN(WS-IN-LEN + 1:1)
              BY VALUE WS-ROOM BY VALUE 0 RETURNING WS-N
         IF WS-N <= 0
             EXIT PERFORM
         END-IF
         ADD WS-N TO WS-IN-LEN
         IF WS-EXPECT < 0
             PERFORM FIND-HEAD-END
         END-IF
         IF WS-EXPECT >= 0 AND WS-IN-LEN >= WS-EXPECT
             EXIT PERFORM
         END-IF
     END-PERFORM.

 FIND-HEAD-END.
     MOVE 0 TO WS-HEAD-END
     INSPECT WS-IN(1:WS-IN-LEN) TALLYING WS-HEAD-END
         FOR CHARACTERS BEFORE INITIAL X"0D0A0D0A"
     IF WS-HEAD-END + 4 > WS-IN-LEN
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO WS-CL
     IF WS-HEAD-END > 0 AND WS-HEAD-END <= LENGTH OF WS-HEAD-LOWER
         MOVE SPACES TO WS-HEAD-LOWER
         MOVE FUNCTION LOWER-CASE(WS-IN(1:WS-HEAD-END)) TO WS-HEAD-LOWER
         MOVE 0 TO WS-POS
         INSPECT WS-HEAD-LOWER TALLYING WS-POS
             FOR CHARACTERS BEFORE INITIAL "content-length:"
         IF WS-POS + 16 < WS-HEAD-END
             MOVE SPACES TO WS-CL-TEXT
             UNSTRING WS-HEAD-LOWER(WS-POS + 16:) DELIMITED BY X"0D"
                 INTO WS-CL-TEXT
             IF FUNCTION TEST-NUMVAL(WS-CL-TEXT) = 0
                 COMPUTE WS-CL = FUNCTION NUMVAL(WS-CL-TEXT)
             END-IF
         END-IF
     END-IF
     COMPUTE WS-EXPECT = WS-HEAD-END + 4 + WS-CL
     IF WS-EXPECT > LENGTH OF WS-IN
         MOVE "Y" TO WS-TOO-LARGE
         MOVE WS-IN-LEN TO WS-EXPECT
     END-IF.

 TRY-STATIC.
     MOVE "N" TO WS-STATIC
     IF REQ-METHOD NOT = "GET" AND REQ-METHOD NOT = "HEAD"
         EXIT PARAGRAPH
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(REQ-PATH) TO WS-LEN
     IF WS-LEN < 2 OR REQ-PATH(WS-LEN:1) = "/"
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO WS-HITS
     INSPECT REQ-PATH(1:WS-LEN) TALLYING WS-HITS FOR ALL ".."
     IF WS-HITS > 0
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO WS-STATIC-PATH
     STRING "public" REQ-PATH(1:WS-LEN) DELIMITED BY SIZE INTO WS-STATIC-PATH
     CALL "Larabol::is-regular-file" USING WS-STATIC-PATH WS-IS-FILE
     IF WS-IS-FILE NOT = "Y"
         EXIT PARAGRAPH
     END-IF
     MOVE "Y" TO WS-STATIC
     *> The extension is the text after the last dot.
     MOVE 0 TO WS-DOT
     PERFORM VARYING WS-I FROM WS-LEN BY -1 UNTIL WS-I < 1
         IF REQ-PATH(WS-I:1) = "."
             MOVE WS-I TO WS-DOT
             EXIT PERFORM
         END-IF
         IF REQ-PATH(WS-I:1) = "/"
             EXIT PERFORM
         END-IF
     END-PERFORM
     MOVE SPACES TO WS-EXT
     IF WS-DOT > 0 AND WS-DOT < WS-LEN
         MOVE FUNCTION LOWER-CASE(REQ-PATH(WS-DOT + 1:WS-LEN - WS-DOT))
           TO WS-EXT
     END-IF
     EVALUATE WS-EXT
         WHEN "css"   MOVE "text/css; charset=UTF-8" TO WS-TYPE
         WHEN "js"    MOVE "text/javascript; charset=UTF-8" TO WS-TYPE
         WHEN "html"  MOVE "text/html; charset=UTF-8" TO WS-TYPE
         WHEN "txt"   MOVE "text/plain; charset=UTF-8" TO WS-TYPE
         WHEN "json"  MOVE "application/json" TO WS-TYPE
         WHEN "svg"   MOVE "image/svg+xml" TO WS-TYPE
         WHEN "png"   MOVE "image/png" TO WS-TYPE
         WHEN "jpg"
         WHEN "jpeg"  MOVE "image/jpeg" TO WS-TYPE
         WHEN "gif"   MOVE "image/gif" TO WS-TYPE
         WHEN "webp"  MOVE "image/webp" TO WS-TYPE
         WHEN "ico"   MOVE "image/x-icon" TO WS-TYPE
         WHEN "woff2" MOVE "font/woff2" TO WS-TYPE
         WHEN "cbl"
         WHEN "cpy"   MOVE "text/x-cobol; charset=UTF-8" TO WS-TYPE
         WHEN OTHER   MOVE "application/octet-stream" TO WS-TYPE
     END-EVALUATE
     MOVE 200 TO RES-STATUS
     CALL "Larabol::read-file" USING WS-STATIC-PATH RES-BODY RES-BODY-LEN
     IF RETURN-CODE NOT = 0
         MOVE 0 TO RES-BODY-LEN
         CALL "App::abort" USING "500" "The file is too large for the Larabol server."
         CALL "Larabol::render-error"
         EXIT PARAGRAPH
     END-IF
     CALL "Response::header" USING "Content-Type" WS-TYPE
     CALL "Response::header" USING "Cache-Control" "public, max-age=3600"
     SET RES-IS-SET TO TRUE.

 SEND-RESPONSE.
     MOVE 0 TO WS-SENT
     PERFORM UNTIL WS-SENT >= WS-OUT-LEN
         COMPUTE WS-LEFT = WS-OUT-LEN - WS-SENT
         CALL "send" USING BY VALUE WS-CLIENT-FD
              BY REFERENCE WS-OUT(WS-SENT + 1:1)
              BY VALUE WS-LEFT BY VALUE WS-SEND-FLAGS RETURNING WS-N
         IF WS-N <= 0
             EXIT PERFORM
         END-IF
         ADD WS-N TO WS-SENT
     END-PERFORM.

 LOG-REQUEST.
     *> The console shows local time, as `php artisan serve` does.
     MOVE FUNCTION CURRENT-DATE TO WS-NOW
     COMPUTE WS-ELAPSED = WS-T1 - WS-T0
     CALL "Larabol::format-ms" USING WS-ELAPSED WS-MS
     MOVE RES-STATUS TO WS-STATUS-TEXT
     MOVE SPACES TO WS-LOG-LEFT WS-LOG-RIGHT
     STRING WS-NOW(1:4) "-" WS-NOW(5:2) "-" WS-NOW(7:2) " "
            WS-NOW(9:2) ":" WS-NOW(11:2) ":" WS-NOW(13:2) " "
            FUNCTION TRIM(REQ-REAL-METHOD) " "
            FUNCTION TRIM(REQ-PATH)
         DELIMITED BY SIZE INTO WS-LOG-LEFT
     IF FUNCTION STORED-CHAR-LENGTH(WS-LOG-LEFT) > 60
         MOVE "..." TO WS-LOG-LEFT(58:3)
         MOVE SPACES TO WS-LOG-LEFT(61:)
     END-IF
     STRING WS-STATUS-TEXT " ~ " FUNCTION TRIM(WS-MS)
         DELIMITED BY SIZE INTO WS-LOG-RIGHT
     CALL "Console::twoColumn" USING WS-LOG-LEFT WS-LOG-RIGHT.
 END PROGRAM "Larabol::serve".
