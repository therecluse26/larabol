# Architecture

This page follows one request through Larabol, from the socket to the
response. It also explains the design choices that COBOL forced.

## One binary

`make` compiles every `.cbl` file in `framework/`, `app/`, `bootstrap/`,
`config/`, `routes/`, `database/`, and `tests/` to an object file. Then it
links them with `artisan.cbl` into one executable: `./artisan`.

Programs find each other by name at run time. `CALL "Route::get"` is a
dynamic call to the program `Route::get`. GnuCOBOL resolves it in the
running binary. So a controller is found by its name in the route, and a
migration is found by the `PROGRAM-ID` in its file.

Views are different. Blade templates in `resources/views/` are read at
run time, so you can change them without a build.

## Boot

`./artisan` runs `artisan.cbl`. It does three things:

1. It clears all shared state (see below).
2. It calls `Bootstrap::app` in `bootstrap/app.cbl`.
3. It calls `Artisan::handle` with the command line.

`bootstrap/app.cbl` is the same idea as Laravel 11's `bootstrap/app.php`:

```cobol
     CALL "Application::configure"
     CALL "Application::withConfig" USING "Config::app"
     CALL "Application::withRouting" USING "web" "Routes::web"
     CALL "Application::withRouting" USING "api" "Routes::api"
     CALL "Application::withRouting" USING "health" "/up"
     CALL "Application::withMiddleware" USING "global" "PoweredByCobol"
     CALL "Application::withSeeder" USING "DatabaseSeeder"
     CALL "Application::create"
```

`Application::configure` reads `.env`. Variables in the process
environment win over the file, as with phpdotenv. `Application::create`
calls each route program, so all routes exist before the first request.

## Shared state

COBOL programs have no objects and no return values to speak of. Larabol
keeps request state in `EXTERNAL` records. Every program that copies the
same copybook sees the same memory.

| Copybook | Holds |
| --- | --- |
| `lb-app.cpy` | config, `.env` values, route files, middleware lists |
| `lb-routes.cpy` | the route table |
| `lb-request.cpy` | method, path, headers, cookies, input, route parameters |
| `lb-response.cpy` | status, headers, body |
| `lb-session.cpy` | the session id and its keys and values |
| `lb-errors.cpy` | the validation error bag |
| `lb-models.cpy` | the eight model slots |
| `lb-query.cpy` | the query that is being built |
| `lb-view.cpy` | view variables from `View::with` |
| `prelude.cpy` | the `HALTED` and `FOUND` flags |

`prelude.cpy` is the one that apps use. `HALTED` means "a response is
already decided, stop what you are doing". `App::abort`, a failed
validation, and `Model::findOrFail` set it.

## The server

`./artisan serve` runs `Larabol::serve` in `framework/src/Http/Server.cbl`.
It calls the C library from COBOL:

```text
socket -> setsockopt(SO_REUSEADDR) -> bind -> listen
loop:
    accept
    fork
        child:  read the request, handle it, write the response, _exit
        parent: close the client socket, accept the next one
```

This is how a CGI server worked in 1998. Each child is a copy of the
booted parent, so the routes and config are ready. A crash in a child
does not stop the server. `SIGCHLD` is ignored, so the kernel reaps the
children.

Files in `public/` are sent as they are. The server does not serve a
static file whose path contains `..`, so a path cannot leave `public/`.

## The kernel

The child calls `Larabol::parse-request`, then `Larabol::handle` in
`framework/src/Http/Kernel.cbl`:

1. Match a route. No match gives 404. A match on the path but not on
   the method gives 405. `Route::fallback` catches unmatched requests.
2. Run each middleware with `"before"`: global, then the route group
   (`web` or `api`), then the route's own middleware.
3. Call the action: `Controller@method`, `Controller` (calls
   `__invoke`), `view:name`, or `redirect:/to`.
4. If the status is 400 or more and the body is empty, render the view
   `errors.<status>`. The view gets `$status` and `$message`.
5. Run each middleware with `"after"`, in reverse order.

COBOL has no closures, so there is no `$next`. A `"before"` call stops
the request when it sets `HALTED` or sends a response, such as a
redirect. The controller and the later `"before"` calls do not run.
Each middleware whose `"before"` ran still gets its `"after"` call.

The `web` group gets two framework middleware programs:
`Larabol::StartSession` and `Larabol::VerifyCsrfToken`. The `api` group
gets neither, and its requests want JSON.

Then `Larabol::serialize-response` writes the status line, the headers,
and the body. `HEAD` requests get the headers only.

## Blade

`View::make` loads a template and compiles it to a **tape**: a list of
simple instructions such as `TEXT`, `ECHO`, `IF`, `LOOP`, and `YIELD`.
A small machine then runs the tape. Each template compiles once per
process.

Expressions in `{{ }}` and in directives go to a separate evaluator in
`BladeEval.cbl`. COBOL programs here are not recursive. So the evaluator
splits ternaries first, then turns the rest into reverse Polish notation
with the shunting-yard method, then runs it on a value stack. Every
value is text. `""` and `"0"` are false.

## Storage

Each table is one GnuCOBOL indexed (ISAM) file:
`storage/database/<table>.dat`. The record key is the id, `PIC 9(18)`.
The other columns share 2030 bytes of fixed-width data. Their offsets
are in `storage/database/schema.txt`.

| Column type | Stored as |
| --- | --- |
| string, text | `PIC X(n)` |
| integer | `PIC S9(18) SIGN LEADING SEPARATE` |
| boolean | `PIC X`, `"1"` or `"0"` |
| timestamp | `PIC X(19)`, `YYYY-MM-DD HH:MM:SS` in UTC |
| NULL | the first byte is `LOW-VALUE` |

`orderBy` uses the COBOL `SORT` verb. The server runs many children at
once, so every database operation holds an `flock` on
`storage/database/.lock`.

The migration ledger is `storage/database/migrations.txt`, one line per
migration: `batch|name`.

## Tests

`./artisan test` does not start a server. `Test::get` builds a raw HTTP
request in memory and sends it through `Larabol::parse-request` and
`Larabol::handle`. That is the same path that a real request takes. The
test runner keeps a cookie jar, so sessions and CSRF work across
requests in one test.

Tests use a separate database in `storage/framework/testing/database`,
the same idea as a `phpunit.xml` override.
