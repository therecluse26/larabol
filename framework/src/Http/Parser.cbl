*> ===============================================================
*> Larabol HTTP: request parser and response serializer.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::parse-request  RAW RAW-LEN
*> Fills LB-REQUEST from the raw bytes of an HTTP/1.x request.
*> RETURN-CODE is 1 when the request line is not valid.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::parse-request".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-request.cpy".
 01 WS-POS               PIC S9(9) COMP-5.
 01 WS-EOL               PIC S9(9) COMP-5.
 01 WS-LINE-LEN          PIC S9(9) COMP-5.
 01 WS-LINE              PIC X(8192).
 01 WS-HEAD-END          PIC S9(9) COMP-5.
 01 WS-TARGET            PIC X(4096).
 01 WS-TARGET-LEN        PIC S9(9) COMP-5.
 01 WS-Q                 PIC S9(9) COMP-5.
 01 WS-COLON             PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-J                 PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-TMP               PIC X(4096).
 01 WS-TMP-LEN           PIC S9(9) COMP-5.
 01 WS-DECODED           PIC X(4096).
 01 WS-DECODED-LEN       PIC S9(9) COMP-5.
 01 WS-NAME              PIC X(64).
 01 WS-VALUE             PIC X(4096).
 01 WS-PAIRS             PIC X(65536).
 01 WS-PAIRS-LEN         PIC S9(9) COMP-5.
 01 WS-PAIR-START        PIC S9(9) COMP-5.
 01 WS-PAIR-END          PIC S9(9) COMP-5.
 01 WS-EQ                PIC S9(9) COMP-5.
 01 WS-ACCEPT            PIC X(1024).
 01 WS-METHOD-OVERRIDE   PIC X(16).
 01 WS-COOKIE-HDR        PIC X(1024).
 01 WS-HAS-METHOD        PIC X.
 *> JSON parser state
 01 WS-JPOS              PIC S9(9) COMP-5.
 01 WS-JLEN              PIC S9(9) COMP-5.
 01 WS-JC                PIC X.
 01 WS-JSTR              PIC X(4096).
 01 WS-JSTR-LEN          PIC S9(9) COMP-5.
 01 WS-JDEPTH            PIC S9(9) COMP-5.
 01 WS-JIN-STR           PIC X.
 01 WS-JSTART            PIC S9(9) COMP-5.
 01 WS-JOK               PIC X.
 01 WS-HEX4              PIC X(4).
 01 WS-CODE              PIC S9(9) COMP-5.
 01 WS-NIB               PIC S9(9) COMP-5.
 01 WS-K                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-RAW                PIC X ANY LENGTH.
 01 L-RAW-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-RAW L-RAW-LEN.
     MOVE 0 TO RETURN-CODE
     *> --- find the end of the headers -------------------------
     MOVE 0 TO WS-HEAD-END
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I + 3 > L-RAW-LEN
         IF L-RAW(WS-I:4) = X"0D0A0D0A"
             MOVE WS-I TO WS-HEAD-END
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF WS-HEAD-END = 0
         MOVE L-RAW-LEN TO WS-HEAD-END
     END-IF
     *> --- request line ----------------------------------------
     MOVE 1 TO WS-POS
     PERFORM NEXT-LINE
     IF WS-LINE-LEN = 0
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     MOVE SPACES TO WS-TARGET
     UNSTRING WS-LINE(1:WS-LINE-LEN) DELIMITED BY ALL SPACE
         INTO REQ-METHOD WS-TARGET REQ-PROTOCOL
     END-UNSTRING
     MOVE FUNCTION UPPER-CASE(REQ-METHOD) TO REQ-METHOD
     MOVE REQ-METHOD TO REQ-REAL-METHOD
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-TARGET) TO WS-TARGET-LEN
     IF WS-TARGET-LEN = 0
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     MOVE 0 TO WS-Q
     INSPECT WS-TARGET(1:WS-TARGET-LEN) TALLYING WS-Q
         FOR CHARACTERS BEFORE INITIAL "?"
     IF WS-Q < WS-TARGET-LEN
         IF WS-Q + 2 <= WS-TARGET-LEN
             MOVE WS-TARGET(WS-Q + 2:WS-TARGET-LEN - WS-Q - 1) TO REQ-QUERY
         END-IF
     END-IF
     IF WS-Q > 0
         CALL "Larabol::urldecode" USING WS-TARGET WS-Q WS-DECODED WS-DECODED-LEN
         IF WS-DECODED-LEN > 0
             MOVE WS-DECODED(1:WS-DECODED-LEN) TO REQ-PATH
         END-IF
     ELSE
         MOVE "/" TO REQ-PATH
     END-IF
     *> Drop a trailing slash, as Laravel does: /posts/ is /posts.
     MOVE FUNCTION STORED-CHAR-LENGTH(REQ-PATH) TO WS-LEN
     IF WS-LEN > 1 AND REQ-PATH(WS-LEN:1) = "/"
         MOVE SPACE TO REQ-PATH(WS-LEN:1)
     END-IF
     *> --- headers ---------------------------------------------
     MOVE 0 TO REQ-HEADER-COUNT
     PERFORM UNTIL WS-POS > WS-HEAD-END
         PERFORM NEXT-LINE
         IF WS-LINE-LEN = 0
             EXIT PERFORM
         END-IF
         MOVE 0 TO WS-COLON
         INSPECT WS-LINE(1:WS-LINE-LEN) TALLYING WS-COLON
             FOR CHARACTERS BEFORE INITIAL ":"
         IF WS-COLON > 0 AND WS-COLON < WS-LINE-LEN
            AND REQ-HEADER-COUNT < 48
             ADD 1 TO REQ-HEADER-COUNT
             MOVE FUNCTION LOWER-CASE(WS-LINE(1:WS-COLON))
               TO REQ-HEADER-NAME(REQ-HEADER-COUNT)
             IF WS-COLON + 1 < WS-LINE-LEN
                 MOVE FUNCTION TRIM(WS-LINE(WS-COLON + 2:WS-LINE-LEN - WS-COLON - 1))
                   TO REQ-HEADER-VALUE(REQ-HEADER-COUNT)
             END-IF
         END-IF
     END-PERFORM
     *> --- body ------------------------------------------------
     MOVE 0 TO REQ-BODY-LEN
     IF WS-HEAD-END + 4 <= L-RAW-LEN
         COMPUTE REQ-BODY-LEN = L-RAW-LEN - WS-HEAD-END - 3
         IF REQ-BODY-LEN > 65536
             MOVE 65536 TO REQ-BODY-LEN
         END-IF
         MOVE L-RAW(WS-HEAD-END + 4:REQ-BODY-LEN) TO REQ-BODY
     END-IF
     *> --- well-known headers ----------------------------------
     MOVE SPACES TO WS-ACCEPT WS-COOKIE-HDR
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-HEADER-COUNT
         EVALUATE REQ-HEADER-NAME(WS-I)
             WHEN "content-type"
                 MOVE FUNCTION LOWER-CASE(REQ-HEADER-VALUE(WS-I))
                   TO REQ-CONTENT-TYPE
             WHEN "accept"
                 MOVE FUNCTION LOWER-CASE(REQ-HEADER-VALUE(WS-I)) TO WS-ACCEPT
             WHEN "cookie"
                 MOVE REQ-HEADER-VALUE(WS-I) TO WS-COOKIE-HDR
         END-EVALUATE
     END-PERFORM
     MOVE 0 TO WS-J
     INSPECT WS-ACCEPT TALLYING WS-J FOR ALL "json"
     IF WS-J > 0
         SET REQ-WANTS-JSON TO TRUE
     END-IF
     PERFORM PARSE-COOKIES
     *> --- input: query string, then body ----------------------
     MOVE 0 TO REQ-INPUT-COUNT
     MOVE FUNCTION STORED-CHAR-LENGTH(REQ-QUERY) TO WS-PAIRS-LEN
     IF WS-PAIRS-LEN > 0
         MOVE REQ-QUERY TO WS-PAIRS
         PERFORM PARSE-PAIRS
     END-IF
     IF REQ-BODY-LEN > 0
         IF REQ-CONTENT-TYPE(1:33) = "application/x-www-form-urlencoded"
             MOVE REQ-BODY(1:REQ-BODY-LEN) TO WS-PAIRS
             MOVE REQ-BODY-LEN TO WS-PAIRS-LEN
             PERFORM PARSE-PAIRS
         END-IF
         MOVE 0 TO WS-J
         INSPECT REQ-CONTENT-TYPE TALLYING WS-J FOR ALL "json"
         IF WS-J > 0
             PERFORM PARSE-JSON-BODY
         END-IF
     END-IF
     *> --- method spoofing: <input name="_method" value="DELETE">
     IF REQ-METHOD = "POST"
         MOVE "N" TO WS-HAS-METHOD
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-INPUT-COUNT
             IF REQ-INPUT-NAME(WS-I) = "_method"
                 MOVE FUNCTION UPPER-CASE(REQ-INPUT-VALUE(WS-I)(1:16))
                   TO WS-METHOD-OVERRIDE
                 MOVE "Y" TO WS-HAS-METHOD
             END-IF
         END-PERFORM
         IF WS-HAS-METHOD = "Y"
             EVALUATE WS-METHOD-OVERRIDE
                 WHEN "PUT" WHEN "PATCH" WHEN "DELETE"
                     MOVE WS-METHOD-OVERRIDE TO REQ-METHOD
             END-EVALUATE
         END-IF
     END-IF
     GOBACK.

 NEXT-LINE.
     *> Copies the line at WS-POS into WS-LINE, without CRLF.
     MOVE 0 TO WS-LINE-LEN
     MOVE WS-POS TO WS-EOL
     PERFORM UNTIL WS-EOL > L-RAW-LEN OR L-RAW(WS-EOL:1) = X"0A"
         ADD 1 TO WS-EOL
     END-PERFORM
     COMPUTE WS-LINE-LEN = WS-EOL - WS-POS
     IF WS-LINE-LEN > 0
         IF L-RAW(WS-EOL - 1:1) = X"0D"
             SUBTRACT 1 FROM WS-LINE-LEN
         END-IF
     END-IF
     IF WS-LINE-LEN > 8192
         MOVE 8192 TO WS-LINE-LEN
     END-IF
     MOVE SPACES TO WS-LINE
     IF WS-LINE-LEN > 0
         MOVE L-RAW(WS-POS:WS-LINE-LEN) TO WS-LINE
     END-IF
     COMPUTE WS-POS = WS-EOL + 1.

 PARSE-COOKIES.
     MOVE 0 TO REQ-COOKIE-COUNT
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-COOKIE-HDR) TO WS-LEN
     MOVE 1 TO WS-PAIR-START
     PERFORM UNTIL WS-PAIR-START > WS-LEN OR REQ-COOKIE-COUNT >= 16
         MOVE WS-PAIR-START TO WS-PAIR-END
         PERFORM UNTIL WS-PAIR-END > WS-LEN
                    OR WS-COOKIE-HDR(WS-PAIR-END:1) = ";"
             ADD 1 TO WS-PAIR-END
         END-PERFORM
         IF WS-PAIR-END > WS-PAIR-START
             MOVE SPACES TO WS-TMP
             MOVE WS-COOKIE-HDR(WS-PAIR-START:WS-PAIR-END - WS-PAIR-START)
               TO WS-TMP
             MOVE FUNCTION TRIM(WS-TMP) TO WS-TMP
             MOVE 0 TO WS-EQ
             INSPECT WS-TMP TALLYING WS-EQ FOR CHARACTERS BEFORE INITIAL "="
             IF WS-EQ > 0 AND WS-EQ < 4096
                 ADD 1 TO REQ-COOKIE-COUNT
                 MOVE WS-TMP(1:WS-EQ) TO REQ-COOKIE-NAME(REQ-COOKIE-COUNT)
                 MOVE WS-TMP(WS-EQ + 2:) TO REQ-COOKIE-VALUE(REQ-COOKIE-COUNT)
             END-IF
         END-IF
         COMPUTE WS-PAIR-START = WS-PAIR-END + 1
     END-PERFORM.

 PARSE-PAIRS.
     *> name=value&name=value, both sides URL-encoded.
     MOVE 1 TO WS-PAIR-START
     PERFORM UNTIL WS-PAIR-START > WS-PAIRS-LEN
         MOVE WS-PAIR-START TO WS-PAIR-END
         PERFORM UNTIL WS-PAIR-END > WS-PAIRS-LEN
                    OR WS-PAIRS(WS-PAIR-END:1) = "&"
             ADD 1 TO WS-PAIR-END
         END-PERFORM
         IF WS-PAIR-END > WS-PAIR-START
             MOVE 0 TO WS-EQ
             INSPECT WS-PAIRS(WS-PAIR-START:WS-PAIR-END - WS-PAIR-START)
                 TALLYING WS-EQ FOR CHARACTERS BEFORE INITIAL "="
             MOVE SPACES TO WS-NAME WS-VALUE
             IF WS-EQ > 0
                 MOVE SPACES TO WS-TMP
                 MOVE WS-PAIRS(WS-PAIR-START:WS-EQ) TO WS-TMP
                 MOVE WS-EQ TO WS-TMP-LEN
                 CALL "Larabol::urldecode" USING WS-TMP WS-TMP-LEN
                                                 WS-DECODED WS-DECODED-LEN
                 IF WS-DECODED-LEN > 0
                     MOVE WS-DECODED(1:WS-DECODED-LEN) TO WS-NAME
                 END-IF
                 COMPUTE WS-TMP-LEN = WS-PAIR-END - WS-PAIR-START - WS-EQ - 1
                 IF WS-TMP-LEN > 0
                     IF WS-TMP-LEN > 4096
                         MOVE 4096 TO WS-TMP-LEN
                     END-IF
                     MOVE SPACES TO WS-TMP
                     MOVE WS-PAIRS(WS-PAIR-START + WS-EQ + 1:WS-TMP-LEN) TO WS-TMP
                     CALL "Larabol::urldecode" USING WS-TMP WS-TMP-LEN
                                                     WS-DECODED WS-DECODED-LEN
                     IF WS-DECODED-LEN > 0
                         MOVE WS-DECODED(1:WS-DECODED-LEN) TO WS-VALUE
                     END-IF
                 END-IF
                 IF WS-NAME NOT = SPACES
                     PERFORM STORE-INPUT
                 END-IF
             END-IF
         END-IF
         COMPUTE WS-PAIR-START = WS-PAIR-END + 1
     END-PERFORM.

 STORE-INPUT.
     *> Later sources win, so a body value replaces a query value.
     PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > REQ-INPUT-COUNT
         IF REQ-INPUT-NAME(WS-K) = WS-NAME
             MOVE WS-VALUE TO REQ-INPUT-VALUE(WS-K)
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     IF REQ-INPUT-COUNT < 48
         ADD 1 TO REQ-INPUT-COUNT
         MOVE WS-NAME TO REQ-INPUT-NAME(REQ-INPUT-COUNT)
         MOVE WS-VALUE TO REQ-INPUT-VALUE(REQ-INPUT-COUNT)
     END-IF.

 PARSE-JSON-BODY.
     *> A flat JSON object: {"name": "Grace", "age": 85}.
     *> Nested objects and arrays are kept as raw JSON text.
     MOVE 1 TO WS-JPOS
     MOVE REQ-BODY-LEN TO WS-JLEN
     PERFORM J-SKIP-WS
     IF WS-JPOS > WS-JLEN OR REQ-BODY(WS-JPOS:1) NOT = "{"
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO WS-JPOS
     PERFORM UNTIL WS-JPOS > WS-JLEN
         PERFORM J-SKIP-WS
         IF WS-JPOS > WS-JLEN
             EXIT PERFORM
         END-IF
         IF REQ-BODY(WS-JPOS:1) = "}"
             EXIT PERFORM
         END-IF
         IF REQ-BODY(WS-JPOS:1) NOT = '"'
             EXIT PERFORM
         END-IF
         PERFORM J-STRING
         MOVE SPACES TO WS-NAME
         IF WS-JSTR-LEN > 0
             MOVE WS-JSTR(1:WS-JSTR-LEN) TO WS-NAME
         END-IF
         PERFORM J-SKIP-WS
         IF WS-JPOS > WS-JLEN OR REQ-BODY(WS-JPOS:1) NOT = ":"
             EXIT PERFORM
         END-IF
         ADD 1 TO WS-JPOS
         PERFORM J-SKIP-WS
         IF WS-JPOS > WS-JLEN
             EXIT PERFORM
         END-IF
         MOVE SPACES TO WS-VALUE
         MOVE REQ-BODY(WS-JPOS:1) TO WS-JC
         EVALUATE TRUE
             WHEN WS-JC = '"'
                 PERFORM J-STRING
                 IF WS-JSTR-LEN > 0
                     MOVE WS-JSTR(1:WS-JSTR-LEN) TO WS-VALUE
                 END-IF
             WHEN WS-JC = "{" OR WS-JC = "["
                 PERFORM J-RAW-NESTED
             WHEN OTHER
                 MOVE WS-JPOS TO WS-JSTART
                 PERFORM UNTIL WS-JPOS > WS-JLEN
                            OR REQ-BODY(WS-JPOS:1) = ","
                            OR REQ-BODY(WS-JPOS:1) = "}"
                            OR REQ-BODY(WS-JPOS:1) = SPACE
                            OR REQ-BODY(WS-JPOS:1) = X"0A"
                            OR REQ-BODY(WS-JPOS:1) = X"0D"
                            OR REQ-BODY(WS-JPOS:1) = X"09"
                     ADD 1 TO WS-JPOS
                 END-PERFORM
                 IF WS-JPOS > WS-JSTART
                     MOVE REQ-BODY(WS-JSTART:WS-JPOS - WS-JSTART) TO WS-VALUE
                 END-IF
                 EVALUATE WS-VALUE
                     WHEN "true"  MOVE "1" TO WS-VALUE
                     WHEN "false" MOVE "0" TO WS-VALUE
                     WHEN "null"  MOVE SPACES TO WS-VALUE
                 END-EVALUATE
         END-EVALUATE
         IF WS-NAME NOT = SPACES
             PERFORM STORE-INPUT
         END-IF
         PERFORM J-SKIP-WS
         IF WS-JPOS <= WS-JLEN AND REQ-BODY(WS-JPOS:1) = ","
             ADD 1 TO WS-JPOS
         END-IF
     END-PERFORM.

 J-SKIP-WS.
     PERFORM UNTIL WS-JPOS > WS-JLEN
         MOVE REQ-BODY(WS-JPOS:1) TO WS-JC
         IF WS-JC = SPACE OR WS-JC = X"0A" OR WS-JC = X"0D" OR WS-JC = X"09"
             ADD 1 TO WS-JPOS
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM.

 J-STRING.
     *> WS-JPOS is on the opening quote. Decodes into WS-JSTR.
     MOVE 0 TO WS-JSTR-LEN
     MOVE SPACES TO WS-JSTR
     ADD 1 TO WS-JPOS
     PERFORM UNTIL WS-JPOS > WS-JLEN
         MOVE REQ-BODY(WS-JPOS:1) TO WS-JC
         IF WS-JC = '"'
             ADD 1 TO WS-JPOS
             EXIT PERFORM
         END-IF
         IF WS-JC = "\" AND WS-JPOS < WS-JLEN
             ADD 1 TO WS-JPOS
             MOVE REQ-BODY(WS-JPOS:1) TO WS-JC
             EVALUATE WS-JC
                 WHEN "n" MOVE X"0A" TO WS-JC
                 WHEN "r" MOVE X"0D" TO WS-JC
                 WHEN "t" MOVE X"09" TO WS-JC
                 WHEN "b" MOVE X"08" TO WS-JC
                 WHEN "f" MOVE X"0C" TO WS-JC
                 WHEN "u"
                     PERFORM J-UNICODE
                     EXIT PERFORM CYCLE
             END-EVALUATE
         END-IF
         IF WS-JSTR-LEN < 4096
             ADD 1 TO WS-JSTR-LEN
             MOVE WS-JC TO WS-JSTR(WS-JSTR-LEN:1)
         END-IF
         ADD 1 TO WS-JPOS
     END-PERFORM.

 J-UNICODE.
     *> WS-JPOS is on the "u" of \uXXXX. Writes UTF-8.
     MOVE 0 TO WS-CODE
     IF WS-JPOS + 4 <= WS-JLEN
         MOVE REQ-BODY(WS-JPOS + 1:4) TO WS-HEX4
         PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 4
             MOVE WS-HEX4(WS-K:1) TO WS-JC
             EVALUATE TRUE
                 WHEN WS-JC >= "0" AND WS-JC <= "9"
                     COMPUTE WS-NIB = FUNCTION ORD(WS-JC) - FUNCTION ORD("0")
                 WHEN WS-JC >= "a" AND WS-JC <= "f"
                     COMPUTE WS-NIB = FUNCTION ORD(WS-JC) - FUNCTION ORD("a") + 10
                 WHEN WS-JC >= "A" AND WS-JC <= "F"
                     COMPUTE WS-NIB = FUNCTION ORD(WS-JC) - FUNCTION ORD("A") + 10
                 WHEN OTHER
                     MOVE 0 TO WS-NIB
             END-EVALUATE
             COMPUTE WS-CODE = WS-CODE * 16 + WS-NIB
         END-PERFORM
         ADD 5 TO WS-JPOS
     ELSE
         ADD 1 TO WS-JPOS
     END-IF
     IF WS-JSTR-LEN + 3 > 4096
         EXIT PARAGRAPH
     END-IF
     EVALUATE TRUE
         WHEN WS-CODE < 128
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(WS-CODE + 1) TO WS-JSTR(WS-JSTR-LEN:1)
         WHEN WS-CODE < 2048
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(192 + WS-CODE / 64 + 1) TO WS-JSTR(WS-JSTR-LEN:1)
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(128 + FUNCTION MOD(WS-CODE, 64) + 1)
               TO WS-JSTR(WS-JSTR-LEN:1)
         WHEN WS-CODE >= 55296 AND WS-CODE <= 57343
             ADD 1 TO WS-JSTR-LEN
             MOVE "?" TO WS-JSTR(WS-JSTR-LEN:1)
         WHEN OTHER
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(224 + WS-CODE / 4096 + 1) TO WS-JSTR(WS-JSTR-LEN:1)
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(128 + FUNCTION MOD(WS-CODE / 64, 64) + 1)
               TO WS-JSTR(WS-JSTR-LEN:1)
             ADD 1 TO WS-JSTR-LEN
             MOVE FUNCTION CHAR(128 + FUNCTION MOD(WS-CODE, 64) + 1)
               TO WS-JSTR(WS-JSTR-LEN:1)
     END-EVALUATE.

 J-RAW-NESTED.
     *> Keeps a nested object or array as its raw JSON text.
     MOVE WS-JPOS TO WS-JSTART
     MOVE 0 TO WS-JDEPTH
     MOVE "N" TO WS-JIN-STR
     PERFORM UNTIL WS-JPOS > WS-JLEN
         MOVE REQ-BODY(WS-JPOS:1) TO WS-JC
         EVALUATE TRUE
             WHEN WS-JIN-STR = "Y" AND WS-JC = "\"
                 ADD 1 TO WS-JPOS
             WHEN WS-JC = '"'
                 IF WS-JIN-STR = "Y"
                     MOVE "N" TO WS-JIN-STR
                 ELSE
                     MOVE "Y" TO WS-JIN-STR
                 END-IF
             WHEN WS-JIN-STR = "N" AND (WS-JC = "{" OR WS-JC = "[")
                 ADD 1 TO WS-JDEPTH
             WHEN WS-JIN-STR = "N" AND (WS-JC = "}" OR WS-JC = "]")
                 SUBTRACT 1 FROM WS-JDEPTH
         END-EVALUATE
         ADD 1 TO WS-JPOS
         IF WS-JDEPTH = 0
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF WS-JPOS > WS-JSTART
         COMPUTE WS-LEN = WS-JPOS - WS-JSTART
         IF WS-LEN > 4096
             MOVE 4096 TO WS-LEN
         END-IF
         MOVE REQ-BODY(WS-JSTART:WS-LEN) TO WS-VALUE
     END-IF.
 END PROGRAM "Larabol::parse-request".

*> ---------------------------------------------------------------
*> Larabol::serialize-response  OUT OUT-LEN HEAD-ONLY
*> Writes LB-RESPONSE as HTTP/1.1 bytes. HEAD-ONLY is "Y" for a
*> HEAD request: headers are sent, the body is not.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::serialize-response".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-LINE              PIC X(1200).
 01 WS-LINE-LEN          PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-REASON            PIC X(40).
 01 WS-NUM               PIC S9(18) COMP-5.
 01 WS-NUM-TEXT          PIC X(20).
 01 WS-NUM-LEN           PIC S9(9) COMP-5.
 01 WS-HAS-TYPE          PIC X.
 01 WS-HAS-POWERED       PIC X.
 01 WS-CRLF              PIC XX VALUE X"0D0A".
 LINKAGE SECTION.
 01 L-OUT                PIC X ANY LENGTH.
 01 L-OUT-LEN            PIC S9(9) COMP-5.
 01 L-HEAD-ONLY          PIC X.
 PROCEDURE DIVISION USING L-OUT L-OUT-LEN L-HEAD-ONLY.
     MOVE 0 TO L-OUT-LEN
     CALL "Larabol::status-text" USING RES-STATUS WS-REASON
     MOVE SPACES TO WS-LINE
     STRING "HTTP/1.1 " RES-STATUS " " FUNCTION TRIM(WS-REASON)
            DELIMITED BY SIZE INTO WS-LINE
     PERFORM EMIT-LINE
     MOVE "N" TO WS-HAS-TYPE WS-HAS-POWERED
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RES-HEADER-COUNT
         IF FUNCTION LOWER-CASE(RES-HEADER-NAME(WS-I)) = "content-type"
             MOVE "Y" TO WS-HAS-TYPE
         END-IF
         IF FUNCTION LOWER-CASE(RES-HEADER-NAME(WS-I)) = "x-powered-by"
             MOVE "Y" TO WS-HAS-POWERED
         END-IF
         MOVE SPACES TO WS-LINE
         STRING FUNCTION TRIM(RES-HEADER-NAME(WS-I)) ": "
                FUNCTION TRIM(RES-HEADER-VALUE(WS-I))
                DELIMITED BY SIZE INTO WS-LINE
         PERFORM EMIT-LINE
     END-PERFORM
     IF WS-HAS-TYPE = "N" AND RES-BODY-LEN > 0
         MOVE "Content-Type: text/html; charset=UTF-8" TO WS-LINE
         PERFORM EMIT-LINE
     END-IF
     MOVE RES-BODY-LEN TO WS-NUM
     CALL "Larabol::int-text" USING WS-NUM WS-NUM-TEXT WS-NUM-LEN
     MOVE SPACES TO WS-LINE
     STRING "Content-Length: " WS-NUM-TEXT(1:WS-NUM-LEN)
            DELIMITED BY SIZE INTO WS-LINE
     PERFORM EMIT-LINE
     MOVE "Connection: close" TO WS-LINE
     PERFORM EMIT-LINE
     *> The app can replace this header, for example in middleware.
     IF WS-HAS-POWERED = "N"
         MOVE "X-Powered-By: Larabol (GnuCOBOL)" TO WS-LINE
         PERFORM EMIT-LINE
     END-IF
     MOVE WS-CRLF TO L-OUT(L-OUT-LEN + 1:2)
     ADD 2 TO L-OUT-LEN
     IF L-HEAD-ONLY NOT = "Y" AND RES-BODY-LEN > 0
         MOVE RES-BODY(1:RES-BODY-LEN) TO L-OUT(L-OUT-LEN + 1:RES-BODY-LEN)
         ADD RES-BODY-LEN TO L-OUT-LEN
     END-IF
     GOBACK.

 EMIT-LINE.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-LINE) TO WS-LINE-LEN
     IF WS-LINE-LEN > 0
         MOVE WS-LINE(1:WS-LINE-LEN) TO L-OUT(L-OUT-LEN + 1:WS-LINE-LEN)
         ADD WS-LINE-LEN TO L-OUT-LEN
     END-IF
     MOVE WS-CRLF TO L-OUT(L-OUT-LEN + 1:2)
     ADD 2 TO L-OUT-LEN.
 END PROGRAM "Larabol::serialize-response".

*> ---------------------------------------------------------------
*> Larabol::status-text  STATUS REASON
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::status-text".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-STATUS             PIC 9(3).
 01 L-REASON             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-STATUS L-REASON.
     EVALUATE L-STATUS
         WHEN 200 MOVE "OK"                     TO L-REASON
         WHEN 201 MOVE "Created"                TO L-REASON
         WHEN 202 MOVE "Accepted"               TO L-REASON
         WHEN 204 MOVE "No Content"             TO L-REASON
         WHEN 301 MOVE "Moved Permanently"      TO L-REASON
         WHEN 302 MOVE "Found"                  TO L-REASON
         WHEN 303 MOVE "See Other"              TO L-REASON
         WHEN 304 MOVE "Not Modified"           TO L-REASON
         WHEN 307 MOVE "Temporary Redirect"     TO L-REASON
         WHEN 308 MOVE "Permanent Redirect"     TO L-REASON
         WHEN 400 MOVE "Bad Request"            TO L-REASON
         WHEN 401 MOVE "Unauthorized"           TO L-REASON
         WHEN 403 MOVE "Forbidden"              TO L-REASON
         WHEN 404 MOVE "Not Found"              TO L-REASON
         WHEN 405 MOVE "Method Not Allowed"     TO L-REASON
         WHEN 409 MOVE "Conflict"               TO L-REASON
         WHEN 413 MOVE "Content Too Large"      TO L-REASON
         WHEN 419 MOVE "Page Expired"           TO L-REASON
         WHEN 422 MOVE "Unprocessable Content"  TO L-REASON
         WHEN 429 MOVE "Too Many Requests"      TO L-REASON
         WHEN 500 MOVE "Internal Server Error"  TO L-REASON
         WHEN 503 MOVE "Service Unavailable"    TO L-REASON
         WHEN OTHER MOVE "Unknown"              TO L-REASON
     END-EVALUATE
     GOBACK.
 END PROGRAM "Larabol::status-text".
