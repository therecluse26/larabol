*> ===============================================================
*> StrTest    Unit tests for the Str helpers.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "StrTest".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-OUT               PIC X(256).
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-NUM               PIC S9(18) COMP-5.
 01 WS-SRC               PIC X(64).
 01 WS-SRC-LEN           PIC S9(9) COMP-5.
 PROCEDURE DIVISION.
     CALL "Test::test" USING "Str::snake converts StudlyCase"
         CALL "Str::snake" USING "BlogPost" WS-OUT
         CALL "Assert::equals" USING "blog_post" WS-OUT

     CALL "Test::test" USING "Str::studly converts snake_case"
         CALL "Str::studly" USING "blog_post" WS-OUT
         CALL "Assert::equals" USING "BlogPost" WS-OUT

     CALL "Test::test" USING "Str::plural knows some English"
         CALL "Str::plural" USING "entry" WS-OUT
         CALL "Assert::equals" USING "entries" WS-OUT
         CALL "Str::plural" USING "post" WS-OUT
         CALL "Assert::equals" USING "posts" WS-OUT

     CALL "Test::test" USING "Str::replace replaces every match"
         CALL "Str::replace" USING "{{x}}" "COBOL" "{{x}} loves {{x}}" WS-OUT
         CALL "Assert::equals" USING "COBOL loves COBOL" WS-OUT

     CALL "Test::test" USING "escape-html escapes the five characters"
         MOVE "<a href=""x"">&'" TO WS-SRC
         MOVE FUNCTION STORED-CHAR-LENGTH(WS-SRC) TO WS-SRC-LEN
         CALL "Larabol::escape-html" USING WS-SRC WS-SRC-LEN WS-OUT WS-LEN
         CALL "Assert::equals" USING
              "&lt;a href=&quot;x&quot;&gt;&amp;&#039;" WS-OUT(1:WS-LEN)

     CALL "Test::test" USING "int-text has no leading zeros"
         MOVE 1959 TO WS-NUM
         CALL "Larabol::int-text" USING WS-NUM WS-OUT WS-LEN
         CALL "Assert::equals" USING "1959" WS-OUT(1:WS-LEN)
     GOBACK.
 END PROGRAM "StrTest".
