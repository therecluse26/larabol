*> ===============================================================
*> MiddlewareTest
*>
*> A test can register its own routes, as Route::get() can in a
*> Laravel test. RedirectGuests, below, is a middleware that only
*> this test uses.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "MiddlewareTest".
 PROCEDURE DIVISION.
     CALL "Test::it" USING "stops the request at a middleware redirect"
         CALL "Route::get" USING "/members" "WelcomeController"
         CALL "Route::middleware" USING "RedirectGuests"
         CALL "Test::get" USING "/members"
         CALL "Assert::redirect" USING "/login"
         CALL "Assert::dontSee" USING "The COBOL Framework"

     CALL "Test::it" USING "still runs the after phase"
         CALL "Test::get" USING "/members"
         CALL "Assert::header" USING "X-Powered-By" "COBOL"

     CALL "Test::it" USING "returns 500 for a missing middleware"
         CALL "Route::get" USING "/broken" "WelcomeController"
         CALL "Route::middleware" USING "NoSuchMiddleware"
         CALL "Test::get" USING "/broken"
         CALL "Assert::status" USING "500"
     GOBACK.
 END PROGRAM "MiddlewareTest".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "RedirectGuests".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-PHASE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PHASE.
     IF L-PHASE = "before"
         CALL "Redirect::to" USING "/login"
     END-IF
     GOBACK.
 END PROGRAM "RedirectGuests".
