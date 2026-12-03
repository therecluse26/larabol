<pre align="center">
 _                     _           _
| |    __ _ _ __ __ _| |__   ___ | |
| |   / _` | '__/ _` | '_ \ / _ \| |
| |__| (_| | | | (_| | |_) | (_) | |
|_____\__,_|_|  \__,_|_.__/ \___/|_|
</pre>

<p align="center"><strong>The COBOL Framework for Web Artisans.</strong></p>

Laravel got a Rust version. Then a Go version. Somebody had to do the
right thing. **Larabol is a Laravel-style web framework written in pure
GnuCOBOL.** It has routing, controllers, middleware, Blade, Eloquent,
migrations, validation, sessions, CSRF, Artisan, and Pest-style tests.

It is a joke. It also works.

```cobol
     CALL "Route::get" USING "/guestbook" "GuestbookController@index"
     CALL "Route::name" USING "guestbook.index"
```

> **Not for production.** Not for staging. Not for anything with a
> pager. Larabol is a meme repository. It is not affiliated with or
> endorsed by Laravel. "Laravel" is a trademark of its owner.

## What "pure COBOL" means

Every line of the framework is COBOL. There is no C file, no PHP, and
no shell script at run time. GnuCOBOL compiles the COBOL to C and then
to a native binary. The framework calls the C library from COBOL for
the parts that COBOL never had: `socket(2)`, `fork(2)`, `flock(2)`,
and `getrandom(2)`.

| Part | How Larabol does it |
| --- | --- |
| HTTP server | `socket`, `bind`, `listen`, `accept`, and one `fork` per connection |
| Routing | Named routes, `{parameters}`, resource routes, `web` and `api` groups |
| Middleware | Each program runs twice: with `"before"` and with `"after"` |
| Controllers | A program per controller, with a paragraph per action |
| Blade | Compiled once to an instruction tape, then run by a small machine |
| Eloquent | Models and a query builder on GnuCOBOL indexed (ISAM) files |
| Migrations | `Schema::create`, `$table->string`, batches, rollback, `migrate:fresh` |
| Validation | `Request::validate`, error bag, old input, and 422 JSON for APIs |
| Sessions | File driver, CSRF tokens, flash data, and `Redirect::back` |
| Testing | `./artisan test` with `Test::it`, `Assert::see`, `RefreshDatabase` |
| Artisan | `serve`, `migrate:*`, `db:seed`, `make:*`, `route:list`, `about` |

## Quick start

### With Docker

```sh
docker build -t larabol .
docker run --rm -p 8000:8000 larabol
```

Open <http://127.0.0.1:8000>. The image build compiles the app, seeds
the database, and runs the test suite before it finishes.

### On your machine

You need GnuCOBOL 3.2, `make`, and a C compiler. Larabol is tested on
Linux x86-64.

```sh
# Ubuntu 26.04 or Debian 13:   sudo apt install gnucobol3 make gcc
# Nix:                         nix-shell

cp .env.example .env
make                           # compiles everything into ./artisan
./artisan migrate --seed       # creates the tables and the demo entries
./artisan serve                # http://127.0.0.1:8000
```

COBOL is a compiled language, so **run `make` after you change a
program.** Views in `resources/views` are read at run time and need no
build step.

## A tour

The demo app is a guestbook with a JSON API. The snippets below come
from it, a little shortened.

### Routes: `routes/web.cbl`

```cobol
 PROCEDURE DIVISION.
     CALL "Route::get" USING "/" "WelcomeController"
     CALL "Route::name" USING "home"

     CALL "Route::post" USING "/guestbook" "GuestbookController@store"
     CALL "Route::name" USING "guestbook.store"
     CALL "Route::put" USING "/guestbook/{entry}" "GuestbookController@update"
     CALL "Route::name" USING "guestbook.update"

     CALL "Route::view" USING "/about" "about"
     CALL "Route::redirect" USING "/home" "/"
     GOBACK.
```

`Route::name` names the route that you registered last, like a chained
`->name()`. In `routes/api.cbl`, one line gives you five routes:

```cobol
     CALL "Route::apiResource" USING "/entries" "EntryApiController"
```

### A controller action

```cobol
 STORE-ACTION.
     CALL "Request::validate" USING
          "name"    "required|string|max:80"
          "message" "required|string|max:500"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "Model::create" USING "Entry" "entry"
     CALL "Redirect::with" USING "status" "Thanks for signing the guestbook!"
     CALL "Redirect::route" USING "guestbook.index".
```

COBOL has no return values for responses. Each framework call fills in
the response. `HALTED` means that the response is already decided: here,
the validation failed and Larabol sent the user back to the form.

### Eloquent

PHP keeps models in variables. COBOL has no objects, so Larabol keeps
models in named **slots**. The slot name is the variable name that your
views see.

```cobol
     *> $entries = Entry::latest()->take(50)->get();
     CALL "Model::query" USING "Entry"
     CALL "Query::latest"
     CALL "Query::take" USING "50"
     CALL "Query::get" USING "entries"
     CALL "View::make" USING "guestbook.index"
```

A model is a program:

```cobol
 PROGRAM-ID. "Entry".
 ...
 PROCEDURE DIVISION USING MODEL-DEFINITION.
     MOVE "name,message" TO MODEL-FILLABLE
     MOVE "ip_address"   TO MODEL-HIDDEN
     GOBACK.
```

### Blade: `resources/views/guestbook/index.blade.cbl`

The `.cbl` file extension is a joke. The template engine is not.

```blade
@forelse ($entries as $entry)
    <article class="entry">
        <strong>{{ $entry->name }}</strong>
        <time>{{ $entry->created_at->diffForHumans() }}</time>
        <p>{!! nl2br(e($entry->message)) !!}</p>
        <form method="POST" action="{{ route('guestbook.destroy', $entry) }}">
            @csrf
            @method('DELETE')
            <button type="submit">Delete</button>
        </form>
    </article>
@empty
    <p>No entries yet. Be the first to sign.</p>
@endforelse
```

### Migrations

```cobol
     IF L-DIRECTION = "up"
         CALL "Schema::create" USING "entries"
             CALL "$table->id"
             CALL "$table->string" USING "name" "80"
             CALL "$table->text" USING "message" "500"
             CALL "$table->string" USING "ip_address" "45"
             CALL "$column->nullable"
             CALL "$table->timestamps"
         CALL "Schema::end-create"
     ELSE
         CALL "Schema::dropIfExists" USING "entries"
     END-IF
```

Yes, `$table->id` is a valid COBOL program name in GnuCOBOL. We checked.

`./artisan migrate` also writes a typed record for each table to
`database/schema/<table>.cpy`. COPY it to read a row as real COBOL
fields:

```cobol
 01 ENTRIES-ROW.
    05 ENTRIES-ID                          PIC 9(18).
    05 ENTRIES-DATA.
       10 ENTRIES-NAME                     PIC X(80).
       10 ENTRIES-MESSAGE                  PIC X(500).
```

### Tests: `tests/Feature/ApiTest.cbl`

```cobol
     CALL "Test::uses" USING "RefreshDatabase"

     CALL "Test::it" USING "creates an entry"
         CALL "Test::postJson" USING "/api/entries"
              '{"name": "Ada", "message": "Hello, JSON"}'
         CALL "Assert::created"
         CALL "Assert::jsonFragment" USING '"name":"Ada"'
         CALL "Assert::databaseHas" USING "entries" "message" "Hello, JSON"
```

```text
$ ./artisan test

   PASS  Tests\Feature\ApiTest
  ✓ it lists entries as JSON                                             0.01s
  ✓ it hides the ip_address column                                       0.00s
  ✓ it creates an entry                                                  0.00s
  ...
  Tests:    35 passed (75 assertions)
  Duration: 0.08s
```

## Artisan

```text
$ ./artisan list
Larabol Framework 1.0.0

Available commands:
  about             Display basic information about your application
  inspire           Display an inspiring quote
  migrate           Run the database migrations
  serve             Serve the application on the COBOL development server
  test              Run the application tests
 db
  db:seed           Seed the database with records
 make
  make:controller   Create a new controller program
  make:middleware   Create a new middleware program
  make:migration    Create a new migration file
  make:model        Create a new Eloquent model program
  make:seeder       Create a new seeder program
  make:test         Create a new test program
 migrate
  migrate:fresh     Drop all tables and re-run all migrations
  migrate:refresh   Reset and re-run all migrations
  migrate:reset     Rollback all database migrations
  migrate:rollback  Rollback the last database migration
  migrate:status    Show the status of each migration
 route
  route:list        List all registered routes
```

A typical loop:

```sh
./artisan make:model Post -m                       # model + migration
./artisan make:controller PostController --resource
make                                               # compile them in
./artisan migrate
```

## Project layout

```text
app/Http/Controllers/    controllers, one program each
app/Http/Middleware/     middleware programs
app/Models/              model programs
bootstrap/app.cbl        wires config, routes, and middleware together
config/app.cbl           config values, read from .env
database/migrations/     migration programs
database/schema/         copybooks that ./artisan migrate writes
database/seeders/        seeder programs
framework/               Larabol itself (src/ and copybooks/)
public/                  static files: CSS, favicon, robots.txt
resources/views/         Blade templates (*.blade.cbl)
routes/                  web.cbl and api.cbl
storage/                 the database, sessions, and logs
tests/Feature, tests/Unit
artisan.cbl              the entry point; make links it into ./artisan
```

## Documentation

- [Architecture](docs/architecture.md): how a request goes through COBOL
- [Routing and controllers](docs/routing.md)
- [Requests, responses, and sessions](docs/requests.md)
- [Validation](docs/validation.md)
- [Blade views](docs/views.md)
- [Database: migrations and Eloquent](docs/database.md)
- [Testing](docs/testing.md)
- [COBOL gotchas](docs/gotchas.md): what we learned so you do not have to

## Limits

Larabol uses fixed-size tables, because COBOL does. The main limits:

| Thing | Limit |
| --- | --- |
| Request body | 64 KiB (more gives 413) |
| Response body | 256 KiB |
| Routes | 128 |
| Model slots per request | 8, with 100 rows each |
| Row size | 2030 bytes of column data, plus the id |
| Tables, and columns per table | 32 and 32 |
| `where` clauses per query | 8 |
| View variables | 64 |
| Session keys | 96 |

There are no relations, no queues, no mail, no cache, no events, no
broadcasting, and no package manager. It is one process per request,
with `Connection: close`. Each table is one ISAM file with a file lock.

## FAQ

**Why?**
Laravel for Rust and Laravel for Go came out in the same week. COBOL
runs a large part of the world's banking. It deserved a framework.

**Is it fast?**
A request takes about 3 to 7 ms on a laptop, including the `fork`.
That is faster than some PHP apps we will not name.

**Can I use it in production?**
No.

**Where is Tinker?**
`./artisan tinker` exists. Try it.

## License

Larabol is open-source software under the [MIT license](LICENSE.md).
