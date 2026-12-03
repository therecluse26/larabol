# Requests, responses, and sessions

COBOL has no return values for HTTP. So every program here reads the
current request or writes the current response. You never pass a
`$request` around.

## Reading the request

Most programs write into a field that you give them. Make the field
large enough. A short field cuts the value.

```cobol
 01 WS-NAME              PIC X(80).
 01 WS-PAGE              PIC X(8).
 01 WS-AGENT             PIC X(256).
 ...
     CALL "Request::input" USING "name" WS-NAME              *> $request->input('name')
     CALL "Request::input" USING "page" WS-PAGE "1"          *> with a default
     CALL "Request::query" USING "sort" WS-SORT              *> same as input here
     CALL "Request::route" USING "entry" WS-ID               *> a {route} parameter
     CALL "Request::header" USING "User-Agent" WS-AGENT
     CALL "Request::cookie" USING "theme" WS-THEME
     CALL "Request::method" USING WS-METHOD
     CALL "Request::path" USING WS-PATH
     CALL "Request::ip" USING WS-IP
```

These programs set the `FOUND` flag in `prelude.cpy`:

```cobol
     CALL "Request::has" USING "remember"
     IF FOUND ...

     CALL "Request::filled" USING "nickname"      *> present and not blank
     IF FOUND ...

     CALL "Request::wantsJson"
     IF FOUND ...
```

Input comes from the query string, from form bodies
(`application/x-www-form-urlencoded`), and from JSON bodies. JSON input
is flat: Larabol reads the top-level string, number, and boolean values.

A form can send `_method=PUT`, `PATCH`, or `DELETE`. In Blade, write
`@method('PUT')`.

## Responses

```cobol
     CALL "View::make" USING "guestbook.index"           *> HTML from Blade
     CALL "Response::make" USING "plain text" "200" "text/plain"
     CALL "Response::json" USING "entry"                 *> a model slot as JSON
     CALL "Response::json" USING "entry" "201"
     CALL "Response::jsonRaw" USING '{"ok":true}'
     CALL "Response::jsonMessage" USING "Gone fishing." "503"
     CALL "Response::noContent"                          *> 204
     CALL "Response::status" USING "202"
     CALL "Response::header" USING "Cache-Control" "no-store"
```

`Response::json` sends a model or a collection. It leaves out the
columns in the model's `MODEL-HIDDEN` list, like `$hidden`.

## Redirects

```cobol
     CALL "Redirect::to" USING "/guestbook"
     CALL "Redirect::route" USING "guestbook.edit" WS-ID
     CALL "Redirect::back"
```

`Redirect::back` goes to the previous URL in the session, then to the
`Referer` header, then to `/`.

Flash data for the next request comes first:

```cobol
     CALL "Redirect::with" USING "status" "Entry updated."
     CALL "Redirect::route" USING "guestbook.index"
```

## Errors

```cobol
     CALL "App::abort" USING "403"
     CALL "App::abort" USING "404" "That entry is in another castle."
     IF HALTED GOBACK END-IF
```

`App::abort` sets the status and `HALTED`. Then the kernel renders the
view `errors.<status>` if it exists. The view gets `$status` and
`$message`. A request that wants JSON gets `{"message": "..."}`.

The demo app has `errors/404`, `errors/419`, and `errors/500` views.

## Sessions

Routes in the `web` group have a session. The session is a text file in
`storage/framework/sessions`. The browser keeps the id in the
`larabol_session` cookie, which is `HttpOnly` and `SameSite=Lax`.

```cobol
     CALL "Session::put" USING "theme" "green"
     CALL "Session::get" USING "theme" WS-THEME
     CALL "Session::get" USING "theme" WS-THEME "amber"     *> with a default
     CALL "Session::has" USING "theme"                       *> sets FOUND
     CALL "Session::forget" USING "theme"
     CALL "Session::flash" USING "status" "Saved."           *> next request only
     CALL "Session::regenerate"                              *> new id, same data
     CALL "Session::flush"                                   *> remove everything
     CALL "Session::token" USING WS-TOKEN                    *> the CSRF token
```

Old session files are removed by a lottery, as in Laravel: 2 requests in
100 sweep files older than `SESSION_LIFETIME` minutes.

## CSRF

Every `POST`, `PUT`, `PATCH`, and `DELETE` in the `web` group needs the
session's CSRF token. Put `@csrf` in each form. Larabol reads the token
from the `_token` field or from the `X-CSRF-TOKEN` header. A request
without a valid token gets status 419, "Page Expired".

## Configuration and the environment

`config/app.cbl` sets config values from `.env`:

```cobol
     CALL "Config::env" USING "app.name" "APP_NAME" "Larabol"
     CALL "Config::set" USING "app.tagline" "The COBOL Framework for Web Artisans"
```

Read them anywhere:

```cobol
     CALL "Config::get" USING "app.name" WS-NAME
     CALL "Env::get" USING "APP_ENV" WS-ENV "production"
```

In Blade, use `config('app.name')` and `env('APP_ENV')`.

## Logs

```cobol
     CALL "Log::info" USING "Someone signed the guestbook."
     CALL "Log::error" USING "The tape drive is on fire."
```

Lines go to `storage/logs/larabol.log`:

```text
[2026-12-03 17:08:05] local.INFO: Someone signed the guestbook.
```

The log uses UTC, like Laravel's default `app.timezone`.
