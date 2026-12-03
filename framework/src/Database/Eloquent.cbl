*> ===============================================================
*> Larabol Eloquent.
*>
*> PHP keeps models in variables. COBOL has no objects, so Larabol
*> keeps them in named slots. A slot name is the variable name that
*> your Blade views see.
*>
*>   $entries = Entry::latest()->get();
*>       CALL "Model::query" USING "Entry"
*>       CALL "Query::latest"
*>       CALL "Query::get" USING "entries"
*>
*>   $entry = Entry::findOrFail($id);
*>       CALL "Model::findOrFail" USING "Entry" WS-ID "entry"
*>       IF HALTED GOBACK END-IF
*>
*>   Entry::create($request->validated());
*>       CALL "Model::create" USING "Entry" "entry"
*>
*> A model is a program that fills in MODEL-DEFINITION (model.cpy).
*> Numbers go in as text, so a literal "10" or a PIC 9(n) field
*> both work. Counts come back in your PIC 9(n) field.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::slot-index NAME INDEX    INDEX is 0 when there is none.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::slot-index".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 01 WS-NAME              PIC X(32).
 01 WS-I                 PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-INDEX              PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-NAME L-INDEX.
     MOVE 0 TO L-INDEX
     MOVE FUNCTION TRIM(L-NAME) TO WS-NAME
     IF WS-NAME(1:1) = "$"
         MOVE WS-NAME(2:31) TO WS-NAME
     END-IF
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > MS-COUNT
         IF MS-NAME(WS-I) = WS-NAME AND WS-NAME NOT = SPACES
             MOVE WS-I TO L-INDEX
             EXIT PERFORM
         END-IF
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::slot-index".

*> ---------------------------------------------------------------
*> Larabol::slot-claim NAME MODEL TABLE KIND INDEX
*> Finds or makes the slot NAME and empties it.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::slot-claim".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-TABLE              PIC X ANY LENGTH.
 01 L-KIND               PIC X ANY LENGTH.
 01 L-INDEX              PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-NAME L-MODEL L-TABLE L-KIND L-INDEX.
     CALL "Larabol::slot-index" USING L-NAME L-INDEX
     IF L-INDEX = 0
         IF MS-COUNT >= 8
             CALL "App::abort" USING "500"
                 "Larabol has 8 model slots per request. Reuse a slot name."
             GOBACK
         END-IF
         ADD 1 TO MS-COUNT
         MOVE MS-COUNT TO L-INDEX
         MOVE FUNCTION TRIM(L-NAME) TO MS-NAME(L-INDEX)
     END-IF
     MOVE L-MODEL TO MS-MODEL(L-INDEX)
     MOVE L-TABLE TO MS-TABLE(L-INDEX)
     MOVE L-KIND TO MS-KIND(L-INDEX)
     MOVE "N" TO MS-EXISTS-FLAG(L-INDEX)
     MOVE 0 TO MS-ROW-COUNT(L-INDEX)
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::slot-claim".

*> ---------------------------------------------------------------
*> Larabol::model-def MODEL DEFINITION
*> Fills in the defaults, then lets the model program change them.
*> RETURN-CODE 1: the model program is not in artisan.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::model-def".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-PROGRAM           PIC X(31).
 01 WS-SNAKE             PIC X(64).
 01 WS-RC                PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 COPY "model.cpy".
 PROCEDURE DIVISION USING L-MODEL MODEL-DEFINITION.
     *> Laravel's default table name: Entry -> entries.
     MOVE SPACES TO WS-SNAKE MODEL-TABLE MODEL-FILLABLE MODEL-HIDDEN
     CALL "Str::snake" USING L-MODEL WS-SNAKE
     CALL "Str::plural" USING WS-SNAKE MODEL-TABLE
     MOVE "Y" TO MODEL-TIMESTAMPS-FLAG
     MOVE L-MODEL TO WS-PROGRAM
     MOVE 0 TO WS-RC
     CALL WS-PROGRAM USING MODEL-DEFINITION
         ON EXCEPTION
             MOVE 1 TO WS-RC
     END-CALL
     MOVE WS-RC TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::model-def".

*> ---------------------------------------------------------------
*> Larabol::put-number NUMBER FIELD
*> Writes NUMBER into the caller's PIC 9(n) field.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::put-number".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-DIGITS            PIC 9(18).
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-NUMBER             PIC S9(18) COMP-5.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NUMBER L-FIELD.
     MOVE L-NUMBER TO WS-DIGITS
     MOVE FUNCTION LENGTH(L-FIELD) TO WS-LEN
     IF WS-LEN >= 18
         MOVE ALL "0" TO L-FIELD
         MOVE WS-DIGITS TO L-FIELD(WS-LEN - 17:18)
     ELSE
         MOVE WS-DIGITS(18 - WS-LEN + 1:WS-LEN) TO L-FIELD
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::put-number".

*> ---------------------------------------------------------------
*> Larabol::db-failed    Turns a storage error into a 500.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::db-failed".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 PROCEDURE DIVISION.
     CALL "App::abort" USING "500" DB-MESSAGE
     GOBACK.
 END PROGRAM "Larabol::db-failed".

*> ===============================================================
*> Attributes.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::attr SLOT ROW ATTRIBUTE VALUE
*> Sets FOUND when the column exists. NULL gives spaces.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::attr".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-NULL              PIC X.
 LINKAGE SECTION.
 01 L-SLOT               PIC S9(9) COMP-5.
 01 L-ROW                PIC S9(9) COMP-5.
 01 L-ATTR               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-ROW L-ATTR L-VALUE.
     MOVE SPACES TO L-VALUE
     SET NOT-FOUND TO TRUE
     IF L-SLOT < 1 OR L-SLOT > MS-COUNT
        OR L-ROW < 1 OR L-ROW > MS-ROW-COUNT(L-SLOT)
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING MS-TABLE(L-SLOT) WS-T
     IF WS-T = 0
         GOBACK
     END-IF
     CALL "Larabol::schema-col" USING WS-T L-ATTR WS-C
     IF WS-C = 0
         GOBACK
     END-IF
     CALL "Larabol::decode-col" USING WS-T WS-C MS-ROW-ID(L-SLOT, L-ROW)
          MS-ROW-DATA(L-SLOT, L-ROW) L-VALUE WS-LEN WS-NULL
     SET FOUND TO TRUE
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::attr".

*> ---------------------------------------------------------------
*> Larabol::set-attr SLOT ROW ATTRIBUTE VALUE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::set-attr".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "lb-schema.cpy".
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-SLOT               PIC S9(9) COMP-5.
 01 L-ROW                PIC S9(9) COMP-5.
 01 L-ATTR               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-ROW L-ATTR L-VALUE.
     MOVE 1 TO RETURN-CODE
     IF L-SLOT < 1 OR L-SLOT > MS-COUNT
        OR L-ROW < 1 OR L-ROW > MS-ROW-COUNT(L-SLOT)
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING MS-TABLE(L-SLOT) WS-T
     MOVE 0 TO WS-C
     IF WS-T > 0
         CALL "Larabol::schema-col" USING WS-T L-ATTR WS-C
     END-IF
     IF WS-C = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Model::set: column [" FUNCTION TRIM(L-ATTR) "] is not in ["
                FUNCTION TRIM(MS-TABLE(L-SLOT)) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Log::warning" USING WS-MESSAGE
         MOVE 1 TO RETURN-CODE
         GOBACK
     END-IF
     IF SC-COL-OFFSET(WS-T, WS-C) = 0
         IF FUNCTION TRIM(L-VALUE) IS NUMERIC
             COMPUTE MS-ROW-ID(L-SLOT, L-ROW) = FUNCTION NUMVAL(L-VALUE)
         END-IF
     ELSE
         CALL "Larabol::encode-col" USING WS-T WS-C L-VALUE
              MS-ROW-DATA(L-SLOT, L-ROW)
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::set-attr".

*> ===============================================================
*> The query builder.
*> ===============================================================

*> ---------------------------------------------------------------
*> Model::query MODEL    Starts a query on the model's table.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::query".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "model.cpy".
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL.
     INITIALIZE LB-QUERY
     CALL "Larabol::model-def" USING L-MODEL MODEL-DEFINITION
     IF RETURN-CODE NOT = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Model [" FUNCTION TRIM(L-MODEL)
                "] is not compiled into artisan. Did you run make?"
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "App::abort" USING "500" WS-MESSAGE
         GOBACK
     END-IF
     MOVE L-MODEL TO QB-MODEL
     MOVE MODEL-TABLE TO QB-TABLE
     GOBACK.
 END PROGRAM "Model::query".

*> ---------------------------------------------------------------
*> DB::table TABLE    A query without a model.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "DB::table".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 LINKAGE SECTION.
 01 L-TABLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TABLE.
     INITIALIZE LB-QUERY
     MOVE FUNCTION TRIM(L-TABLE) TO QB-TABLE
     GOBACK.
 END PROGRAM "DB::table".

*> ---------------------------------------------------------------
*> Query::where COLUMN [OPERATOR] VALUE
*>   CALL "Query::where" USING "name" "Grace"
*>   CALL "Query::where" USING "votes" ">=" "10"
*>   CALL "Query::where" USING "name" "like" "%hopper%"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::where".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 01 L-OP-OR-VALUE        PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COLUMN L-OP-OR-VALUE OPTIONAL L-VALUE.
     IF QB-WHERE-COUNT >= 8
         CALL "App::abort" USING "500" "A query can have 8 where clauses at most."
         GOBACK
     END-IF
     ADD 1 TO QB-WHERE-COUNT
     MOVE FUNCTION TRIM(L-COLUMN) TO QB-WHERE-COL(QB-WHERE-COUNT)
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         MOVE FUNCTION TRIM(L-OP-OR-VALUE) TO QB-WHERE-OP(QB-WHERE-COUNT)
         MOVE L-VALUE TO QB-WHERE-VALUE(QB-WHERE-COUNT)
     ELSE
         MOVE "=" TO QB-WHERE-OP(QB-WHERE-COUNT)
         MOVE L-OP-OR-VALUE TO QB-WHERE-VALUE(QB-WHERE-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Query::where".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::whereNull".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COLUMN.
     CALL "Query::where" USING L-COLUMN "null" " "
     GOBACK.
 END PROGRAM "Query::whereNull".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::whereNotNull".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COLUMN.
     CALL "Query::where" USING L-COLUMN "notnull" " "
     GOBACK.
 END PROGRAM "Query::whereNotNull".

*> Query::orderBy COLUMN [DIRECTION]    "asc" by default.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::orderBy".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 01 L-DIRECTION          PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COLUMN OPTIONAL L-DIRECTION.
     MOVE FUNCTION TRIM(L-COLUMN) TO QB-ORDER-COL
     MOVE "asc" TO QB-ORDER-DIR
     IF NUMBER-OF-CALL-PARAMETERS >= 2
         MOVE FUNCTION LOWER-CASE(FUNCTION TRIM(L-DIRECTION)) TO QB-ORDER-DIR
     END-IF
     GOBACK.
 END PROGRAM "Query::orderBy".

*> Query::latest [COLUMN]    Newest first, by created_at.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::latest".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-COLUMN.
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         CALL "Query::orderBy" USING L-COLUMN "desc"
     ELSE
         CALL "Schema::hasColumn" USING QB-TABLE "created_at"
         IF FOUND
             CALL "Query::orderBy" USING "created_at" "desc"
         ELSE
             CALL "Query::orderBy" USING "id" "desc"
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Query::latest".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::oldest".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-COLUMN             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-COLUMN.
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         CALL "Query::orderBy" USING L-COLUMN "asc"
     ELSE
         CALL "Schema::hasColumn" USING QB-TABLE "created_at"
         IF FOUND
             CALL "Query::orderBy" USING "created_at" "asc"
         ELSE
             CALL "Query::orderBy" USING "id" "asc"
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Query::oldest".

*> Query::limit COUNT and Query::take COUNT
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::limit".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 LINKAGE SECTION.
 01 L-COUNT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COUNT.
     COMPUTE QB-LIMIT = FUNCTION NUMVAL(L-COUNT)
     GOBACK.
 END PROGRAM "Query::limit".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::take".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-COUNT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COUNT.
     CALL "Query::limit" USING L-COUNT
     GOBACK.
 END PROGRAM "Query::take".

*> Query::offset COUNT and Query::skip COUNT
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::offset".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 LINKAGE SECTION.
 01 L-COUNT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COUNT.
     COMPUTE QB-OFFSET = FUNCTION NUMVAL(L-COUNT)
     GOBACK.
 END PROGRAM "Query::offset".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::skip".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-COUNT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-COUNT.
     CALL "Query::offset" USING L-COUNT
     GOBACK.
 END PROGRAM "Query::skip".

*> ---------------------------------------------------------------
*> Query::get SLOT    Runs the query. SLOT gets a collection.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "lb-db.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     IF HALTED
         GOBACK
     END-IF
     CALL "Larabol::slot-claim" USING L-SLOT QB-MODEL QB-TABLE "C" WS-SLOT
     IF WS-SLOT = 0
         GOBACK
     END-IF
     CALL "Larabol::db" USING "select" WS-SLOT
     IF NOT DB-OK
         CALL "Larabol::db-failed"
     END-IF
     GOBACK.
 END PROGRAM "Query::get".

*> ---------------------------------------------------------------
*> Query::first SLOT    Sets FOUND or NOT-FOUND.
*> Query::firstOrFail SLOT    A 404 when there is no row.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::first".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "lb-db.cpy".
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     SET NOT-FOUND TO TRUE
     IF HALTED
         GOBACK
     END-IF
     MOVE 1 TO QB-LIMIT
     CALL "Larabol::slot-claim" USING L-SLOT QB-MODEL QB-TABLE "M" WS-SLOT
     IF WS-SLOT = 0
         GOBACK
     END-IF
     CALL "Larabol::db" USING "select" WS-SLOT
     IF NOT DB-OK
         CALL "Larabol::db-failed"
         GOBACK
     END-IF
     IF MS-ROW-COUNT(WS-SLOT) > 0
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Query::first".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::firstOrFail".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "prelude.cpy".
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     CALL "Query::first" USING L-SLOT
     IF NOT-FOUND AND NOT HALTED
         MOVE SPACES TO WS-MESSAGE
         STRING "No query results for model [App\Models\"
                FUNCTION TRIM(QB-MODEL) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "App::abort" USING "404" WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Query::firstOrFail".

*> ---------------------------------------------------------------
*> Query::count FIELD    FIELD is your PIC 9(n) field.
*> Query::exists         Sets FOUND or NOT-FOUND.
*> Query::delete [FIELD] Deletes the rows. FIELD gets the count.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::count".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 01 WS-N                 PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-FIELD.
     CALL "Larabol::db" USING "count"
     IF NOT DB-OK
         CALL "Larabol::db-failed"
     END-IF
     MOVE DB-AFFECTED TO WS-N
     CALL "Larabol::put-number" USING WS-N L-FIELD
     GOBACK.
 END PROGRAM "Query::count".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::exists".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 COPY "prelude.cpy".
 PROCEDURE DIVISION.
     CALL "Larabol::db" USING "count"
     IF NOT DB-OK
         CALL "Larabol::db-failed"
     END-IF
     IF DB-AFFECTED > 0
         SET FOUND TO TRUE
     ELSE
         SET NOT-FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Query::exists".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Query::delete".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-db.cpy".
 01 WS-N                 PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-FIELD.
     CALL "Larabol::db" USING "delete-where"
     IF NOT DB-OK
         CALL "Larabol::db-failed"
     END-IF
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         MOVE DB-AFFECTED TO WS-N
         CALL "Larabol::put-number" USING WS-N L-FIELD
     END-IF
     GOBACK.
 END PROGRAM "Query::delete".

*> ===============================================================
*> Model shortcuts.
*> ===============================================================

*> Model::all MODEL SLOT
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::all".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-SLOT.
     CALL "Model::query" USING L-MODEL
     CALL "Query::get" USING L-SLOT
     GOBACK.
 END PROGRAM "Model::all".

*> Model::count MODEL FIELD
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::count".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-FIELD.
     CALL "Model::query" USING L-MODEL
     CALL "Query::count" USING L-FIELD
     GOBACK.
 END PROGRAM "Model::count".

*> ---------------------------------------------------------------
*> Model::find MODEL ID SLOT    Sets FOUND or NOT-FOUND.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::find".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "lb-db.cpy".
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-ID-TEXT           PIC X(32).
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-ID                 PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-ID L-SLOT.
     SET NOT-FOUND TO TRUE
     CALL "Model::query" USING L-MODEL
     IF HALTED
         GOBACK
     END-IF
     CALL "Larabol::slot-claim" USING L-SLOT QB-MODEL QB-TABLE "M" WS-SLOT
     IF WS-SLOT = 0
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING QB-TABLE WS-T
     IF WS-T = 0
         MOVE QB-TABLE TO DB-TABLE
         MOVE SPACES TO DB-MESSAGE
         STRING "SQLSTATE[42S02]: Base table or view not found: Table ["
                FUNCTION TRIM(QB-TABLE) "] doesn't exist."
                " Did you run ./artisan migrate?"
             DELIMITED BY SIZE INTO DB-MESSAGE
         CALL "Larabol::db-failed"
         GOBACK
     END-IF
     *> Route parameters are text. Anything but digits finds nothing.
     MOVE FUNCTION TRIM(L-ID) TO WS-ID-TEXT
     IF WS-ID-TEXT = SPACES
         GOBACK
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-ID-TEXT) TO WS-LEN
     IF WS-LEN > 18
         GOBACK
     END-IF
     IF WS-ID-TEXT(1:WS-LEN) IS NOT NUMERIC
         GOBACK
     END-IF
     MOVE QB-TABLE TO DB-TABLE
     COMPUTE DB-ID = FUNCTION NUMVAL(WS-ID-TEXT)
     CALL "Larabol::db" USING "find"
     IF DB-OK
         MOVE 1 TO MS-ROW-COUNT(WS-SLOT)
         MOVE DB-ID TO MS-ROW-ID(WS-SLOT, 1)
         MOVE DB-DATA TO MS-ROW-DATA(WS-SLOT, 1)
         MOVE "Y" TO MS-EXISTS-FLAG(WS-SLOT)
         SET FOUND TO TRUE
     END-IF
     GOBACK.
 END PROGRAM "Model::find".

*> Model::findOrFail MODEL ID SLOT    A 404 when there is no row.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::findOrFail".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-ID                 PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-ID L-SLOT.
     CALL "Model::find" USING L-MODEL L-ID L-SLOT
     IF NOT-FOUND AND NOT HALTED
         MOVE SPACES TO WS-MESSAGE
         STRING "No query results for model [App\Models\"
                FUNCTION TRIM(L-MODEL) "] " FUNCTION TRIM(L-ID)
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "App::abort" USING "404" WS-MESSAGE
     END-IF
     GOBACK.
 END PROGRAM "Model::findOrFail".

*> ---------------------------------------------------------------
*> Model::fromRoute MODEL SLOT [PARAMETER]
*> Route model binding. For the route "/entries/{entry}":
*>   CALL "Model::fromRoute" USING "Entry" "entry"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::fromRoute".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-VALUE             PIC X(256).
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-PARAM              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-SLOT OPTIONAL L-PARAM.
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         CALL "Request::route" USING L-PARAM WS-VALUE
     ELSE
         CALL "Request::route" USING L-SLOT WS-VALUE
     END-IF
     CALL "Model::findOrFail" USING L-MODEL WS-VALUE L-SLOT
     GOBACK.
 END PROGRAM "Model::fromRoute".

*> ---------------------------------------------------------------
*> Model::make MODEL SLOT    A new model with default values.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::make".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-query.cpy".
 COPY "lb-db.cpy".
 COPY "lb-models.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-SLOT.
     CALL "Model::query" USING L-MODEL
     IF HALTED
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING QB-TABLE WS-T
     IF WS-T = 0
         MOVE SPACES TO DB-MESSAGE
         STRING "SQLSTATE[42S02]: Base table or view not found: Table ["
                FUNCTION TRIM(QB-TABLE) "] doesn't exist."
                " Did you run ./artisan migrate?"
             DELIMITED BY SIZE INTO DB-MESSAGE
         CALL "Larabol::db-failed"
         GOBACK
     END-IF
     CALL "Larabol::slot-claim" USING L-SLOT QB-MODEL QB-TABLE "M" WS-SLOT
     IF WS-SLOT = 0
         GOBACK
     END-IF
     MOVE 1 TO MS-ROW-COUNT(WS-SLOT)
     MOVE 0 TO MS-ROW-ID(WS-SLOT, 1)
     CALL "Larabol::row-defaults" USING WS-T WS-ONE MS-ROW-DATA(WS-SLOT, 1)
     GOBACK.
 END PROGRAM "Model::make".

*> ---------------------------------------------------------------
*> Model::set SLOT ATTRIBUTE VALUE    $entry->name = 'Grace';
*> Model::get SLOT ATTRIBUTE VALUE    $entry->name
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::set".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-ATTR               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-ATTR L-VALUE.
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Model::set: there is no model in slot ["
                FUNCTION TRIM(L-SLOT) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Log::warning" USING WS-MESSAGE
         GOBACK
     END-IF
     CALL "Larabol::set-attr" USING WS-SLOT WS-ONE L-ATTR L-VALUE
     GOBACK.
 END PROGRAM "Model::set".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-ATTR               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-ATTR L-VALUE.
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0
         MOVE SPACES TO L-VALUE
         SET NOT-FOUND TO TRUE
         GOBACK
     END-IF
     CALL "Larabol::attr" USING WS-SLOT WS-ONE L-ATTR L-VALUE
     GOBACK.
 END PROGRAM "Model::get".

*> ---------------------------------------------------------------
*> Model::fill SLOT    Mass assignment from the request.
*> It uses the validated fields when there are any, else all
*> input. Only fillable columns change. A blank fillable list
*> means every column but id and the timestamps.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::fill".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "lb-errors.cpy".
 COPY "lb-request.cpy".
 COPY "model.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-FIELD             PIC X(64).
 01 WS-VALUE             PIC X(4096).
 01 WS-LIST              PIC X(520).
 01 WS-NEEDLE            PIC X(70).
 01 WS-HITS              PIC S9(4) COMP-5.
 01 WS-FOUND-SAVE        PIC X.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     MOVE LB-FOUND-FLAG TO WS-FOUND-SAVE
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0 OR MS-ROW-COUNT(WS-SLOT) = 0
         GOBACK
     END-IF
     CALL "Larabol::model-def" USING MS-MODEL(WS-SLOT) MODEL-DEFINITION
     CALL "Larabol::schema-find" USING MS-TABLE(WS-SLOT) WS-T
     MOVE SPACES TO WS-LIST
     STRING "," MODEL-FILLABLE DELIMITED BY SIZE INTO WS-LIST
     INSPECT WS-LIST REPLACING ALL " " BY ","
     IF VAL-COUNT > 0
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > VAL-COUNT
             MOVE VAL-FIELD(WS-I) TO WS-FIELD
             PERFORM FILL-ONE
         END-PERFORM
     ELSE
         PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > REQ-INPUT-COUNT
             MOVE REQ-INPUT-NAME(WS-I) TO WS-FIELD
             IF WS-FIELD NOT = "_token" AND WS-FIELD NOT = "_method"
                 PERFORM FILL-ONE
             END-IF
         END-PERFORM
     END-IF
     MOVE WS-FOUND-SAVE TO LB-FOUND-FLAG
     GOBACK.

 FILL-ONE.
     CALL "Larabol::schema-col" USING WS-T WS-FIELD WS-C
     IF WS-C = 0
         EXIT PARAGRAPH
     END-IF
     IF MODEL-FILLABLE = SPACES
         IF WS-FIELD = "id" OR WS-FIELD = "created_at"
            OR WS-FIELD = "updated_at"
             EXIT PARAGRAPH
         END-IF
     ELSE
         MOVE SPACES TO WS-NEEDLE
         STRING "," FUNCTION TRIM(WS-FIELD) "," DELIMITED BY SIZE
             INTO WS-NEEDLE
         MOVE 0 TO WS-HITS
         INSPECT WS-LIST TALLYING WS-HITS
             FOR ALL WS-NEEDLE(1:FUNCTION STORED-CHAR-LENGTH(WS-NEEDLE))
         IF WS-HITS = 0
             EXIT PARAGRAPH
         END-IF
     END-IF
     CALL "Request::input" USING WS-FIELD WS-VALUE
     CALL "Larabol::set-attr" USING WS-SLOT WS-ONE WS-FIELD WS-VALUE.
 END PROGRAM "Model::fill".

*> ---------------------------------------------------------------
*> Model::save SLOT    INSERT a new model, or UPDATE a found one.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::save".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "lb-db.cpy".
 COPY "model.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-ONE               PIC S9(9) COMP-5 VALUE 1.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 01 WS-NOW               PIC X(19).
 01 WS-MESSAGE           PIC X(256).
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     IF HALTED
         GOBACK
     END-IF
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0 OR MS-ROW-COUNT(WS-SLOT) = 0
         MOVE SPACES TO WS-MESSAGE
         STRING "Model::save: there is no model in slot ["
                FUNCTION TRIM(L-SLOT) "]."
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "App::abort" USING "500" WS-MESSAGE
         GOBACK
     END-IF
     MOVE "Y" TO MODEL-TIMESTAMPS-FLAG
     IF MS-MODEL(WS-SLOT) NOT = SPACES
         CALL "Larabol::model-def" USING MS-MODEL(WS-SLOT) MODEL-DEFINITION
     END-IF
     IF MODEL-USES-TIMESTAMPS
         CALL "Larabol::now" USING WS-NOW
         CALL "Larabol::schema-find" USING MS-TABLE(WS-SLOT) WS-T
         IF MS-ROW-ID(WS-SLOT, 1) = 0
             CALL "Larabol::schema-col" USING WS-T "created_at" WS-C
             IF WS-C > 0
                 CALL "Larabol::set-attr" USING WS-SLOT WS-ONE "created_at" WS-NOW
             END-IF
         END-IF
         CALL "Larabol::schema-col" USING WS-T "updated_at" WS-C
         IF WS-C > 0
             CALL "Larabol::set-attr" USING WS-SLOT WS-ONE "updated_at" WS-NOW
         END-IF
     END-IF
     MOVE MS-TABLE(WS-SLOT) TO DB-TABLE
     MOVE MS-ROW-ID(WS-SLOT, 1) TO DB-ID
     MOVE MS-ROW-DATA(WS-SLOT, 1) TO DB-DATA
     IF DB-ID = 0 OR NOT MS-EXISTS(WS-SLOT)
         CALL "Larabol::db" USING "insert"
     ELSE
         CALL "Larabol::db" USING "update"
     END-IF
     IF NOT DB-OK
         CALL "Larabol::db-failed"
         GOBACK
     END-IF
     MOVE DB-ID TO MS-ROW-ID(WS-SLOT, 1)
     MOVE "Y" TO MS-EXISTS-FLAG(WS-SLOT)
     GOBACK.
 END PROGRAM "Model::save".

*> Model::create MODEL SLOT    Entry::create($request->validated())
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::create".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-SLOT.
     CALL "Model::make" USING L-MODEL L-SLOT
     IF NOT HALTED
         CALL "Model::fill" USING L-SLOT
         CALL "Model::save" USING L-SLOT
     END-IF
     GOBACK.
 END PROGRAM "Model::create".

*> Model::update SLOT    $entry->update($request->validated())
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::update".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     CALL "Model::fill" USING L-SLOT
     CALL "Model::save" USING L-SLOT
     GOBACK.
 END PROGRAM "Model::update".

*> Model::delete SLOT    $entry->delete()
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::delete".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "lb-db.cpy".
 COPY "prelude.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     IF HALTED
         GOBACK
     END-IF
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0 OR MS-ROW-COUNT(WS-SLOT) = 0
         GOBACK
     END-IF
     MOVE MS-TABLE(WS-SLOT) TO DB-TABLE
     MOVE MS-ROW-ID(WS-SLOT, 1) TO DB-ID
     CALL "Larabol::db" USING "delete-id"
     IF NOT DB-OK
         CALL "Larabol::db-failed"
         GOBACK
     END-IF
     MOVE "N" TO MS-EXISTS-FLAG(WS-SLOT)
     GOBACK.
 END PROGRAM "Model::delete".

*> Model::destroy MODEL ID    Entry::destroy($id)
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::destroy".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MODEL              PIC X ANY LENGTH.
 01 L-ID                 PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MODEL L-ID.
     CALL "Model::query" USING L-MODEL
     CALL "Query::where" USING "id" L-ID
     CALL "Query::delete"
     GOBACK.
 END PROGRAM "Model::destroy".

*> ---------------------------------------------------------------
*> Model::row SLOT RECORD
*> Copies the model into the typed record of a generated copybook:
*>   COPY "entries.cpy".
*>   CALL "Model::row" USING "entry" ENTRIES-ROW
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Model::row".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-RECORD             PIC X(2048).
 PROCEDURE DIVISION USING L-SLOT L-RECORD.
     MOVE SPACES TO L-RECORD
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT > 0 AND MS-ROW-COUNT(WS-SLOT) > 0
         MOVE MS-ROW(WS-SLOT, 1) TO L-RECORD
     END-IF
     GOBACK.
 END PROGRAM "Model::row".

*> ---------------------------------------------------------------
*> Collection::count SLOT FIELD
*> Collection::get SLOT POSITION ATTRIBUTE VALUE
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Collection::count".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-N                 PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-FIELD              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-FIELD.
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     MOVE 0 TO WS-N
     IF WS-SLOT > 0
         MOVE MS-ROW-COUNT(WS-SLOT) TO WS-N
     END-IF
     CALL "Larabol::put-number" USING WS-N L-FIELD
     GOBACK.
 END PROGRAM "Collection::count".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Collection::get".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-ROW               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 01 L-POSITION           PIC X ANY LENGTH.
 01 L-ATTR               PIC X ANY LENGTH.
 01 L-VALUE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT L-POSITION L-ATTR L-VALUE.
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     COMPUTE WS-ROW = FUNCTION NUMVAL(L-POSITION)
     CALL "Larabol::attr" USING WS-SLOT WS-ROW L-ATTR L-VALUE
     GOBACK.
 END PROGRAM "Collection::get".

*> ---------------------------------------------------------------
*> Larabol::slot-json SLOT
*> Appends a model as a JSON object, or a collection as an array,
*> to the response. Hidden attributes stay out.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::slot-json".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-models.cpy".
 COPY "lb-schema.cpy".
 COPY "model.cpy".
 01 WS-SLOT              PIC S9(9) COMP-5.
 01 WS-T                 PIC S9(9) COMP-5.
 01 WS-C                 PIC S9(9) COMP-5.
 01 WS-R                 PIC S9(9) COMP-5.
 01 WS-FIRST             PIC X.
 01 WS-VAL               PIC X(2048).
 01 WS-VAL-LEN           PIC S9(9) COMP-5.
 01 WS-NULL              PIC X.
 01 WS-ESC               PIC X(12288).
 01 WS-ESC-LEN           PIC S9(9) COMP-5.
 01 WS-HIDDEN            PIC X(520).
 01 WS-NEEDLE            PIC X(40).
 01 WS-HITS              PIC S9(4) COMP-5.
 01 WS-NAME-LEN          PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SLOT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SLOT.
     CALL "Larabol::slot-index" USING L-SLOT WS-SLOT
     IF WS-SLOT = 0
         CALL "Larabol::response-append" USING "null"
         GOBACK
     END-IF
     CALL "Larabol::schema-find" USING MS-TABLE(WS-SLOT) WS-T
     MOVE SPACES TO WS-HIDDEN
     IF MS-MODEL(WS-SLOT) NOT = SPACES
         CALL "Larabol::model-def" USING MS-MODEL(WS-SLOT) MODEL-DEFINITION
         STRING "," MODEL-HIDDEN DELIMITED BY SIZE INTO WS-HIDDEN
         INSPECT WS-HIDDEN REPLACING ALL " " BY ","
     END-IF
     IF MS-IS-COLLECTION(WS-SLOT)
         CALL "Larabol::response-append" USING "["
         PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > MS-ROW-COUNT(WS-SLOT)
             IF WS-R > 1
                 CALL "Larabol::response-append" USING ","
             END-IF
             PERFORM ROW-OBJECT
         END-PERFORM
         CALL "Larabol::response-append" USING "]"
     ELSE
         IF MS-ROW-COUNT(WS-SLOT) = 0 OR WS-T = 0
             CALL "Larabol::response-append" USING "null"
         ELSE
             MOVE 1 TO WS-R
             PERFORM ROW-OBJECT
         END-IF
     END-IF
     GOBACK.

 ROW-OBJECT.
     CALL "Larabol::response-append" USING "{"
     MOVE "Y" TO WS-FIRST
     PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > SC-COL-COUNT(WS-T)
         MOVE SPACES TO WS-NEEDLE
         STRING "," FUNCTION TRIM(SC-COL-NAME(WS-T, WS-C)) ","
             DELIMITED BY SIZE INTO WS-NEEDLE
         MOVE 0 TO WS-HITS
         INSPECT WS-HIDDEN TALLYING WS-HITS
             FOR ALL WS-NEEDLE(1:FUNCTION STORED-CHAR-LENGTH(WS-NEEDLE))
         IF WS-HITS = 0
             PERFORM ONE-ATTRIBUTE
         END-IF
     END-PERFORM
     CALL "Larabol::response-append" USING "}".

 ONE-ATTRIBUTE.
     IF WS-FIRST = "N"
         CALL "Larabol::response-append" USING ","
     END-IF
     MOVE "N" TO WS-FIRST
     MOVE FUNCTION STORED-CHAR-LENGTH(SC-COL-NAME(WS-T, WS-C)) TO WS-NAME-LEN
     CALL "Larabol::response-append" USING '"'
     CALL "Larabol::response-append" USING
          SC-COL-NAME(WS-T, WS-C)(1:WS-NAME-LEN)
     CALL "Larabol::response-append" USING '":'
     CALL "Larabol::decode-col" USING WS-T WS-C MS-ROW-ID(WS-SLOT, WS-R)
          MS-ROW-DATA(WS-SLOT, WS-R) WS-VAL WS-VAL-LEN WS-NULL
     EVALUATE TRUE
         WHEN WS-NULL = "Y"
             CALL "Larabol::response-append" USING "null"
         WHEN SC-COL-TYPE(WS-T, WS-C) = "id"
           OR SC-COL-TYPE(WS-T, WS-C) = "integer"
             CALL "Larabol::response-append" USING WS-VAL(1:WS-VAL-LEN)
         WHEN SC-COL-TYPE(WS-T, WS-C) = "boolean"
             IF WS-VAL(1:1) = "1"
                 CALL "Larabol::response-append" USING "true"
             ELSE
                 CALL "Larabol::response-append" USING "false"
             END-IF
         WHEN SC-COL-TYPE(WS-T, WS-C) = "timestamp" AND WS-VAL-LEN = 19
             *> Laravel sends dates as ISO-8601 in UTC.
             CALL "Larabol::response-append" USING '"'
             CALL "Larabol::response-append" USING WS-VAL(1:10)
             CALL "Larabol::response-append" USING "T"
             CALL "Larabol::response-append" USING WS-VAL(12:8)
             CALL "Larabol::response-append" USING '.000000Z"'
         WHEN OTHER
             CALL "Larabol::response-append" USING '"'
             IF WS-VAL-LEN > 0
                 CALL "Larabol::escape-json" USING WS-VAL WS-VAL-LEN
                      WS-ESC WS-ESC-LEN
                 IF WS-ESC-LEN > 0
                     CALL "Larabol::response-append" USING WS-ESC(1:WS-ESC-LEN)
                 END-IF
             END-IF
             CALL "Larabol::response-append" USING '"'
     END-EVALUATE.
 END PROGRAM "Larabol::slot-json".
