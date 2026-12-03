*> ===============================================================
*> GuestbookTest
*>
*> RefreshDatabase runs migrate:fresh before each test case, on
*> the test database in storage/framework/testing/database.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "GuestbookTest".
 PROCEDURE DIVISION.
     CALL "Test::uses" USING "RefreshDatabase"

     CALL "Test::it" USING "shows an empty guestbook"
         CALL "Test::get" USING "/guestbook"
         CALL "Assert::ok"
         CALL "Assert::see" USING "Sign the guestbook"
         CALL "Assert::see" USING "No entries yet"

     CALL "Test::it" USING "stores an entry"
         CALL "Test::post" USING "/guestbook"
              "name=Grace&message=Hello+from+COBOL%21"
         CALL "Assert::redirect" USING "/guestbook"
         CALL "Assert::databaseHas" USING "entries" "name" "Grace"
         CALL "Assert::databaseCount" USING "entries" "1"
         CALL "Test::followRedirect"
         CALL "Assert::ok"
         CALL "Assert::see" USING "Thanks for signing the guestbook!"
         CALL "Assert::see" USING "Hello from COBOL!"
         CALL "Assert::dontSee" USING "No entries yet"

     CALL "Test::it" USING "escapes HTML in entries"
         CALL "Test::post" USING "/guestbook"
              "name=Mallory&message=%3Cscript%3Ealert(1)%3C%2Fscript%3E"
         CALL "Test::followRedirect"
         CALL "Assert::see" USING "<script>alert(1)</script>"
         CALL "Assert::dontSee" USING "No entries yet"

     CALL "Test::it" USING "validates the input"
         CALL "Test::get" USING "/guestbook"
         CALL "Test::post" USING "/guestbook" "name=&message="
         CALL "Assert::redirect" USING "/guestbook"
         CALL "Assert::sessionHasErrors" USING "name"
         CALL "Assert::sessionHasErrors" USING "message"
         CALL "Assert::databaseCount" USING "entries" "0"

     CALL "Test::it" USING "keeps old input after a failed validation"
         CALL "Test::get" USING "/guestbook"
         CALL "Test::post" USING "/guestbook" "name=Ada&message="
         CALL "Test::followRedirect"
         CALL "Assert::see" USING "The message field is required."
         CALL "Assert::see" USING 'value="Ada"' "false"

     CALL "Test::it" USING "shows the edit form"
         CALL "Test::post" USING "/guestbook" "name=Grace&message=First"
         CALL "Test::get" USING "/guestbook/1/edit"
         CALL "Assert::ok"
         CALL "Assert::see" USING "Edit entry #1"
         CALL "Assert::see" USING "First"

     CALL "Test::it" USING "updates an entry"
         CALL "Test::post" USING "/guestbook" "name=Grace&message=First"
         CALL "Test::put" USING "/guestbook/1"
              "name=Grace+Hopper&message=Edited"
         CALL "Assert::redirect" USING "/guestbook"
         CALL "Assert::sessionHas" USING "status" "Entry updated."
         CALL "Assert::databaseHas" USING "entries" "name" "Grace Hopper"
              "message" "Edited"
         CALL "Assert::databaseMissing" USING "entries" "message" "First"

     CALL "Test::it" USING "spoofs PUT with a _method field"
         CALL "Test::post" USING "/guestbook" "name=Grace&message=First"
         CALL "Test::post" USING "/guestbook/1"
              "_method=PUT&name=Grace&message=Spoofed"
         CALL "Assert::redirect" USING "/guestbook"
         CALL "Assert::databaseHas" USING "entries" "message" "Spoofed"

     CALL "Test::it" USING "deletes an entry"
         CALL "Test::post" USING "/guestbook" "name=Grace&message=Bye"
         CALL "Test::delete" USING "/guestbook/1"
         CALL "Assert::redirect" USING "/guestbook"
         CALL "Assert::databaseCount" USING "entries" "0"

     CALL "Test::it" USING "returns 404 for a missing entry"
         CALL "Test::get" USING "/guestbook/999/edit"
         CALL "Assert::notFound"
         CALL "Assert::see" USING "RECORD NOT FOUND"
     GOBACK.
 END PROGRAM "GuestbookTest".
