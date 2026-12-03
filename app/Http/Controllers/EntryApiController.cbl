*> ===============================================================
*> EntryApiController    Route::apiResource("entries", ...)
*>
*> Response::json sends a model or a collection as JSON. The
*> model's $hidden columns stay out of the output.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "EntryApiController".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 01 WS-IP                PIC X(46).
 LINKAGE SECTION.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-ACTION.
     EVALUATE L-ACTION
         WHEN "index"
             PERFORM INDEX-ACTION
         WHEN "store"
             PERFORM STORE-ACTION
         WHEN "show"
             PERFORM SHOW-ACTION
         WHEN "update"
             PERFORM UPDATE-ACTION
         WHEN "destroy"
             PERFORM DESTROY-ACTION
         WHEN OTHER
             CALL "App::abort" USING "404"
     END-EVALUATE
     GOBACK.

 INDEX-ACTION.
     CALL "Model::query" USING "Entry"
     CALL "Query::latest"
     CALL "Query::get" USING "entries"
     CALL "Response::json" USING "entries".

 STORE-ACTION.
     CALL "Request::validate" USING
          "name"    "required|string|max:80"
          "message" "required|string|max:500"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Model::make" USING "Entry" "entry"
     CALL "Model::fill" USING "entry"
     CALL "Request::ip" USING WS-IP
     CALL "Model::set" USING "entry" "ip_address" WS-IP
     CALL "Model::save" USING "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Response::json" USING "entry" "201".

 SHOW-ACTION.
     CALL "Model::fromRoute" USING "Entry" "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Response::json" USING "entry".

 UPDATE-ACTION.
     CALL "Model::fromRoute" USING "Entry" "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Request::validate" USING
          "name"    "required|string|max:80"
          "message" "required|string|max:500"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Model::update" USING "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Response::json" USING "entry".

 DESTROY-ACTION.
     CALL "Model::fromRoute" USING "Entry" "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Model::delete" USING "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Response::noContent".
 END PROGRAM "EntryApiController".
