*> ===============================================================
*> Larabol Blade.
*>
*>   CALL "View::with" USING "title" "Guestbook"
*>   CALL "View::make" USING "guestbook.index"
*>
*> A view lives in resources/views/<name>.blade.cbl. The file is
*> HTML with Blade syntax. The .cbl ending is a joke. The engine
*> is not: each template compiles once to an instruction tape,
*> then a small machine runs the tape.
*>
*> Tape instructions:
*>   TEXT ECHO RAW                 output
*>   IF IFNOT IFERR IFSES IFENV    jump to J when false
*>   IFPROD JMP NOP CLRMSG CLRVAL  control
*>   LOOP NEXT                     @foreach and @forelse
*>   SECTION SECTIONV ENDSEC       @section
*>   ENDSHOW YIELD EXTENDS         layouts
*>   INCLUDE CSRF METHOD ATTR END
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "View::make".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-response.cpy".
 COPY "lb-blade.cpy".
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
*> The template cache. A template compiles once per process.
 01 TC-COUNT             PIC S9(4) COMP-5 VALUE 0.
 01 TC-ENTRY OCCURS 32.
    05 TC-NAME           PIC X(64).
    05 TC-TAPE           PIC S9(9) COMP-5.
 01 SRC-USED             PIC S9(9) COMP-5 VALUE 0.
 01 SRC-STORE            PIC X(524288).
 01 TP-USED              PIC S9(9) COMP-5 VALUE 0.
 01 TP-ENTRY OCCURS 8192.
    05 TP-OP             PIC X(8).
    05 TP-A              PIC S9(9) COMP-5.
    05 TP-L              PIC S9(9) COMP-5.
    05 TP-B              PIC S9(9) COMP-5.
    05 TP-BL             PIC S9(9) COMP-5.
    05 TP-J              PIC S9(9) COMP-5.
*> Compiler state.
 01 CP-NAME              PIC X(64).
 01 CP-PATH              PIC X(512).
 01 CP-FILE              PIC X(65536).
 01 CP-FILE-LEN          PIC S9(9) COMP-5.
 01 CP-START             PIC S9(9) COMP-5.
 01 CP-END               PIC S9(9) COMP-5.
 01 CP-POS               PIC S9(9) COMP-5.
 01 CP-TEXT-START        PIC S9(9) COMP-5.
 01 CP-CH                PIC X.
 01 CP-J                 PIC S9(9) COMP-5.
 01 CP-K                 PIC S9(9) COMP-5.
 01 CP-M                 PIC S9(9) COMP-5.
 01 CP-DEPTH             PIC S9(4) COMP-5.
 01 CP-QUOTE             PIC X.
 01 CP-CLOSE             PIC S9(9) COMP-5.
 01 CP-NEEDLE            PIC X(16).
 01 CP-FLUSH-A           PIC S9(9) COMP-5.
 01 CP-FLUSH-L           PIC S9(9) COMP-5.
 01 CP-NEEDLE-LEN        PIC S9(4) COMP-5.
 01 CP-FROM              PIC S9(9) COMP-5.
 01 CP-FOUND-AT          PIC S9(9) COMP-5.
 01 CP-DIR               PIC X(20).
 01 CP-DIR-LEN           PIC S9(4) COMP-5.
 01 CP-DIR-AT            PIC S9(9) COMP-5.
 01 CP-KNOWN             PIC X.
 01 CP-ARG-START         PIC S9(9) COMP-5.
 01 CP-ARG-LEN           PIC S9(9) COMP-5.
 01 CP-SAVE-A            PIC S9(9) COMP-5.
 01 CP-SAVE-L            PIC S9(9) COMP-5.
 01 CP-AFTER             PIC S9(9) COMP-5.
 01 CP-COMMA             PIC S9(9) COMP-5.
 01 CP-TOTAL             PIC S9(9) COMP-5.
 01 CP-T                 PIC S9(4) COMP-5.
 01 CP-OP                PIC X(8).
 01 CP-KIND              PIC X(2).
 01 CP-NEXT              PIC S9(9) COMP-5.
 01 CP-DETAIL            PIC X(128).
 01 CP-SAVE-TP           PIC S9(9) COMP-5.
 01 CP-SAVE-SRC          PIC S9(9) COMP-5.
 01 BS-DEPTH             PIC S9(4) COMP-5.
 01 BS-ENTRY OCCURS 32.
    05 BS-KIND           PIC X(2).
    05 BS-PENDING        PIC S9(9) COMP-5.
    05 BS-CHAIN          PIC S9(9) COMP-5.
    05 BS-START          PIC S9(9) COMP-5.
    05 BS-DIR            PIC X(20).
*> Runtime state.
 01 RX-PC                PIC S9(9) COMP-5.
 01 RX-STEPS             PIC S9(9) COMP-5.
 01 RX-DONE              PIC X.
 01 RX-FATAL             PIC X.
 01 RX-MESSAGE           PIC X(512).
 01 RX-TARGET            PIC S9(4) COMP-5.
 01 RX-EXTENDS           PIC X(64).
 01 RX-EXTENDS-FLAG      PIC X.
 01 FR-DEPTH             PIC S9(4) COMP-5.
 01 FR-RETURN OCCURS 16  PIC S9(9) COMP-5.
 01 SS-DEPTH             PIC S9(4) COMP-5.
 01 SS-ENTRY OCCURS 8.
    05 SS-PREV-TARGET    PIC S9(4) COMP-5.
    05 SS-SEC            PIC S9(4) COMP-5.
 01 SEC-COUNT            PIC S9(4) COMP-5.
 01 SEC-ENTRY OCCURS 16.
    05 SEC-NAME          PIC X(64).
    05 SEC-LEN           PIC S9(9) COMP-5.
    05 SEC-DATA          PIC X(65536).
 01 RX-SEC               PIC S9(4) COMP-5.
 01 RX-A                 PIC S9(9) COMP-5.
 01 RX-L                 PIC S9(9) COMP-5.
 01 RX-VAL               PIC X(8192).
 01 RX-VAL-LEN           PIC S9(9) COMP-5.
 01 RX-ESC               PIC X(49152).
 01 RX-ESC-LEN           PIC S9(9) COMP-5.
 01 RX-CHUNK             PIC X(65536).
 01 RX-CHUNK-LEN         PIC S9(9) COMP-5.
 01 RX-TRUE              PIC X.
 01 RX-NAME              PIC X(64).
 01 RX-KEY               PIC X(96).
 01 RX-TOKEN             PIC X(64).
 01 RX-ENV               PIC X(64).
 01 RX-I                 PIC S9(9) COMP-5.
 01 RX-N                 PIC S9(9) COMP-5.
 01 RX-PTR               PIC S9(9) COMP-5.
 01 RX-SLOT              PIC S9(9) COMP-5.
 01 RX-SPEC              PIC X(128).
 01 RX-SPEC-VAR          PIC X(64).
 01 RX-SPEC-KEY          PIC X(64).
 01 RX-COLL              PIC X(256).
 01 RX-PLAIN             PIC X.
 01 RX-KIND              PIC X.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     *> After abort() or a redirect, the response is already done.
     IF HALTED
         GOBACK
     END-IF
     MOVE "N" TO RX-FATAL RX-DONE RX-EXTENDS-FLAG
     MOVE "N" TO BL-MESSAGE-FLAG BL-VALUE-FLAG
     MOVE 0 TO RX-TARGET FR-DEPTH SS-DEPTH SEC-COUNT RX-STEPS
     MOVE 0 TO BL-LOOP-DEPTH RES-BODY-LEN
     MOVE SPACES TO CP-NAME
     MOVE FUNCTION TRIM(L-NAME) TO CP-NAME
     PERFORM LOAD-TEMPLATE
     IF RX-FATAL = "N"
         MOVE TC-TAPE(CP-T) TO RX-PC
         PERFORM RUN-ONE UNTIL RX-DONE = "Y" OR RX-FATAL = "Y"
     END-IF
     IF RX-FATAL = "Y"
         MOVE 0 TO RES-BODY-LEN
         CALL "App::abort" USING "500" RX-MESSAGE
     ELSE
         CALL "Response::header" USING "Content-Type"
              "text/html; charset=UTF-8"
         SET RES-IS-SET TO TRUE
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.

*> ===============================================================
*> Loading and compiling.
*> ===============================================================
 LOAD-TEMPLATE.
     *> In: CP-NAME. Out: CP-T, the cache entry.
     PERFORM VARYING CP-T FROM 1 BY 1 UNTIL CP-T > TC-COUNT
         IF TC-NAME(CP-T) = CP-NAME
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     IF TC-COUNT >= 32
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: one request can use 32 views at most." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO CP-PATH RX-NAME
     MOVE CP-NAME TO RX-NAME
     INSPECT RX-NAME REPLACING ALL "." BY "/"
     STRING "resources/views/" FUNCTION TRIM(RX-NAME) ".blade.cbl"
         DELIMITED BY SIZE INTO CP-PATH
     CALL "Larabol::read-file" USING CP-PATH CP-FILE CP-FILE-LEN
     IF RETURN-CODE NOT = 0
         MOVE "Y" TO RX-FATAL
         MOVE SPACES TO RX-MESSAGE
         IF RETURN-CODE = 1
             STRING "View [" FUNCTION TRIM(CP-NAME) "] not found."
                 DELIMITED BY SIZE INTO RX-MESSAGE
         ELSE
             STRING "View [" FUNCTION TRIM(CP-NAME) "] is larger than 64 KB."
                 DELIMITED BY SIZE INTO RX-MESSAGE
         END-IF
         EXIT PARAGRAPH
     END-IF
     IF SRC-USED + CP-FILE-LEN > 524288
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: the views are larger than 512 KB in total." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     MOVE TP-USED TO CP-SAVE-TP
     MOVE SRC-USED TO CP-SAVE-SRC
     COMPUTE CP-START = SRC-USED + 1
     COMPUTE CP-END = SRC-USED + CP-FILE-LEN
     IF CP-FILE-LEN > 0
         MOVE CP-FILE(1:CP-FILE-LEN) TO SRC-STORE(CP-START:CP-FILE-LEN)
     END-IF
     ADD CP-FILE-LEN TO SRC-USED
     ADD 1 TO TC-COUNT
     MOVE CP-NAME TO TC-NAME(TC-COUNT)
     COMPUTE TC-TAPE(TC-COUNT) = TP-USED + 1
     PERFORM COMPILE-SOURCE
     IF RX-FATAL = "Y"
         *> Forget the broken template, so a later request retries.
         SUBTRACT 1 FROM TC-COUNT
         MOVE CP-SAVE-TP TO TP-USED
         MOVE CP-SAVE-SRC TO SRC-USED
         EXIT PARAGRAPH
     END-IF
     MOVE TC-COUNT TO CP-T.

 COMPILE-SOURCE.
     MOVE 0 TO BS-DEPTH
     MOVE CP-START TO CP-POS CP-TEXT-START
     PERFORM UNTIL CP-POS > CP-END OR RX-FATAL = "Y"
         MOVE SRC-STORE(CP-POS:1) TO CP-CH
         EVALUATE TRUE
             WHEN CP-CH = "{" AND CP-POS + 3 <= CP-END
                  AND SRC-STORE(CP-POS:4) = "{{--"
                 PERFORM FLUSH-TEXT
                 MOVE "--}}" TO CP-NEEDLE
                 MOVE 4 TO CP-NEEDLE-LEN
                 COMPUTE CP-FROM = CP-POS + 4
                 PERFORM FIND-NEEDLE
                 IF CP-FOUND-AT = 0
                     MOVE "an unclosed {{-- comment" TO CP-DETAIL
                     PERFORM SYNTAX-ERROR
                 ELSE
                     COMPUTE CP-POS = CP-FOUND-AT + 4
                     MOVE CP-POS TO CP-TEXT-START
                 END-IF
             WHEN CP-CH = "{" AND CP-POS + 2 <= CP-END
                  AND SRC-STORE(CP-POS:3) = "{!!"
                 PERFORM FLUSH-TEXT
                 MOVE "!!}" TO CP-NEEDLE
                 MOVE 3 TO CP-NEEDLE-LEN
                 COMPUTE CP-FROM = CP-POS + 3
                 PERFORM FIND-NEEDLE
                 IF CP-FOUND-AT = 0
                     MOVE "an unclosed {!!" TO CP-DETAIL
                     PERFORM SYNTAX-ERROR
                 ELSE
                     MOVE "RAW" TO CP-OP
                     COMPUTE CP-ARG-START = CP-POS + 3
                     COMPUTE CP-ARG-LEN = CP-FOUND-AT - CP-ARG-START
                     PERFORM EMIT
                     COMPUTE CP-POS = CP-FOUND-AT + 3
                     MOVE CP-POS TO CP-TEXT-START
                 END-IF
             WHEN CP-CH = "{" AND CP-POS + 1 <= CP-END
                  AND SRC-STORE(CP-POS:2) = "{{"
                 PERFORM FLUSH-TEXT
                 MOVE "}}" TO CP-NEEDLE
                 MOVE 2 TO CP-NEEDLE-LEN
                 COMPUTE CP-FROM = CP-POS + 2
                 PERFORM FIND-NEEDLE
                 IF CP-FOUND-AT = 0
                     MOVE "an unclosed {{" TO CP-DETAIL
                     PERFORM SYNTAX-ERROR
                 ELSE
                     MOVE "ECHO" TO CP-OP
                     COMPUTE CP-ARG-START = CP-POS + 2
                     COMPUTE CP-ARG-LEN = CP-FOUND-AT - CP-ARG-START
                     PERFORM EMIT
                     COMPUTE CP-POS = CP-FOUND-AT + 2
                     MOVE CP-POS TO CP-TEXT-START
                 END-IF
             WHEN CP-CH = "@"
                 PERFORM AT-SIGN
             WHEN OTHER
                 ADD 1 TO CP-POS
         END-EVALUATE
     END-PERFORM
     IF RX-FATAL = "Y"
         EXIT PARAGRAPH
     END-IF
     COMPUTE CP-POS = CP-END + 1
     PERFORM FLUSH-TEXT
     MOVE "END" TO CP-OP
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     IF BS-DEPTH > 0
         MOVE SPACES TO CP-DETAIL
         STRING "an unclosed @" FUNCTION TRIM(BS-DIR(BS-DEPTH))
             DELIMITED BY SIZE INTO CP-DETAIL
         PERFORM SYNTAX-ERROR
     END-IF.

 AT-SIGN.
     *> "@@" prints one "@".
     IF CP-POS + 1 <= CP-END AND SRC-STORE(CP-POS + 1:1) = "@"
         PERFORM FLUSH-TEXT
         COMPUTE CP-TEXT-START = CP-POS + 1
         ADD 2 TO CP-POS
         EXIT PARAGRAPH
     END-IF
     *> "@{{ x }}" prints "{{ x }}" for JavaScript frameworks.
     IF CP-POS + 2 <= CP-END AND SRC-STORE(CP-POS + 1:2) = "{{"
         PERFORM FLUSH-TEXT
         COMPUTE CP-TEXT-START = CP-POS + 1
         MOVE "}}" TO CP-NEEDLE
         MOVE 2 TO CP-NEEDLE-LEN
         COMPUTE CP-FROM = CP-POS + 3
         PERFORM FIND-NEEDLE
         IF CP-FOUND-AT = 0
             ADD 1 TO CP-POS
         ELSE
             COMPUTE CP-POS = CP-FOUND-AT + 2
         END-IF
         EXIT PARAGRAPH
     END-IF
     *> A word character before "@" means an email address.
     IF CP-POS > CP-START
         MOVE SRC-STORE(CP-POS - 1:1) TO CP-CH
         IF (CP-CH >= "a" AND CP-CH <= "z") OR (CP-CH >= "A" AND CP-CH <= "Z")
            OR (CP-CH >= "0" AND CP-CH <= "9") OR CP-CH = "_"
             ADD 1 TO CP-POS
             EXIT PARAGRAPH
         END-IF
     END-IF
     MOVE 0 TO CP-DIR-LEN
     COMPUTE CP-J = CP-POS + 1
     PERFORM UNTIL CP-J > CP-END
         MOVE SRC-STORE(CP-J:1) TO CP-CH
         IF (CP-CH >= "a" AND CP-CH <= "z") OR (CP-CH >= "A" AND CP-CH <= "Z")
             ADD 1 TO CP-J CP-DIR-LEN
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF CP-DIR-LEN = 0 OR CP-DIR-LEN > 20
         ADD 1 TO CP-POS
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO CP-DIR
     MOVE SRC-STORE(CP-POS + 1:CP-DIR-LEN) TO CP-DIR
     COMPUTE CP-DIR-AT = CP-POS + 1
     PERFORM CHECK-KNOWN
     IF CP-KNOWN = "N"
         ADD 1 TO CP-POS
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     MOVE CP-J TO CP-AFTER CP-K
     PERFORM UNTIL CP-K > CP-END
         IF SRC-STORE(CP-K:1) = SPACE OR SRC-STORE(CP-K:1) = X"09"
             ADD 1 TO CP-K
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF CP-K <= CP-END AND SRC-STORE(CP-K:1) = "("
         PERFORM FIND-CLOSE-PAREN
         IF CP-CLOSE = 0
             MOVE SPACES TO CP-DETAIL
             STRING "an unclosed ( after @" CP-DIR(1:CP-DIR-LEN)
                 DELIMITED BY SIZE INTO CP-DETAIL
             PERFORM SYNTAX-ERROR
             EXIT PARAGRAPH
         END-IF
         COMPUTE CP-ARG-START = CP-K + 1
         COMPUTE CP-ARG-LEN = CP-CLOSE - CP-K - 1
         COMPUTE CP-AFTER = CP-CLOSE + 1
     END-IF
     PERFORM FLUSH-TEXT
     MOVE CP-AFTER TO CP-POS
     IF CP-DIR = "verbatim"
         PERFORM DO-VERBATIM
     ELSE
         PERFORM DO-DIRECTIVE
     END-IF
     *> PHP eats one newline after "?>". Blade output does the same.
     IF CP-POS <= CP-END AND SRC-STORE(CP-POS:1) = X"0A"
         ADD 1 TO CP-POS
     ELSE
         IF CP-POS + 1 <= CP-END AND SRC-STORE(CP-POS:2) = X"0D0A"
             ADD 2 TO CP-POS
         END-IF
     END-IF
     MOVE CP-POS TO CP-TEXT-START.

 CHECK-KNOWN.
     MOVE "Y" TO CP-KNOWN
     EVALUATE CP-DIR
         WHEN "if"           WHEN "elseif"      WHEN "else"
         WHEN "endif"        WHEN "unless"      WHEN "endunless"
         WHEN "isset"        WHEN "endisset"    WHEN "error"
         WHEN "enderror"     WHEN "session"     WHEN "endsession"
         WHEN "env"          WHEN "endenv"      WHEN "production"
         WHEN "endproduction" WHEN "foreach"    WHEN "endforeach"
         WHEN "forelse"      WHEN "empty"       WHEN "endforelse"
         WHEN "endempty"     WHEN "section"     WHEN "endsection"
         WHEN "stop"         WHEN "show"        WHEN "yield"
         WHEN "extends"      WHEN "include"     WHEN "csrf"
         WHEN "method"       WHEN "selected"    WHEN "checked"
         WHEN "disabled"     WHEN "readonly"    WHEN "required"
         WHEN "verbatim"
             CONTINUE
         WHEN OTHER
             MOVE "N" TO CP-KNOWN
     END-EVALUATE.

 DO-DIRECTIVE.
     EVALUATE CP-DIR
         WHEN "if"
         WHEN "isset"
             MOVE "IF" TO CP-OP
             PERFORM OPEN-COND
         WHEN "unless"
             MOVE "IFNOT" TO CP-OP
             PERFORM OPEN-COND
         WHEN "error"
             MOVE "IFERR" TO CP-OP
             PERFORM OPEN-COND
         WHEN "session"
             MOVE "IFSES" TO CP-OP
             PERFORM OPEN-COND
         WHEN "env"
             MOVE "IFENV" TO CP-OP
             PERFORM OPEN-COND
         WHEN "production"
             MOVE "IFPROD" TO CP-OP
             PERFORM OPEN-COND
         WHEN "empty"
             IF CP-ARG-LEN > 0
                 MOVE "IFNOT" TO CP-OP
                 PERFORM OPEN-COND
             ELSE
                 PERFORM FORELSE-EMPTY
             END-IF
         WHEN "elseif"
             PERFORM DO-ELSEIF
         WHEN "else"
             PERFORM DO-ELSE
         WHEN "enderror"
             MOVE "CLRMSG" TO CP-OP
             PERFORM CLOSE-COND
         WHEN "endsession"
             MOVE "CLRVAL" TO CP-OP
             PERFORM CLOSE-COND
         WHEN "endif"        WHEN "endunless"   WHEN "endisset"
         WHEN "endenv"       WHEN "endproduction" WHEN "endempty"
             MOVE "NOP" TO CP-OP
             PERFORM CLOSE-COND
         WHEN "foreach"
             MOVE "FE" TO CP-KIND
             PERFORM OPEN-LOOP
         WHEN "forelse"
             MOVE "FL" TO CP-KIND
             PERFORM OPEN-LOOP
         WHEN "endforeach"
             PERFORM CLOSE-FOREACH
         WHEN "endforelse"
             PERFORM CLOSE-FORELSE
         WHEN "section"
             PERFORM FIND-TOP-COMMA
             IF CP-COMMA > 0
                 MOVE "SECTIONV" TO CP-OP
                 PERFORM EMIT-SPLIT
             ELSE
                 MOVE "SECTION" TO CP-OP
                 PERFORM EMIT
                 MOVE "SE" TO CP-KIND
                 PERFORM PUSH-BLOCK
             END-IF
         WHEN "endsection"
         WHEN "stop"
             MOVE "ENDSEC" TO CP-OP
             PERFORM CLOSE-SECTION
         WHEN "show"
             MOVE "ENDSHOW" TO CP-OP
             PERFORM CLOSE-SECTION
         WHEN "yield"
             MOVE "YIELD" TO CP-OP
             PERFORM EMIT-SPLIT
         WHEN "extends"
             MOVE "EXTENDS" TO CP-OP
             PERFORM EMIT-SPLIT
         WHEN "include"
             MOVE "INCLUDE" TO CP-OP
             PERFORM EMIT-SPLIT
         WHEN "csrf"
             MOVE "CSRF" TO CP-OP
             PERFORM EMIT
         WHEN "method"
             MOVE "METHOD" TO CP-OP
             PERFORM EMIT
         WHEN "selected"     WHEN "checked"     WHEN "disabled"
         WHEN "readonly"     WHEN "required"
             MOVE "ATTR" TO CP-OP
             PERFORM EMIT
             MOVE CP-DIR-AT TO TP-B(TP-USED)
             MOVE CP-DIR-LEN TO TP-BL(TP-USED)
     END-EVALUATE.

 OPEN-COND.
     PERFORM EMIT
     MOVE "IF" TO CP-KIND
     PERFORM PUSH-BLOCK.

 PUSH-BLOCK.
     IF BS-DEPTH >= 32
         MOVE "blocks nested more than 32 deep" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO BS-DEPTH
     MOVE CP-KIND TO BS-KIND(BS-DEPTH)
     MOVE TP-USED TO BS-PENDING(BS-DEPTH) BS-START(BS-DEPTH)
     MOVE 0 TO BS-CHAIN(BS-DEPTH)
     MOVE CP-DIR TO BS-DIR(BS-DEPTH).

 DO-ELSEIF.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "IF"
         MOVE "an @elseif without @if" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     MOVE CP-ARG-START TO CP-SAVE-A
     MOVE CP-ARG-LEN TO CP-SAVE-L
     PERFORM EMIT-CHAINED-JUMP
     IF BS-PENDING(BS-DEPTH) > 0
         COMPUTE TP-J(BS-PENDING(BS-DEPTH)) = TP-USED + 1
     END-IF
     MOVE "IF" TO CP-OP
     MOVE CP-SAVE-A TO CP-ARG-START
     MOVE CP-SAVE-L TO CP-ARG-LEN
     PERFORM EMIT
     MOVE TP-USED TO BS-PENDING(BS-DEPTH).

 DO-ELSE.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "IF"
         MOVE "an @else without @if" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     PERFORM EMIT-CHAINED-JUMP
     IF BS-PENDING(BS-DEPTH) > 0
         COMPUTE TP-J(BS-PENDING(BS-DEPTH)) = TP-USED + 1
         MOVE 0 TO BS-PENDING(BS-DEPTH)
     END-IF.

 EMIT-CHAINED-JUMP.
     *> The jumps to the end of a block form a chain through J.
     *> The closing directive walks the chain and patches it.
     MOVE "JMP" TO CP-OP
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     MOVE BS-CHAIN(BS-DEPTH) TO TP-J(TP-USED)
     MOVE TP-USED TO BS-CHAIN(BS-DEPTH).

 CLOSE-COND.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "IF"
         MOVE SPACES TO CP-DETAIL
         STRING "an @" CP-DIR(1:CP-DIR-LEN) " without an opening directive"
             DELIMITED BY SIZE INTO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     IF BS-PENDING(BS-DEPTH) > 0
         MOVE TP-USED TO TP-J(BS-PENDING(BS-DEPTH))
     END-IF
     PERFORM PATCH-CHAIN
     SUBTRACT 1 FROM BS-DEPTH.

 PATCH-CHAIN.
     MOVE BS-CHAIN(BS-DEPTH) TO CP-M
     PERFORM UNTIL CP-M = 0
         MOVE TP-J(CP-M) TO CP-NEXT
         MOVE TP-USED TO TP-J(CP-M)
         MOVE CP-NEXT TO CP-M
     END-PERFORM.

 OPEN-LOOP.
     MOVE "LOOP" TO CP-OP
     PERFORM EMIT
     PERFORM FIND-AS
     IF RX-FATAL = "Y"
         EXIT PARAGRAPH
     END-IF
     PERFORM PUSH-BLOCK
     MOVE 0 TO BS-PENDING(BS-DEPTH).

 FIND-AS.
     *> "$entries as $entry": A/L gets the list, B/BL the variable.
     MOVE 0 TO CP-FOUND-AT
     PERFORM VARYING CP-M FROM CP-ARG-START BY 1
             UNTIL CP-M + 3 > CP-ARG-START + CP-ARG-LEN - 1
                OR CP-FOUND-AT > 0
         IF FUNCTION LOWER-CASE(SRC-STORE(CP-M:4)) = " as "
             MOVE CP-M TO CP-FOUND-AT
         END-IF
     END-PERFORM
     IF CP-FOUND-AT = 0
         MOVE SPACES TO CP-DETAIL
         STRING "an @" CP-DIR(1:CP-DIR-LEN) " without ""as"""
             DELIMITED BY SIZE INTO CP-DETAIL
         PERFORM SYNTAX-ERROR
     ELSE
         COMPUTE TP-L(TP-USED) = CP-FOUND-AT - CP-ARG-START
         COMPUTE TP-B(TP-USED) = CP-FOUND-AT + 4
         COMPUTE TP-BL(TP-USED) = CP-ARG-START + CP-ARG-LEN - CP-FOUND-AT - 4
     END-IF.

 FORELSE-EMPTY.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "FL"
         MOVE "an @empty without @forelse" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     MOVE "NEXT" TO CP-OP
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     MOVE BS-START(BS-DEPTH) TO TP-J(TP-USED)
     PERFORM EMIT-CHAINED-JUMP
     COMPUTE TP-J(BS-START(BS-DEPTH)) = TP-USED + 1
     MOVE 1 TO BS-PENDING(BS-DEPTH).

 CLOSE-FOREACH.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "FE"
         MOVE "an @endforeach without @foreach" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     PERFORM EMIT-NEXT
     SUBTRACT 1 FROM BS-DEPTH.

 EMIT-NEXT.
     MOVE "NEXT" TO CP-OP
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     MOVE BS-START(BS-DEPTH) TO TP-J(TP-USED)
     COMPUTE TP-J(BS-START(BS-DEPTH)) = TP-USED + 1.

 CLOSE-FORELSE.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "FL"
         MOVE "an @endforelse without @forelse" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     IF BS-PENDING(BS-DEPTH) = 0
         PERFORM EMIT-NEXT
     ELSE
         MOVE "NOP" TO CP-OP
         MOVE 0 TO CP-ARG-START CP-ARG-LEN
         PERFORM EMIT
         PERFORM PATCH-CHAIN
     END-IF
     SUBTRACT 1 FROM BS-DEPTH.

 CLOSE-SECTION.
     IF BS-DEPTH = 0 OR BS-KIND(BS-DEPTH) NOT = "SE"
         MOVE SPACES TO CP-DETAIL
         STRING "an @" CP-DIR(1:CP-DIR-LEN) " without @section"
             DELIMITED BY SIZE INTO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO CP-ARG-START CP-ARG-LEN
     PERFORM EMIT
     SUBTRACT 1 FROM BS-DEPTH.

 DO-VERBATIM.
     MOVE "@endverbatim" TO CP-NEEDLE
     MOVE 12 TO CP-NEEDLE-LEN
     MOVE CP-POS TO CP-FROM
     PERFORM FIND-NEEDLE
     IF CP-FOUND-AT = 0
         MOVE "an unclosed @verbatim" TO CP-DETAIL
         PERFORM SYNTAX-ERROR
         EXIT PARAGRAPH
     END-IF
     IF CP-FOUND-AT > CP-POS
         MOVE "TEXT" TO CP-OP
         MOVE CP-POS TO CP-ARG-START
         COMPUTE CP-ARG-LEN = CP-FOUND-AT - CP-POS
         PERFORM EMIT
     END-IF
     COMPUTE CP-POS = CP-FOUND-AT + 12.

 EMIT.
     IF TP-USED >= 8192
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: the views are too large to compile." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO TP-USED
     MOVE CP-OP TO TP-OP(TP-USED)
     MOVE CP-ARG-START TO TP-A(TP-USED)
     MOVE CP-ARG-LEN TO TP-L(TP-USED)
     MOVE 0 TO TP-B(TP-USED) TP-BL(TP-USED) TP-J(TP-USED).

 EMIT-SPLIT.
     *> Arguments "a, b": A/L gets a, and B/BL gets b.
     PERFORM FIND-TOP-COMMA
     IF CP-COMMA = 0
         PERFORM EMIT
     ELSE
         MOVE CP-ARG-LEN TO CP-TOTAL
         COMPUTE CP-ARG-LEN = CP-COMMA - CP-ARG-START
         PERFORM EMIT
         COMPUTE TP-B(TP-USED) = CP-COMMA + 1
         COMPUTE TP-BL(TP-USED) = CP-ARG-START + CP-TOTAL - CP-COMMA - 1
     END-IF.

 FLUSH-TEXT.
     *> The directive after the text still needs its own arguments.
     IF CP-POS > CP-TEXT-START
         MOVE CP-ARG-START TO CP-FLUSH-A
         MOVE CP-ARG-LEN TO CP-FLUSH-L
         MOVE "TEXT" TO CP-OP
         MOVE CP-TEXT-START TO CP-ARG-START
         COMPUTE CP-ARG-LEN = CP-POS - CP-TEXT-START
         PERFORM EMIT
         MOVE CP-FLUSH-A TO CP-ARG-START
         MOVE CP-FLUSH-L TO CP-ARG-LEN
     END-IF.

 FIND-NEEDLE.
     MOVE 0 TO CP-FOUND-AT
     PERFORM VARYING CP-M FROM CP-FROM BY 1
             UNTIL CP-M + CP-NEEDLE-LEN - 1 > CP-END OR CP-FOUND-AT > 0
         IF SRC-STORE(CP-M:CP-NEEDLE-LEN) = CP-NEEDLE(1:CP-NEEDLE-LEN)
             MOVE CP-M TO CP-FOUND-AT
         END-IF
     END-PERFORM.

 FIND-CLOSE-PAREN.
     MOVE 0 TO CP-CLOSE CP-DEPTH
     MOVE SPACE TO CP-QUOTE
     MOVE CP-K TO CP-M
     PERFORM UNTIL CP-M > CP-END OR CP-CLOSE > 0
         MOVE SRC-STORE(CP-M:1) TO CP-CH
         IF CP-QUOTE NOT = SPACE
             IF CP-CH = "\"
                 ADD 1 TO CP-M
             ELSE
                 IF CP-CH = CP-QUOTE
                     MOVE SPACE TO CP-QUOTE
                 END-IF
             END-IF
         ELSE
             EVALUATE CP-CH
                 WHEN "'"
                 WHEN '"'
                     MOVE CP-CH TO CP-QUOTE
                 WHEN "("
                     ADD 1 TO CP-DEPTH
                 WHEN ")"
                     SUBTRACT 1 FROM CP-DEPTH
                     IF CP-DEPTH = 0
                         MOVE CP-M TO CP-CLOSE
                     END-IF
             END-EVALUATE
         END-IF
         ADD 1 TO CP-M
     END-PERFORM.

 FIND-TOP-COMMA.
     MOVE 0 TO CP-COMMA CP-DEPTH
     MOVE SPACE TO CP-QUOTE
     MOVE CP-ARG-START TO CP-M
     PERFORM UNTIL CP-M >= CP-ARG-START + CP-ARG-LEN OR CP-COMMA > 0
         MOVE SRC-STORE(CP-M:1) TO CP-CH
         IF CP-QUOTE NOT = SPACE
             IF CP-CH = "\"
                 ADD 1 TO CP-M
             ELSE
                 IF CP-CH = CP-QUOTE
                     MOVE SPACE TO CP-QUOTE
                 END-IF
             END-IF
         ELSE
             EVALUATE CP-CH
                 WHEN "'"
                 WHEN '"'
                     MOVE CP-CH TO CP-QUOTE
                 WHEN "("
                 WHEN "["
                     ADD 1 TO CP-DEPTH
                 WHEN ")"
                 WHEN "]"
                     SUBTRACT 1 FROM CP-DEPTH
                 WHEN ","
                     IF CP-DEPTH = 0
                         MOVE CP-M TO CP-COMMA
                     END-IF
             END-EVALUATE
         END-IF
         ADD 1 TO CP-M
     END-PERFORM.

 SYNTAX-ERROR.
     MOVE "Y" TO RX-FATAL
     MOVE SPACES TO RX-MESSAGE
     STRING "Blade syntax error in view [" FUNCTION TRIM(CP-NAME) "]: "
            FUNCTION TRIM(CP-DETAIL) "."
         DELIMITED BY SIZE INTO RX-MESSAGE.

*> ===============================================================
*> Running the tape.
*> ===============================================================
 RUN-ONE.
     ADD 1 TO RX-STEPS
     IF RX-STEPS > 2000000
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: the view did not finish. Is there an endless loop?"
           TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     IF RX-PC < 1 OR RX-PC > TP-USED
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: the tape jumped out of range." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     MOVE TP-A(RX-PC) TO RX-A
     MOVE TP-L(RX-PC) TO RX-L
     EVALUATE TP-OP(RX-PC)
         WHEN "TEXT"
             IF RX-L > 0
                 MOVE SRC-STORE(RX-A:RX-L) TO RX-CHUNK(1:RX-L)
                 MOVE RX-L TO RX-CHUNK-LEN
                 PERFORM APPEND-CHUNK
             END-IF
             ADD 1 TO RX-PC
         WHEN "ECHO"
             PERFORM EVAL-A
             PERFORM OUT-ESCAPED
             ADD 1 TO RX-PC
         WHEN "RAW"
             PERFORM EVAL-A
             PERFORM OUT-VAL
             ADD 1 TO RX-PC
         WHEN "IF"
             PERFORM EVAL-A
             PERFORM TRUTHY
             PERFORM BRANCH
         WHEN "IFNOT"
             PERFORM EVAL-A
             PERFORM TRUTHY
             IF RX-TRUE = "Y"
                 MOVE "N" TO RX-TRUE
             ELSE
                 MOVE "Y" TO RX-TRUE
             END-IF
             PERFORM BRANCH
         WHEN "IFERR"
             PERFORM EVAL-A
             MOVE SPACES TO RX-KEY
             IF RX-VAL-LEN > 0
                 STRING "_errors." RX-VAL(1:RX-VAL-LEN)
                     DELIMITED BY SIZE INTO RX-KEY
             END-IF
             CALL "Session::get" USING RX-KEY BL-MESSAGE
             IF FOUND
                 MOVE "Y" TO RX-TRUE BL-MESSAGE-FLAG
             ELSE
                 MOVE "N" TO RX-TRUE
             END-IF
             PERFORM BRANCH
         WHEN "IFSES"
             PERFORM EVAL-A
             MOVE SPACES TO RX-KEY
             IF RX-VAL-LEN > 0
                 MOVE RX-VAL(1:RX-VAL-LEN) TO RX-KEY
             END-IF
             CALL "Session::get" USING RX-KEY BL-VALUE
             IF FOUND
                 MOVE "Y" TO RX-TRUE BL-VALUE-FLAG
             ELSE
                 MOVE "N" TO RX-TRUE
             END-IF
             PERFORM BRANCH
         WHEN "IFENV"
             PERFORM EVAL-A
             CALL "Config::get" USING "app.env" RX-ENV
             MOVE "N" TO RX-TRUE
             IF RX-VAL-LEN > 0
                 IF RX-ENV = RX-VAL(1:RX-VAL-LEN)
                     MOVE "Y" TO RX-TRUE
                 END-IF
             END-IF
             PERFORM BRANCH
         WHEN "IFPROD"
             CALL "Config::get" USING "app.env" RX-ENV
             IF RX-ENV = "production"
                 MOVE "Y" TO RX-TRUE
             ELSE
                 MOVE "N" TO RX-TRUE
             END-IF
             PERFORM BRANCH
         WHEN "JMP"
             MOVE TP-J(RX-PC) TO RX-PC
         WHEN "NOP"
             ADD 1 TO RX-PC
         WHEN "CLRMSG"
             MOVE "N" TO BL-MESSAGE-FLAG
             ADD 1 TO RX-PC
         WHEN "CLRVAL"
             MOVE "N" TO BL-VALUE-FLAG
             ADD 1 TO RX-PC
         WHEN "LOOP"
             PERFORM START-LOOP
         WHEN "NEXT"
             PERFORM NEXT-LOOP
         WHEN "SECTION"
             PERFORM EVAL-A
             PERFORM START-SECTION
             ADD 1 TO RX-PC
         WHEN "SECTIONV"
             PERFORM INLINE-SECTION
             ADD 1 TO RX-PC
         WHEN "ENDSEC"
             PERFORM END-SECTION
             ADD 1 TO RX-PC
         WHEN "ENDSHOW"
             MOVE 0 TO RX-SEC
             IF SS-DEPTH > 0
                 MOVE SS-SEC(SS-DEPTH) TO RX-SEC
             END-IF
             PERFORM END-SECTION
             IF RX-SEC > 0
                 PERFORM OUT-SECTION
             END-IF
             ADD 1 TO RX-PC
         WHEN "YIELD"
             PERFORM DO-YIELD
             ADD 1 TO RX-PC
         WHEN "EXTENDS"
             PERFORM EVAL-A
             MOVE SPACES TO RX-EXTENDS
             IF RX-VAL-LEN > 0
                 MOVE RX-VAL(1:RX-VAL-LEN) TO RX-EXTENDS
             END-IF
             MOVE "Y" TO RX-EXTENDS-FLAG
             ADD 1 TO RX-PC
         WHEN "INCLUDE"
             PERFORM DO-INCLUDE
         WHEN "CSRF"
             CALL "Session::token" USING RX-TOKEN
             MOVE SPACES TO RX-CHUNK(1:256)
             STRING '<input type="hidden" name="_token" value="'
                    FUNCTION TRIM(RX-TOKEN) '" autocomplete="off">'
                 DELIMITED BY SIZE INTO RX-CHUNK(1:256)
             MOVE FUNCTION STORED-CHAR-LENGTH(RX-CHUNK(1:256)) TO RX-CHUNK-LEN
             PERFORM APPEND-CHUNK
             ADD 1 TO RX-PC
         WHEN "METHOD"
             PERFORM EVAL-A
             MOVE '<input type="hidden" name="_method" value="' TO RX-CHUNK
             MOVE 43 TO RX-CHUNK-LEN
             PERFORM APPEND-CHUNK
             PERFORM OUT-ESCAPED
             MOVE '">' TO RX-CHUNK
             MOVE 2 TO RX-CHUNK-LEN
             PERFORM APPEND-CHUNK
             ADD 1 TO RX-PC
         WHEN "ATTR"
             PERFORM EVAL-A
             PERFORM TRUTHY
             IF RX-TRUE = "Y"
                 MOVE SRC-STORE(TP-B(RX-PC):TP-BL(RX-PC))
                   TO RX-CHUNK(1:TP-BL(RX-PC))
                 MOVE TP-BL(RX-PC) TO RX-CHUNK-LEN
                 PERFORM APPEND-CHUNK
             END-IF
             ADD 1 TO RX-PC
         WHEN "END"
             PERFORM END-TEMPLATE
         WHEN OTHER
             MOVE "Y" TO RX-FATAL
             MOVE "Blade: unknown tape instruction." TO RX-MESSAGE
     END-EVALUATE.

 BRANCH.
     IF RX-TRUE = "Y"
         ADD 1 TO RX-PC
     ELSE
         MOVE TP-J(RX-PC) TO RX-PC
     END-IF.

 EVAL-A.
     MOVE SPACES TO RX-VAL
     MOVE 0 TO RX-VAL-LEN
     IF RX-L > 0
         CALL "Larabol::blade-eval" USING SRC-STORE(RX-A:RX-L)
              RX-VAL RX-VAL-LEN
     END-IF.

 EVAL-B.
     MOVE SPACES TO RX-VAL
     MOVE 0 TO RX-VAL-LEN
     IF TP-BL(RX-PC) > 0
         CALL "Larabol::blade-eval" USING
              SRC-STORE(TP-B(RX-PC):TP-BL(RX-PC)) RX-VAL RX-VAL-LEN
     END-IF.

 TRUTHY.
     *> PHP truth: "" and "0" are false.
     IF RX-VAL-LEN = 0 OR (RX-VAL-LEN = 1 AND RX-VAL(1:1) = "0")
         MOVE "N" TO RX-TRUE
     ELSE
         MOVE "Y" TO RX-TRUE
     END-IF.

 OUT-VAL.
     IF RX-VAL-LEN > 0
         MOVE RX-VAL(1:RX-VAL-LEN) TO RX-CHUNK(1:RX-VAL-LEN)
         MOVE RX-VAL-LEN TO RX-CHUNK-LEN
         PERFORM APPEND-CHUNK
     END-IF.

 OUT-ESCAPED.
     IF RX-VAL-LEN > 0
         CALL "Larabol::escape-html" USING RX-VAL RX-VAL-LEN RX-ESC RX-ESC-LEN
         IF RX-ESC-LEN > 0
             MOVE RX-ESC(1:RX-ESC-LEN) TO RX-CHUNK(1:RX-ESC-LEN)
             MOVE RX-ESC-LEN TO RX-CHUNK-LEN
             PERFORM APPEND-CHUNK
         END-IF
     END-IF.

 OUT-SECTION.
     IF SEC-LEN(RX-SEC) > 0
         MOVE SEC-DATA(RX-SEC)(1:SEC-LEN(RX-SEC)) TO RX-CHUNK(1:SEC-LEN(RX-SEC))
         MOVE SEC-LEN(RX-SEC) TO RX-CHUNK-LEN
         PERFORM APPEND-CHUNK
     END-IF.

 APPEND-CHUNK.
     *> Target 0 is the response, -1 is nowhere, n is section n.
     *> A child view that extends a layout prints only its sections.
     IF RX-CHUNK-LEN <= 0
         EXIT PARAGRAPH
     END-IF
     EVALUATE TRUE
         WHEN RX-TARGET < 0
             CONTINUE
         WHEN RX-TARGET = 0
             IF RX-EXTENDS-FLAG = "N"
                 IF RES-BODY-LEN + RX-CHUNK-LEN > 262144
                     COMPUTE RX-CHUNK-LEN = 262144 - RES-BODY-LEN
                 END-IF
                 IF RX-CHUNK-LEN > 0
                     MOVE RX-CHUNK(1:RX-CHUNK-LEN)
                       TO RES-BODY(RES-BODY-LEN + 1:RX-CHUNK-LEN)
                     ADD RX-CHUNK-LEN TO RES-BODY-LEN
                 END-IF
             END-IF
         WHEN OTHER
             IF SEC-LEN(RX-TARGET) + RX-CHUNK-LEN > 65536
                 COMPUTE RX-CHUNK-LEN = 65536 - SEC-LEN(RX-TARGET)
             END-IF
             IF RX-CHUNK-LEN > 0
                 MOVE RX-CHUNK(1:RX-CHUNK-LEN)
                   TO SEC-DATA(RX-TARGET)(SEC-LEN(RX-TARGET) + 1:RX-CHUNK-LEN)
                 ADD RX-CHUNK-LEN TO SEC-LEN(RX-TARGET)
             END-IF
     END-EVALUATE.

 FIND-SECTION.
     *> In: RX-NAME. Out: RX-SEC, 0 when there is no such section.
     PERFORM VARYING RX-SEC FROM 1 BY 1 UNTIL RX-SEC > SEC-COUNT
         IF SEC-NAME(RX-SEC) = RX-NAME
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     MOVE 0 TO RX-SEC.

 NEW-SECTION.
     IF SEC-COUNT >= 16
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: a page can have 16 sections at most." TO RX-MESSAGE
         MOVE 0 TO RX-SEC
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO SEC-COUNT
     MOVE SEC-COUNT TO RX-SEC
     MOVE RX-NAME TO SEC-NAME(RX-SEC)
     MOVE 0 TO SEC-LEN(RX-SEC).

 START-SECTION.
     MOVE SPACES TO RX-NAME
     IF RX-VAL-LEN > 0
         MOVE RX-VAL(1:RX-VAL-LEN) TO RX-NAME
     END-IF
     IF SS-DEPTH >= 8
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: @section nested more than 8 deep." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     PERFORM FIND-SECTION
     ADD 1 TO SS-DEPTH
     MOVE RX-TARGET TO SS-PREV-TARGET(SS-DEPTH)
     IF RX-SEC > 0
         *> A child view filled this section first. The child wins.
         MOVE RX-SEC TO SS-SEC(SS-DEPTH)
         MOVE -1 TO RX-TARGET
     ELSE
         PERFORM NEW-SECTION
         MOVE RX-SEC TO SS-SEC(SS-DEPTH)
         MOVE RX-SEC TO RX-TARGET
     END-IF.

 END-SECTION.
     IF SS-DEPTH > 0
         MOVE SS-PREV-TARGET(SS-DEPTH) TO RX-TARGET
         SUBTRACT 1 FROM SS-DEPTH
     END-IF.

 INLINE-SECTION.
     *> @section('title', 'Guestbook') stores the escaped value.
     PERFORM EVAL-A
     MOVE SPACES TO RX-NAME
     IF RX-VAL-LEN > 0
         MOVE RX-VAL(1:RX-VAL-LEN) TO RX-NAME
     END-IF
     PERFORM FIND-SECTION
     IF RX-SEC > 0
         EXIT PARAGRAPH
     END-IF
     PERFORM NEW-SECTION
     IF RX-SEC = 0
         EXIT PARAGRAPH
     END-IF
     PERFORM EVAL-B
     IF RX-VAL-LEN > 0
         CALL "Larabol::escape-html" USING RX-VAL RX-VAL-LEN RX-ESC RX-ESC-LEN
         IF RX-ESC-LEN > 65536
             MOVE 65536 TO RX-ESC-LEN
         END-IF
         IF RX-ESC-LEN > 0
             MOVE RX-ESC(1:RX-ESC-LEN) TO SEC-DATA(RX-SEC)(1:RX-ESC-LEN)
             MOVE RX-ESC-LEN TO SEC-LEN(RX-SEC)
         END-IF
     END-IF.

 DO-YIELD.
     PERFORM EVAL-A
     MOVE SPACES TO RX-NAME
     IF RX-VAL-LEN > 0
         MOVE RX-VAL(1:RX-VAL-LEN) TO RX-NAME
     END-IF
     PERFORM FIND-SECTION
     IF RX-SEC > 0
         PERFORM OUT-SECTION
     ELSE
         PERFORM EVAL-B
         PERFORM OUT-ESCAPED
     END-IF.

 DO-INCLUDE.
     PERFORM EVAL-A
     IF RX-VAL-LEN = 0
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: @include needs a view name." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     IF FR-DEPTH >= 16
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: @include nested more than 16 deep." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO CP-NAME
     MOVE RX-VAL(1:RX-VAL-LEN) TO CP-NAME
     PERFORM LOAD-TEMPLATE
     IF RX-FATAL = "Y"
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO FR-DEPTH
     COMPUTE FR-RETURN(FR-DEPTH) = RX-PC + 1
     MOVE TC-TAPE(CP-T) TO RX-PC.

 END-TEMPLATE.
     IF FR-DEPTH > 0
         MOVE FR-RETURN(FR-DEPTH) TO RX-PC
         SUBTRACT 1 FROM FR-DEPTH
         EXIT PARAGRAPH
     END-IF
     IF RX-EXTENDS-FLAG = "Y"
         *> The child is done and its sections are full. Now the
         *> layout runs and yields them.
         MOVE "N" TO RX-EXTENDS-FLAG
         MOVE RX-EXTENDS TO CP-NAME
         PERFORM LOAD-TEMPLATE
         IF RX-FATAL = "N"
             MOVE TC-TAPE(CP-T) TO RX-PC
         END-IF
     ELSE
         MOVE "Y" TO RX-DONE
     END-IF.

 START-LOOP.
     PERFORM PARSE-LOOP-SPEC
     MOVE SPACES TO RX-COLL
     IF RX-L > 0
         MOVE SRC-STORE(RX-A:RX-L) TO RX-COLL
     END-IF
     MOVE FUNCTION TRIM(RX-COLL) TO RX-COLL
     *> "$name" that names a model slot loops over its rows.
     MOVE 0 TO RX-SLOT
     IF RX-COLL(1:1) = "$"
         MOVE "Y" TO RX-PLAIN
         MOVE SPACES TO RX-NAME
         MOVE RX-COLL(2:63) TO RX-NAME
         PERFORM VARYING RX-I FROM 1 BY 1
                 UNTIL RX-I > FUNCTION STORED-CHAR-LENGTH(RX-NAME)
             IF NOT ((RX-NAME(RX-I:1) >= "a" AND RX-NAME(RX-I:1) <= "z")
                  OR (RX-NAME(RX-I:1) >= "A" AND RX-NAME(RX-I:1) <= "Z")
                  OR (RX-NAME(RX-I:1) >= "0" AND RX-NAME(RX-I:1) <= "9")
                  OR RX-NAME(RX-I:1) = "_")
                 MOVE "N" TO RX-PLAIN
             END-IF
         END-PERFORM
         IF RX-PLAIN = "Y"
             CALL "Larabol::slot-index" USING RX-NAME RX-SLOT
         END-IF
     END-IF
     IF RX-SLOT > 0
         MOVE "S" TO RX-KIND
         IF MS-IS-COLLECTION(RX-SLOT)
             MOVE MS-ROW-COUNT(RX-SLOT) TO RX-N
         ELSE
             IF MS-EXISTS(RX-SLOT)
                 MOVE 1 TO RX-N
             ELSE
                 MOVE 0 TO RX-N
             END-IF
         END-IF
     ELSE
         *> Anything else is a list: one item per line.
         MOVE "L" TO RX-KIND
         PERFORM EVAL-A
         MOVE 0 TO RX-N
         IF RX-VAL-LEN > 0
             MOVE 1 TO RX-N
             INSPECT RX-VAL(1:RX-VAL-LEN) TALLYING RX-N FOR ALL X"0A"
         END-IF
     END-IF
     IF RX-N = 0
         MOVE TP-J(RX-PC) TO RX-PC
         EXIT PARAGRAPH
     END-IF
     IF BL-LOOP-DEPTH >= 8
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: @foreach nested more than 8 deep." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO BL-LOOP-DEPTH
     MOVE RX-KIND TO BL-LOOP-KIND(BL-LOOP-DEPTH)
     MOVE RX-SLOT TO BL-LOOP-SLOT(BL-LOOP-DEPTH)
     MOVE 1 TO BL-LOOP-ROW(BL-LOOP-DEPTH)
     MOVE RX-N TO BL-LOOP-COUNT(BL-LOOP-DEPTH)
     MOVE RX-PC TO BL-LOOP-START(BL-LOOP-DEPTH)
     MOVE RX-SPEC-VAR TO BL-LOOP-VAR(BL-LOOP-DEPTH)
     MOVE RX-SPEC-KEY TO BL-LOOP-KEY(BL-LOOP-DEPTH)
     MOVE SPACES TO BL-LOOP-LIST(BL-LOOP-DEPTH)
     IF RX-KIND = "L"
         MOVE RX-VAL(1:RX-VAL-LEN) TO BL-LOOP-LIST(BL-LOOP-DEPTH)
     END-IF
     PERFORM BIND-ITEM
     ADD 1 TO RX-PC.

 PARSE-LOOP-SPEC.
     *> "$entry" or "$key => $entry"
     MOVE SPACES TO RX-SPEC RX-SPEC-VAR RX-SPEC-KEY
     IF TP-BL(RX-PC) > 0
         MOVE SRC-STORE(TP-B(RX-PC):TP-BL(RX-PC)) TO RX-SPEC
     END-IF
     MOVE 0 TO RX-I
     INSPECT RX-SPEC TALLYING RX-I FOR ALL "=>"
     IF RX-I > 0
         UNSTRING RX-SPEC DELIMITED BY "=>" INTO RX-SPEC-KEY RX-SPEC-VAR
         END-UNSTRING
     ELSE
         MOVE RX-SPEC TO RX-SPEC-VAR
     END-IF
     INSPECT RX-SPEC-VAR REPLACING ALL "$" BY SPACE
     INSPECT RX-SPEC-KEY REPLACING ALL "$" BY SPACE
     MOVE FUNCTION TRIM(RX-SPEC-VAR) TO RX-SPEC-VAR
     MOVE FUNCTION TRIM(RX-SPEC-KEY) TO RX-SPEC-KEY.

 BIND-ITEM.
     IF BL-LOOP-KIND(BL-LOOP-DEPTH) = "L"
         MOVE 1 TO RX-PTR
         PERFORM BL-LOOP-ROW(BL-LOOP-DEPTH) TIMES
             MOVE SPACES TO BL-LOOP-ITEM(BL-LOOP-DEPTH)
             IF RX-PTR <= 8192
                 UNSTRING BL-LOOP-LIST(BL-LOOP-DEPTH) DELIMITED BY X"0A"
                     INTO BL-LOOP-ITEM(BL-LOOP-DEPTH) WITH POINTER RX-PTR
                 END-UNSTRING
             END-IF
         END-PERFORM
     END-IF.

 NEXT-LOOP.
     IF BL-LOOP-DEPTH = 0
         MOVE "Y" TO RX-FATAL
         MOVE "Blade: @endforeach without a running loop." TO RX-MESSAGE
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO BL-LOOP-ROW(BL-LOOP-DEPTH)
     IF BL-LOOP-ROW(BL-LOOP-DEPTH) <= BL-LOOP-COUNT(BL-LOOP-DEPTH)
         PERFORM BIND-ITEM
         COMPUTE RX-PC = BL-LOOP-START(BL-LOOP-DEPTH) + 1
     ELSE
         SUBTRACT 1 FROM BL-LOOP-DEPTH
         ADD 1 TO RX-PC
     END-IF.
 END PROGRAM "View::make".

*> ---------------------------------------------------------------
*> View::with NAME VALUE      Shares a value with the views.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "View::with".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-view.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-VALUE.
     MOVE L-NAME TO WS-NAME
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > VW-COUNT
         IF VW-NAME(WS-I) = WS-NAME
             MOVE L-VALUE TO VW-VALUE(WS-I)
             GOBACK
         END-IF
     END-PERFORM
     IF VW-COUNT < 64
         ADD 1 TO VW-COUNT
         MOVE WS-NAME TO VW-NAME(VW-COUNT)
         MOVE L-VALUE TO VW-VALUE(VW-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "View::with".
