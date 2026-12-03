*> ===============================================================
*> Larabol Blade expressions.
*>
*> A small PHP-like expression language for {{ }} and directives:
*>   $entry->name   $entries->count()   $loop->iteration
*>   old('name')    route('guestbook.edit', $entry)
*>   Str::limit($entry->message, 40)    $a ?? 'default'
*>   $errors->has('name') ? 'is-invalid' : ''
*>
*> COBOL programs here are not recursive. So the evaluator splits
*> top-level ternaries first, then turns the rest into reverse
*> Polish notation with the shunting-yard method, then runs it on
*> a value stack. Every value is text. "" and "0" are false.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::blade-eval".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 EX-TEXT              PIC X(4096).
 01 EX-LEN               PIC S9(9) COMP-5.
 01 EX-PART              PIC X(4096).
 01 EX-PLEN              PIC S9(9) COMP-5.
 01 EX-I                 PIC S9(9) COMP-5.
 01 EX-J                 PIC S9(9) COMP-5.
 01 EX-K                 PIC S9(9) COMP-5.
 01 EX-Q                 PIC S9(9) COMP-5.
 01 EX-C                 PIC S9(9) COMP-5.
 01 EX-DEPTH             PIC S9(4) COMP-5.
 01 EX-NEST              PIC S9(4) COMP-5.
 01 EX-QUOTE             PIC X.
 01 EX-CH                PIC X.
 01 EX-CH2               PIC X.
 01 EX-ELVIS             PIC X.
 01 EX-BAD               PIC X.
 01 EX-ROUND             PIC S9(4) COMP-5.
 01 EX-WORD              PIC X(64).
 01 EX-NAME              PIC X(64).
 01 EX-NLEN              PIC S9(4) COMP-5.
 01 EX-FROM              PIC S9(9) COMP-5.
 01 EX-TO                PIC S9(9) COMP-5.
*> Tokens. Types: L literal, N number, V variable path, F function,
*> O operator, ( ) and ,
 01 TK-COUNT             PIC S9(4) COMP-5.
 01 TK-ENTRY OCCURS 64.
    05 TK-TYPE           PIC X.
    05 TK-TEXT           PIC X(1024).
    05 TK-LEN            PIC S9(9) COMP-5.
    05 TK-PREC           PIC S9(4) COMP-5.
    05 TK-RIGHT          PIC X.
    05 TK-FPAREN         PIC X.
 01 RP-COUNT             PIC S9(4) COMP-5.
 01 RP-ENTRY OCCURS 64.
    05 RP-TOKEN          PIC S9(4) COMP-5.
    05 RP-ARGC           PIC S9(4) COMP-5.
 01 OS-DEPTH             PIC S9(4) COMP-5.
 01 OS-TOKEN OCCURS 64   PIC S9(4) COMP-5.
 01 AC-DEPTH             PIC S9(4) COMP-5.
 01 AC-ENTRY OCCURS 32.
    05 AC-COMMAS         PIC S9(4) COMP-5.
    05 AC-HAS            PIC X.
 01 EX-T                 PIC S9(4) COMP-5.
 01 EX-TOP               PIC S9(4) COMP-5.
 01 EX-ARGC              PIC S9(4) COMP-5.
 01 EX-RI                PIC S9(4) COMP-5.
*> Values.
 01 VS-DEPTH             PIC S9(4) COMP-5.
 01 VS-ENTRY OCCURS 16.
    05 VS-VAL            PIC X(8192).
    05 VS-LEN            PIC S9(9) COMP-5.
 01 AR-ENTRY OCCURS 4.
    05 AR-VAL            PIC X(8192).
    05 AR-LEN            PIC S9(9) COMP-5.
 01 EX-R                 PIC X(8192).
 01 EX-RLEN              PIC S9(9) COMP-5.
 01 EX-A                 PIC X(8192).
 01 EX-ALEN              PIC S9(9) COMP-5.
 01 EX-B                 PIC X(8192).
 01 EX-BLEN              PIC S9(9) COMP-5.
 01 EX-TMP               PIC X(8192).
 01 EX-TMP-LEN           PIC S9(9) COMP-5.
 01 EX-TRUE              PIC X.
 01 EX-TRUE-B            PIC X.
 01 EX-ANUM              PIC X.
 01 EX-BNUM              PIC X.
 01 EX-NA                PIC S9(15)V9(6).
 01 EX-NB                PIC S9(15)V9(6).
 01 EX-NR                PIC S9(15)V9(6).
 01 EX-INT               PIC S9(18) COMP-5.
 01 EX-EDIT              PIC -(15)9.9(6).
 01 EX-NUM-TEXT          PIC X(32).
 01 EX-NUM-LEN           PIC S9(9) COMP-5.
 01 EX-CMP               PIC S9(4) COMP-5.
 01 EX-OP                PIC X(4).
 01 EX-KEY               PIC X(128).
 01 EX-CHARS             PIC S9(18) COMP-5.
 01 EX-LIMIT             PIC S9(18) COMP-5.
 01 EX-COUNT             PIC S9(18) COMP-5.
 01 EX-CODE              PIC S9(4) COMP-5.
 01 EX-DECIMALS          PIC S9(4) COMP-5.
 01 EX-GROUP             PIC S9(4) COMP-5.
 01 EX-ARROW             PIC S9(9) COMP-5.
 01 EX-MESSAGE           PIC X(512).
 01 EX-UPPER-NEXT        PIC X.
 LINKAGE SECTION.
 01 L-EXPR               PIC X ANY LENGTH.
 01 L-OUT                PIC X ANY LENGTH.
 01 L-OUT-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-EXPR L-OUT L-OUT-LEN.
     MOVE SPACES TO EX-TEXT
     MOVE L-EXPR TO EX-TEXT
     MOVE FUNCTION STORED-CHAR-LENGTH(EX-TEXT) TO EX-LEN
     PERFORM VARYING EX-ROUND FROM 1 BY 1 UNTIL EX-ROUND > 16
         PERFORM FIND-TERNARY
         IF EX-Q = 0
             EXIT PERFORM
         END-IF
         MOVE SPACES TO EX-PART
         IF EX-Q > 1
             MOVE EX-TEXT(1:EX-Q - 1) TO EX-PART
         END-IF
         COMPUTE EX-PLEN = EX-Q - 1
         PERFORM EVALUATE-PART
         PERFORM RESULT-TRUTHY
         IF EX-ELVIS = "Y"
             IF EX-TRUE = "Y"
                 PERFORM RETURN-RESULT
                 GOBACK
             END-IF
             COMPUTE EX-FROM = EX-C + 1
             MOVE EX-LEN TO EX-TO
         ELSE
             IF EX-TRUE = "Y"
                 COMPUTE EX-FROM = EX-Q + 1
                 COMPUTE EX-TO = EX-C - 1
             ELSE
                 COMPUTE EX-FROM = EX-C + 1
                 MOVE EX-LEN TO EX-TO
             END-IF
         END-IF
         MOVE SPACES TO EX-TMP
         IF EX-TO >= EX-FROM
             MOVE EX-TEXT(EX-FROM:EX-TO - EX-FROM + 1) TO EX-TMP
         END-IF
         MOVE SPACES TO EX-TEXT
         MOVE FUNCTION TRIM(EX-TMP) TO EX-TEXT
         MOVE FUNCTION STORED-CHAR-LENGTH(EX-TEXT) TO EX-LEN
     END-PERFORM
     MOVE EX-TEXT TO EX-PART
     MOVE EX-LEN TO EX-PLEN
     PERFORM EVALUATE-PART
     PERFORM RETURN-RESULT
     GOBACK.

 RETURN-RESULT.
     MOVE SPACES TO L-OUT
     MOVE EX-RLEN TO L-OUT-LEN
     IF L-OUT-LEN > FUNCTION LENGTH(L-OUT)
         MOVE FUNCTION LENGTH(L-OUT) TO L-OUT-LEN
     END-IF
     IF L-OUT-LEN > 0
         MOVE EX-R(1:L-OUT-LEN) TO L-OUT(1:L-OUT-LEN)
     END-IF.

 RESULT-TRUTHY.
     IF EX-RLEN = 0 OR (EX-RLEN = 1 AND EX-R(1:1) = "0")
         MOVE "N" TO EX-TRUE
     ELSE
         MOVE "Y" TO EX-TRUE
     END-IF.

 FIND-TERNARY.
     *> Finds a top-level "?" (EX-Q) and its ":" (EX-C).
     *> "??" and "::" are not part of a ternary.
     MOVE 0 TO EX-Q EX-C EX-DEPTH EX-NEST
     MOVE SPACE TO EX-QUOTE
     MOVE "N" TO EX-ELVIS
     PERFORM VARYING EX-I FROM 1 BY 1 UNTIL EX-I > EX-LEN OR EX-C > 0
         MOVE EX-TEXT(EX-I:1) TO EX-CH
         MOVE SPACE TO EX-CH2
         IF EX-I < EX-LEN
             MOVE EX-TEXT(EX-I + 1:1) TO EX-CH2
         END-IF
         IF EX-QUOTE NOT = SPACE
             IF EX-CH = "\"
                 ADD 1 TO EX-I
             ELSE
                 IF EX-CH = EX-QUOTE
                     MOVE SPACE TO EX-QUOTE
                 END-IF
             END-IF
         ELSE
             EVALUATE TRUE
                 WHEN EX-CH = "'" OR EX-CH = '"'
                     MOVE EX-CH TO EX-QUOTE
                 WHEN EX-CH = "(" OR EX-CH = "["
                     ADD 1 TO EX-DEPTH
                 WHEN EX-CH = ")" OR EX-CH = "]"
                     SUBTRACT 1 FROM EX-DEPTH
                 WHEN EX-CH = "?" AND EX-CH2 = "?"
                     ADD 1 TO EX-I
                 WHEN EX-CH = "?" AND EX-CH2 = "-"
                     CONTINUE
                 WHEN EX-CH = ":" AND EX-CH2 = ":"
                     ADD 1 TO EX-I
                 WHEN EX-CH = "?" AND EX-DEPTH = 0
                     IF EX-Q = 0
                         MOVE EX-I TO EX-Q
                         IF EX-CH2 = ":"
                             MOVE "Y" TO EX-ELVIS
                             COMPUTE EX-C = EX-I + 1
                         END-IF
                     ELSE
                         ADD 1 TO EX-NEST
                     END-IF
                 WHEN EX-CH = ":" AND EX-DEPTH = 0 AND EX-Q > 0
                     IF EX-NEST = 0
                         MOVE EX-I TO EX-C
                     ELSE
                         SUBTRACT 1 FROM EX-NEST
                     END-IF
             END-EVALUATE
         END-IF
     END-PERFORM
     IF EX-C = 0
         MOVE 0 TO EX-Q
     END-IF.

 EVALUATE-PART.
     MOVE "N" TO EX-BAD
     MOVE SPACES TO EX-R
     MOVE 0 TO EX-RLEN
     PERFORM TOKENIZE
     IF EX-BAD = "N"
         PERFORM TO-RPN
     END-IF
     IF EX-BAD = "N"
         PERFORM RUN-RPN
     END-IF
     IF EX-BAD = "Y"
         MOVE SPACES TO EX-MESSAGE
         STRING "Blade could not read the expression ["
                FUNCTION TRIM(EX-PART) "]."
             DELIMITED BY SIZE INTO EX-MESSAGE
         CALL "Log::warning" USING EX-MESSAGE
         MOVE SPACES TO EX-R
         MOVE 0 TO EX-RLEN
     END-IF.

*> ---------------------------------------------------------------
*> Tokens.
*> ---------------------------------------------------------------
 TOKENIZE.
     MOVE 0 TO TK-COUNT
     MOVE 1 TO EX-I
     PERFORM UNTIL EX-I > EX-PLEN OR EX-BAD = "Y"
         MOVE EX-PART(EX-I:1) TO EX-CH
         EVALUATE TRUE
             WHEN EX-CH = SPACE OR EX-CH = X"09" OR EX-CH = X"0A"
                  OR EX-CH = X"0D"
                 ADD 1 TO EX-I
             WHEN EX-CH = "'" OR EX-CH = '"'
                 PERFORM READ-STRING
             WHEN EX-CH >= "0" AND EX-CH <= "9"
                 PERFORM READ-NUMBER
             WHEN EX-CH = "$"
                 PERFORM READ-VARIABLE
             WHEN (EX-CH >= "a" AND EX-CH <= "z")
                  OR (EX-CH >= "A" AND EX-CH <= "Z")
                  OR EX-CH = "_" OR EX-CH = "\"
                 PERFORM READ-IDENT
             WHEN OTHER
                 PERFORM READ-OPERATOR
         END-EVALUATE
     END-PERFORM.

 NEW-TOKEN.
     IF TK-COUNT >= 64
         MOVE "Y" TO EX-BAD
     ELSE
         ADD 1 TO TK-COUNT
         MOVE SPACE TO TK-TYPE(TK-COUNT)
         MOVE SPACES TO TK-TEXT(TK-COUNT)
         MOVE 0 TO TK-LEN(TK-COUNT) TK-PREC(TK-COUNT)
         MOVE "N" TO TK-RIGHT(TK-COUNT) TK-FPAREN(TK-COUNT)
     END-IF.

 ADD-CHAR.
     IF TK-LEN(TK-COUNT) < 1024
         ADD 1 TO TK-LEN(TK-COUNT)
         MOVE EX-CH TO TK-TEXT(TK-COUNT)(TK-LEN(TK-COUNT):1)
     END-IF.

 READ-STRING.
     MOVE EX-CH TO EX-QUOTE
     PERFORM NEW-TOKEN
     MOVE "L" TO TK-TYPE(TK-COUNT)
     ADD 1 TO EX-I
     PERFORM UNTIL EX-I > EX-PLEN
         MOVE EX-PART(EX-I:1) TO EX-CH
         IF EX-CH = EX-QUOTE
             ADD 1 TO EX-I
             EXIT PERFORM
         END-IF
         IF EX-CH = "\" AND EX-I < EX-PLEN
             ADD 1 TO EX-I
             MOVE EX-PART(EX-I:1) TO EX-CH
             IF EX-QUOTE = '"'
                 EVALUATE EX-CH
                     WHEN "n"
                         MOVE X"0A" TO EX-CH
                     WHEN "t"
                         MOVE X"09" TO EX-CH
                 END-EVALUATE
             ELSE
                 *> In single quotes, only \' and \\ are escapes.
                 IF EX-CH NOT = "'" AND EX-CH NOT = "\"
                     MOVE EX-CH TO EX-CH2
                     MOVE "\" TO EX-CH
                     PERFORM ADD-CHAR
                     MOVE EX-CH2 TO EX-CH
                 END-IF
             END-IF
         END-IF
         PERFORM ADD-CHAR
         ADD 1 TO EX-I
     END-PERFORM.

 READ-NUMBER.
     PERFORM NEW-TOKEN
     MOVE "N" TO TK-TYPE(TK-COUNT)
     PERFORM UNTIL EX-I > EX-PLEN
         MOVE EX-PART(EX-I:1) TO EX-CH
         IF (EX-CH >= "0" AND EX-CH <= "9") OR EX-CH = "."
             PERFORM ADD-CHAR
             ADD 1 TO EX-I
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM.

 READ-NAME-CHARS.
     PERFORM UNTIL EX-I > EX-PLEN
         MOVE EX-PART(EX-I:1) TO EX-CH
         IF (EX-CH >= "a" AND EX-CH <= "z") OR (EX-CH >= "A" AND EX-CH <= "Z")
            OR (EX-CH >= "0" AND EX-CH <= "9") OR EX-CH = "_"
             PERFORM ADD-CHAR
             ADD 1 TO EX-I
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM.

 READ-VARIABLE.
     *> $name, $name->attr, $name->method(), and ?-> too.
     *> $name->method(args) becomes a function token.
     PERFORM NEW-TOKEN
     MOVE "V" TO TK-TYPE(TK-COUNT)
     ADD 1 TO EX-I
     PERFORM READ-NAME-CHARS
     PERFORM UNTIL EX-I + 1 > EX-PLEN
         IF EX-PART(EX-I:1) = "?" AND EX-I + 2 <= EX-PLEN
            AND EX-PART(EX-I + 1:2) = "->"
             ADD 1 TO EX-I
         END-IF
         IF EX-PART(EX-I:2) NOT = "->"
             EXIT PERFORM
         END-IF
         ADD 2 TO EX-I
         MOVE "-" TO EX-CH
         PERFORM ADD-CHAR
         MOVE ">" TO EX-CH
         PERFORM ADD-CHAR
         PERFORM READ-NAME-CHARS
         IF EX-I <= EX-PLEN AND EX-PART(EX-I:1) = "("
             COMPUTE EX-J = EX-I + 1
             PERFORM UNTIL EX-J > EX-PLEN OR EX-PART(EX-J:1) NOT = SPACE
                 ADD 1 TO EX-J
             END-PERFORM
             IF EX-J <= EX-PLEN AND EX-PART(EX-J:1) = ")"
                 MOVE "(" TO EX-CH
                 PERFORM ADD-CHAR
                 MOVE ")" TO EX-CH
                 PERFORM ADD-CHAR
                 COMPUTE EX-I = EX-J + 1
             ELSE
                 MOVE "F" TO TK-TYPE(TK-COUNT)
                 EXIT PERFORM
             END-IF
         END-IF
     END-PERFORM.

 READ-IDENT.
     PERFORM NEW-TOKEN
     PERFORM UNTIL EX-I > EX-PLEN
         MOVE EX-PART(EX-I:1) TO EX-CH
         EVALUATE TRUE
             WHEN (EX-CH >= "a" AND EX-CH <= "z")
                  OR (EX-CH >= "A" AND EX-CH <= "Z")
                  OR (EX-CH >= "0" AND EX-CH <= "9") OR EX-CH = "_"
                 PERFORM ADD-CHAR
                 ADD 1 TO EX-I
             WHEN EX-CH = "\"
                 *> Drop a namespace: \Illuminate\Support\Str -> Str
                 MOVE SPACES TO TK-TEXT(TK-COUNT)
                 MOVE 0 TO TK-LEN(TK-COUNT)
                 ADD 1 TO EX-I
             WHEN EX-CH = ":" AND EX-I < EX-PLEN AND EX-PART(EX-I + 1:1) = ":"
                 PERFORM ADD-CHAR
                 PERFORM ADD-CHAR
                 ADD 2 TO EX-I
             WHEN OTHER
                 EXIT PERFORM
         END-EVALUATE
     END-PERFORM
     MOVE EX-I TO EX-J
     PERFORM UNTIL EX-J > EX-PLEN OR EX-PART(EX-J:1) NOT = SPACE
         ADD 1 TO EX-J
     END-PERFORM
     MOVE FUNCTION LOWER-CASE(TK-TEXT(TK-COUNT)(1:64)) TO EX-WORD
     EVALUATE TRUE
         WHEN EX-WORD = "true"
             MOVE "L" TO TK-TYPE(TK-COUNT)
             MOVE "1" TO TK-TEXT(TK-COUNT)
             MOVE 1 TO TK-LEN(TK-COUNT)
         WHEN EX-WORD = "false" OR EX-WORD = "null"
             MOVE "L" TO TK-TYPE(TK-COUNT)
             MOVE SPACES TO TK-TEXT(TK-COUNT)
             MOVE 0 TO TK-LEN(TK-COUNT)
         WHEN EX-WORD = "and"
             MOVE "O" TO TK-TYPE(TK-COUNT)
             MOVE "and" TO TK-TEXT(TK-COUNT)
             MOVE 2 TO TK-PREC(TK-COUNT)
         WHEN EX-WORD = "or"
             MOVE "O" TO TK-TYPE(TK-COUNT)
             MOVE "or" TO TK-TEXT(TK-COUNT)
             MOVE 1 TO TK-PREC(TK-COUNT)
         WHEN EX-J <= EX-PLEN AND EX-PART(EX-J:1) = "("
             MOVE "F" TO TK-TYPE(TK-COUNT)
             IF EX-WORD = "count"
                 PERFORM COUNT-SHORTCUT
             END-IF
         WHEN OTHER
             *> A bare word, like a PHP constant. It stays as text.
             MOVE "L" TO TK-TYPE(TK-COUNT)
     END-EVALUATE.

 COUNT-SHORTCUT.
     *> count($entries) is read as $entries->count().
     COMPUTE EX-K = EX-J + 1
     PERFORM UNTIL EX-K > EX-PLEN OR EX-PART(EX-K:1) NOT = SPACE
         ADD 1 TO EX-K
     END-PERFORM
     IF EX-K > EX-PLEN OR EX-PART(EX-K:1) NOT = "$"
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO EX-K
     MOVE SPACES TO EX-NAME
     MOVE 0 TO EX-NLEN
     PERFORM UNTIL EX-K > EX-PLEN OR EX-NLEN >= 50
         MOVE EX-PART(EX-K:1) TO EX-CH
         IF (EX-CH >= "a" AND EX-CH <= "z") OR (EX-CH >= "A" AND EX-CH <= "Z")
            OR (EX-CH >= "0" AND EX-CH <= "9") OR EX-CH = "_"
             ADD 1 TO EX-NLEN
             MOVE EX-CH TO EX-NAME(EX-NLEN:1)
             ADD 1 TO EX-K
         ELSE
             EXIT PERFORM
         END-IF
     END-PERFORM
     PERFORM UNTIL EX-K > EX-PLEN OR EX-PART(EX-K:1) NOT = SPACE
         ADD 1 TO EX-K
     END-PERFORM
     IF EX-NLEN > 0 AND EX-K <= EX-PLEN AND EX-PART(EX-K:1) = ")"
         MOVE "V" TO TK-TYPE(TK-COUNT)
         MOVE SPACES TO TK-TEXT(TK-COUNT)
         STRING EX-NAME(1:EX-NLEN) "->count()"
             DELIMITED BY SIZE INTO TK-TEXT(TK-COUNT)
         COMPUTE TK-LEN(TK-COUNT) = EX-NLEN + 9
         COMPUTE EX-I = EX-K + 1
     END-IF.

 READ-OPERATOR.
     PERFORM NEW-TOKEN
     MOVE "O" TO TK-TYPE(TK-COUNT)
     EVALUATE TRUE
         WHEN EX-I + 2 <= EX-PLEN
              AND (EX-PART(EX-I:3) = "===" OR EX-PART(EX-I:3) = "!==")
             MOVE EX-PART(EX-I:3) TO TK-TEXT(TK-COUNT)
             MOVE 3 TO TK-LEN(TK-COUNT)
             ADD 3 TO EX-I
         WHEN EX-I + 1 <= EX-PLEN
              AND (EX-PART(EX-I:2) = "==" OR EX-PART(EX-I:2) = "!="
                OR EX-PART(EX-I:2) = "<>" OR EX-PART(EX-I:2) = "<="
                OR EX-PART(EX-I:2) = ">=" OR EX-PART(EX-I:2) = "&&"
                OR EX-PART(EX-I:2) = "||" OR EX-PART(EX-I:2) = "??")
             MOVE EX-PART(EX-I:2) TO TK-TEXT(TK-COUNT)
             MOVE 2 TO TK-LEN(TK-COUNT)
             ADD 2 TO EX-I
         WHEN EX-CH = "!" OR EX-CH = "<" OR EX-CH = ">" OR EX-CH = "+"
              OR EX-CH = "-" OR EX-CH = "*" OR EX-CH = "/" OR EX-CH = "%"
              OR EX-CH = "."
             MOVE EX-CH TO TK-TEXT(TK-COUNT)
             MOVE 1 TO TK-LEN(TK-COUNT)
             ADD 1 TO EX-I
         WHEN EX-CH = "(" OR EX-CH = ")" OR EX-CH = ","
             MOVE EX-CH TO TK-TYPE(TK-COUNT)
             ADD 1 TO EX-I
         WHEN OTHER
             MOVE "Y" TO EX-BAD
     END-EVALUATE
     IF TK-TYPE(TK-COUNT) NOT = "O"
         EXIT PARAGRAPH
     END-IF
     *> "-" after an operator, "(", ",", or at the start is unary.
     IF TK-TEXT(TK-COUNT) = "-"
         IF TK-COUNT = 1
             MOVE "u-" TO TK-TEXT(TK-COUNT)
         ELSE
             IF TK-TYPE(TK-COUNT - 1) = "O" OR TK-TYPE(TK-COUNT - 1) = "("
                OR TK-TYPE(TK-COUNT - 1) = ","
                 MOVE "u-" TO TK-TEXT(TK-COUNT)
             END-IF
         END-IF
     END-IF
     EVALUATE TK-TEXT(TK-COUNT)(1:4)
         WHEN "!"
         WHEN "u-"
             MOVE 11 TO TK-PREC(TK-COUNT)
             MOVE "Y" TO TK-RIGHT(TK-COUNT)
         WHEN "*"
         WHEN "/"
         WHEN "%"
             MOVE 10 TO TK-PREC(TK-COUNT)
         WHEN "+"
         WHEN "-"
             MOVE 9 TO TK-PREC(TK-COUNT)
         WHEN "."
             MOVE 8 TO TK-PREC(TK-COUNT)
         WHEN "<"
         WHEN "<="
         WHEN ">"
         WHEN ">="
             MOVE 7 TO TK-PREC(TK-COUNT)
         WHEN "=="
         WHEN "!="
         WHEN "==="
         WHEN "!=="
         WHEN "<>"
             MOVE 6 TO TK-PREC(TK-COUNT)
         WHEN "&&"
             MOVE 5 TO TK-PREC(TK-COUNT)
         WHEN "||"
             MOVE 4 TO TK-PREC(TK-COUNT)
         WHEN "??"
             MOVE 3 TO TK-PREC(TK-COUNT)
             MOVE "Y" TO TK-RIGHT(TK-COUNT)
     END-EVALUATE.

*> ---------------------------------------------------------------
*> Shunting-yard: tokens to reverse Polish notation.
*> ---------------------------------------------------------------
 TO-RPN.
     MOVE 0 TO RP-COUNT OS-DEPTH AC-DEPTH
     PERFORM VARYING EX-T FROM 1 BY 1 UNTIL EX-T > TK-COUNT OR EX-BAD = "Y"
         EVALUATE TK-TYPE(EX-T)
             WHEN "L"
             WHEN "N"
             WHEN "V"
                 PERFORM MARK-HAS
                 ADD 1 TO RP-COUNT
                 MOVE EX-T TO RP-TOKEN(RP-COUNT)
                 MOVE 0 TO RP-ARGC(RP-COUNT)
             WHEN "F"
                 PERFORM MARK-HAS
                 PERFORM PUSH-OP
             WHEN "("
                 PERFORM MARK-HAS
                 IF EX-T > 1
                     IF TK-TYPE(EX-T - 1) = "F"
                         MOVE "Y" TO TK-FPAREN(EX-T)
                         IF AC-DEPTH >= 32
                             MOVE "Y" TO EX-BAD
                         ELSE
                             ADD 1 TO AC-DEPTH
                             MOVE 0 TO AC-COMMAS(AC-DEPTH)
                             MOVE "N" TO AC-HAS(AC-DEPTH)
                         END-IF
                     END-IF
                 END-IF
                 PERFORM PUSH-OP
             WHEN ")"
                 PERFORM POP-UNTIL-PAREN
                 IF EX-BAD = "N"
                     MOVE OS-TOKEN(OS-DEPTH) TO EX-TOP
                     SUBTRACT 1 FROM OS-DEPTH
                     IF TK-FPAREN(EX-TOP) = "Y" AND AC-DEPTH > 0
                         IF AC-HAS(AC-DEPTH) = "Y"
                             COMPUTE EX-ARGC = AC-COMMAS(AC-DEPTH) + 1
                         ELSE
                             MOVE 0 TO EX-ARGC
                         END-IF
                         SUBTRACT 1 FROM AC-DEPTH
                         IF OS-DEPTH > 0
                             IF TK-TYPE(OS-TOKEN(OS-DEPTH)) = "F"
                                 ADD 1 TO RP-COUNT
                                 MOVE OS-TOKEN(OS-DEPTH) TO RP-TOKEN(RP-COUNT)
                                 MOVE EX-ARGC TO RP-ARGC(RP-COUNT)
                                 SUBTRACT 1 FROM OS-DEPTH
                             END-IF
                         END-IF
                     END-IF
                 END-IF
             WHEN ","
                 PERFORM POP-UNTIL-PAREN
                 IF AC-DEPTH > 0
                     ADD 1 TO AC-COMMAS(AC-DEPTH)
                 END-IF
             WHEN "O"
                 PERFORM MARK-HAS
                 PERFORM UNTIL OS-DEPTH = 0
                     MOVE OS-TOKEN(OS-DEPTH) TO EX-TOP
                     IF TK-TYPE(EX-TOP) NOT = "O"
                         EXIT PERFORM
                     END-IF
                     IF TK-PREC(EX-TOP) > TK-PREC(EX-T)
                        OR (TK-PREC(EX-TOP) = TK-PREC(EX-T)
                            AND TK-RIGHT(EX-T) = "N")
                         ADD 1 TO RP-COUNT
                         MOVE EX-TOP TO RP-TOKEN(RP-COUNT)
                         MOVE 0 TO RP-ARGC(RP-COUNT)
                         SUBTRACT 1 FROM OS-DEPTH
                     ELSE
                         EXIT PERFORM
                     END-IF
                 END-PERFORM
                 PERFORM PUSH-OP
         END-EVALUATE
     END-PERFORM
     PERFORM UNTIL OS-DEPTH = 0 OR EX-BAD = "Y"
         MOVE OS-TOKEN(OS-DEPTH) TO EX-TOP
         IF TK-TYPE(EX-TOP) = "(" OR TK-TYPE(EX-TOP) = "F"
             MOVE "Y" TO EX-BAD
         ELSE
             ADD 1 TO RP-COUNT
             MOVE EX-TOP TO RP-TOKEN(RP-COUNT)
             MOVE 0 TO RP-ARGC(RP-COUNT)
             SUBTRACT 1 FROM OS-DEPTH
         END-IF
     END-PERFORM.

 MARK-HAS.
     IF AC-DEPTH > 0
         MOVE "Y" TO AC-HAS(AC-DEPTH)
     END-IF.

 PUSH-OP.
     IF OS-DEPTH >= 64
         MOVE "Y" TO EX-BAD
     ELSE
         ADD 1 TO OS-DEPTH
         MOVE EX-T TO OS-TOKEN(OS-DEPTH)
     END-IF.

 POP-UNTIL-PAREN.
     PERFORM UNTIL OS-DEPTH = 0
         MOVE OS-TOKEN(OS-DEPTH) TO EX-TOP
         IF TK-TYPE(EX-TOP) = "("
             EXIT PERFORM
         END-IF
         ADD 1 TO RP-COUNT
         MOVE EX-TOP TO RP-TOKEN(RP-COUNT)
         MOVE 0 TO RP-ARGC(RP-COUNT)
         SUBTRACT 1 FROM OS-DEPTH
     END-PERFORM
     IF OS-DEPTH = 0
         MOVE "Y" TO EX-BAD
     END-IF.

*> ---------------------------------------------------------------
*> Running the RPN.
*> ---------------------------------------------------------------
 RUN-RPN.
     MOVE 0 TO VS-DEPTH
     PERFORM VARYING EX-RI FROM 1 BY 1 UNTIL EX-RI > RP-COUNT OR EX-BAD = "Y"
         MOVE RP-TOKEN(EX-RI) TO EX-T
         MOVE SPACES TO EX-R
         MOVE 0 TO EX-RLEN
         EVALUATE TK-TYPE(EX-T)
             WHEN "L"
             WHEN "N"
                 IF TK-LEN(EX-T) > 0
                     MOVE TK-TEXT(EX-T)(1:TK-LEN(EX-T)) TO EX-R
                     MOVE TK-LEN(EX-T) TO EX-RLEN
                 END-IF
                 PERFORM PUSH-RESULT
             WHEN "V"
                 IF TK-LEN(EX-T) > 0
                     CALL "Larabol::blade-var" USING TK-TEXT(EX-T)(1:TK-LEN(EX-T))
                          EX-R EX-RLEN
                 END-IF
                 PERFORM PUSH-RESULT
             WHEN "O"
                 PERFORM APPLY-OP
             WHEN "F"
                 MOVE RP-ARGC(EX-RI) TO EX-ARGC
                 PERFORM APPLY-FUNC
         END-EVALUATE
     END-PERFORM
     MOVE SPACES TO EX-R
     MOVE 0 TO EX-RLEN
     IF EX-BAD = "N" AND VS-DEPTH >= 1
         MOVE VS-VAL(VS-DEPTH) TO EX-R
         MOVE VS-LEN(VS-DEPTH) TO EX-RLEN
     END-IF.

 PUSH-RESULT.
     IF VS-DEPTH >= 16
         MOVE "Y" TO EX-BAD
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO VS-DEPTH
     IF EX-RLEN > 8192
         MOVE 8192 TO EX-RLEN
     END-IF
     IF EX-RLEN > 0
         MOVE EX-R(1:EX-RLEN) TO VS-VAL(VS-DEPTH)
     ELSE
         MOVE SPACES TO VS-VAL(VS-DEPTH)
         MOVE 0 TO EX-RLEN
     END-IF
     MOVE EX-RLEN TO VS-LEN(VS-DEPTH).

 POP-A.
     IF VS-DEPTH < 1
         MOVE "Y" TO EX-BAD
         MOVE SPACES TO EX-A
         MOVE 0 TO EX-ALEN
     ELSE
         MOVE VS-VAL(VS-DEPTH) TO EX-A
         MOVE VS-LEN(VS-DEPTH) TO EX-ALEN
         SUBTRACT 1 FROM VS-DEPTH
     END-IF.

 POP-B.
     IF VS-DEPTH < 1
         MOVE "Y" TO EX-BAD
         MOVE SPACES TO EX-B
         MOVE 0 TO EX-BLEN
     ELSE
         MOVE VS-VAL(VS-DEPTH) TO EX-B
         MOVE VS-LEN(VS-DEPTH) TO EX-BLEN
         SUBTRACT 1 FROM VS-DEPTH
     END-IF.

 A-NUMBER.
     MOVE 0 TO EX-NA
     MOVE "N" TO EX-ANUM
     IF EX-ALEN > 0
         CALL "Larabol::is-numeric" USING EX-A(1:EX-ALEN) EX-ANUM
         IF EX-ANUM = "Y"
             COMPUTE EX-NA = FUNCTION NUMVAL(EX-A(1:EX-ALEN))
         END-IF
     END-IF.

 B-NUMBER.
     MOVE 0 TO EX-NB
     MOVE "N" TO EX-BNUM
     IF EX-BLEN > 0
         CALL "Larabol::is-numeric" USING EX-B(1:EX-BLEN) EX-BNUM
         IF EX-BNUM = "Y"
             COMPUTE EX-NB = FUNCTION NUMVAL(EX-B(1:EX-BLEN))
         END-IF
     END-IF.

 A-TRUTHY.
     IF EX-ALEN = 0 OR (EX-ALEN = 1 AND EX-A(1:1) = "0")
         MOVE "N" TO EX-TRUE
     ELSE
         MOVE "Y" TO EX-TRUE
     END-IF.

 B-TRUTHY.
     IF EX-BLEN = 0 OR (EX-BLEN = 1 AND EX-B(1:1) = "0")
         MOVE "N" TO EX-TRUE-B
     ELSE
         MOVE "Y" TO EX-TRUE-B
     END-IF.

 BOOL-RESULT.
     *> In: EX-TRUE. PHP prints true as "1" and false as "".
     MOVE SPACES TO EX-R
     IF EX-TRUE = "Y"
         MOVE "1" TO EX-R
         MOVE 1 TO EX-RLEN
     ELSE
         MOVE 0 TO EX-RLEN
     END-IF.

 NUMBER-RESULT.
     MOVE SPACES TO EX-R
     IF EX-NR = FUNCTION INTEGER-PART(EX-NR)
         MOVE EX-NR TO EX-INT
         CALL "Larabol::int-text" USING EX-INT EX-R EX-RLEN
     ELSE
         MOVE EX-NR TO EX-EDIT
         MOVE FUNCTION TRIM(EX-EDIT) TO EX-NUM-TEXT
         MOVE FUNCTION STORED-CHAR-LENGTH(EX-NUM-TEXT) TO EX-NUM-LEN
         PERFORM UNTIL EX-NUM-LEN <= 1 OR EX-NUM-TEXT(EX-NUM-LEN:1) NOT = "0"
             SUBTRACT 1 FROM EX-NUM-LEN
         END-PERFORM
         IF EX-NUM-TEXT(EX-NUM-LEN:1) = "."
             SUBTRACT 1 FROM EX-NUM-LEN
         END-IF
         MOVE EX-NUM-TEXT(1:EX-NUM-LEN) TO EX-R
         MOVE EX-NUM-LEN TO EX-RLEN
     END-IF.

 APPLY-OP.
     MOVE TK-TEXT(EX-T)(1:4) TO EX-OP
     IF EX-OP = "!" OR EX-OP = "u-"
         PERFORM POP-A
         IF EX-OP = "!"
             PERFORM A-TRUTHY
             IF EX-TRUE = "Y"
                 MOVE "N" TO EX-TRUE
             ELSE
                 MOVE "Y" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         ELSE
             PERFORM A-NUMBER
             COMPUTE EX-NR = 0 - EX-NA
             PERFORM NUMBER-RESULT
         END-IF
         PERFORM PUSH-RESULT
         EXIT PARAGRAPH
     END-IF
     PERFORM POP-B
     PERFORM POP-A
     EVALUATE EX-OP
         WHEN "."
             MOVE SPACES TO EX-R
             MOVE 0 TO EX-RLEN
             IF EX-ALEN > 0
                 MOVE EX-A(1:EX-ALEN) TO EX-R(1:EX-ALEN)
                 MOVE EX-ALEN TO EX-RLEN
             END-IF
             IF EX-BLEN > 0 AND EX-RLEN + EX-BLEN <= 8192
                 MOVE EX-B(1:EX-BLEN) TO EX-R(EX-RLEN + 1:EX-BLEN)
                 ADD EX-BLEN TO EX-RLEN
             END-IF
         WHEN "+"
         WHEN "-"
         WHEN "*"
         WHEN "/"
         WHEN "%"
             PERFORM A-NUMBER
             PERFORM B-NUMBER
             EVALUATE EX-OP
                 WHEN "+"
                     COMPUTE EX-NR = EX-NA + EX-NB
                 WHEN "-"
                     COMPUTE EX-NR = EX-NA - EX-NB
                 WHEN "*"
                     COMPUTE EX-NR = EX-NA * EX-NB
                 WHEN "/"
                     IF EX-NB = 0
                         MOVE 0 TO EX-NR
                     ELSE
                         COMPUTE EX-NR = EX-NA / EX-NB
                     END-IF
                 WHEN "%"
                     IF FUNCTION INTEGER-PART(EX-NB) = 0
                         MOVE 0 TO EX-NR
                     ELSE
                         COMPUTE EX-NR = FUNCTION REM(
                             FUNCTION INTEGER-PART(EX-NA)
                             FUNCTION INTEGER-PART(EX-NB))
                     END-IF
             END-EVALUATE
             PERFORM NUMBER-RESULT
         WHEN "=="
         WHEN "!="
         WHEN "<>"
         WHEN "==="
         WHEN "!=="
         WHEN "<"
         WHEN "<="
         WHEN ">"
         WHEN ">="
             PERFORM COMPARE-AB
             EVALUATE EX-OP
                 WHEN "=="
                     IF EX-CMP = 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
                 WHEN "==="
                     IF EX-ALEN = EX-BLEN AND EX-A = EX-B
                         MOVE "Y" TO EX-TRUE
                     ELSE
                         MOVE "N" TO EX-TRUE
                     END-IF
                 WHEN "!=="
                     IF EX-ALEN = EX-BLEN AND EX-A = EX-B
                         MOVE "N" TO EX-TRUE
                     ELSE
                         MOVE "Y" TO EX-TRUE
                     END-IF
                 WHEN "<"
                     IF EX-CMP < 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
                 WHEN "<="
                     IF EX-CMP <= 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
                 WHEN ">"
                     IF EX-CMP > 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
                 WHEN ">="
                     IF EX-CMP >= 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
                 WHEN OTHER
                     IF EX-CMP NOT = 0 MOVE "Y" TO EX-TRUE ELSE MOVE "N" TO EX-TRUE END-IF
             END-EVALUATE
             PERFORM BOOL-RESULT
         WHEN "&&"
         WHEN "and"
             PERFORM A-TRUTHY
             PERFORM B-TRUTHY
             IF EX-TRUE = "Y" AND EX-TRUE-B = "Y"
                 MOVE "Y" TO EX-TRUE
             ELSE
                 MOVE "N" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         WHEN "||"
         WHEN "or"
             PERFORM A-TRUTHY
             PERFORM B-TRUTHY
             IF EX-TRUE = "Y" OR EX-TRUE-B = "Y"
                 MOVE "Y" TO EX-TRUE
             ELSE
                 MOVE "N" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         WHEN "??"
             IF EX-ALEN > 0
                 MOVE EX-A TO EX-R
                 MOVE EX-ALEN TO EX-RLEN
             ELSE
                 MOVE EX-B TO EX-R
                 MOVE EX-BLEN TO EX-RLEN
             END-IF
     END-EVALUATE
     PERFORM PUSH-RESULT.

 COMPARE-AB.
     *> Two numbers compare as numbers, anything else as text.
     PERFORM A-NUMBER
     PERFORM B-NUMBER
     IF EX-ANUM = "Y" AND EX-BNUM = "Y"
         EVALUATE TRUE
             WHEN EX-NA < EX-NB
                 MOVE -1 TO EX-CMP
             WHEN EX-NA > EX-NB
                 MOVE 1 TO EX-CMP
             WHEN OTHER
                 MOVE 0 TO EX-CMP
         END-EVALUATE
     ELSE
         EVALUATE TRUE
             WHEN EX-A < EX-B
                 MOVE -1 TO EX-CMP
             WHEN EX-A > EX-B
                 MOVE 1 TO EX-CMP
             WHEN OTHER
                 MOVE 0 TO EX-CMP
         END-EVALUATE
     END-IF.

*> ---------------------------------------------------------------
*> Helper functions.
*> ---------------------------------------------------------------
 APPLY-FUNC.
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > 4
         MOVE SPACES TO AR-VAL(EX-K)
         MOVE 0 TO AR-LEN(EX-K)
     END-PERFORM
     PERFORM VARYING EX-K FROM EX-ARGC BY -1 UNTIL EX-K < 1
         IF VS-DEPTH < 1
             MOVE "Y" TO EX-BAD
             EXIT PARAGRAPH
         END-IF
         IF EX-K <= 4
             MOVE VS-VAL(VS-DEPTH) TO AR-VAL(EX-K)
             MOVE VS-LEN(VS-DEPTH) TO AR-LEN(EX-K)
         END-IF
         SUBTRACT 1 FROM VS-DEPTH
     END-PERFORM
     MOVE SPACES TO EX-R
     MOVE 0 TO EX-RLEN
     MOVE FUNCTION LOWER-CASE(TK-TEXT(EX-T)(1:64)) TO EX-WORD
     EVALUATE EX-WORD
         WHEN "old"
             MOVE SPACES TO EX-KEY
             STRING "_old." FUNCTION TRIM(AR-VAL(1)) DELIMITED BY SIZE
                 INTO EX-KEY
             CALL "Session::get" USING EX-KEY EX-R
             IF FOUND
                 PERFORM SET-RLEN
             ELSE
                 PERFORM RESULT-ARG2
             END-IF
         WHEN "session"
             CALL "Session::get" USING AR-VAL(1) EX-R
             IF FOUND
                 PERFORM SET-RLEN
             ELSE
                 PERFORM RESULT-ARG2
             END-IF
         WHEN "config"
             CALL "Config::get" USING AR-VAL(1) EX-R
             PERFORM SET-RLEN
             IF EX-RLEN = 0
                 PERFORM RESULT-ARG2
             END-IF
         WHEN "env"
             CALL "Env::get" USING AR-VAL(1) EX-R
             PERFORM SET-RLEN
             IF EX-RLEN = 0
                 PERFORM RESULT-ARG2
             END-IF
         WHEN "csrf_token"
             CALL "Session::token" USING EX-R
             PERFORM SET-RLEN
         WHEN "csrf_field"
             CALL "Session::token" USING EX-TMP
             STRING '<input type="hidden" name="_token" value="'
                    FUNCTION TRIM(EX-TMP) '" autocomplete="off">'
                 DELIMITED BY SIZE INTO EX-R
             PERFORM SET-RLEN
         WHEN "method_field"
             STRING '<input type="hidden" name="_method" value="'
                    FUNCTION TRIM(AR-VAL(1)) '">'
                 DELIMITED BY SIZE INTO EX-R
             PERFORM SET-RLEN
         WHEN "route"
             MOVE AR-VAL(2) TO EX-TMP
             CALL "Larabol::route-url" USING AR-VAL(1) EX-TMP EX-R
             IF RETURN-CODE NOT = 0
                 MOVE SPACES TO EX-MESSAGE
                 STRING "Route [" FUNCTION TRIM(AR-VAL(1)) "] not defined."
                     DELIMITED BY SIZE INTO EX-MESSAGE
                 CALL "Log::warning" USING EX-MESSAGE
                 MOVE SPACES TO EX-R
             END-IF
             PERFORM SET-RLEN
         WHEN "url"
             IF AR-VAL(1)(1:1) = "/" OR AR-VAL(1)(1:4) = "http"
                 MOVE AR-VAL(1) TO EX-R
             ELSE
                 STRING "/" AR-VAL(1) DELIMITED BY SIZE INTO EX-R
             END-IF
             PERFORM SET-RLEN
         WHEN "asset"
             IF AR-VAL(1)(1:1) = "/"
                 MOVE AR-VAL(1) TO EX-R
             ELSE
                 STRING "/" AR-VAL(1) DELIMITED BY SIZE INTO EX-R
             END-IF
             PERFORM SET-RLEN
         WHEN "e"
             CALL "Larabol::escape-html" USING AR-VAL(1) AR-LEN(1) EX-R EX-RLEN
         WHEN "nl2br"
             PERFORM DO-NL2BR
         WHEN "strtoupper"
         WHEN "mb_strtoupper"
         WHEN "str::upper"
             MOVE FUNCTION UPPER-CASE(AR-VAL(1)) TO EX-R
             MOVE AR-LEN(1) TO EX-RLEN
         WHEN "strtolower"
         WHEN "mb_strtolower"
         WHEN "str::lower"
             MOVE FUNCTION LOWER-CASE(AR-VAL(1)) TO EX-R
             MOVE AR-LEN(1) TO EX-RLEN
         WHEN "ucfirst"
         WHEN "str::ucfirst"
             MOVE AR-VAL(1) TO EX-R
             MOVE AR-LEN(1) TO EX-RLEN
             IF EX-RLEN > 0
                 MOVE FUNCTION UPPER-CASE(EX-R(1:1)) TO EX-R(1:1)
             END-IF
         WHEN "ucwords"
         WHEN "str::title"
             PERFORM DO-TITLE
         WHEN "trim"
             MOVE FUNCTION TRIM(AR-VAL(1)) TO EX-R
             PERFORM SET-RLEN
         WHEN "strlen"
         WHEN "mb_strlen"
         WHEN "str::length"
             CALL "Larabol::char-length" USING AR-VAL(1) AR-LEN(1) EX-CHARS
             MOVE EX-CHARS TO EX-INT
             CALL "Larabol::int-text" USING EX-INT EX-R EX-RLEN
         WHEN "str::limit"
             PERFORM DO-LIMIT
         WHEN "str::plural"
             CALL "Str::plural" USING AR-VAL(1) EX-R
             PERFORM SET-RLEN
         WHEN "str::slug"
             PERFORM DO-SLUG
         WHEN "number_format"
             PERFORM DO-NUMBER-FORMAT
         WHEN "now"
             CALL "Larabol::now" USING EX-R
             PERFORM SET-RLEN
         WHEN "date"
             CALL "Larabol::now" USING EX-TMP
             CALL "Larabol::date-format" USING EX-TMP AR-VAL(1) EX-R EX-RLEN
         WHEN "range"
             PERFORM DO-RANGE
         WHEN "str_repeat"
             COMPUTE EX-COUNT = FUNCTION NUMVAL(AR-VAL(2))
             PERFORM UNTIL EX-COUNT < 1 OR EX-RLEN + AR-LEN(1) > 8192
                     OR AR-LEN(1) = 0
                 MOVE AR-VAL(1)(1:AR-LEN(1)) TO EX-R(EX-RLEN + 1:AR-LEN(1))
                 ADD AR-LEN(1) TO EX-RLEN
                 SUBTRACT 1 FROM EX-COUNT
             END-PERFORM
         WHEN "count"
             MOVE 0 TO EX-INT
             IF AR-LEN(1) > 0
                 MOVE 1 TO EX-INT
                 INSPECT AR-VAL(1)(1:AR-LEN(1)) TALLYING EX-INT FOR ALL X"0A"
             END-IF
             CALL "Larabol::int-text" USING EX-INT EX-R EX-RLEN
         WHEN "isset"
             IF AR-LEN(1) > 0
                 MOVE "Y" TO EX-TRUE
             ELSE
                 MOVE "N" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         WHEN "empty"
             MOVE AR-VAL(1) TO EX-A
             MOVE AR-LEN(1) TO EX-ALEN
             PERFORM A-TRUTHY
             IF EX-TRUE = "Y"
                 MOVE "N" TO EX-TRUE
             ELSE
                 MOVE "Y" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         WHEN "__"
         WHEN "trans"
             MOVE AR-VAL(1) TO EX-R
             MOVE AR-LEN(1) TO EX-RLEN
         WHEN "errors->first"
         WHEN "errors->get"
             MOVE SPACES TO EX-KEY
             STRING "_errors." FUNCTION TRIM(AR-VAL(1)) DELIMITED BY SIZE
                 INTO EX-KEY
             CALL "Session::get" USING EX-KEY EX-R
             PERFORM SET-RLEN
         WHEN "errors->has"
             MOVE SPACES TO EX-KEY
             STRING "_errors." FUNCTION TRIM(AR-VAL(1)) DELIMITED BY SIZE
                 INTO EX-KEY
             CALL "Session::has" USING EX-KEY
             IF FOUND
                 MOVE "Y" TO EX-TRUE
             ELSE
                 MOVE "N" TO EX-TRUE
             END-IF
             PERFORM BOOL-RESULT
         WHEN OTHER
             PERFORM METHOD-CALL
     END-EVALUATE
     PERFORM PUSH-RESULT.

 SET-RLEN.
     MOVE FUNCTION STORED-CHAR-LENGTH(EX-R) TO EX-RLEN.

 RESULT-ARG2.
     MOVE AR-VAL(2) TO EX-R
     MOVE AR-LEN(2) TO EX-RLEN.

 METHOD-CALL.
     *> $entry->created_at->format('M j, Y')
     MOVE 0 TO EX-ARROW
     PERFORM VARYING EX-K FROM TK-LEN(EX-T) BY -1 UNTIL EX-K < 2
         IF TK-TEXT(EX-T)(EX-K - 1:2) = "->"
             COMPUTE EX-ARROW = EX-K - 1
             EXIT PERFORM
         END-IF
     END-PERFORM
     IF EX-ARROW > 1
         CALL "Larabol::blade-var" USING TK-TEXT(EX-T)(1:EX-ARROW - 1)
              EX-TMP EX-TMP-LEN
         MOVE FUNCTION LOWER-CASE(TK-TEXT(EX-T)(EX-ARROW + 2:32)) TO EX-NAME
         IF EX-NAME = "format"
             CALL "Larabol::date-format" USING EX-TMP AR-VAL(1) EX-R EX-RLEN
             EXIT PARAGRAPH
         END-IF
     END-IF
     MOVE SPACES TO EX-MESSAGE
     STRING "Blade does not know the function [" FUNCTION TRIM(TK-TEXT(EX-T))
            "]."
         DELIMITED BY SIZE INTO EX-MESSAGE
     CALL "Log::warning" USING EX-MESSAGE.

 DO-NL2BR.
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > AR-LEN(1)
             OR EX-RLEN > 8180
         IF AR-VAL(1)(EX-K:1) = X"0A"
             MOVE "<br />" TO EX-R(EX-RLEN + 1:6)
             ADD 6 TO EX-RLEN
         END-IF
         ADD 1 TO EX-RLEN
         MOVE AR-VAL(1)(EX-K:1) TO EX-R(EX-RLEN:1)
     END-PERFORM.

 DO-TITLE.
     MOVE "Y" TO EX-UPPER-NEXT
     MOVE AR-VAL(1) TO EX-R
     MOVE AR-LEN(1) TO EX-RLEN
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > EX-RLEN
         IF EX-R(EX-K:1) = SPACE OR EX-R(EX-K:1) = "-"
             MOVE "Y" TO EX-UPPER-NEXT
         ELSE
             IF EX-UPPER-NEXT = "Y"
                 MOVE FUNCTION UPPER-CASE(EX-R(EX-K:1)) TO EX-R(EX-K:1)
             END-IF
             MOVE "N" TO EX-UPPER-NEXT
         END-IF
     END-PERFORM.

 DO-LIMIT.
     *> Str::limit($text, 100, '...') counts UTF-8 characters.
     IF EX-ARGC >= 2
         COMPUTE EX-LIMIT = FUNCTION NUMVAL(AR-VAL(2))
     ELSE
         MOVE 100 TO EX-LIMIT
     END-IF
     IF EX-ARGC < 3
         MOVE "..." TO AR-VAL(3)
         MOVE 3 TO AR-LEN(3)
     END-IF
     CALL "Larabol::char-length" USING AR-VAL(1) AR-LEN(1) EX-CHARS
     IF EX-CHARS <= EX-LIMIT
         MOVE AR-VAL(1) TO EX-R
         MOVE AR-LEN(1) TO EX-RLEN
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO EX-COUNT EX-RLEN
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > AR-LEN(1)
         COMPUTE EX-CODE = FUNCTION ORD(AR-VAL(1)(EX-K:1)) - 1
         IF EX-CODE < 128 OR EX-CODE >= 192
             IF EX-COUNT >= EX-LIMIT
                 EXIT PERFORM
             END-IF
             ADD 1 TO EX-COUNT
         END-IF
         MOVE EX-K TO EX-RLEN
     END-PERFORM
     IF EX-RLEN > 0
         MOVE AR-VAL(1)(1:EX-RLEN) TO EX-R
     END-IF
     PERFORM UNTIL EX-RLEN = 0 OR EX-R(EX-RLEN:1) NOT = SPACE
         SUBTRACT 1 FROM EX-RLEN
     END-PERFORM
     IF AR-LEN(3) > 0
         MOVE AR-VAL(3)(1:AR-LEN(3)) TO EX-R(EX-RLEN + 1:AR-LEN(3))
         ADD AR-LEN(3) TO EX-RLEN
     END-IF.

 DO-SLUG.
     MOVE FUNCTION LOWER-CASE(AR-VAL(1)) TO EX-TMP
     MOVE "Y" TO EX-UPPER-NEXT
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > AR-LEN(1)
         MOVE EX-TMP(EX-K:1) TO EX-CH
         IF (EX-CH >= "a" AND EX-CH <= "z") OR (EX-CH >= "0" AND EX-CH <= "9")
             ADD 1 TO EX-RLEN
             MOVE EX-CH TO EX-R(EX-RLEN:1)
             MOVE "N" TO EX-UPPER-NEXT
         ELSE
             IF EX-UPPER-NEXT = "N"
                 ADD 1 TO EX-RLEN
                 MOVE "-" TO EX-R(EX-RLEN:1)
                 MOVE "Y" TO EX-UPPER-NEXT
             END-IF
         END-IF
     END-PERFORM
     IF EX-RLEN > 0 AND EX-R(EX-RLEN:1) = "-"
         MOVE SPACE TO EX-R(EX-RLEN:1)
         SUBTRACT 1 FROM EX-RLEN
     END-IF.

 DO-NUMBER-FORMAT.
     *> number_format(1234567.891, 2) gives "1,234,567.89".
     MOVE AR-VAL(1) TO EX-A
     MOVE AR-LEN(1) TO EX-ALEN
     PERFORM A-NUMBER
     MOVE 0 TO EX-DECIMALS
     IF EX-ARGC >= 2
         COMPUTE EX-DECIMALS = FUNCTION NUMVAL(AR-VAL(2))
     END-IF
     IF EX-DECIMALS > 6
         MOVE 6 TO EX-DECIMALS
     END-IF
     IF EX-DECIMALS < 0
         MOVE 0 TO EX-DECIMALS
     END-IF
     COMPUTE EX-NR ROUNDED = EX-NA * (10 ** EX-DECIMALS)
     COMPUTE EX-NR = FUNCTION INTEGER-PART(EX-NR + 0.5)
     IF EX-NA < 0
         COMPUTE EX-NR = 0 - FUNCTION INTEGER-PART(0 - EX-NA * (10 ** EX-DECIMALS) + 0.5)
     END-IF
     COMPUTE EX-INT = FUNCTION ABS(EX-NR)
     CALL "Larabol::int-text" USING EX-INT EX-TMP EX-TMP-LEN
     *> Pad, so there is a digit before the decimal point.
     PERFORM UNTIL EX-TMP-LEN > EX-DECIMALS
         MOVE EX-TMP(1:EX-TMP-LEN) TO EX-B
         MOVE SPACES TO EX-TMP
         STRING "0" EX-B(1:EX-TMP-LEN) DELIMITED BY SIZE INTO EX-TMP
         ADD 1 TO EX-TMP-LEN
     END-PERFORM
     IF EX-NR < 0
         MOVE "-" TO EX-R(1:1)
         MOVE 1 TO EX-RLEN
     END-IF
     COMPUTE EX-GROUP = EX-TMP-LEN - EX-DECIMALS
     PERFORM VARYING EX-K FROM 1 BY 1 UNTIL EX-K > EX-GROUP
         IF EX-K > 1 AND FUNCTION MOD(EX-GROUP - EX-K + 1, 3) = 0
             ADD 1 TO EX-RLEN
             MOVE "," TO EX-R(EX-RLEN:1)
         END-IF
         ADD 1 TO EX-RLEN
         MOVE EX-TMP(EX-K:1) TO EX-R(EX-RLEN:1)
     END-PERFORM
     IF EX-DECIMALS > 0
         ADD 1 TO EX-RLEN
         MOVE "." TO EX-R(EX-RLEN:1)
         MOVE EX-TMP(EX-GROUP + 1:EX-DECIMALS) TO EX-R(EX-RLEN + 1:EX-DECIMALS)
         ADD EX-DECIMALS TO EX-RLEN
     END-IF.

 DO-RANGE.
     *> range(1, 5) gives one number per line, for @foreach.
     COMPUTE EX-COUNT = FUNCTION NUMVAL(AR-VAL(1))
     COMPUTE EX-LIMIT = FUNCTION NUMVAL(AR-VAL(2))
     IF EX-LIMIT - EX-COUNT > 500
         COMPUTE EX-LIMIT = EX-COUNT + 500
     END-IF
     PERFORM UNTIL EX-COUNT > EX-LIMIT
         MOVE EX-COUNT TO EX-INT
         CALL "Larabol::int-text" USING EX-INT EX-TMP EX-TMP-LEN
         IF EX-RLEN + EX-TMP-LEN + 1 > 8192
             EXIT PERFORM
         END-IF
         IF EX-RLEN > 0
             ADD 1 TO EX-RLEN
             MOVE X"0A" TO EX-R(EX-RLEN:1)
         END-IF
         MOVE EX-TMP(1:EX-TMP-LEN) TO EX-R(EX-RLEN + 1:EX-TMP-LEN)
         ADD EX-TMP-LEN TO EX-RLEN
         ADD 1 TO EX-COUNT
     END-PERFORM.
 END PROGRAM "Larabol::blade-eval".

*> ---------------------------------------------------------------
*> Larabol::blade-var PATH VALUE VALUE-LEN
*> Resolves "entry->name", "loop->iteration", "errors->any()",
*> "entries->count()", "title", and so on. Lookup order: loop
*> variables, $loop, $errors, $message, $value, shared values,
*> then model slots.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::blade-var".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-blade.cpy".
 COPY "lb-view.cpy".
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
 01 BV-PATH              PIC X(1024).
 01 BV-PARTS-AREA.
    05 BV-PART OCCURS 6  PIC X(64).
 01 BV-PARTS             PIC S9(4) COMP-5.
 01 BV-NEXT              PIC S9(4) COMP-5.
 01 BV-MI                PIC S9(4) COMP-5.
 01 BV-DONE              PIC X.
 01 BV-D                 PIC S9(4) COMP-5.
 01 BV-I                 PIC S9(4) COMP-5.
 01 BV-SLOT              PIC S9(9) COMP-5.
 01 BV-ROW               PIC S9(9) COMP-5.
 01 BV-NUM               PIC S9(18) COMP-5.
 01 BV-VAL               PIC X(8192).
 01 BV-LEN               PIC S9(9) COMP-5.
 01 BV-TMP               PIC X(8192).
 01 BV-TMP-LEN           PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-PATH               PIC X ANY LENGTH.
 01 L-OUT                PIC X ANY LENGTH.
 01 L-OUT-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-PATH L-OUT L-OUT-LEN.
     MOVE SPACES TO BV-PATH BV-VAL BV-PARTS-AREA
     MOVE L-PATH TO BV-PATH
     MOVE 0 TO BV-PARTS
     UNSTRING BV-PATH DELIMITED BY "->"
         INTO BV-PART(1) BV-PART(2) BV-PART(3) BV-PART(4) BV-PART(5)
              BV-PART(6)
         TALLYING IN BV-PARTS
     END-UNSTRING
     MOVE "N" TO BV-DONE
     MOVE 2 TO BV-NEXT
     PERFORM VARYING BV-D FROM BL-LOOP-DEPTH BY -1
             UNTIL BV-D < 1 OR BV-DONE = "Y"
         IF BL-LOOP-VAR(BV-D) = BV-PART(1)
             MOVE "Y" TO BV-DONE
             IF BL-LOOP-KIND(BV-D) = "S"
                 MOVE BL-LOOP-SLOT(BV-D) TO BV-SLOT
                 MOVE BL-LOOP-ROW(BV-D) TO BV-ROW
                 MOVE 2 TO BV-MI
                 PERFORM ROW-MEMBER
             ELSE
                 MOVE BL-LOOP-ITEM(BV-D) TO BV-VAL
             END-IF
         ELSE
             IF BL-LOOP-KEY(BV-D) = BV-PART(1)
                AND BL-LOOP-KEY(BV-D) NOT = SPACES
                 MOVE "Y" TO BV-DONE
                 COMPUTE BV-NUM = BL-LOOP-ROW(BV-D) - 1
                 PERFORM NUM-VAL
             END-IF
         END-IF
     END-PERFORM
     IF BV-DONE = "N"
         EVALUATE TRUE
             WHEN BV-PART(1) = "loop" AND BL-LOOP-DEPTH > 0
                 PERFORM LOOP-MEMBER
             WHEN BV-PART(1) = "errors"
                 PERFORM ERRORS-MEMBER
             WHEN BV-PART(1) = "message" AND BL-MESSAGE-FLAG = "Y"
                 MOVE BL-MESSAGE TO BV-VAL
             WHEN BV-PART(1) = "value" AND BL-VALUE-FLAG = "Y"
                 MOVE BL-VALUE TO BV-VAL
             WHEN OTHER
                 PERFORM SHARED-OR-SLOT
         END-EVALUATE
     END-IF
     PERFORM VARYING BV-I FROM BV-NEXT BY 1 UNTIL BV-I > BV-PARTS
         PERFORM SCALAR-METHOD
     END-PERFORM
     MOVE FUNCTION STORED-CHAR-LENGTH(BV-VAL) TO BV-LEN
     IF BV-LEN > FUNCTION LENGTH(L-OUT)
         MOVE FUNCTION LENGTH(L-OUT) TO BV-LEN
     END-IF
     MOVE SPACES TO L-OUT
     IF BV-LEN > 0
         MOVE BV-VAL(1:BV-LEN) TO L-OUT(1:BV-LEN)
     END-IF
     MOVE BV-LEN TO L-OUT-LEN
     GOBACK.

 ROW-MEMBER.
     *> In: BV-SLOT, BV-ROW, and BV-MI (the part that names the
     *> attribute). No attribute gives the id, like a route key.
     IF BV-MI > 6 OR BV-PART(BV-MI) = SPACES
         MOVE MS-ROW-ID(BV-SLOT, BV-ROW) TO BV-NUM
         PERFORM NUM-VAL
         MOVE BV-MI TO BV-NEXT
     ELSE
         CALL "Larabol::attr" USING BV-SLOT BV-ROW BV-PART(BV-MI) BV-VAL
         COMPUTE BV-NEXT = BV-MI + 1
     END-IF.

 NUM-VAL.
     CALL "Larabol::int-text" USING BV-NUM BV-VAL BV-LEN.

 LOOP-MEMBER.
     MOVE 3 TO BV-NEXT
     MOVE BL-LOOP-DEPTH TO BV-D
     EVALUATE BV-PART(2)
         WHEN "iteration"
             MOVE BL-LOOP-ROW(BV-D) TO BV-NUM
             PERFORM NUM-VAL
         WHEN "index"
             COMPUTE BV-NUM = BL-LOOP-ROW(BV-D) - 1
             PERFORM NUM-VAL
         WHEN "count"
             MOVE BL-LOOP-COUNT(BV-D) TO BV-NUM
             PERFORM NUM-VAL
         WHEN "remaining"
             COMPUTE BV-NUM = BL-LOOP-COUNT(BV-D) - BL-LOOP-ROW(BV-D)
             PERFORM NUM-VAL
         WHEN "depth"
             MOVE BV-D TO BV-NUM
             PERFORM NUM-VAL
         WHEN "first"
             IF BL-LOOP-ROW(BV-D) = 1
                 MOVE "1" TO BV-VAL
             END-IF
         WHEN "last"
             IF BL-LOOP-ROW(BV-D) = BL-LOOP-COUNT(BV-D)
                 MOVE "1" TO BV-VAL
             END-IF
         WHEN "even"
             IF FUNCTION MOD(BL-LOOP-ROW(BV-D), 2) = 0
                 MOVE "1" TO BV-VAL
             END-IF
         WHEN "odd"
             IF FUNCTION MOD(BL-LOOP-ROW(BV-D), 2) = 1
                 MOVE "1" TO BV-VAL
             END-IF
     END-EVALUATE.

 ERRORS-MEMBER.
     MOVE 3 TO BV-NEXT
     CALL "Session::get" USING "_errors" BV-TMP
     EVALUATE BV-PART(2)
         WHEN "any()"
         WHEN "isNotEmpty()"
             IF BV-TMP NOT = SPACES
                 MOVE "1" TO BV-VAL
             END-IF
         WHEN "isEmpty()"
             IF BV-TMP = SPACES
                 MOVE "1" TO BV-VAL
             END-IF
         WHEN "count()"
             MOVE 0 TO BV-NUM
             IF BV-TMP NOT = SPACES
                 MOVE 1 TO BV-NUM
                 INSPECT BV-TMP TALLYING BV-NUM FOR ALL X"0A"
             END-IF
             PERFORM NUM-VAL
         WHEN OTHER
             MOVE BV-TMP TO BV-VAL
     END-EVALUATE.

 SHARED-OR-SLOT.
     PERFORM VARYING BV-I FROM 1 BY 1 UNTIL BV-I > VW-COUNT
         IF VW-NAME(BV-I) = BV-PART(1)
             MOVE VW-VALUE(BV-I) TO BV-VAL
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     CALL "Larabol::slot-index" USING BV-PART(1) BV-SLOT
     IF BV-SLOT = 0
         EXIT PARAGRAPH
     END-IF
     IF MS-IS-COLLECTION(BV-SLOT)
         MOVE 3 TO BV-NEXT
         EVALUATE BV-PART(2)
             WHEN SPACES
             WHEN "count()"
                 MOVE MS-ROW-COUNT(BV-SLOT) TO BV-NUM
                 PERFORM NUM-VAL
             WHEN "isEmpty()"
                 IF MS-ROW-COUNT(BV-SLOT) = 0
                     MOVE "1" TO BV-VAL
                 END-IF
             WHEN "isNotEmpty()"
                 IF MS-ROW-COUNT(BV-SLOT) > 0
                     MOVE "1" TO BV-VAL
                 END-IF
             WHEN "first()"
                 IF MS-ROW-COUNT(BV-SLOT) > 0
                     MOVE 1 TO BV-ROW
                     MOVE 3 TO BV-MI
                     PERFORM ROW-MEMBER
                 END-IF
             WHEN "last()"
                 IF MS-ROW-COUNT(BV-SLOT) > 0
                     MOVE MS-ROW-COUNT(BV-SLOT) TO BV-ROW
                     MOVE 3 TO BV-MI
                     PERFORM ROW-MEMBER
                 END-IF
         END-EVALUATE
     ELSE
         IF MS-EXISTS(BV-SLOT)
             MOVE 1 TO BV-ROW
             MOVE 2 TO BV-MI
             PERFORM ROW-MEMBER
         END-IF
     END-IF.

 SCALAR-METHOD.
     EVALUATE BV-PART(BV-I)
         WHEN "diffForHumans()"
             CALL "Larabol::diff-for-humans" USING BV-VAL BV-TMP BV-TMP-LEN
             MOVE BV-TMP TO BV-VAL
         WHEN "toDateString()"
             MOVE BV-VAL(1:10) TO BV-TMP
             MOVE BV-TMP TO BV-VAL
         WHEN "year"
             MOVE BV-VAL(1:4) TO BV-TMP
             MOVE BV-TMP TO BV-VAL
     END-EVALUATE.
 END PROGRAM "Larabol::blade-var".

*> ---------------------------------------------------------------
*> Larabol::date-format DATETIME FORMAT OUT OUT-LEN
*> DATETIME is "YYYY-MM-DD HH:MM:SS". FORMAT uses PHP letters:
*> Y y m n d j H G h g i s A a M F D l, and \ to quote a letter.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::date-format".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 DF-MONTHS            PIC X(108) VALUE
    "January  February March    April    May      June     July     "
  & "August   SeptemberOctober  November December ".
 01 DF-MONTH-TABLE REDEFINES DF-MONTHS.
    05 DF-MONTH OCCURS 12 PIC X(9).
 01 DF-DAYS              PIC X(63) VALUE
    "Monday   Tuesday  WednesdayThursday Friday   Saturday Sunday   ".
 01 DF-DAY-TABLE REDEFINES DF-DAYS.
    05 DF-DAY OCCURS 7   PIC X(9).
 01 DF-SRC               PIC X(19).
 01 DF-FMT               PIC X(64).
 01 DF-FMT-LEN           PIC S9(4) COMP-5.
 01 DF-I                 PIC S9(4) COMP-5.
 01 DF-CH                PIC X.
 01 DF-OUT               PIC X(256).
 01 DF-LEN               PIC S9(4) COMP-5.
 01 DF-YEAR              PIC 9(4).
 01 DF-MONTH-N           PIC 9(2).
 01 DF-DAY-N             PIC 9(2).
 01 DF-HOUR              PIC 9(2).
 01 DF-MIN               PIC 9(2).
 01 DF-SEC               PIC 9(2).
 01 DF-HOUR12            PIC 9(2).
 01 DF-DATE              PIC 9(8).
 01 DF-DOW               PIC S9(4) COMP-5.
 01 DF-PIECE             PIC X(16).
 01 DF-NUM               PIC 9(4).
 01 DF-NUM-TEXT          PIC Z(3)9.
 LINKAGE SECTION.
 01 L-DATETIME           PIC X ANY LENGTH.
 01 L-FORMAT             PIC X ANY LENGTH.
 01 L-OUT                PIC X ANY LENGTH.
 01 L-OUT-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-DATETIME L-FORMAT L-OUT L-OUT-LEN.
     MOVE L-DATETIME TO DF-SRC
     MOVE L-FORMAT TO DF-FMT
     MOVE SPACES TO DF-OUT L-OUT
     MOVE 0 TO DF-LEN
     IF DF-SRC(1:4) IS NOT NUMERIC OR DF-SRC(6:2) IS NOT NUMERIC
        OR DF-SRC(9:2) IS NOT NUMERIC
         *> Not a date. Give it back unchanged.
         MOVE FUNCTION STORED-CHAR-LENGTH(DF-SRC) TO L-OUT-LEN
         MOVE DF-SRC TO L-OUT
         GOBACK
     END-IF
     MOVE DF-SRC(1:4) TO DF-YEAR
     MOVE DF-SRC(6:2) TO DF-MONTH-N
     MOVE DF-SRC(9:2) TO DF-DAY-N
     MOVE 0 TO DF-HOUR DF-MIN DF-SEC
     IF DF-SRC(12:2) IS NUMERIC
         MOVE DF-SRC(12:2) TO DF-HOUR
     END-IF
     IF DF-SRC(15:2) IS NUMERIC
         MOVE DF-SRC(15:2) TO DF-MIN
     END-IF
     IF DF-SRC(18:2) IS NUMERIC
         MOVE DF-SRC(18:2) TO DF-SEC
     END-IF
     IF DF-MONTH-N < 1 OR DF-MONTH-N > 12 OR DF-DAY-N < 1
         MOVE FUNCTION STORED-CHAR-LENGTH(DF-SRC) TO L-OUT-LEN
         MOVE DF-SRC TO L-OUT
         GOBACK
     END-IF
     COMPUTE DF-DATE = DF-YEAR * 10000 + DF-MONTH-N * 100 + DF-DAY-N
     *> Day 1 of the COBOL calendar, 1601-01-01, was a Monday.
     COMPUTE DF-DOW = FUNCTION MOD(FUNCTION INTEGER-OF-DATE(DF-DATE) - 1, 7) + 1
     COMPUTE DF-HOUR12 = FUNCTION MOD(DF-HOUR + 11, 12) + 1
     MOVE FUNCTION STORED-CHAR-LENGTH(DF-FMT) TO DF-FMT-LEN
     PERFORM VARYING DF-I FROM 1 BY 1 UNTIL DF-I > DF-FMT-LEN
         MOVE DF-FMT(DF-I:1) TO DF-CH
         MOVE SPACES TO DF-PIECE
         EVALUATE DF-CH
             WHEN "Y"
                 MOVE DF-SRC(1:4) TO DF-PIECE
             WHEN "y"
                 MOVE DF-SRC(3:2) TO DF-PIECE
             WHEN "m"
                 MOVE DF-SRC(6:2) TO DF-PIECE
             WHEN "n"
                 MOVE DF-MONTH-N TO DF-NUM
                 PERFORM NUM-PIECE
             WHEN "d"
                 MOVE DF-SRC(9:2) TO DF-PIECE
             WHEN "j"
                 MOVE DF-DAY-N TO DF-NUM
                 PERFORM NUM-PIECE
             WHEN "H"
                 MOVE DF-HOUR TO DF-PIECE(1:2)
             WHEN "G"
                 MOVE DF-HOUR TO DF-NUM
                 PERFORM NUM-PIECE
             WHEN "h"
                 MOVE DF-HOUR12 TO DF-PIECE(1:2)
             WHEN "g"
                 MOVE DF-HOUR12 TO DF-NUM
                 PERFORM NUM-PIECE
             WHEN "i"
                 MOVE DF-MIN TO DF-PIECE(1:2)
             WHEN "s"
                 MOVE DF-SEC TO DF-PIECE(1:2)
             WHEN "A"
                 IF DF-HOUR < 12
                     MOVE "AM" TO DF-PIECE
                 ELSE
                     MOVE "PM" TO DF-PIECE
                 END-IF
             WHEN "a"
                 IF DF-HOUR < 12
                     MOVE "am" TO DF-PIECE
                 ELSE
                     MOVE "pm" TO DF-PIECE
                 END-IF
             WHEN "M"
                 MOVE DF-MONTH(DF-MONTH-N)(1:3) TO DF-PIECE
             WHEN "F"
                 MOVE DF-MONTH(DF-MONTH-N) TO DF-PIECE
             WHEN "D"
                 MOVE DF-DAY(DF-DOW)(1:3) TO DF-PIECE
             WHEN "l"
                 MOVE DF-DAY(DF-DOW) TO DF-PIECE
             WHEN "\"
                 IF DF-I < DF-FMT-LEN
                     ADD 1 TO DF-I
                     MOVE DF-FMT(DF-I:1) TO DF-PIECE
                 END-IF
             WHEN OTHER
                 MOVE DF-CH TO DF-PIECE
         END-EVALUATE
         IF DF-PIECE = SPACES
             *> A literal space in the format.
             ADD 1 TO DF-LEN
         ELSE
             MOVE FUNCTION TRIM(DF-PIECE TRAILING) TO DF-OUT(DF-LEN + 1:16)
             ADD FUNCTION STORED-CHAR-LENGTH(DF-PIECE) TO DF-LEN
         END-IF
     END-PERFORM
     MOVE DF-OUT TO L-OUT
     MOVE DF-LEN TO L-OUT-LEN
     GOBACK.

 NUM-PIECE.
     MOVE DF-NUM TO DF-NUM-TEXT
     MOVE FUNCTION TRIM(DF-NUM-TEXT) TO DF-PIECE.
 END PROGRAM "Larabol::date-format".

*> ---------------------------------------------------------------
*> Larabol::diff-for-humans DATETIME OUT OUT-LEN
*> "3 minutes ago", "2 days from now". Carbon does this in Laravel.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::diff-for-humans".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 DH-SRC               PIC X(19).
 01 DH-DATE              PIC 9(8).
 01 DH-THEN              PIC S9(18) COMP-5.
 01 DH-NOW-SECS          PIC S9(18) COMP-5.
 01 DH-DIFF              PIC S9(18) COMP-5.
 01 DH-N                 PIC S9(18) COMP-5.
 01 DH-N-TEXT            PIC Z(17)9.
 01 DH-UNIT              PIC X(8).
 01 DH-SUFFIX            PIC X(10).
 01 DH-OUT               PIC X(64).
 LINKAGE SECTION.
 01 L-DATETIME           PIC X ANY LENGTH.
 01 L-OUT                PIC X ANY LENGTH.
 01 L-OUT-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-DATETIME L-OUT L-OUT-LEN.
     MOVE L-DATETIME TO DH-SRC
     MOVE SPACES TO L-OUT
     MOVE 0 TO L-OUT-LEN
     IF DH-SRC(1:4) IS NOT NUMERIC OR DH-SRC(6:2) IS NOT NUMERIC
        OR DH-SRC(9:2) IS NOT NUMERIC OR DH-SRC(12:2) IS NOT NUMERIC
        OR DH-SRC(15:2) IS NOT NUMERIC OR DH-SRC(18:2) IS NOT NUMERIC
         GOBACK
     END-IF
     MOVE DH-SRC(1:4) TO DH-DATE(1:4)
     MOVE DH-SRC(6:2) TO DH-DATE(5:2)
     MOVE DH-SRC(9:2) TO DH-DATE(7:2)
     COMPUTE DH-THEN = FUNCTION INTEGER-OF-DATE(DH-DATE) * 86400
             + FUNCTION NUMVAL(DH-SRC(12:2)) * 3600
             + FUNCTION NUMVAL(DH-SRC(15:2)) * 60
             + FUNCTION NUMVAL(DH-SRC(18:2))
     *> Stored times are UTC, so compare with the UTC clock.
     CALL "Larabol::epoch" USING DH-NOW-SECS
     COMPUTE DH-NOW-SECS = DH-NOW-SECS
             + FUNCTION INTEGER-OF-DATE(19700101) * 86400
     COMPUTE DH-DIFF = DH-NOW-SECS - DH-THEN
     MOVE " ago" TO DH-SUFFIX
     IF DH-DIFF < 0
         COMPUTE DH-DIFF = 0 - DH-DIFF
         MOVE " from now" TO DH-SUFFIX
     END-IF
     EVALUATE TRUE
         WHEN DH-DIFF < 60
             MOVE DH-DIFF TO DH-N
             MOVE "second" TO DH-UNIT
         WHEN DH-DIFF < 3600
             COMPUTE DH-N = DH-DIFF / 60
             MOVE "minute" TO DH-UNIT
         WHEN DH-DIFF < 86400
             COMPUTE DH-N = DH-DIFF / 3600
             MOVE "hour" TO DH-UNIT
         WHEN DH-DIFF < 604800
             COMPUTE DH-N = DH-DIFF / 86400
             MOVE "day" TO DH-UNIT
         WHEN DH-DIFF < 2592000
             COMPUTE DH-N = DH-DIFF / 604800
             MOVE "week" TO DH-UNIT
         WHEN DH-DIFF < 31536000
             COMPUTE DH-N = DH-DIFF / 2592000
             MOVE "month" TO DH-UNIT
         WHEN OTHER
             COMPUTE DH-N = DH-DIFF / 31536000
             MOVE "year" TO DH-UNIT
     END-EVALUATE
     IF DH-N < 1
         MOVE 1 TO DH-N
     END-IF
     MOVE DH-N TO DH-N-TEXT
     MOVE SPACES TO DH-OUT
     IF DH-N = 1
         STRING FUNCTION TRIM(DH-N-TEXT) " " FUNCTION TRIM(DH-UNIT)
                DH-SUFFIX
             DELIMITED BY SIZE INTO DH-OUT
     ELSE
         STRING FUNCTION TRIM(DH-N-TEXT) " " FUNCTION TRIM(DH-UNIT) "s"
                DH-SUFFIX
             DELIMITED BY SIZE INTO DH-OUT
     END-IF
     MOVE DH-OUT TO L-OUT
     MOVE FUNCTION STORED-CHAR-LENGTH(DH-OUT) TO L-OUT-LEN
     GOBACK.
 END PROGRAM "Larabol::diff-for-humans".
