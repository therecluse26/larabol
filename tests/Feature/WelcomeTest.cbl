*> ===============================================================
*> WelcomeTest
*>
*>   it('returns a successful response', function () {
*>       $this->get('/')->assertOk();
*>   });
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "WelcomeTest".
 PROCEDURE DIVISION.
     CALL "Test::it" USING "returns a successful response"
         CALL "Test::get" USING "/"
         CALL "Assert::ok"
         CALL "Assert::see" USING "The COBOL Framework for Web Artisans"

     CALL "Test::it" USING "is powered by COBOL"
         CALL "Test::get" USING "/"
         CALL "Assert::header" USING "X-Powered-By" "COBOL"

     CALL "Test::it" USING "serves a view route"
         CALL "Test::get" USING "/about"
         CALL "Assert::ok"
         CALL "Assert::see" USING "Laravel-style web framework in pure GnuCOBOL"

     CALL "Test::it" USING "answers the health check"
         CALL "Test::get" USING "/up"
         CALL "Assert::ok"
         CALL "Assert::see" USING "Application up"

     CALL "Test::it" USING "follows a redirect route"
         CALL "Test::get" USING "/home"
         CALL "Assert::redirect" USING "/"

     CALL "Test::it" USING "renders the 404 page"
         CALL "Test::get" USING "/this-page-does-not-exist"
         CALL "Assert::notFound"
         CALL "Assert::see" USING "RECORD NOT FOUND"

     CALL "Test::it" USING "rejects the wrong method"
         CALL "Test::delete" USING "/"
         CALL "Assert::methodNotAllowed"

     CALL "Test::it" USING "serves HEAD requests for GET routes"
         CALL "Larabol::test-request" USING "HEAD" "/" " " "form"
         CALL "Assert::ok"
     GOBACK.
 END PROGRAM "WelcomeTest".
