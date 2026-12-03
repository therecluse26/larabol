*> ===============================================================
*> Larabol Validation.
*>
*>   CALL "Request::validate" USING
*>        "name"    "required|string|max:80"
*>        "message" "required|string|max:500"
*>   IF HALTED GOBACK END-IF
*>
*> Request::validate takes 3 pairs. Request::rule queues more.
*>
*> A web request that fails goes back to the form. The errors and
*> the old input are flashed to the session. A JSON request gets
*> a 422 response with the errors, like Laravel.
*>
*> Rules: required nullable string integer numeric email min:n
*> max:n in:a,b,c confirmed boolean alpha_num
*> ===============================================================

*> ---------------------------------------------------------------
*> Request::validate [FIELD RULES [FIELD RULES [FIELD RULES]]]
*> Request::rule FIELD RULES
*>
*> Request::validate takes up to 3 pairs. For more fields, queue
*> the extra rules with Request::rule first:
*>
*>   CALL "Request::rule" USING "email" "required|email"
*>   CALL "Request::rule" USING "age"   "nullable|integer|min:18"
*>   CALL "Request::validate" USING "name" "required|max:80"
*>
*> Why the limit: on x86-64, a COBOL program that declares 8 or
*> more parameters crashes when a caller passes fewer. So no
*> program here declares more than 6 OPTIONAL parameters.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::rule".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-errors.cpy".
 LINKAGE SECTION.
 01 L-FIELD              PIC X ANY LENGTH.
 01 L-RULES              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-FIELD L-RULES.
     IF VAL-RULE-COUNT < 16
         ADD 1 TO VAL-RULE-COUNT
         MOVE L-FIELD TO VAL-RULE-FIELD(VAL-RULE-COUNT)
         MOVE L-RULES TO VAL-RULE-TEXT(VAL-RULE-COUNT)
     ELSE
         DISPLAY "Larabol: Request::rule holds 16 rules at most." UPON SYSERR
     END-IF
     GOBACK.
 END PROGRAM "Request::rule".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::validate".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-errors.cpy".
 COPY "lb-request.cpy".
 COPY "prelude.cpy".
 01 WS-N                 PIC S9(4) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-QUEUE-COUNT       PIC S9(4) COMP-5.
 01 WS-QUEUE OCCURS 16.
    05 WS-Q-FIELD        PIC X(64).
    05 WS-Q-RULES        PIC X(256).
 LINKAGE SECTION.
 01 L-F1                 PIC X ANY LENGTH.
 01 L-R1                 PIC X ANY LENGTH.
 01 L-F2                 PIC X ANY LENGTH.
 01 L-R2                 PIC X ANY LENGTH.
 01 L-F3                 PIC X ANY LENGTH.
 01 L-R3                 PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-F1 OPTIONAL L-R1
     OPTIONAL L-F2 OPTIONAL L-R2 OPTIONAL L-F3 OPTIONAL L-R3.
     MOVE NUMBER-OF-CALL-PARAMETERS TO WS-N
     *> The queued rules survive the reset of the error bag.
     MOVE VAL-RULE-COUNT TO WS-QUEUE-COUNT
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-QUEUE-COUNT
         MOVE VAL-RULE-FIELD(WS-I) TO WS-Q-FIELD(WS-I)
         MOVE VAL-RULE-TEXT(WS-I) TO WS-Q-RULES(WS-I)
     END-PERFORM
     INITIALIZE LB-ERRORS
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-QUEUE-COUNT
         CALL "Larabol::validate-field" USING WS-Q-FIELD(WS-I) WS-Q-RULES(WS-I)
     END-PERFORM
     IF WS-N >= 2 CALL "Larabol::validate-field" USING L-F1 L-R1 END-IF
     IF WS-N >= 4 CALL "Larabol::validate-field" USING L-F2 L-R2 END-IF
     IF WS-N >= 6 CALL "Larabol::validate-field" USING L-F3 L-R3 END-IF
     IF ERR-COUNT > 0
         CALL "Larabol::validation-failed"
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Request::validate".

*> ---------------------------------------------------------------
*> Larabol::validate-field FIELD RULES
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::validate-field".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-errors.cpy".
 COPY "prelude.cpy".
 01 WS-FIELD             PIC X(64).
 01 WS-ATTRIBUTE         PIC X(64).
 01 WS-RULES             PIC X(512).
 01 WS-RULE              PIC X(256).
 01 WS-RULE-NAME         PIC X(32).
 01 WS-RULE-ARG          PIC X(224).
 01 WS-PTR               PIC S9(4) COMP-5.
 01 WS-VALUE             PIC X(4096).
 01 WS-OTHER             PIC X(4096).
 01 WS-OTHER-NAME        PIC X(80).
 01 WS-PRESENT           PIC X.
 01 WS-EMPTY             PIC X.
 01 WS-NUMERIC-FIELD     PIC X.
 01 WS-FLAG              PIC X.
 01 WS-SIZE              PIC S9(18) COMP-5.
 01 WS-LIMIT             PIC S9(18) COMP-5.
 01 WS-NUM               COMP-2.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-AT-COUNT          PIC S9(4) COMP-5.
 01 WS-AT-POS            PIC S9(9) COMP-5.
 01 WS-DOT-FOUND         PIC X.
 01 WS-CH                PIC X.
 01 WS-IN-LIST           PIC X(256).
 01 WS-IN-ITEM           PIC X(256).
 01 WS-IN-PTR            PIC S9(4) COMP-5.
 01 WS-MESSAGE           PIC X(256).
 01 WS-ARG-TEXT          PIC X(32).
 LINKAGE SECTION.
 01 L-FIELD              PIC X ANY LENGTH.
 01 L-RULES              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-FIELD L-RULES.
     MOVE L-FIELD TO WS-FIELD
     MOVE L-RULES TO WS-RULES
     *> "first_name" is shown as "first name", as in Laravel.
     MOVE WS-FIELD TO WS-ATTRIBUTE
     INSPECT WS-ATTRIBUTE REPLACING ALL "_" BY " "
     IF VAL-COUNT < 32
         ADD 1 TO VAL-COUNT
         MOVE WS-FIELD TO VAL-FIELD(VAL-COUNT)
     END-IF
     CALL "Request::input" USING WS-FIELD WS-VALUE
     IF FOUND
         MOVE "Y" TO WS-PRESENT
     ELSE
         MOVE "N" TO WS-PRESENT
     END-IF
     IF WS-VALUE = SPACES
         MOVE "Y" TO WS-EMPTY
     ELSE
         MOVE "N" TO WS-EMPTY
     END-IF
     *> min and max count characters, unless the field is numeric.
     MOVE "N" TO WS-NUMERIC-FIELD
     MOVE 1 TO WS-PTR
     PERFORM UNTIL WS-PTR > 512
         PERFORM NEXT-RULE
         IF WS-RULE-NAME = "numeric" OR WS-RULE-NAME = "integer"
             MOVE "Y" TO WS-NUMERIC-FIELD
         END-IF
     END-PERFORM
     MOVE 1 TO WS-PTR
     PERFORM UNTIL WS-PTR > 512
         PERFORM NEXT-RULE
         IF WS-RULE-NAME NOT = SPACES
             PERFORM APPLY-RULE
         END-IF
     END-PERFORM
     GOBACK.

 NEXT-RULE.
     MOVE SPACES TO WS-RULE WS-RULE-NAME WS-RULE-ARG
     UNSTRING WS-RULES DELIMITED BY "|"
         INTO WS-RULE WITH POINTER WS-PTR
     END-UNSTRING
     IF WS-RULE = SPACES
         MOVE 513 TO WS-PTR
         EXIT PARAGRAPH
     END-IF
     UNSTRING WS-RULE DELIMITED BY ":"
         INTO WS-RULE-NAME WS-RULE-ARG
     END-UNSTRING
     MOVE FUNCTION TRIM(WS-RULE-NAME) TO WS-RULE-NAME
     MOVE FUNCTION TRIM(WS-RULE-ARG) TO WS-RULE-ARG.

 APPLY-RULE.
     *> An empty field only fails "required". The other rules
     *> run only on a value, as Laravel's implicit rules do.
     IF WS-RULE-NAME = "required"
         IF WS-EMPTY = "Y"
             MOVE "The :attribute field is required." TO WS-MESSAGE
             PERFORM ADD-ERROR
         END-IF
         EXIT PARAGRAPH
     END-IF
     IF WS-EMPTY = "Y"
         EXIT PARAGRAPH
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-VALUE) TO WS-LEN
     EVALUATE WS-RULE-NAME
         WHEN "nullable"
         WHEN "string"
         WHEN "sometimes"
             CONTINUE
         WHEN "integer"
             CALL "Larabol::is-integer" USING WS-VALUE WS-FLAG
             IF WS-FLAG NOT = "Y"
                 MOVE "The :attribute field must be an integer." TO WS-MESSAGE
                 PERFORM ADD-ERROR
             END-IF
         WHEN "numeric"
             CALL "Larabol::is-numeric" USING WS-VALUE WS-FLAG
             IF WS-FLAG NOT = "Y"
                 MOVE "The :attribute field must be a number." TO WS-MESSAGE
                 PERFORM ADD-ERROR
             END-IF
         WHEN "boolean"
             IF WS-VALUE NOT = "1" AND WS-VALUE NOT = "0"
                AND WS-VALUE NOT = "true" AND WS-VALUE NOT = "false"
                 MOVE "The :attribute field must be true or false." TO WS-MESSAGE
                 PERFORM ADD-ERROR
             END-IF
         WHEN "alpha_num"
             PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN
                 MOVE WS-VALUE(WS-I:1) TO WS-CH
                 IF NOT ((WS-CH >= "a" AND WS-CH <= "z")
                      OR (WS-CH >= "A" AND WS-CH <= "Z")
                      OR (WS-CH >= "0" AND WS-CH <= "9"))
                     MOVE "The :attribute field must only contain letters and numbers."
                       TO WS-MESSAGE
                     PERFORM ADD-ERROR
                     EXIT PERFORM
                 END-IF
             END-PERFORM
         WHEN "email"
             PERFORM CHECK-EMAIL
         WHEN "min"
             PERFORM MEASURE
             COMPUTE WS-LIMIT = FUNCTION NUMVAL(WS-RULE-ARG)
             IF WS-SIZE < WS-LIMIT
                 IF WS-NUMERIC-FIELD = "Y"
                     MOVE "The :attribute field must be at least :arg." TO WS-MESSAGE
                 ELSE
                     MOVE "The :attribute field must be at least :arg characters."
                       TO WS-MESSAGE
                 END-IF
                 PERFORM ADD-ERROR
             END-IF
         WHEN "max"
             PERFORM MEASURE
             COMPUTE WS-LIMIT = FUNCTION NUMVAL(WS-RULE-ARG)
             IF WS-SIZE > WS-LIMIT
                 IF WS-NUMERIC-FIELD = "Y"
                     MOVE "The :attribute field must not be greater than :arg."
                       TO WS-MESSAGE
                 ELSE
                     MOVE "The :attribute field must not be greater than :arg characters."
                       TO WS-MESSAGE
                 END-IF
                 PERFORM ADD-ERROR
             END-IF
         WHEN "in"
             MOVE "N" TO WS-FLAG
             MOVE WS-RULE-ARG TO WS-IN-LIST
             MOVE 1 TO WS-IN-PTR
             PERFORM UNTIL WS-IN-PTR > 256
                 MOVE SPACES TO WS-IN-ITEM
                 UNSTRING WS-IN-LIST DELIMITED BY ","
                     INTO WS-IN-ITEM WITH POINTER WS-IN-PTR
                 END-UNSTRING
                 IF WS-IN-ITEM = SPACES
                     EXIT PERFORM
                 END-IF
                 IF FUNCTION TRIM(WS-IN-ITEM) = WS-VALUE
                     MOVE "Y" TO WS-FLAG
                 END-IF
             END-PERFORM
             IF WS-FLAG NOT = "Y"
                 MOVE "The selected :attribute is invalid." TO WS-MESSAGE
                 PERFORM ADD-ERROR
             END-IF
         WHEN "confirmed"
             MOVE SPACES TO WS-OTHER-NAME
             STRING FUNCTION TRIM(WS-FIELD) "_confirmation"
                 DELIMITED BY SIZE INTO WS-OTHER-NAME
             CALL "Request::input" USING WS-OTHER-NAME WS-OTHER
             IF WS-OTHER NOT = WS-VALUE
                 MOVE "The :attribute field confirmation does not match." TO WS-MESSAGE
                 PERFORM ADD-ERROR
             END-IF
         WHEN OTHER
             MOVE SPACES TO WS-MESSAGE
             STRING "Larabol does not know the validation rule ["
                    FUNCTION TRIM(WS-RULE-NAME) "]."
                 DELIMITED BY SIZE INTO WS-MESSAGE
             CALL "Log::warning" USING WS-MESSAGE
     END-EVALUATE.

 MEASURE.
     IF WS-NUMERIC-FIELD = "Y"
         CALL "Larabol::is-numeric" USING WS-VALUE WS-FLAG
         IF WS-FLAG = "Y"
             COMPUTE WS-SIZE = FUNCTION NUMVAL(WS-VALUE)
         ELSE
             MOVE 0 TO WS-SIZE
         END-IF
     ELSE
         CALL "Larabol::char-length" USING WS-VALUE WS-LEN WS-SIZE
     END-IF.

 CHECK-EMAIL.
     MOVE 0 TO WS-AT-COUNT WS-AT-POS
     MOVE "N" TO WS-DOT-FOUND
     MOVE "Y" TO WS-FLAG
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN
         MOVE WS-VALUE(WS-I:1) TO WS-CH
         EVALUATE TRUE
             WHEN WS-CH = "@"
                 ADD 1 TO WS-AT-COUNT
                 MOVE WS-I TO WS-AT-POS
             WHEN WS-CH = SPACE OR WS-CH = "," OR WS-CH = "<" OR WS-CH = ">"
                 MOVE "N" TO WS-FLAG
             WHEN WS-CH = "." AND WS-AT-POS > 0 AND WS-I > WS-AT-POS + 1
                  AND WS-I < WS-LEN
                 MOVE "Y" TO WS-DOT-FOUND
         END-EVALUATE
     END-PERFORM
     IF WS-AT-COUNT NOT = 1 OR WS-AT-POS = 1 OR WS-AT-POS = WS-LEN
        OR WS-DOT-FOUND = "N"
         MOVE "N" TO WS-FLAG
     END-IF
     IF WS-FLAG = "N"
         MOVE "The :attribute field must be a valid email address." TO WS-MESSAGE
         PERFORM ADD-ERROR
     END-IF.

 ADD-ERROR.
     IF ERR-COUNT >= 32
         EXIT PARAGRAPH
     END-IF
     MOVE FUNCTION TRIM(WS-RULE-ARG) TO WS-ARG-TEXT
     ADD 1 TO ERR-COUNT
     MOVE WS-FIELD TO ERR-FIELD(ERR-COUNT)
     MOVE SPACES TO ERR-MESSAGE(ERR-COUNT)
     CALL "Larabol::replace-placeholders" USING WS-MESSAGE
          WS-ATTRIBUTE WS-ARG-TEXT ERR-MESSAGE(ERR-COUNT).
 END PROGRAM "Larabol::validate-field".

*> ---------------------------------------------------------------
*> Larabol::replace-placeholders TEMPLATE ATTRIBUTE ARG OUT
*> Fills :attribute and :arg in a message.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::replace-placeholders".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(4) COMP-5.
 01 WS-OUT               PIC X(512).
 01 WS-OUT-LEN           PIC S9(4) COMP-5.
 01 WS-PIECE             PIC X(64).
 01 WS-PIECE-LEN         PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TEMPLATE           PIC X ANY LENGTH.
 01 L-ATTRIBUTE          PIC X ANY LENGTH.
 01 L-ARG                PIC X ANY LENGTH.
 01 L-OUT                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEMPLATE L-ATTRIBUTE L-ARG L-OUT.
     MOVE FUNCTION STORED-CHAR-LENGTH(L-TEMPLATE) TO WS-LEN
     MOVE SPACES TO WS-OUT
     MOVE 0 TO WS-OUT-LEN
     MOVE 1 TO WS-I
     PERFORM UNTIL WS-I > WS-LEN
         EVALUATE TRUE
             WHEN WS-I + 9 <= WS-LEN AND L-TEMPLATE(WS-I:10) = ":attribute"
                 MOVE L-ATTRIBUTE TO WS-PIECE
                 PERFORM PUT-PIECE
                 ADD 10 TO WS-I
             WHEN WS-I + 3 <= WS-LEN AND L-TEMPLATE(WS-I:4) = ":arg"
                 MOVE L-ARG TO WS-PIECE
                 PERFORM PUT-PIECE
                 ADD 4 TO WS-I
             WHEN OTHER
                 ADD 1 TO WS-OUT-LEN
                 MOVE L-TEMPLATE(WS-I:1) TO WS-OUT(WS-OUT-LEN:1)
                 ADD 1 TO WS-I
         END-EVALUATE
     END-PERFORM
     MOVE WS-OUT TO L-OUT
     GOBACK.

 PUT-PIECE.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-PIECE) TO WS-PIECE-LEN
     IF WS-PIECE-LEN > 0
         MOVE WS-PIECE(1:WS-PIECE-LEN) TO WS-OUT(WS-OUT-LEN + 1:WS-PIECE-LEN)
         ADD WS-PIECE-LEN TO WS-OUT-LEN
     END-IF.
 END PROGRAM "Larabol::replace-placeholders".

*> ---------------------------------------------------------------
*> Larabol::char-length TEXT BYTES CHARS
*> Counts UTF-8 characters in the first BYTES bytes of TEXT.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::char-length".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-BYTE              PIC X.
 01 WS-CODE              PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 01 L-BYTES              PIC S9(9) COMP-5.
 01 L-CHARS              PIC S9(18) COMP-5.
 PROCEDURE DIVISION USING L-TEXT L-BYTES L-CHARS.
     MOVE 0 TO L-CHARS
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > L-BYTES
         MOVE L-TEXT(WS-I:1) TO WS-BYTE
         COMPUTE WS-CODE = FUNCTION ORD(WS-BYTE) - 1
         *> Continuation bytes (10xxxxxx) do not start a character.
         IF WS-CODE < 128 OR WS-CODE >= 192
             ADD 1 TO L-CHARS
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::char-length".

*> ---------------------------------------------------------------
*> Larabol::validation-failed
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::validation-failed".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-errors.cpy".
 COPY "lb-request.cpy".
 COPY "lb-response.cpy".
 COPY "prelude.cpy".
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-J                 PIC S9(4) COMP-5.
 01 WS-KEY               PIC X(80).
 01 WS-ALL               PIC X(4096).
 01 WS-ALL-LEN           PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-SEEN              PIC X.
 01 WS-ESC               PIC X(1024).
 01 WS-ESC-LEN           PIC S9(9) COMP-5.
 01 WS-MORE              PIC S9(4) COMP-5.
 01 WS-MORE-TEXT         PIC Z(3)9.
 01 WS-SUMMARY           PIC X(512).
 01 WS-FIELD-COUNT       PIC S9(4) COMP-5.
 PROCEDURE DIVISION.
     IF REQ-WANTS-JSON
         PERFORM JSON-RESPONSE
     ELSE
         PERFORM FLASH-AND-REDIRECT
     END-IF
     SET HALTED TO TRUE
     MOVE 0 TO RETURN-CODE
     GOBACK.

 FLASH-AND-REDIRECT.
     *> _errors.<field> holds the first message for a field.
     *> _errors holds every message, one per line.
     MOVE SPACES TO WS-ALL
     MOVE 0 TO WS-ALL-LEN
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ERR-COUNT
         PERFORM CHECK-SEEN
         IF WS-SEEN = "N"
             MOVE SPACES TO WS-KEY
             STRING "_errors." FUNCTION TRIM(ERR-FIELD(WS-I))
                 DELIMITED BY SIZE INTO WS-KEY
             CALL "Session::flash" USING WS-KEY ERR-MESSAGE(WS-I)
         END-IF
         MOVE FUNCTION STORED-CHAR-LENGTH(ERR-MESSAGE(WS-I)) TO WS-LEN
         IF WS-ALL-LEN + WS-LEN + 1 < 4096
             IF WS-ALL-LEN > 0
                 ADD 1 TO WS-ALL-LEN
                 MOVE X"0A" TO WS-ALL(WS-ALL-LEN:1)
             END-IF
             MOVE ERR-MESSAGE(WS-I)(1:WS-LEN) TO WS-ALL(WS-ALL-LEN + 1:WS-LEN)
             ADD WS-LEN TO WS-ALL-LEN
         END-IF
     END-PERFORM
     CALL "Session::flash" USING "_errors" WS-ALL
     *> Old input, minus the token, the method, and passwords.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-INPUT-COUNT
         IF REQ-INPUT-NAME(WS-I) NOT = "_token"
            AND REQ-INPUT-NAME(WS-I) NOT = "_method"
            AND REQ-INPUT-NAME(WS-I)(1:8) NOT = "password"
             MOVE SPACES TO WS-KEY
             STRING "_old." FUNCTION TRIM(REQ-INPUT-NAME(WS-I))
                 DELIMITED BY SIZE INTO WS-KEY
             CALL "Session::flash" USING WS-KEY REQ-INPUT-VALUE(WS-I)
         END-IF
     END-PERFORM
     CALL "Redirect::back".

 CHECK-SEEN.
     MOVE "N" TO WS-SEEN
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J >= WS-I
         IF ERR-FIELD(WS-J) = ERR-FIELD(WS-I)
             MOVE "Y" TO WS-SEEN
         END-IF
     END-PERFORM.

 JSON-RESPONSE.
     *> {"message":"... (and 1 more error)","errors":{"f":["..."]}}
     MOVE 0 TO RES-BODY-LEN
     MOVE 422 TO RES-STATUS
     CALL "Response::header" USING "Content-Type" "application/json"
     COMPUTE WS-MORE = ERR-COUNT - 1
     MOVE WS-MORE TO WS-MORE-TEXT
     MOVE SPACES TO WS-SUMMARY
     EVALUATE TRUE
         WHEN WS-MORE = 0
             MOVE ERR-MESSAGE(1) TO WS-SUMMARY
         WHEN WS-MORE = 1
             STRING FUNCTION TRIM(ERR-MESSAGE(1)) " (and 1 more error)"
                 DELIMITED BY SIZE INTO WS-SUMMARY
         WHEN OTHER
             STRING FUNCTION TRIM(ERR-MESSAGE(1)) " (and "
                    FUNCTION TRIM(WS-MORE-TEXT) " more errors)"
                 DELIMITED BY SIZE INTO WS-SUMMARY
     END-EVALUATE
     CALL "Larabol::response-append" USING '{"message":"'
     PERFORM APPEND-ESCAPED-SUMMARY
     CALL "Larabol::response-append" USING '","errors":{'
     MOVE 0 TO WS-FIELD-COUNT
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > ERR-COUNT
         PERFORM CHECK-SEEN
         IF WS-SEEN = "N"
             IF WS-FIELD-COUNT > 0
                 CALL "Larabol::response-append" USING ","
             END-IF
             ADD 1 TO WS-FIELD-COUNT
             CALL "Larabol::response-append" USING '"'
             MOVE FUNCTION STORED-CHAR-LENGTH(ERR-FIELD(WS-I)) TO WS-LEN
             CALL "Larabol::escape-json" USING ERR-FIELD(WS-I) WS-LEN
                  WS-ESC WS-ESC-LEN
             CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
             CALL "Larabol::response-append" USING '":['
             PERFORM VARYING WS-J FROM WS-I BY 1 UNTIL WS-J > ERR-COUNT
                 IF ERR-FIELD(WS-J) = ERR-FIELD(WS-I)
                     IF WS-J > WS-I
                         CALL "Larabol::response-append" USING ","
                     END-IF
                     CALL "Larabol::response-append" USING '"'
                     MOVE FUNCTION STORED-CHAR-LENGTH(ERR-MESSAGE(WS-J)) TO WS-LEN
                     CALL "Larabol::escape-json" USING ERR-MESSAGE(WS-J) WS-LEN
                          WS-ESC WS-ESC-LEN
                     CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
                     CALL "Larabol::response-append" USING '"'
                 END-IF
             END-PERFORM
             CALL "Larabol::response-append" USING "]"
         END-IF
     END-PERFORM
     CALL "Larabol::response-append" USING "}}"
     SET RES-IS-SET TO TRUE.

 APPEND-ESCAPED-SUMMARY.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-SUMMARY) TO WS-LEN
     CALL "Larabol::escape-json" USING WS-SUMMARY WS-LEN WS-ESC WS-ESC-LEN
     IF WS-ESC-LEN > 0
         CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
     END-IF.
 END PROGRAM "Larabol::validation-failed".

*> ---------------------------------------------------------------
*> Request::validated NAME VALUE
*> Gives the input only when NAME was in the validated rules.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Request::validated".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-errors.cpy".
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
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > VAL-COUNT
         IF VAL-FIELD(WS-I) = WS-NAME
             CALL "Request::input" USING WS-NAME L-VALUE
             GOBACK
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Request::validated".
