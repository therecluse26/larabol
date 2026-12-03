*> ===============================================================
*> Larabol testing, in the style of Pest.
*>
*>   PROCEDURE DIVISION.
*>       CALL "Test::uses" USING "RefreshDatabase"
*>
*>       CALL "Test::it" USING "shows the guestbook"
*>           CALL "Test::get" USING "/guestbook"
*>           CALL "Assert::ok"
*>           CALL "Assert::see" USING "Sign the guestbook"
*>
*>       CALL "Test::it" USING "stores an entry"
*>           CALL "Test::post" USING "/guestbook" "name=Grace&message=Hi"
*>           CALL "Assert::redirect" USING "/guestbook"
*>           CALL "Assert::databaseHas" USING "entries" "name" "Grace"
*>       GOBACK.
*>
*> A test case runs until the next Test::it. COBOL has no
*> exceptions, so after the first failed assertion the other
*> assertions of that case do nothing.
*>
*> Test files live in tests/Feature and tests/Unit.
*> ./artisan test runs them all.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::test-runner [FILTER]
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-runner".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-test.cpy".
 COPY "lb-dirlist.cpy".
 01 WS-FILTER            PIC X(128).
 01 WS-FILTER-LEN        PIC S9(9) COMP-5.
 01 WS-DIRS.
    05 FILLER            PIC X(16) VALUE "tests/Unit".
    05 FILLER            PIC X(16) VALUE "tests/Feature".
 01 WS-DIR-TABLE REDEFINES WS-DIRS.
    05 WS-DIR            PIC X(16) OCCURS 2.
 01 WS-D                 PIC S9(4) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-J                 PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-HITS              PIC S9(9) COMP-5.
 01 WS-FILES             PIC S9(4) COMP-5.
 01 WS-PATH              PIC X(512).
 01 WS-PROGRAM           PIC X(31).
 01 WS-BASE              PIC X(128).
 01 WS-GROUP             PIC X(16).
 01 WS-COLORS            PIC X.
 01 WS-LINE              PIC X(1024).
 01 WS-PTR               PIC S9(9) COMP-5.
 01 WS-T0                PIC S9(18) COMP-5.
 01 WS-T1                PIC S9(18) COMP-5.
 01 WS-SECONDS           PIC 9(6)V99.
 01 WS-SECONDS-EDIT      PIC Z(5)9.99.
 01 WS-NUM-EDIT          PIC Z(8)9.
 01 WS-RULE              PIC X(240).
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-FILTER             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-FILTER.
     MOVE SPACES TO WS-FILTER
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         MOVE L-FILTER TO WS-FILTER
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-FILTER) TO WS-FILTER-LEN
     CALL "Larabol::console-colors" USING WS-COLORS
     CALL "Larabol::test-boot"
     MOVE 0 TO TS-PASSED TS-FAILED TS-RISKY TS-ASSERTIONS
               TS-FAILURE-COUNT WS-FILES
     CALL "Larabol::microtime" USING WS-T0
     PERFORM VARYING WS-D FROM 1 BY 1 UNTIL WS-D > 2
         MOVE 0 TO DL-COUNT
         CALL "Larabol::list-dir" USING WS-DIR(WS-D) ".cbl" DIR-LIST
         MOVE SPACES TO WS-GROUP
         MOVE WS-DIR(WS-D)(7:10) TO WS-GROUP
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > DL-COUNT
             PERFORM RUN-FILE
         END-PERFORM
     END-PERFORM
     CALL "Larabol::microtime" USING WS-T1
     IF WS-FILES = 0
         CALL "Console::info" USING "No tests found."
         MOVE 0 TO RETURN-CODE
         GOBACK
     END-IF
     PERFORM SHOW-FAILURES
     PERFORM SHOW-SUMMARY
     IF TS-FAILED > 0
         MOVE 1 TO RETURN-CODE
     ELSE
         MOVE 0 TO RETURN-CODE
     END-IF
     GOBACK.

 RUN-FILE.
     MOVE FUNCTION STORED-CHAR-LENGTH(DL-NAME(WS-I)) TO WS-LEN
     IF WS-LEN <= 4
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO WS-BASE
     MOVE DL-NAME(WS-I)(1:WS-LEN - 4) TO WS-BASE
     IF WS-FILTER-LEN > 0
         MOVE 0 TO WS-HITS
         INSPECT WS-BASE TALLYING WS-HITS FOR ALL WS-FILTER(1:WS-FILTER-LEN)
         IF WS-HITS = 0
             EXIT PARAGRAPH
         END-IF
     END-IF
     ADD 1 TO WS-FILES
     MOVE SPACES TO WS-PATH TS-FILE-NAME WS-PROGRAM
     STRING FUNCTION TRIM(WS-DIR(WS-D)) "/" DL-NAME(WS-I)(1:WS-LEN)
         DELIMITED BY SIZE INTO WS-PATH
     STRING "Tests\" FUNCTION TRIM(WS-GROUP) "\" FUNCTION TRIM(WS-BASE)
         DELIMITED BY SIZE INTO TS-FILE-NAME
     MOVE 0 TO TS-LINE-COUNT
     MOVE "N" TO TS-FILE-FAILED-FLAG TS-CASE-ACTIVE-FLAG TS-REFRESH-FLAG
     MOVE SPACES TO TS-COOKIE
     CALL "Larabol::program-id-of" USING WS-PATH WS-PROGRAM
     IF WS-PROGRAM = SPACES
         MOVE "No PROGRAM-ID in this test file." TO WS-MESSAGE
         PERFORM FILE-LEVEL-FAILURE
     ELSE
         CALL WS-PROGRAM
             ON EXCEPTION
                 MOVE SPACES TO WS-MESSAGE
                 STRING "Test program [" FUNCTION TRIM(WS-PROGRAM)
                        "] is not compiled into artisan. Run make."
                     DELIMITED BY SIZE INTO WS-MESSAGE
                 PERFORM FILE-LEVEL-FAILURE
         END-CALL
         CALL "Larabol::test-close-case"
     END-IF
     PERFORM SHOW-FILE.

 FILE-LEVEL-FAILURE.
     CALL "Test::test" USING "the test file loads"
     CALL "Larabol::test-fail" USING WS-MESSAGE
     CALL "Larabol::test-close-case".

 SHOW-FILE.
     DISPLAY " "
     MOVE SPACES TO WS-LINE
     IF WS-COLORS = "Y"
         IF TS-FILE-FAILED
             STRING "   " X"1B" "[37;41;1m FAIL " X"1B" "[0m "
                    FUNCTION TRIM(TS-FILE-NAME)
                 DELIMITED BY SIZE INTO WS-LINE
         ELSE
             STRING "   " X"1B" "[30;42;1m PASS " X"1B" "[0m "
                    FUNCTION TRIM(TS-FILE-NAME)
                 DELIMITED BY SIZE INTO WS-LINE
         END-IF
     ELSE
         IF TS-FILE-FAILED
             STRING "   FAIL  " FUNCTION TRIM(TS-FILE-NAME)
                 DELIMITED BY SIZE INTO WS-LINE
         ELSE
             STRING "   PASS  " FUNCTION TRIM(TS-FILE-NAME)
                 DELIMITED BY SIZE INTO WS-LINE
         END-IF
     END-IF
     DISPLAY FUNCTION TRIM(WS-LINE TRAILING)
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > TS-LINE-COUNT
         DISPLAY FUNCTION TRIM(TS-LINE(WS-J) TRAILING)
     END-PERFORM.

 SHOW-FAILURES.
     *> A rule of 76 box-drawing characters, 3 bytes each.
     MOVE SPACES TO WS-RULE
     MOVE 1 TO WS-PTR
     PERFORM 76 TIMES
         STRING X"E29480" DELIMITED BY SIZE INTO WS-RULE WITH POINTER WS-PTR
     END-PERFORM
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > TS-FAILURE-COUNT
         DISPLAY " "
         IF WS-COLORS = "Y"
             DISPLAY "  " X"1B" "[90m" FUNCTION TRIM(WS-RULE) X"1B" "[0m"
             DISPLAY "  " X"1B" "[37;41;1m FAILED " X"1B" "[0m "
                     FUNCTION TRIM(TS-FAILURE-TITLE(WS-J))
         ELSE
             DISPLAY "  " FUNCTION TRIM(WS-RULE)
             DISPLAY "   FAILED  " FUNCTION TRIM(TS-FAILURE-TITLE(WS-J))
         END-IF
         DISPLAY "  " FUNCTION TRIM(TS-FAILURE-MESSAGE(WS-J))
     END-PERFORM.

 SHOW-SUMMARY.
     DISPLAY " "
     MOVE SPACES TO WS-LINE
     MOVE 1 TO WS-PTR
     STRING "  Tests:    " DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     IF TS-FAILED > 0
         MOVE TS-FAILED TO WS-NUM-EDIT
         IF WS-COLORS = "Y"
             STRING X"1B" "[31;1m" FUNCTION TRIM(WS-NUM-EDIT) " failed"
                    X"1B" "[0m, "
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         ELSE
             STRING FUNCTION TRIM(WS-NUM-EDIT) " failed, "
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         END-IF
     END-IF
     IF TS-RISKY > 0
         MOVE TS-RISKY TO WS-NUM-EDIT
         IF WS-COLORS = "Y"
             STRING X"1B" "[33;1m" FUNCTION TRIM(WS-NUM-EDIT) " risky"
                    X"1B" "[0m, "
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         ELSE
             STRING FUNCTION TRIM(WS-NUM-EDIT) " risky, "
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         END-IF
     END-IF
     MOVE TS-PASSED TO WS-NUM-EDIT
     IF WS-COLORS = "Y"
         STRING X"1B" "[32;1m" FUNCTION TRIM(WS-NUM-EDIT) " passed"
                X"1B" "[0m"
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     ELSE
         STRING FUNCTION TRIM(WS-NUM-EDIT) " passed"
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     MOVE TS-ASSERTIONS TO WS-NUM-EDIT
     STRING " (" FUNCTION TRIM(WS-NUM-EDIT) " assertions)"
         DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     DISPLAY WS-LINE(1:WS-PTR - 1)
     COMPUTE WS-SECONDS ROUNDED = (WS-T1 - WS-T0) / 1000000
     MOVE WS-SECONDS TO WS-SECONDS-EDIT
     DISPLAY "  Duration: " FUNCTION TRIM(WS-SECONDS-EDIT) "s"
     DISPLAY " "
     *> Laravel tests use the array session driver. Larabol uses
     *> files, so it removes the test sessions after the run.
     CALL "Larabol::session-gc" USING "storage/framework/testing/sessions" "-1".
 END PROGRAM "Larabol::test-runner".

*> ---------------------------------------------------------------
*> Larabol::test-boot
*> Points the app at the test database, like phpunit.xml does.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-boot".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 PROCEDURE DIVISION.
     SET APP-RUNNING-TESTS TO TRUE
     CALL "Config::set" USING "app.env" "testing"
     MOVE "storage/framework/testing/database" TO APP-DB-PATH
     CALL "Config::set" USING "database.path" APP-DB-PATH
     CALL "Larabol::schema-forget"
     CALL "Larabol::mkdir-p" USING APP-DB-PATH
     CALL "Larabol::mkdir-p" USING "storage/framework/testing/sessions"
     *> A lifetime of -1 minutes removes the sessions of an old run.
     CALL "Larabol::session-gc" USING "storage/framework/testing/sessions" "-1"
     GOBACK.
 END PROGRAM "Larabol::test-boot".

*> ---------------------------------------------------------------
*> Test::uses TRAIT    "RefreshDatabase" migrates fresh before
*> every test case in the file.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::uses".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 LINKAGE SECTION.
 01 L-TRAIT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TRAIT.
     IF L-TRAIT = "RefreshDatabase"
         SET TS-REFRESH-EACH TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Test::uses".

*> ---------------------------------------------------------------
*> Test::it DESCRIPTION      it('does something', fn () => ...)
*> Test::test DESCRIPTION    test('something', fn () => ...)
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::it".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-NAME              PIC X(128).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     MOVE SPACES TO WS-NAME
     STRING "it " FUNCTION TRIM(L-NAME) DELIMITED BY SIZE INTO WS-NAME
     CALL "Test::test" USING WS-NAME
     GOBACK.
 END PROGRAM "Test::it".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::test".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     CALL "Larabol::test-close-case"
     MOVE FUNCTION TRIM(L-NAME) TO TS-CASE-NAME
     SET TS-CASE-ACTIVE TO TRUE
     MOVE "N" TO TS-CASE-FAILED-FLAG
     MOVE SPACES TO TS-CASE-MESSAGE TS-COOKIE
     MOVE 0 TO TS-CASE-ASSERTIONS
     CALL "Larabol::microtime" USING TS-CASE-START
     CALL "Larabol::reset-request"
     IF TS-REFRESH-EACH
         CALL "Test::refreshDatabase"
     END-IF
     GOBACK.
 END PROGRAM "Test::test".

*> ---------------------------------------------------------------
*> Larabol::test-close-case    Records the result of the case.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-close-case".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 01 WS-COLORS            PIC X.
 01 WS-NOW               PIC S9(18) COMP-5.
 01 WS-SECONDS           PIC 9(4)V99.
 01 WS-SECONDS-EDIT      PIC Z(3)9.99.
 01 WS-DURATION          PIC X(12).
 01 WS-DUR-LEN           PIC S9(9) COMP-5.
 01 WS-NAME-LEN          PIC S9(9) COMP-5.
 01 WS-PAD               PIC S9(9) COMP-5.
 01 WS-SPACES            PIC X(80) VALUE SPACES.
 01 WS-LINE              PIC X(640).
 01 WS-PTR               PIC S9(9) COMP-5.
 01 WS-SYMBOL            PIC X(3).
 01 WS-SYMBOL-COLOR      PIC X(8).
 01 WS-SUFFIX            PIC X(64).
 PROCEDURE DIVISION.
     IF NOT TS-CASE-ACTIVE
         GOBACK
     END-IF
     MOVE "N" TO TS-CASE-ACTIVE-FLAG
     CALL "Larabol::console-colors" USING WS-COLORS
     CALL "Larabol::microtime" USING WS-NOW
     COMPUTE WS-SECONDS ROUNDED = (WS-NOW - TS-CASE-START) / 1000000
     MOVE WS-SECONDS TO WS-SECONDS-EDIT
     MOVE SPACES TO WS-DURATION WS-SUFFIX
     STRING FUNCTION TRIM(WS-SECONDS-EDIT) "s" DELIMITED BY SIZE
         INTO WS-DURATION
     EVALUATE TRUE
         WHEN TS-CASE-FAILED
             MOVE X"E2A8AF" TO WS-SYMBOL
             MOVE "31;1" TO WS-SYMBOL-COLOR
             ADD 1 TO TS-FAILED
             SET TS-FILE-FAILED TO TRUE
             IF TS-FAILURE-COUNT < 32
                 ADD 1 TO TS-FAILURE-COUNT
                 MOVE SPACES TO TS-FAILURE-TITLE(TS-FAILURE-COUNT)
                 STRING FUNCTION TRIM(TS-FILE-NAME) " > "
                        FUNCTION TRIM(TS-CASE-NAME)
                     DELIMITED BY SIZE INTO TS-FAILURE-TITLE(TS-FAILURE-COUNT)
                 MOVE TS-CASE-MESSAGE TO TS-FAILURE-MESSAGE(TS-FAILURE-COUNT)
             END-IF
         WHEN TS-CASE-ASSERTIONS = 0
             MOVE "!  " TO WS-SYMBOL
             MOVE "33;1" TO WS-SYMBOL-COLOR
             MOVE " -> This test did not perform any assertions" TO WS-SUFFIX
             ADD 1 TO TS-RISKY
         WHEN OTHER
             MOVE X"E29C93" TO WS-SYMBOL
             MOVE "32;1" TO WS-SYMBOL-COLOR
             ADD 1 TO TS-PASSED
     END-EVALUATE
     MOVE FUNCTION STORED-CHAR-LENGTH(TS-CASE-NAME) TO WS-NAME-LEN
     ADD FUNCTION STORED-CHAR-LENGTH(WS-SUFFIX) TO WS-NAME-LEN
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-DURATION) TO WS-DUR-LEN
     COMPUTE WS-PAD = 80 - 4 - WS-NAME-LEN - WS-DUR-LEN - 2
     IF WS-PAD < 1
         MOVE 1 TO WS-PAD
     END-IF
     MOVE SPACES TO WS-LINE
     MOVE 1 TO WS-PTR
     IF WS-COLORS = "Y"
         STRING "  " X"1B" "[" FUNCTION TRIM(WS-SYMBOL-COLOR) "m"
                FUNCTION TRIM(WS-SYMBOL) X"1B" "[0m "
                FUNCTION TRIM(TS-CASE-NAME)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         IF WS-SUFFIX NOT = SPACES
             STRING X"1B" "[33m" WS-SUFFIX(1:FUNCTION STORED-CHAR-LENGTH(WS-SUFFIX))
                    X"1B" "[0m"
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         END-IF
         STRING WS-SPACES(1:WS-PAD) X"1B" "[90m"
                WS-DURATION(1:WS-DUR-LEN) X"1B" "[0m"
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     ELSE
         STRING "  " FUNCTION TRIM(WS-SYMBOL) " " FUNCTION TRIM(TS-CASE-NAME)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         IF WS-SUFFIX NOT = SPACES
             STRING WS-SUFFIX(1:FUNCTION STORED-CHAR-LENGTH(WS-SUFFIX))
                 DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
         END-IF
         STRING WS-SPACES(1:WS-PAD) WS-DURATION(1:WS-DUR-LEN)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     IF TS-LINE-COUNT < 64
         ADD 1 TO TS-LINE-COUNT
         MOVE WS-LINE TO TS-LINE(TS-LINE-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Larabol::test-close-case".

*> ---------------------------------------------------------------
*> Larabol::test-fail MESSAGE    Fails the current case once.
*> Larabol::test-check FLAG      FLAG is "Y" when an assertion
*>                               should run. It counts it.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-fail".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 LINKAGE SECTION.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MESSAGE.
     IF NOT TS-CASE-FAILED
         SET TS-CASE-FAILED TO TRUE
         MOVE L-MESSAGE TO TS-CASE-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Larabol::test-fail".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-check".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 LINKAGE SECTION.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-FLAG.
     IF TS-CASE-FAILED
         MOVE "N" TO L-FLAG
     ELSE
         MOVE "Y" TO L-FLAG
         ADD 1 TO TS-ASSERTIONS TS-CASE-ASSERTIONS
     END-IF
     GOBACK.
 END PROGRAM "Larabol::test-check".

*> ---------------------------------------------------------------
*> Test::refreshDatabase    migrate:fresh, without the output.
*> Test::seed [SEEDER]      db:seed, without the output.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::refreshDatabase".
 DATA DIVISION.
 PROCEDURE DIVISION.
     CALL "Larabol::migrator" USING "fresh" "Y"
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING
              "RefreshDatabase: the migrations failed. See the message above."
     END-IF
     CALL "Larabol::reset-request"
     GOBACK.
 END PROGRAM "Test::refreshDatabase".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::seed".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-SEEDER             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-SEEDER.
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         CALL "Larabol::seed" USING L-SEEDER "Y"
     ELSE
         CALL "Larabol::seed" USING " " "Y"
     END-IF
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING
              "The seeder failed. See the message above."
     END-IF
     CALL "Larabol::reset-request"
     GOBACK.
 END PROGRAM "Test::seed".

*> ---------------------------------------------------------------
*> Larabol::test-request METHOD URI BODY KIND
*> Sends a request through the kernel, with no socket. KIND is
*> "form" or "json". The response stays in LB-RESPONSE.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::test-request".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-test.cpy".
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 01 WS-RAW               PIC X(98304).
 01 WS-RAW-LEN           PIC S9(9) COMP-5.
 01 WS-PTR               PIC S9(9) COMP-5.
 01 WS-BODY-LEN          PIC S9(9) COMP-5.
 01 WS-NUM               PIC S9(18) COMP-5.
 01 WS-NUM-TEXT          PIC X(20).
 01 WS-NUM-LEN           PIC S9(9) COMP-5.
 01 WS-CRLF              PIC XX VALUE X"0D0A".
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-SEMI              PIC S9(9) COMP-5.
 01 WS-URI-LEN           PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-METHOD             PIC X ANY LENGTH.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 01 L-KIND               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-METHOD L-URI L-BODY L-KIND.
     CALL "Larabol::reset-request"
     MOVE FUNCTION STORED-CHAR-LENGTH(L-BODY) TO WS-BODY-LEN
     MOVE FUNCTION STORED-CHAR-LENGTH(L-URI) TO WS-URI-LEN
     MOVE SPACES TO WS-RAW
     MOVE 1 TO WS-PTR
     STRING FUNCTION TRIM(L-METHOD) " " DELIMITED BY SIZE
         INTO WS-RAW WITH POINTER WS-PTR
     IF WS-URI-LEN > 0
         STRING L-URI(1:WS-URI-LEN) DELIMITED BY SIZE
             INTO WS-RAW WITH POINTER WS-PTR
     ELSE
         STRING "/" DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     END-IF
     STRING " HTTP/1.1" WS-CRLF
            "Host: localhost" WS-CRLF
            "User-Agent: Larabol-Test" WS-CRLF
         DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     IF L-KIND = "json"
         STRING "Accept: application/json" WS-CRLF
             DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     ELSE
         STRING "Accept: text/html,application/xhtml+xml" WS-CRLF
             DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     END-IF
     IF WS-BODY-LEN > 0
         IF L-KIND = "json"
             STRING "Content-Type: application/json" WS-CRLF
                 DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
         ELSE
             STRING "Content-Type: application/x-www-form-urlencoded" WS-CRLF
                 DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
         END-IF
         MOVE WS-BODY-LEN TO WS-NUM
         CALL "Larabol::int-text" USING WS-NUM WS-NUM-TEXT WS-NUM-LEN
         STRING "Content-Length: " WS-NUM-TEXT(1:WS-NUM-LEN) WS-CRLF
             DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     END-IF
     IF TS-COOKIE NOT = SPACES
         STRING "Cookie: " FUNCTION TRIM(TS-COOKIE) WS-CRLF
             DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     END-IF
     STRING WS-CRLF DELIMITED BY SIZE INTO WS-RAW WITH POINTER WS-PTR
     IF WS-BODY-LEN > 0
         STRING L-BODY(1:WS-BODY-LEN) DELIMITED BY SIZE
             INTO WS-RAW WITH POINTER WS-PTR
     END-IF
     COMPUTE WS-RAW-LEN = WS-PTR - 1
     MOVE "127.0.0.1" TO REQ-CLIENT-IP
     CALL "Larabol::parse-request" USING WS-RAW WS-RAW-LEN
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING "The test request could not be parsed."
         GOBACK
     END-IF
     CALL "Larabol::handle"
     *> The cookie jar keeps the session cookie for the next request.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RES-HEADER-COUNT
         IF FUNCTION LOWER-CASE(RES-HEADER-NAME(WS-I)) = "set-cookie"
             MOVE 0 TO WS-SEMI
             INSPECT RES-HEADER-VALUE(WS-I) TALLYING WS-SEMI
                 FOR CHARACTERS BEFORE INITIAL ";"
             IF WS-SEMI > 0 AND WS-SEMI <= 128
                 MOVE SPACES TO TS-COOKIE
                 MOVE RES-HEADER-VALUE(WS-I)(1:WS-SEMI) TO TS-COOKIE
             END-IF
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::test-request".

*> ---------------------------------------------------------------
*> The test client.
*>   Test::get URI                 Test::getJson URI
*>   Test::post URI [BODY]         Test::postJson URI [BODY]
*>   Test::put URI [BODY]          Test::putJson URI [BODY]
*>   Test::patch URI [BODY]        Test::patchJson URI [BODY]
*>   Test::delete URI [BODY]       Test::deleteJson URI [BODY]
*>   Test::followRedirect
*> A form BODY is "name=Grace&message=Hello". A JSON BODY is
*> '{"name":"Grace"}'.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::get".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI.
     CALL "Larabol::test-request" USING "GET" L-URI " " "form"
     GOBACK.
 END PROGRAM "Test::get".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::getJson".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI.
     CALL "Larabol::test-request" USING "GET" L-URI " " "json"
     GOBACK.
 END PROGRAM "Test::getJson".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::post".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "POST" L-URI L-BODY "form"
     ELSE
         CALL "Larabol::test-request" USING "POST" L-URI " " "form"
     END-IF
     GOBACK.
 END PROGRAM "Test::post".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::postJson".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "POST" L-URI L-BODY "json"
     ELSE
         CALL "Larabol::test-request" USING "POST" L-URI " " "json"
     END-IF
     GOBACK.
 END PROGRAM "Test::postJson".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::put".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "PUT" L-URI L-BODY "form"
     ELSE
         CALL "Larabol::test-request" USING "PUT" L-URI " " "form"
     END-IF
     GOBACK.
 END PROGRAM "Test::put".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::putJson".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "PUT" L-URI L-BODY "json"
     ELSE
         CALL "Larabol::test-request" USING "PUT" L-URI " " "json"
     END-IF
     GOBACK.
 END PROGRAM "Test::putJson".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::patch".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "PATCH" L-URI L-BODY "form"
     ELSE
         CALL "Larabol::test-request" USING "PATCH" L-URI " " "form"
     END-IF
     GOBACK.
 END PROGRAM "Test::patch".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::patchJson".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "PATCH" L-URI L-BODY "json"
     ELSE
         CALL "Larabol::test-request" USING "PATCH" L-URI " " "json"
     END-IF
     GOBACK.
 END PROGRAM "Test::patchJson".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::delete".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "DELETE" L-URI L-BODY "form"
     ELSE
         CALL "Larabol::test-request" USING "DELETE" L-URI " " "form"
     END-IF
     GOBACK.
 END PROGRAM "Test::delete".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::deleteJson".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-BODY               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI OPTIONAL L-BODY.
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         CALL "Larabol::test-request" USING "DELETE" L-URI L-BODY "json"
     ELSE
         CALL "Larabol::test-request" USING "DELETE" L-URI " " "json"
     END-IF
     GOBACK.
 END PROGRAM "Test::deleteJson".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Test::followRedirect".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LOCATION          PIC X(1024).
 01 WS-SLASH             PIC S9(9) COMP-5.
 01 WS-URI               PIC X(1024).
 PROCEDURE DIVISION.
     MOVE SPACES TO WS-LOCATION
     CALL "Larabol::response-header" USING "Location" WS-LOCATION
     IF WS-LOCATION = SPACES
         CALL "Larabol::test-fail" USING
              "Test::followRedirect: the response has no Location header."
         GOBACK
     END-IF
     *> http://host/path becomes /path.
     MOVE WS-LOCATION TO WS-URI
     IF WS-LOCATION(1:7) = "http://" OR WS-LOCATION(1:8) = "https://"
         MOVE 0 TO WS-SLASH
         INSPECT WS-LOCATION(9:) TALLYING WS-SLASH
             FOR CHARACTERS BEFORE INITIAL "/"
         MOVE SPACES TO WS-URI
         IF WS-SLASH + 9 <= 1024
             MOVE WS-LOCATION(WS-SLASH + 9:) TO WS-URI
         END-IF
         IF WS-URI = SPACES
             MOVE "/" TO WS-URI
         END-IF
     END-IF
     CALL "Larabol::test-request" USING "GET" WS-URI " " "form"
     GOBACK.
 END PROGRAM "Test::followRedirect".

*> ---------------------------------------------------------------
*> Larabol::response-header NAME VALUE    Spaces when not set.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::response-header".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-NAME              PIC X(64).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE SPACES TO L-VALUE
     MOVE FUNCTION LOWER-CASE(L-NAME) TO WS-NAME
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RES-HEADER-COUNT
         IF FUNCTION LOWER-CASE(RES-HEADER-NAME(WS-I)) = WS-NAME
             MOVE RES-HEADER-VALUE(WS-I) TO L-VALUE
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::response-header".

*> ===============================================================
*> Assertions on the response.
*> ===============================================================

*> Assert::status CODE    $response->assertStatus(200)
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::status".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-RUN               PIC X.
 01 WS-EXPECTED          PIC 9(3).
 01 WS-MESSAGE           PIC X(512).
 01 WS-FIRST             PIC X(512).
 LINKAGE SECTION.
 01 L-CODE               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-CODE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     COMPUTE WS-EXPECTED = FUNCTION NUMVAL(L-CODE)
     IF RES-STATUS NOT = WS-EXPECTED
         MOVE SPACES TO WS-MESSAGE
         STRING "Expected response status code [" WS-EXPECTED
                "] but received " RES-STATUS "."
             DELIMITED BY SIZE INTO WS-MESSAGE
         IF RES-ERROR-MESSAGE NOT = SPACES
             MOVE WS-MESSAGE TO WS-FIRST
             MOVE SPACES TO WS-MESSAGE
             STRING FUNCTION TRIM(WS-FIRST) " " FUNCTION TRIM(RES-ERROR-MESSAGE)
                 DELIMITED BY SIZE INTO WS-MESSAGE
         END-IF
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::status".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::ok".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "200"
     GOBACK.
 END PROGRAM "Assert::ok".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::created".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "201"
     GOBACK.
 END PROGRAM "Assert::created".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::noContent".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "204"
     GOBACK.
 END PROGRAM "Assert::noContent".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::forbidden".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "403"
     GOBACK.
 END PROGRAM "Assert::forbidden".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::notFound".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "404"
     GOBACK.
 END PROGRAM "Assert::notFound".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::methodNotAllowed".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "405"
     GOBACK.
 END PROGRAM "Assert::methodNotAllowed".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::unprocessable".
 PROCEDURE DIVISION.
     CALL "Assert::status" USING "422"
     GOBACK.
 END PROGRAM "Assert::unprocessable".

*> ---------------------------------------------------------------
*> Assert::redirect [URI]    A 3xx, and the Location when given.
*> The URI can be "/path" or the full URL.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::redirect".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-RUN               PIC X.
 01 WS-LOCATION          PIC X(1024).
 01 WS-EXPECTED          PIC X(1024).
 01 WS-APP-URL           PIC X(256).
 01 WS-FULL              PIC X(1024).
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-URI.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     IF RES-STATUS NOT = 201 AND NOT = 301 AND NOT = 302 AND NOT = 303
        AND NOT = 307 AND NOT = 308
         MOVE SPACES TO WS-MESSAGE
         STRING "Expected response status code [201, 301, 302, 303, 307, 308]"
                " but received " RES-STATUS "."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
         GOBACK
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS < 1
         GOBACK
     END-IF
     CALL "Larabol::response-header" USING "Location" WS-LOCATION
     MOVE FUNCTION TRIM(L-URI) TO WS-EXPECTED
     CALL "Config::get" USING "app.url" WS-APP-URL
     MOVE SPACES TO WS-FULL
     STRING FUNCTION TRIM(WS-APP-URL) FUNCTION TRIM(WS-EXPECTED)
         DELIMITED BY SIZE INTO WS-FULL
     IF WS-LOCATION NOT = WS-EXPECTED AND WS-LOCATION NOT = WS-FULL
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that the redirect to ["
                FUNCTION TRIM(WS-LOCATION) "] is to ["
                FUNCTION TRIM(WS-EXPECTED) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::redirect".

*> ---------------------------------------------------------------
*> Larabol::body-contains TEXT ESCAPE FLAG
*> FLAG is "Y" when the response body holds TEXT. ESCAPE "Y"
*> looks for the HTML-escaped text, as assertSee does.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::body-contains".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-NEEDLE            PIC X(4096).
 01 WS-NEEDLE-LEN        PIC S9(9) COMP-5.
 01 WS-HITS              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-ESCAPE             PIC X ANY LENGTH.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-TEXT L-ESCAPE L-FLAG.
     MOVE "N" TO L-FLAG
     MOVE FUNCTION STORED-CHAR-LENGTH(L-TEXT) TO WS-LEN
     IF WS-LEN = 0
         MOVE "Y" TO L-FLAG
         GOBACK
     END-IF
     IF L-ESCAPE = "Y"
         CALL "Larabol::escape-html" USING L-TEXT WS-LEN WS-NEEDLE WS-NEEDLE-LEN
     ELSE
         MOVE L-TEXT(1:WS-LEN) TO WS-NEEDLE
         MOVE WS-LEN TO WS-NEEDLE-LEN
     END-IF
     IF WS-NEEDLE-LEN = 0 OR WS-NEEDLE-LEN > RES-BODY-LEN
         GOBACK
     END-IF
     MOVE 0 TO WS-HITS
     INSPECT RES-BODY(1:RES-BODY-LEN) TALLYING WS-HITS
         FOR ALL WS-NEEDLE(1:WS-NEEDLE-LEN)
     IF WS-HITS > 0
         MOVE "Y" TO L-FLAG
     END-IF
     GOBACK.
 END PROGRAM "Larabol::body-contains".

*> Assert::see TEXT [ESCAPE]    Assert::dontSee TEXT [ESCAPE]
*> The text is HTML-escaped first, as in Laravel. Pass "false" as
*> ESCAPE to look for raw HTML: assertSee('<b>', false).
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::see".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RUN               PIC X.
 01 WS-HAS               PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-ESCAPE            PIC X.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-ESCAPE             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT OPTIONAL L-ESCAPE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     MOVE "Y" TO WS-ESCAPE
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         IF L-ESCAPE = "false" OR L-ESCAPE = "N"
             MOVE "N" TO WS-ESCAPE
         END-IF
     END-IF
     CALL "Larabol::body-contains" USING L-TEXT WS-ESCAPE WS-HAS
     IF WS-HAS = "N"
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that the response contains ["
                FUNCTION TRIM(L-TEXT) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::see".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::dontSee".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RUN               PIC X.
 01 WS-HAS               PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-ESCAPE            PIC X.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-ESCAPE             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT OPTIONAL L-ESCAPE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     MOVE "Y" TO WS-ESCAPE
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         IF L-ESCAPE = "false" OR L-ESCAPE = "N"
             MOVE "N" TO WS-ESCAPE
         END-IF
     END-IF
     CALL "Larabol::body-contains" USING L-TEXT WS-ESCAPE WS-HAS
     IF WS-HAS = "Y"
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that the response does not contain ["
                FUNCTION TRIM(L-TEXT) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::dontSee".

*> ---------------------------------------------------------------
*> Assert::jsonFragment TEXT    The JSON body holds TEXT as-is:
*>   CALL "Assert::jsonFragment" USING '"name":"Grace"'
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::jsonFragment".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-RUN               PIC X.
 01 WS-HAS               PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-SHOW              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     CALL "Larabol::body-contains" USING L-TEXT "N" WS-HAS
     IF WS-HAS = "N"
         MOVE RES-BODY-LEN TO WS-SHOW
         IF WS-SHOW > 200
             MOVE 200 TO WS-SHOW
         END-IF
         MOVE SPACES TO WS-MESSAGE
         IF WS-SHOW > 0
             STRING "Unable to find JSON fragment [" FUNCTION TRIM(L-TEXT)
                    "] within [" RES-BODY(1:WS-SHOW) "]."
                 DELIMITED BY SIZE INTO WS-MESSAGE
         ELSE
             STRING "Unable to find JSON fragment [" FUNCTION TRIM(L-TEXT)
                    "] in an empty response."
                 DELIMITED BY SIZE INTO WS-MESSAGE
         END-IF
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::jsonFragment".

*> ---------------------------------------------------------------
*> Assert::jsonCount N    The JSON body is an array of N items.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::jsonCount".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 01 WS-RUN               PIC X.
 01 WS-EXPECTED          PIC 9(9).
 01 WS-COUNT             PIC 9(9).
 01 WS-DEPTH             PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-IN-STRING         PIC X.
 01 WS-SEEN-VALUE        PIC X.
 01 WS-C                 PIC X.
 01 WS-EXP-EDIT          PIC Z(8)9.
 01 WS-CNT-EDIT          PIC Z(8)9.
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-COUNT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COUNT.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     COMPUTE WS-EXPECTED = FUNCTION NUMVAL(L-COUNT)
     MOVE 0 TO WS-COUNT WS-DEPTH
     MOVE "N" TO WS-IN-STRING WS-SEEN-VALUE
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RES-BODY-LEN
         MOVE RES-BODY(WS-I:1) TO WS-C
         EVALUATE TRUE
             WHEN WS-IN-STRING = "Y"
                 IF WS-C = "\"
                     ADD 1 TO WS-I
                 ELSE
                     IF WS-C = '"'
                         MOVE "N" TO WS-IN-STRING
                     END-IF
                 END-IF
             WHEN WS-C = '"'
                 MOVE "Y" TO WS-IN-STRING
                 IF WS-DEPTH = 1
                     MOVE "Y" TO WS-SEEN-VALUE
                 END-IF
             WHEN WS-C = "[" OR WS-C = "{"
                 IF WS-DEPTH = 1
                     MOVE "Y" TO WS-SEEN-VALUE
                 END-IF
                 ADD 1 TO WS-DEPTH
             WHEN WS-C = "]" OR WS-C = "}"
                 SUBTRACT 1 FROM WS-DEPTH
             WHEN WS-C = "," AND WS-DEPTH = 1
                 ADD 1 TO WS-COUNT
             WHEN WS-C NOT = SPACE AND WS-DEPTH = 1
                 MOVE "Y" TO WS-SEEN-VALUE
         END-EVALUATE
     END-PERFORM
     IF WS-SEEN-VALUE = "Y"
         ADD 1 TO WS-COUNT
     END-IF
     IF WS-COUNT NOT = WS-EXPECTED
         MOVE WS-EXPECTED TO WS-EXP-EDIT
         MOVE WS-COUNT TO WS-CNT-EDIT
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed to assert that the response count matched the expected "
                FUNCTION TRIM(WS-EXP-EDIT) ". Found " FUNCTION TRIM(WS-CNT-EDIT) "."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::jsonCount".

*> Assert::header NAME [VALUE]
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::header".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RUN               PIC X.
 01 WS-VALUE             PIC X(1024).
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME OPTIONAL L-VALUE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     CALL "Larabol::response-header" USING L-NAME WS-VALUE
     MOVE SPACES TO WS-MESSAGE
     IF WS-VALUE = SPACES
         STRING "Header [" FUNCTION TRIM(L-NAME)
                "] not present on response."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
         GOBACK
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         IF WS-VALUE NOT = L-VALUE
             STRING "Header [" FUNCTION TRIM(L-NAME) "] was found, but value ["
                    FUNCTION TRIM(WS-VALUE) "] does not match ["
                    FUNCTION TRIM(L-VALUE) "]."
                 DELIMITED BY SIZE INTO WS-MESSAGE
             CALL "Larabol::test-fail" USING WS-MESSAGE
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Assert::header".

*> ---------------------------------------------------------------
*> Assert::sessionHas KEY [VALUE]
*> Assert::sessionHasErrors FIELD
*> Assert::sessionHasNoErrors
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::sessionHas".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-RUN               PIC X.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-KEY                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KEY OPTIONAL L-VALUE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     CALL "Larabol::session-find" USING L-KEY WS-I
     MOVE SPACES TO WS-MESSAGE
     IF WS-I = 0
         STRING "Session is missing expected key [" FUNCTION TRIM(L-KEY) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
         GOBACK
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         IF SES-VALUE(WS-I) NOT = L-VALUE
             STRING "Session key [" FUNCTION TRIM(L-KEY) "] is ["
                    FUNCTION TRIM(SES-VALUE(WS-I)) "], not ["
                    FUNCTION TRIM(L-VALUE) "]."
                 DELIMITED BY SIZE INTO WS-MESSAGE
             CALL "Larabol::test-fail" USING WS-MESSAGE
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Assert::sessionHas".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::sessionHasErrors".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RUN               PIC X.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-KEY               PIC X(80).
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-FIELD.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     MOVE SPACES TO WS-KEY WS-MESSAGE
     STRING "_errors." FUNCTION TRIM(L-FIELD) DELIMITED BY SIZE INTO WS-KEY
     CALL "Larabol::session-find" USING WS-KEY WS-I
     IF WS-I = 0
         STRING "Session missing error: " FUNCTION TRIM(L-FIELD)
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::sessionHasErrors".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::sessionHasNoErrors".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-session.cpy".
 01 WS-RUN               PIC X.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-MESSAGE           PIC X(512).
 PROCEDURE DIVISION.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     CALL "Larabol::session-find" USING "_errors" WS-I
     IF WS-I > 0
         IF SES-VALUE(WS-I) NOT = SPACES
             MOVE SPACES TO WS-MESSAGE
             STRING "Session has unexpected errors: "
                    SES-VALUE(WS-I)(1:200)
                 DELIMITED BY SIZE INTO WS-MESSAGE
             INSPECT WS-MESSAGE REPLACING ALL X"0A" BY " "
             CALL "Larabol::test-fail" USING WS-MESSAGE
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Assert::sessionHasNoErrors".

*> ---------------------------------------------------------------
*> Larabol::db-count-where TABLE COL VALUE [COL2 VALUE2] COUNT OK
*> Counts rows for the database assertions.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::db-count-where".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "lb-db.cpy".
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-COL                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-COL2               PIC X ANY LENGTH.
 01 L-VALUE2             PIC X ANY LENGTH.
 01 L-COUNT              PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-TABLE L-COL L-VALUE L-COL2 L-VALUE2 L-COUNT.
     INITIALIZE LB-QUERY
     MOVE FUNCTION TRIM(L-TABLE) TO QB-TABLE
     IF L-COL NOT = SPACES
         CALL "Query::where" USING L-COL L-VALUE
     END-IF
     IF L-COL2 NOT = SPACES
         CALL "Query::where" USING L-COL2 L-VALUE2
     END-IF
     CALL "Larabol::db" USING "count"
     IF DB-OK
         MOVE DB-AFFECTED TO L-COUNT
         MOVE 0 TO RETURN-CODE
     ELSE
         MOVE 0 TO L-COUNT
         MOVE 1 TO RETURN-CODE
     END-IF
     GOBACK.
 END PROGRAM "Larabol::db-count-where".

*> Assert::databaseHas TABLE COLUMN VALUE [COLUMN VALUE]
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::databaseHas".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 01 WS-RUN               PIC X.
 01 WS-COUNT             PIC S9(9) COMP-5.
 01 WS-ATTRS             PIC X(300).
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-COL                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 01 L-COL2               PIC X ANY LENGTH.
 01 L-VALUE2             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE L-COL L-VALUE OPTIONAL L-COL2 OPTIONAL L-VALUE2.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     MOVE SPACES TO WS-ATTRS WS-MESSAGE
     IF NUMBER-OF-CALL-PARAMETERS >= 5
         CALL "Larabol::db-count-where" USING L-TABLE L-COL L-VALUE
              L-COL2 L-VALUE2 WS-COUNT
         STRING '{"' FUNCTION TRIM(L-COL) '": "' FUNCTION TRIM(L-VALUE)
                '", "' FUNCTION TRIM(L-COL2) '": "' FUNCTION TRIM(L-VALUE2) '"}'
             DELIMITED BY SIZE INTO WS-ATTRS
     ELSE
         CALL "Larabol::db-count-where" USING L-TABLE L-COL L-VALUE
              " " " " WS-COUNT
         STRING '{"' FUNCTION TRIM(L-COL) '": "' FUNCTION TRIM(L-VALUE) '"}'
             DELIMITED BY SIZE INTO WS-ATTRS
     END-IF
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING DB-MESSAGE
         GOBACK
     END-IF
     IF WS-COUNT = 0
         STRING "Failed asserting that a row in the table ["
                FUNCTION TRIM(L-TABLE) "] matches the attributes "
                FUNCTION TRIM(WS-ATTRS) "."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::databaseHas".

*> Assert::databaseMissing TABLE COLUMN VALUE
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::databaseMissing".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 01 WS-RUN               PIC X.
 01 WS-COUNT             PIC S9(9) COMP-5.
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-COL                PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE L-COL L-VALUE.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     CALL "Larabol::db-count-where" USING L-TABLE L-COL L-VALUE
          " " " " WS-COUNT
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING DB-MESSAGE
         GOBACK
     END-IF
     IF WS-COUNT > 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that a row in the table ["
                FUNCTION TRIM(L-TABLE) "] does not match the attributes "
                '{"' FUNCTION TRIM(L-COL) '": "' FUNCTION TRIM(L-VALUE) '"}.'
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::databaseMissing".

*> Assert::databaseCount TABLE N
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::databaseCount".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 01 WS-RUN               PIC X.
 01 WS-COUNT             PIC S9(9) COMP-5.
 01 WS-EXPECTED          PIC S9(9) COMP-5.
 01 WS-EXP-EDIT          PIC Z(8)9.
 01 WS-CNT-EDIT          PIC Z(8)9.
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-EXPECTED           PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE L-EXPECTED.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     COMPUTE WS-EXPECTED = FUNCTION NUMVAL(L-EXPECTED)
     CALL "Larabol::db-count-where" USING L-TABLE " " " " " " " " WS-COUNT
     IF RETURN-CODE NOT = 0
         CALL "Larabol::test-fail" USING DB-MESSAGE
         GOBACK
     END-IF
     IF WS-COUNT NOT = WS-EXPECTED
         MOVE WS-EXPECTED TO WS-EXP-EDIT
         MOVE WS-COUNT TO WS-CNT-EDIT
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that table [" FUNCTION TRIM(L-TABLE)
                "] matches expected entries count of "
                FUNCTION TRIM(WS-EXP-EDIT) ". Entries found: "
                FUNCTION TRIM(WS-CNT-EDIT) "."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::databaseCount".

*> ---------------------------------------------------------------
*> Assert::equals EXPECTED ACTUAL    expect($actual)->toBe($expected)
*> Trailing spaces do not count. COBOL pads, so PHP would too.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::equals".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RUN               PIC X.
 01 WS-MESSAGE           PIC X(512).
 LINKAGE SECTION.
 01 L-EXPECTED           PIC X ANY LENGTH.
 01 L-ACTUAL             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-EXPECTED L-ACTUAL.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "N"
         GOBACK
     END-IF
     IF L-EXPECTED NOT = L-ACTUAL
         MOVE SPACES TO WS-MESSAGE
         STRING "Failed asserting that '" FUNCTION TRIM(L-ACTUAL)
                "' is identical to '" FUNCTION TRIM(L-EXPECTED) "'."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Larabol::test-fail" USING WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Assert::equals".

*> Assert::found / Assert::notFoundModel    The FOUND flag of the
*> last find or first call.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::found".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-RUN               PIC X.
 PROCEDURE DIVISION.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "Y" AND NOT FOUND
         CALL "Larabol::test-fail" USING
              "Failed asserting that the query found a model."
     END-IF
     GOBACK.
 END PROGRAM "Assert::found".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Assert::missing".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-RUN               PIC X.
 PROCEDURE DIVISION.
     CALL "Larabol::test-check" USING WS-RUN
     IF WS-RUN = "Y" AND FOUND
         CALL "Larabol::test-fail" USING
              "Failed asserting that the query found nothing."
     END-IF
     GOBACK.
 END PROGRAM "Assert::missing".
