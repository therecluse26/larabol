*> ===============================================================
*> GuestbookController
*>
*> The Laravel version of this controller:
*>
*>   public function index() {
*>       return view('guestbook.index', [
*>           'entries' => Entry::latest()->get(),
*>       ]);
*>   }
*>
*> COBOL has no return values for responses. Each framework call
*> fills the response. HALTED means a response is already set,
*> for example after failed validation or findOrFail.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "GuestbookController".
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
         WHEN "edit"
             PERFORM EDIT-ACTION
         WHEN "update"
             PERFORM UPDATE-ACTION
         WHEN "destroy"
             PERFORM DESTROY-ACTION
         WHEN OTHER
             CALL "App::abort" USING "404"
     END-EVALUATE
     GOBACK.

 INDEX-ACTION.
     *> Entry::latest()->get()
     CALL "Model::query" USING "Entry"
     CALL "Query::latest"
     CALL "Query::take" USING "50"
     CALL "Query::get" USING "entries"
     CALL "View::make" USING "guestbook.index".

 STORE-ACTION.
     CALL "Request::validate" USING
          "name"    "required|string|max:80"
          "message" "required|string|max:500"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     *> $fillable keeps ip_address out of mass assignment, so it is
     *> set by hand.
     CALL "Model::make" USING "Entry" "entry"
     CALL "Model::fill" USING "entry"
     CALL "Request::ip" USING WS-IP
     CALL "Model::set" USING "entry" "ip_address" WS-IP
     CALL "Model::save" USING "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Redirect::with" USING "status" "Thanks for signing the guestbook!"
     CALL "Redirect::route" USING "guestbook.index".

 EDIT-ACTION.
     *> Route model binding: {entry} becomes the "entry" model.
     CALL "Model::fromRoute" USING "Entry" "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "View::make" USING "guestbook.edit".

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
     CALL "Redirect::with" USING "status" "Entry updated."
     CALL "Redirect::route" USING "guestbook.index".

 DESTROY-ACTION.
     CALL "Model::fromRoute" USING "Entry" "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Model::delete" USING "entry"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Redirect::with" USING "status" "Entry deleted."
     CALL "Redirect::route" USING "guestbook.index".
 END PROGRAM "GuestbookController".
