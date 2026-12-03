# Database: migrations and Eloquent

Larabol stores each table in one GnuCOBOL indexed (ISAM) file:
`storage/database/<table>.dat`. There is no SQL. There is no server.
There is a file, a key, and a lock. See [Architecture](architecture.md)
for the record layout.

## Migrations

```sh
./artisan make:migration create_posts_table
make
./artisan migrate
```

A migration is a program. Larabol calls it with `"up"` or `"down"`. The
file name has a timestamp. The `PROGRAM-ID` is the name without it:

```cobol
*> database/migrations/2026_12_03_101500_create_posts_table.cbl
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "create_posts_table".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-DIRECTION          PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-DIRECTION.
     IF L-DIRECTION = "up"
         CALL "Schema::create" USING "posts"
             CALL "$table->id"
             CALL "$table->string" USING "title" "120"
             CALL "$table->text" USING "body" "1500"
             CALL "$table->integer" USING "votes"
             CALL "$column->default" USING "0"
             CALL "$table->boolean" USING "published"
             CALL "$table->timestamp" USING "published_at"
             CALL "$column->nullable"
             CALL "$table->timestamps"
         CALL "Schema::end-create"
     ELSE
         CALL "Schema::dropIfExists" USING "posts"
     END-IF
     GOBACK.
 END PROGRAM "create_posts_table".
```

### Column types

| Program | Column |
| --- | --- |
| `$table->id` | the key, `PIC 9(18)`, auto-increment |
| `$table->string NAME [LENGTH]` | text, 255 bytes by default |
| `$table->text NAME [LENGTH]` | text, 1000 bytes by default |
| `$table->integer NAME` | a signed 18-digit number |
| `$table->bigInteger NAME` | the same as `integer` |
| `$table->foreignId NAME` | the same as `integer` (no constraint) |
| `$table->boolean NAME` | `"1"` or `"0"` |
| `$table->timestamp NAME` | `YYYY-MM-DD HH:MM:SS`, in UTC |
| `$table->timestamps` | `created_at` and `updated_at` |

`$column->nullable` and `$column->default VALUE` change the column that
you added last.

All columns except the id share 2030 bytes per row. A table has 32
columns at most.

### Other schema programs

```cobol
     CALL "Schema::table" USING "posts"           *> add columns to a table
         CALL "$table->string" USING "slug" "120"
     CALL "Schema::end-table"

     CALL "Schema::drop" USING "posts"
     CALL "Schema::dropIfExists" USING "posts"

     CALL "Schema::hasTable" USING "posts"          *> sets FOUND
     CALL "Schema::hasColumn" USING "posts" "slug"  *> sets FOUND
```

Larabol cannot drop or rename a column. `migrate:fresh` can rebuild
everything.

### Commands

| Command | Does |
| --- | --- |
| `migrate` | runs the new migrations as one batch |
| `migrate --seed` | the same, then runs the seeder |
| `migrate:rollback` | runs `"down"` for the last batch |
| `migrate:reset` | runs `"down"` for every migration |
| `migrate:refresh` | reset, then migrate |
| `migrate:fresh` | drops every table, then migrates |
| `migrate:status` | shows each migration and its batch |

### Typed records

`./artisan migrate` writes a copybook for each table to
`database/schema/<table>.cpy`. Copy it to read a row as real COBOL
fields:

```cobol
 WORKING-STORAGE SECTION.
 COPY "posts.cpy".
 ...
     CALL "Model::find" USING "Post" WS-ID "post"
     CALL "Model::row" USING "post" POSTS-ROW
     IF POSTS-VOTES > 100
         DISPLAY "Popular: " POSTS-TITLE
     END-IF
```

The copybook is generated, so do not edit it. If your code copies it,
commit it, because `make` needs it before `migrate` can run.

## Models

```sh
./artisan make:model Post -m       # -m also writes the migration
```

A model is a program that describes the table:

```cobol
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Post".
 DATA DIVISION.
 LINKAGE SECTION.
 COPY "model.cpy".
 PROCEDURE DIVISION USING MODEL-DEFINITION.
     MOVE "posts"            TO MODEL-TABLE      *> the default
     MOVE "title,body,votes" TO MODEL-FILLABLE   *> blank: all columns
     MOVE "published_at"     TO MODEL-HIDDEN     *> left out of JSON
     SET MODEL-USES-TIMESTAMPS TO TRUE           *> the default
     GOBACK.
 END PROGRAM "Post".
```

## Slots

PHP keeps models in variables. COBOL has no objects, so Larabol keeps
them in named **slots**. A slot holds one model or a collection of up to
100 rows. There are 8 slots per request. A view sees each slot as a
variable with the same name.

```cobol
     CALL "Model::find" USING "Post" "7" "post"      *> $post = Post::find(7)
     CALL "View::make" USING "posts.show"            *> {{ $post->title }}
```

Numbers go in as text, so a literal `"7"` and a `PIC 9(n)` field both
work.

## Reading

```cobol
     CALL "Model::all" USING "Post" "posts"
     CALL "Model::find" USING "Post" WS-ID "post"          *> sets FOUND
     CALL "Model::findOrFail" USING "Post" WS-ID "post"    *> 404 and HALTED
     CALL "Model::fromRoute" USING "Post" "post"           *> route model binding
     CALL "Model::count" USING "Post" WS-COUNT             *> WS-COUNT PIC 9(9)
```

Read a value from a slot:

```cobol
     CALL "Model::get" USING "post" "title" WS-TITLE
     CALL "Collection::count" USING "posts" WS-COUNT
     CALL "Collection::get" USING "posts" "3" "title" WS-TITLE   *> 3rd row
```

Positions start at 1, as COBOL tables do. PHP would start at 0.

## The query builder

Start a query with `Model::query` or `DB::table`, add clauses, then run
it:

```cobol
     *> Post::where('votes', '>=', 10)->whereNull('published_at')
     *>     ->orderBy('title')->take(5)->get();
     CALL "Model::query" USING "Post"
     CALL "Query::where" USING "votes" ">=" "10"
     CALL "Query::whereNull" USING "published_at"
     CALL "Query::orderBy" USING "title"
     CALL "Query::take" USING "5"
     CALL "Query::get" USING "posts"
```

| Program | Laravel |
| --- | --- |
| `Query::where COLUMN [OPERATOR] VALUE` | `where()`; `=`, `!=`, `<>`, `<`, `<=`, `>`, `>=`, `like` |
| `Query::whereNull`, `Query::whereNotNull` | the same |
| `Query::orderBy COLUMN [asc\|desc]` | `orderBy()` |
| `Query::latest [COLUMN]`, `Query::oldest [COLUMN]` | by `created_at` |
| `Query::limit N`, `Query::take N` | `limit()` |
| `Query::offset N`, `Query::skip N` | `offset()` |
| `Query::get SLOT` | `get()` |
| `Query::first SLOT`, `Query::firstOrFail SLOT` | `first()`, `firstOrFail()` |
| `Query::count FIELD` | `count()` |
| `Query::exists` | `exists()`; sets `FOUND` |
| `Query::delete [FIELD]` | `delete()`; FIELD gets the count |

A query can have 8 `where` clauses. `like` ignores case, as in MySQL.
Numbers compare as numbers on integer columns, and as text elsewhere.

## Writing

```cobol
     *> $post = new Post; $post->title = '...'; $post->save();
     CALL "Model::make" USING "Post" "post"
     CALL "Model::set" USING "post" "title" "Hello, mainframe"
     CALL "Model::save" USING "post"

     *> Post::create($request->validated())
     CALL "Model::create" USING "Post" "post"

     *> $post->update($request->validated())
     CALL "Model::update" USING "post"

     *> $post->fill($request->all())
     CALL "Model::fill" USING "post"

     CALL "Model::delete" USING "post"
     CALL "Model::destroy" USING "Post" WS-ID
```

`Model::fill`, `Model::create`, and `Model::update` read the request.
They use the validated fields when there are any, else all input. Only
fillable columns change. Larabol sets `created_at` and `updated_at`.

## Seeders

```sh
./artisan make:seeder PostSeeder
./artisan db:seed                     # runs DatabaseSeeder
./artisan db:seed --class=PostSeeder
```

A seeder is a program with no parameters:

```cobol
 PROGRAM-ID. "PostSeeder".
 PROCEDURE DIVISION.
     CALL "Model::make" USING "Post" "post"
     CALL "Model::set" USING "post" "title" "First post"
     CALL "Model::save" USING "post"
     GOBACK.
 END PROGRAM "PostSeeder".
```

`bootstrap/app.cbl` names the default seeder with
`Application::withSeeder`.
