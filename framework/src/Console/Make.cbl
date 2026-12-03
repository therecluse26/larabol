*> ===============================================================
*> Larabol generators: ./artisan make:*
*>
*>   make:controller NAME [--resource] [--api]
*>   make:model NAME [-m]
*>   make:migration NAME
*>   make:middleware NAME
*>   make:test NAME [--unit]
*>   make:seeder NAME
*>
*> Each generator writes a COBOL source file from a stub. Run make
*> after it, so the new program is compiled into ./artisan.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::make".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-dirlist.cpy".
 01 WS-KIND              PIC X(16).
 01 WS-NAME              PIC X(64).
 01 WS-NAME-LEN          PIC S9(9) COMP-5.
 01 WS-FLAGS             PIC X(128).
 01 WS-HITS              PIC S9(9) COMP-5.
 01 WS-LABEL             PIC X(16).
 01 WS-DIR               PIC X(64).
 01 WS-PATH              PIC X(256).
 01 WS-EXISTS            PIC X.
 01 WS-TABLE             PIC X(64).
 01 WS-SNAKE             PIC X(64).
 01 WS-BASE              PIC X(64).
 01 WS-STUB              PIC X(200).
 01 WS-LINE              PIC X(300).
 01 WS-LINE-2            PIC X(300).
 01 WS-MESSAGE           PIC X(512).
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-BAD               PIC X.
 01 WS-NOW               PIC X(21).
 01 WS-STAMP             PIC X(17).
 01 WS-MIGRATION         PIC X(64).
 01 WS-MODE              PIC X(8).
 01 WS-END               PIC S9(9) COMP-5.
 01 WS-START             PIC S9(9) COMP-5.
 01 WS-OTHER-PATH        PIC X(256).
 01 WS-OTHER-PROGRAM     PIC X(31).
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-KIND               PIC X ANY LENGTH.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-FLAGS              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KIND L-NAME L-FLAGS.
     MOVE L-KIND TO WS-KIND
     MOVE FUNCTION TRIM(L-NAME) TO WS-NAME
     MOVE L-FLAGS TO WS-FLAGS
     MOVE 0 TO WS-RC
     PERFORM CHECK-NAME
     IF WS-RC NOT = 0
         MOVE WS-RC TO RETURN-CODE
         GOBACK
     END-IF
     EVALUATE WS-KIND
         WHEN "controller"
             MOVE "Controller" TO WS-LABEL
             MOVE "app/Http/Controllers" TO WS-DIR
             PERFORM MAKE-PATH
             IF WS-RC = 0
                 PERFORM WRITE-CONTROLLER
             END-IF
         WHEN "model"
             MOVE "Model" TO WS-LABEL
             MOVE "app/Models" TO WS-DIR
             PERFORM MAKE-PATH
             IF WS-RC = 0
                 PERFORM WRITE-MODEL
                 MOVE "migration" TO WS-STUB
                 PERFORM HAS-FLAG
                 IF WS-HITS > 0
                     CALL "Str::snake" USING WS-NAME WS-SNAKE
                     CALL "Str::plural" USING WS-SNAKE WS-TABLE
                     MOVE SPACES TO WS-NAME
                     STRING "create_" FUNCTION TRIM(WS-TABLE) "_table"
                         DELIMITED BY SIZE INTO WS-NAME
                     MOVE FUNCTION STORED-CHAR-LENGTH(WS-NAME) TO WS-NAME-LEN
                     PERFORM MAKE-MIGRATION
                 END-IF
             END-IF
         WHEN "migration"
             PERFORM MAKE-MIGRATION
         WHEN "middleware"
             MOVE "Middleware" TO WS-LABEL
             MOVE "app/Http/Middleware" TO WS-DIR
             PERFORM MAKE-PATH
             IF WS-RC = 0
                 PERFORM WRITE-MIDDLEWARE
             END-IF
         WHEN "test"
             MOVE "Test" TO WS-LABEL
             MOVE "unit" TO WS-STUB
             PERFORM HAS-FLAG
             IF WS-HITS > 0
                 MOVE "tests/Unit" TO WS-DIR
             ELSE
                 MOVE "tests/Feature" TO WS-DIR
             END-IF
             PERFORM MAKE-PATH
             IF WS-RC = 0
                 PERFORM WRITE-TEST
             END-IF
         WHEN "seeder"
             MOVE "Seeder" TO WS-LABEL
             MOVE "database/seeders" TO WS-DIR
             PERFORM MAKE-PATH
             IF WS-RC = 0
                 PERFORM WRITE-SEEDER
             END-IF
     END-EVALUATE
     IF WS-RC = 0
         DISPLAY "  Run make to compile it into ./artisan."
         DISPLAY " "
     END-IF
     MOVE WS-RC TO RETURN-CODE
     GOBACK.

 *> A COBOL program name: letters, digits, and underscores, 31 at most.
 CHECK-NAME.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-NAME) TO WS-NAME-LEN
     MOVE "N" TO WS-BAD
     IF WS-NAME-LEN = 0 OR WS-NAME-LEN > 31
         MOVE "Y" TO WS-BAD
     ELSE
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NAME-LEN
             MOVE WS-NAME(WS-I:1) TO WS-C
             IF NOT (WS-C IS ALPHABETIC OR WS-C IS NUMERIC OR WS-C = "_")
                OR WS-C = SPACE
                 MOVE "Y" TO WS-BAD
             END-IF
         END-PERFORM
         IF WS-NAME(1:1) IS NUMERIC
             MOVE "Y" TO WS-BAD
         END-IF
     END-IF
     IF WS-BAD = "Y"
         MOVE SPACES TO WS-MESSAGE
         STRING "The name [" FUNCTION TRIM(WS-NAME) "] is not a COBOL "
                "program name. Use 1 to 31 letters, digits, or underscores."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO WS-RC
     END-IF.

 HAS-FLAG.
     MOVE 0 TO WS-HITS
     MOVE SPACES TO WS-LINE
     STRING "," FUNCTION TRIM(WS-STUB) "," DELIMITED BY SIZE INTO WS-LINE
     INSPECT WS-FLAGS TALLYING WS-HITS
         FOR ALL WS-LINE(1:FUNCTION STORED-CHAR-LENGTH(WS-LINE)).

 MAKE-PATH.
     MOVE SPACES TO WS-PATH
     STRING FUNCTION TRIM(WS-DIR) "/" WS-NAME(1:WS-NAME-LEN) ".cbl"
         DELIMITED BY SIZE INTO WS-PATH
     CALL "Larabol::file-exists" USING WS-PATH WS-EXISTS
     IF WS-EXISTS = "Y"
         MOVE SPACES TO WS-MESSAGE
         STRING FUNCTION TRIM(WS-LABEL) " already exists."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO WS-RC
         EXIT PARAGRAPH
     END-IF
     CALL "Larabol::mkdir-p" USING WS-DIR
     CALL "Larabol::text-writer" USING "open" WS-PATH
     IF RETURN-CODE NOT = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Cannot write [" FUNCTION TRIM(WS-PATH) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO WS-RC
     END-IF.

 DONE-MESSAGE.
     CALL "Larabol::text-writer" USING "close"
     MOVE SPACES TO WS-MESSAGE
     STRING FUNCTION TRIM(WS-LABEL) " [" FUNCTION TRIM(WS-PATH)
            "] created successfully."
         DELIMITED BY SIZE INTO WS-MESSAGE
     CALL "Console::info" USING WS-MESSAGE.

 *> Writes WS-STUB with {{class}} and {{table}} filled in.
 EMIT.
     CALL "Str::replace" USING "{{class}}" WS-NAME WS-STUB WS-LINE
     CALL "Str::replace" USING "{{table}}" WS-TABLE WS-LINE WS-LINE-2
     CALL "Larabol::text-writer" USING "line" WS-LINE-2.

 MAKE-MIGRATION.
     MOVE "Migration" TO WS-LABEL
     MOVE "database/migrations" TO WS-DIR
     *> Two migrations cannot share a program name.
     MOVE 0 TO DL-COUNT
     CALL "Larabol::list-dir" USING WS-DIR ".cbl" DIR-LIST
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > DL-COUNT
         MOVE SPACES TO WS-OTHER-PATH
         STRING FUNCTION TRIM(WS-DIR) "/" FUNCTION TRIM(DL-NAME(WS-I))
             DELIMITED BY SIZE INTO WS-OTHER-PATH
         CALL "Larabol::program-id-of" USING WS-OTHER-PATH WS-OTHER-PROGRAM
         IF WS-OTHER-PROGRAM = WS-NAME
             MOVE SPACES TO WS-MESSAGE
             STRING "A migration [" FUNCTION TRIM(WS-NAME) "] already exists in "
                    FUNCTION TRIM(WS-OTHER-PATH) "."
                 DELIMITED BY SIZE INTO WS-MESSAGE
             CALL "Console::error" USING WS-MESSAGE
             MOVE 1 TO WS-RC
             EXIT PARAGRAPH
         END-IF
     END-PERFORM
     PERFORM GUESS-TABLE
     *> Laravel names migration files by local time.
     MOVE FUNCTION CURRENT-DATE TO WS-NOW
     MOVE SPACES TO WS-STAMP WS-PATH
     STRING WS-NOW(1:4) "_" WS-NOW(5:2) "_" WS-NOW(7:2) "_"
            WS-NOW(9:6)
         DELIMITED BY SIZE INTO WS-STAMP
     STRING FUNCTION TRIM(WS-DIR) "/" WS-STAMP "_" WS-NAME(1:WS-NAME-LEN) ".cbl"
         DELIMITED BY SIZE INTO WS-PATH
     MOVE SPACES TO WS-MIGRATION
     STRING WS-STAMP "_" WS-NAME(1:WS-NAME-LEN) DELIMITED BY SIZE
         INTO WS-MIGRATION
     CALL "Larabol::mkdir-p" USING WS-DIR
     CALL "Larabol::text-writer" USING "open" WS-PATH
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE SPACES TO WS-STUB
     STRING "*> Migration " FUNCTION TRIM(WS-MIGRATION) DELIMITED BY SIZE
         INTO WS-STUB
     PERFORM EMIT
     MOVE "*>" TO WS-STUB
     PERFORM EMIT
     MOVE "*> ./artisan migrate calls this program with ""up""." TO WS-STUB
     PERFORM EMIT
     MOVE "*> ./artisan migrate:rollback calls it with ""down""." TO WS-STUB
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " DATA DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE " LINKAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE " 01 L-DIRECTION          PIC X ANY LENGTH." TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION USING L-DIRECTION." TO WS-STUB
     PERFORM EMIT
     MOVE '     IF L-DIRECTION = "up"' TO WS-STUB
     PERFORM EMIT
     EVALUATE WS-MODE
         WHEN "create"
             MOVE '         CALL "Schema::create" USING "{{table}}"' TO WS-STUB
             PERFORM EMIT
             MOVE '             CALL "$table->id"' TO WS-STUB
             PERFORM EMIT
             MOVE '             CALL "$table->timestamps"' TO WS-STUB
             PERFORM EMIT
             MOVE '         CALL "Schema::end-create"' TO WS-STUB
             PERFORM EMIT
             MOVE "     ELSE" TO WS-STUB
             PERFORM EMIT
             MOVE '         CALL "Schema::dropIfExists" USING "{{table}}"' TO WS-STUB
             PERFORM EMIT
         WHEN "table"
             MOVE '         CALL "Schema::table" USING "{{table}}"' TO WS-STUB
             PERFORM EMIT
             MOVE '             *> CALL "$table->string" USING "column"' TO WS-STUB
             PERFORM EMIT
             MOVE '         CALL "Schema::end-table"' TO WS-STUB
             PERFORM EMIT
             MOVE "     ELSE" TO WS-STUB
             PERFORM EMIT
             MOVE "         *> Larabol cannot drop a column. migrate:fresh can." TO WS-STUB
             PERFORM EMIT
             MOVE "         CONTINUE" TO WS-STUB
             PERFORM EMIT
         WHEN OTHER
             MOVE "         CONTINUE" TO WS-STUB
             PERFORM EMIT
             MOVE "     ELSE" TO WS-STUB
             PERFORM EMIT
             MOVE "         CONTINUE" TO WS-STUB
             PERFORM EMIT
     END-EVALUATE
     MOVE "     END-IF" TO WS-STUB
     PERFORM EMIT
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.

 *> create_posts_table -> create posts. add_x_to_posts_table -> table posts.
 GUESS-TABLE.
     MOVE SPACES TO WS-MODE WS-TABLE
     IF WS-NAME-LEN <= 6
         EXIT PARAGRAPH
     END-IF
     IF WS-NAME(WS-NAME-LEN - 5:6) NOT = "_table"
         EXIT PARAGRAPH
     END-IF
     COMPUTE WS-END = WS-NAME-LEN - 6
     IF WS-NAME(1:7) = "create_" AND WS-END > 7
         MOVE "create" TO WS-MODE
         MOVE WS-NAME(8:WS-END - 7) TO WS-TABLE
         EXIT PARAGRAPH
     END-IF
     MOVE 0 TO WS-START
     PERFORM VARYING WS-I FROM WS-END BY -1 UNTIL WS-I < 2
         IF WS-NAME(WS-I:4) = "_to_" OR WS-NAME(WS-I:4) = "_in_"
             COMPUTE WS-START = WS-I + 4
             EXIT PERFORM
         END-IF
         IF WS-I + 5 <= WS-NAME-LEN
             IF WS-NAME(WS-I:6) = "_from_"
                 COMPUTE WS-START = WS-I + 6
                 EXIT PERFORM
             END-IF
         END-IF
     END-PERFORM
     IF WS-START > 0 AND WS-START <= WS-END
         MOVE "table" TO WS-MODE
         MOVE WS-NAME(WS-START:WS-END - WS-START + 1) TO WS-TABLE
     END-IF.

 WRITE-CONTROLLER.
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE "*> {{class}}" TO WS-STUB
     PERFORM EMIT
     MOVE "*>" TO WS-STUB
     PERFORM EMIT
     *> PhotoController gets the path "/photos" in the example.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-NAME) TO WS-END
     MOVE SPACES TO WS-BASE WS-SNAKE WS-TABLE
     IF WS-END > 10 AND WS-NAME(WS-END - 9:10) = "Controller"
         MOVE WS-NAME(1:WS-END - 10) TO WS-BASE
     ELSE
         MOVE WS-NAME TO WS-BASE
     END-IF
     CALL "Str::snake" USING WS-BASE WS-SNAKE
     CALL "Str::plural" USING WS-SNAKE WS-TABLE
     MOVE "resource" TO WS-STUB
     PERFORM HAS-FLAG
     MOVE WS-HITS TO WS-I
     MOVE "api" TO WS-STUB
     PERFORM HAS-FLAG
     EVALUATE TRUE
         WHEN WS-HITS > 0
             MOVE "*> Point a route at it in routes/api.cbl:" TO WS-STUB
             PERFORM EMIT
             MOVE '*>   CALL "Route::apiResource" USING "/{{table}}" "{{class}}"'
                 TO WS-STUB
         WHEN WS-I > 0
             MOVE "*> Point a route at it in routes/web.cbl:" TO WS-STUB
             PERFORM EMIT
             MOVE '*>   CALL "Route::resource" USING "/{{table}}" "{{class}}"'
                 TO WS-STUB
         WHEN OTHER
             *> A plain controller is not a resource: "/health".
             MOVE WS-SNAKE TO WS-TABLE
             MOVE "*> Point a route at an action in routes/web.cbl:" TO WS-STUB
             PERFORM EMIT
             MOVE '*>   CALL "Route::get" USING "/{{table}}" "{{class}}@index"'
                 TO WS-STUB
     END-EVALUATE
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " DATA DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE " WORKING-STORAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE ' COPY "prelude.cpy".' TO WS-STUB
     PERFORM EMIT
     MOVE " LINKAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE " 01 L-ACTION             PIC X ANY LENGTH." TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION USING L-ACTION." TO WS-STUB
     PERFORM EMIT
     MOVE "     EVALUATE L-ACTION" TO WS-STUB
     PERFORM EMIT
     IF WS-I > 0 OR WS-HITS > 0
         MOVE "index" TO WS-LINE-2
         PERFORM EMIT-WHEN
         IF WS-HITS = 0
             MOVE "create" TO WS-LINE-2
             PERFORM EMIT-WHEN
         END-IF
         MOVE "store" TO WS-LINE-2
         PERFORM EMIT-WHEN
         MOVE "show" TO WS-LINE-2
         PERFORM EMIT-WHEN
         IF WS-HITS = 0
             MOVE "edit" TO WS-LINE-2
             PERFORM EMIT-WHEN
         END-IF
         MOVE "update" TO WS-LINE-2
         PERFORM EMIT-WHEN
         MOVE "destroy" TO WS-LINE-2
         PERFORM EMIT-WHEN
     ELSE
         MOVE "index" TO WS-LINE-2
         PERFORM EMIT-WHEN
     END-IF
     MOVE "         WHEN OTHER" TO WS-STUB
     PERFORM EMIT
     MOVE '             CALL "App::abort" USING "404"' TO WS-STUB
     PERFORM EMIT
     MOVE "     END-EVALUATE" TO WS-STUB
     PERFORM EMIT
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     IF WS-I > 0 OR WS-HITS > 0
         MOVE "index" TO WS-LINE-2
         MOVE "Display a listing of the resource." TO WS-MESSAGE
         PERFORM EMIT-ACTION
         IF WS-HITS = 0
             MOVE "create" TO WS-LINE-2
             MOVE "Show the form for creating a new resource." TO WS-MESSAGE
             PERFORM EMIT-ACTION
         END-IF
         MOVE "store" TO WS-LINE-2
         MOVE "Store a newly created resource in storage." TO WS-MESSAGE
         PERFORM EMIT-ACTION
         MOVE "show" TO WS-LINE-2
         MOVE "Display the specified resource." TO WS-MESSAGE
         PERFORM EMIT-ACTION
         IF WS-HITS = 0
             MOVE "edit" TO WS-LINE-2
             MOVE "Show the form for editing the specified resource." TO WS-MESSAGE
             PERFORM EMIT-ACTION
         END-IF
         MOVE "update" TO WS-LINE-2
         MOVE "Update the specified resource in storage." TO WS-MESSAGE
         PERFORM EMIT-ACTION
         MOVE "destroy" TO WS-LINE-2
         MOVE "Remove the specified resource from storage." TO WS-MESSAGE
         PERFORM EMIT-ACTION
     ELSE
         MOVE "index" TO WS-LINE-2
         MOVE "Handle the request." TO WS-MESSAGE
         PERFORM EMIT-ACTION
     END-IF
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.

 *> WS-LINE-2 holds the action name.
 EMIT-WHEN.
     MOVE SPACES TO WS-STUB
     STRING '         WHEN "' FUNCTION TRIM(WS-LINE-2) '"'
         DELIMITED BY SIZE INTO WS-STUB
     PERFORM EMIT-KEEP
     MOVE SPACES TO WS-STUB
     STRING "             PERFORM " FUNCTION UPPER-CASE(FUNCTION TRIM(WS-LINE-2))
            "-ACTION"
         DELIMITED BY SIZE INTO WS-STUB
     PERFORM EMIT-KEEP.

 *> WS-LINE-2 holds the action name, WS-MESSAGE the comment.
 EMIT-ACTION.
     MOVE " " TO WS-STUB
     PERFORM EMIT-KEEP
     MOVE SPACES TO WS-STUB
     STRING " " FUNCTION UPPER-CASE(FUNCTION TRIM(WS-LINE-2)) "-ACTION."
         DELIMITED BY SIZE INTO WS-STUB
     PERFORM EMIT-KEEP
     MOVE SPACES TO WS-STUB
     STRING "     *> " FUNCTION TRIM(WS-MESSAGE)
         DELIMITED BY SIZE INTO WS-STUB
     PERFORM EMIT-KEEP
     MOVE SPACES TO WS-STUB
     STRING '     CALL "Response::make" USING "{{class}}@'
            FUNCTION TRIM(WS-LINE-2) '".'
         DELIMITED BY SIZE INTO WS-STUB
     PERFORM EMIT-KEEP.

 *> Like EMIT, but WS-LINE-2 survives.
 EMIT-KEEP.
     CALL "Str::replace" USING "{{class}}" WS-NAME WS-STUB WS-LINE
     CALL "Larabol::text-writer" USING "line" WS-LINE.

 WRITE-MODEL.
     CALL "Str::snake" USING WS-NAME WS-SNAKE
     CALL "Str::plural" USING WS-SNAKE WS-TABLE
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE "*> The {{class}} model. Eloquent calls this program to read the" TO WS-STUB
     PERFORM EMIT
     MOVE "*> model's settings. Larabol fills in the defaults first." TO WS-STUB
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " DATA DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE " LINKAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE ' COPY "model.cpy".' TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION USING MODEL-DEFINITION." TO WS-STUB
     PERFORM EMIT
     MOVE "     *> protected $table = '{{table}}';    (the default)" TO WS-STUB
     PERFORM EMIT
     MOVE '     MOVE "{{table}}" TO MODEL-TABLE' TO WS-STUB
     PERFORM EMIT
     MOVE "     *> protected $fillable = [...];  Blank means every column." TO WS-STUB
     PERFORM EMIT
     MOVE "     MOVE SPACES TO MODEL-FILLABLE" TO WS-STUB
     PERFORM EMIT
     MOVE "     *> protected $hidden = [...];" TO WS-STUB
     PERFORM EMIT
     MOVE "     MOVE SPACES TO MODEL-HIDDEN" TO WS-STUB
     PERFORM EMIT
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.

 WRITE-MIDDLEWARE.
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE "*> {{class}} middleware." TO WS-STUB
     PERFORM EMIT
     MOVE "*>" TO WS-STUB
     PERFORM EMIT
     MOVE "*> COBOL has no closures, so there is no $next. Larabol calls" TO WS-STUB
     PERFORM EMIT
     MOVE '*> this program with "before" and again with "after".' TO WS-STUB
     PERFORM EMIT
     MOVE "*> Add it in bootstrap/app.cbl:" TO WS-STUB
     PERFORM EMIT
     MOVE '*>   CALL "Application::withMiddleware" USING "web" "{{class}}"' TO WS-STUB
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " DATA DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE " WORKING-STORAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE ' COPY "prelude.cpy".' TO WS-STUB
     PERFORM EMIT
     MOVE " LINKAGE SECTION." TO WS-STUB
     PERFORM EMIT
     MOVE " 01 L-PHASE              PIC X ANY LENGTH." TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION USING L-PHASE." TO WS-STUB
     PERFORM EMIT
     MOVE '     IF L-PHASE = "before"' TO WS-STUB
     PERFORM EMIT
     MOVE '         *> Before the controller. CALL "App::abort" to stop here.' TO WS-STUB
     PERFORM EMIT
     MOVE "         CONTINUE" TO WS-STUB
     PERFORM EMIT
     MOVE "     ELSE" TO WS-STUB
     PERFORM EMIT
     MOVE "         *> After the controller. Change the response here." TO WS-STUB
     PERFORM EMIT
     MOVE "         CONTINUE" TO WS-STUB
     PERFORM EMIT
     MOVE "     END-IF" TO WS-STUB
     PERFORM EMIT
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.

 WRITE-TEST.
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE "*> {{class}}" TO WS-STUB
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION." TO WS-STUB
     PERFORM EMIT
     IF WS-DIR = "tests/Unit"
         MOVE '     CALL "Test::test" USING "that true is true"' TO WS-STUB
         PERFORM EMIT
         MOVE '         CALL "Assert::equals" USING "true" "true"' TO WS-STUB
         PERFORM EMIT
     ELSE
         MOVE '     CALL "Test::it" USING "returns a successful response"' TO WS-STUB
         PERFORM EMIT
         MOVE '         CALL "Test::get" USING "/"' TO WS-STUB
         PERFORM EMIT
         MOVE '         CALL "Assert::ok"' TO WS-STUB
         PERFORM EMIT
     END-IF
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.

 WRITE-SEEDER.
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE "*> {{class}}    ./artisan db:seed --class={{class}}" TO WS-STUB
     PERFORM EMIT
     MOVE "*> ===============================================================" TO WS-STUB
     PERFORM EMIT
     MOVE " IDENTIFICATION DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE ' PROGRAM-ID. "{{class}}".' TO WS-STUB
     PERFORM EMIT
     MOVE " PROCEDURE DIVISION." TO WS-STUB
     PERFORM EMIT
     MOVE '     *> CALL "Model::make" USING "Post" "post"' TO WS-STUB
     PERFORM EMIT
     MOVE '     *> CALL "Model::set" USING "post" "title" "Hello, COBOL"' TO WS-STUB
     PERFORM EMIT
     MOVE '     *> CALL "Model::save" USING "post"' TO WS-STUB
     PERFORM EMIT
     MOVE "     GOBACK." TO WS-STUB
     PERFORM EMIT
     MOVE ' END PROGRAM "{{class}}".' TO WS-STUB
     PERFORM EMIT
     PERFORM DONE-MESSAGE.
 END PROGRAM "Larabol::make".
