# Testing

```sh
./artisan test
./artisan test --filter=Guestbook     # only files whose name has "Guestbook"
make test                             # build, then test
```

The runner runs `tests/Unit`, then `tests/Feature`. It exits with 1 when
a test fails, so CI can use it.

```text
   PASS  Tests\Feature\GuestbookTest
  ✓ it shows an empty guestbook                                          0.00s
  ✓ it stores an entry                                                   0.00s

   FAIL  Tests\Feature\WelcomeTest
  ⨯ it returns a successful response                                     0.00s

  ────────────────────────────────────────────────────────────────────────────
   FAILED  Tests\Feature\WelcomeTest > it returns a successful response
  Expected response status code [200] but received 500.

  Tests:    1 failed, 2 passed (9 assertions)
  Duration: 0.01s
```

## Writing a test

```sh
./artisan make:test PostTest            # tests/Feature/PostTest.cbl
./artisan make:test MathTest --unit     # tests/Unit/MathTest.cbl
make
```

A test file is a program. Each `Test::it` starts a new test case. The
calls after it, up to the next `Test::it`, belong to that case:

```cobol
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "PostTest".
 PROCEDURE DIVISION.
     CALL "Test::uses" USING "RefreshDatabase"

     CALL "Test::it" USING "lists posts"
         CALL "Test::seed"
         CALL "Test::get" USING "/posts"
         CALL "Assert::ok"
         CALL "Assert::see" USING "First post"

     CALL "Test::it" USING "rejects an empty title"
         CALL "Test::post" USING "/posts" "title=&body=x"
         CALL "Assert::redirect"
         CALL "Assert::sessionHasErrors" USING "title"
     GOBACK.
 END PROGRAM "PostTest".
```

The indent is only for the reader. COBOL does not care.

`Test::test` is the same as `Test::it` without the "it " prefix, for
PHPUnit-style names.

## The test database

Tests use `storage/framework/testing/database`, not your real data.
`Test::uses "RefreshDatabase"` runs `migrate:fresh` before each case in
the file. `Test::seed` runs `DatabaseSeeder`, and `Test::seed
"PostSeeder"` runs another one.

Tests skip the CSRF check, as Laravel does. The runner keeps a cookie
jar, so the session lasts across the requests in one test case.

## Requests

| Program | Sends |
| --- | --- |
| `Test::get URI` | `GET` |
| `Test::post URI [BODY]` | `POST` with a form body: `"name=Ada&message=Hi"` |
| `Test::put`, `Test::patch`, `Test::delete` | the same, with that method |
| `Test::getJson URI` | `GET` with `Accept: application/json` |
| `Test::postJson URI [JSON]` | `POST` with a JSON body |
| `Test::putJson`, `Test::patchJson`, `Test::deleteJson` | the same |
| `Test::followRedirect` | `GET` the `Location` of the last response |

Form bodies are URL-encoded, so write `+` for a space and `%21` for `!`.

## Assertions

| Program | Checks |
| --- | --- |
| `Assert::status CODE` | the status |
| `Assert::ok`, `created`, `noContent` | 200, 201, 204 |
| `Assert::forbidden`, `notFound`, `methodNotAllowed`, `unprocessable` | 403, 404, 405, 422 |
| `Assert::redirect [URI]` | a 3xx, and the `Location` when given |
| `Assert::see TEXT [ESCAPE]` | the body has TEXT, HTML-escaped first |
| `Assert::dontSee TEXT [ESCAPE]` | the body does not have TEXT |
| `Assert::header NAME [VALUE]` | the response has the header |
| `Assert::jsonFragment TEXT` | the JSON body has TEXT as it is |
| `Assert::jsonCount N` | the JSON array has N items |
| `Assert::sessionHas KEY [VALUE]` | the session has the key |
| `Assert::sessionHasErrors FIELD` | the error bag has the field |
| `Assert::sessionHasNoErrors` | the error bag is empty |
| `Assert::databaseHas TABLE COL VALUE [COL2 VALUE2]` | a row matches |
| `Assert::databaseMissing TABLE COL VALUE` | no row matches |
| `Assert::databaseCount TABLE N` | the table has N rows |
| `Assert::equals EXPECTED ACTUAL` | the two values are equal |
| `Assert::found`, `Assert::missing` | the `FOUND` flag is set or not |

`Assert::see` escapes TEXT first, as `assertSee` does. To look for raw
HTML, pass `"false"`, like `assertSee($html, false)`:

```cobol
         CALL "Assert::see" USING 'value="Ada"' "false"
```

## Unit tests

A unit test calls programs directly and checks the result:

```cobol
     CALL "Test::it" USING "makes a plural"
         CALL "Str::plural" USING "entry" WS-OUT
         CALL "Assert::equals" USING "entries" WS-OUT
```

## Routes and middleware in a test

A test can register a route, as `Route::get()` can in a Laravel test.
A file can also hold extra programs after the test program. See
`tests/Feature/MiddlewareTest.cbl`:

```cobol
     CALL "Test::it" USING "stops the request at a middleware redirect"
         CALL "Route::get" USING "/members" "WelcomeController"
         CALL "Route::middleware" USING "RedirectGuests"
         CALL "Test::get" USING "/members"
         CALL "Assert::redirect" USING "/login"
```

The test program must be the first program in its file, because the
runner calls the first `PROGRAM-ID`.

A test case with no assertions is marked risky, as in PHPUnit.
