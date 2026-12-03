# Routing and controllers

## Route files

Routes live in `routes/web.cbl` and `routes/api.cbl`. Each file is a
program that `bootstrap/app.cbl` registers:

```cobol
     CALL "Application::withRouting" USING "web" "Routes::web"
     CALL "Application::withRouting" USING "api" "Routes::api"
     CALL "Application::withRouting" USING "health" "/up"
```

Routes in the `api` file get the `/api` prefix. They do not use
sessions or CSRF, and their errors are JSON. The `health` entry adds
`GET /up`, which answers "Application up".

## Basic routes

```cobol
     CALL "Route::get"    USING "/guestbook" "GuestbookController@index"
     CALL "Route::post"   USING "/guestbook" "GuestbookController@store"
     CALL "Route::put"    USING "/guestbook/{entry}" "GuestbookController@update"
     CALL "Route::patch"  USING "/guestbook/{entry}" "GuestbookController@update"
     CALL "Route::delete" USING "/guestbook/{entry}" "GuestbookController@destroy"
     CALL "Route::any"    USING "/webhook" "WebhookController"
```

A `GET` route also answers `HEAD`.

The action is one of these:

| Action | Meaning |
| --- | --- |
| `"Controller@method"` | Calls the program `Controller` with `"method"` |
| `"Controller"` | Calls the program `Controller` with `"__invoke"` |
| `"view:about"` | Renders the view `about` (see `Route::view`) |
| `"redirect:/"` | Redirects (see `Route::redirect`) |

## Shortcuts

```cobol
     CALL "Route::view" USING "/about" "about"      *> Route::view('/about', 'about')
     CALL "Route::redirect" USING "/home" "/"       *> Route::redirect('/home', '/')
     CALL "Route::fallback" USING "PageController@missing"
```

`Route::fallback` runs when no route matches the path.

## Names and middleware

`Route::name` and `Route::middleware` change the route that you
registered last. It is the same as a chained call in Laravel:

```cobol
     *> Route::get('/admin', ...)->name('admin')->middleware('EnsureAdmin');
     CALL "Route::get" USING "/admin" "AdminController"
     CALL "Route::name" USING "admin"
     CALL "Route::middleware" USING "EnsureAdmin"
```

## Parameters

A parameter is a path segment in braces. A route can have up to 8.

```cobol
     CALL "Route::get" USING "/posts/{post}/comments/{comment}"
          "CommentController@show"
```

Read a parameter in the controller:

```cobol
 01 WS-POST              PIC X(64).
 ...
     CALL "Request::route" USING "post" WS-POST
```

Or let route model binding load the model (see
[Database](database.md)):

```cobol
     CALL "Model::fromRoute" USING "Post" "post"
     IF HALTED GOBACK END-IF       *> 404 when there is no such row
```

## Resource routes

```cobol
     CALL "Route::resource" USING "/photos" "PhotoController"
```

This gives the seven routes that Laravel gives, with the same names:

| Method | URI | Action | Name |
| --- | --- | --- | --- |
| GET | `/photos` | index | `photos.index` |
| GET | `/photos/create` | create | `photos.create` |
| POST | `/photos` | store | `photos.store` |
| GET | `/photos/{photo}` | show | `photos.show` |
| GET | `/photos/{photo}/edit` | edit | `photos.edit` |
| PUT, PATCH | `/photos/{photo}` | update | `photos.update` |
| DELETE | `/photos/{photo}` | destroy | `photos.destroy` |

`Route::apiResource` gives the same routes without `create` and `edit`.
Larabol makes the parameter name singular: `/photos` gives `{photo}`,
and `/entries` gives `{entry}`.

## URLs from names

In Blade:

```blade
<a href="{{ route('guestbook.edit', $entry) }}">Edit</a>
```

A model as the parameter gives its id. In a controller:

```cobol
     CALL "Redirect::route" USING "guestbook.index"
```

## `./artisan route:list`

```text
  GET|HEAD       / .................................... home › WelcomeController
  GET|HEAD       guestbook ......... guestbook.index › GuestbookController@index
  POST           guestbook ......... guestbook.store › GuestbookController@store
  ...
```

## Controllers

A controller is a program that takes the action name. Each action is a
paragraph:

```cobol
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "PhotoController".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "prelude.cpy".
 LINKAGE SECTION.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-ACTION.
     EVALUATE L-ACTION
         WHEN "index"
             PERFORM INDEX-ACTION
         WHEN "show"
             PERFORM SHOW-ACTION
         WHEN OTHER
             CALL "App::abort" USING "404"
     END-EVALUATE
     GOBACK.

 INDEX-ACTION.
     CALL "Model::all" USING "Photo" "photos"
     CALL "View::make" USING "photos.index".

 SHOW-ACTION.
     CALL "Model::fromRoute" USING "Photo" "photo"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
     CALL "View::make" USING "photos.show".
```

`./artisan make:controller PhotoController --resource` writes this shape
for all seven actions. Use `--api` for the five API actions.

## Middleware

A middleware program is called twice per request: once with `"before"`
and once with `"after"`.

```cobol
 PROGRAM-ID. "PoweredByCobol".
 ...
 PROCEDURE DIVISION USING L-PHASE.
     IF L-PHASE = "after"
         CALL "Response::header" USING "X-Powered-By" "COBOL"
     END-IF
     GOBACK.
```

To stop a request in `"before"`, call `App::abort` or a `Redirect::`
program. Either one sends a response, so the controller does not run.

Register middleware in `bootstrap/app.cbl` for a group (`"global"`,
`"web"`, or `"api"`), or on one route with `Route::middleware`.
