*> ===============================================================
*> ApiTest    The JSON API in routes/api.cbl.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "ApiTest".
 PROCEDURE DIVISION.
     CALL "Test::uses" USING "RefreshDatabase"

     CALL "Test::it" USING "lists entries as JSON"
         CALL "Test::seed"
         CALL "Test::getJson" USING "/api/entries"
         CALL "Assert::ok"
         CALL "Assert::header" USING "Content-Type"
         CALL "Assert::jsonCount" USING "4"
         CALL "Assert::jsonFragment" USING '"name":"A Mainframe"'

     CALL "Test::it" USING "hides the ip_address column"
         CALL "Test::seed"
         CALL "Test::getJson" USING "/api/entries"
         CALL "Assert::dontSee" USING "ip_address"

     CALL "Test::it" USING "creates an entry"
         CALL "Test::postJson" USING "/api/entries"
              '{"name": "Ada", "message": "Hello, JSON"}'
         CALL "Assert::created"
         CALL "Assert::jsonFragment" USING '"name":"Ada"'
         CALL "Assert::jsonFragment" USING '"id":1'
         CALL "Assert::databaseHas" USING "entries" "message" "Hello, JSON"

     CALL "Test::it" USING "rejects an invalid entry with 422"
         CALL "Test::postJson" USING "/api/entries" '{"name": ""}'
         CALL "Assert::unprocessable"
         CALL "Assert::jsonFragment" USING '"errors"'
         CALL "Assert::jsonFragment" USING "The name field is required."
         CALL "Assert::databaseCount" USING "entries" "0"

     CALL "Test::it" USING "shows one entry"
         CALL "Test::postJson" USING "/api/entries"
              '{"name": "Ada", "message": "One"}'
         CALL "Test::getJson" USING "/api/entries/1"
         CALL "Assert::ok"
         CALL "Assert::jsonFragment" USING '"message":"One"'

     CALL "Test::it" USING "returns JSON 404 for a missing entry"
         CALL "Test::getJson" USING "/api/entries/42"
         CALL "Assert::notFound"
         CALL "Assert::jsonFragment" USING '"message":'

     CALL "Test::it" USING "updates an entry"
         CALL "Test::postJson" USING "/api/entries"
              '{"name": "Ada", "message": "Before"}'
         CALL "Test::putJson" USING "/api/entries/1"
              '{"name": "Ada", "message": "After"}'
         CALL "Assert::ok"
         CALL "Assert::jsonFragment" USING '"message":"After"'

     CALL "Test::it" USING "deletes an entry"
         CALL "Test::postJson" USING "/api/entries"
              '{"name": "Ada", "message": "Bye"}'
         CALL "Test::deleteJson" USING "/api/entries/1"
         CALL "Assert::noContent"
         CALL "Assert::databaseCount" USING "entries" "0"
     GOBACK.
 END PROGRAM "ApiTest".
