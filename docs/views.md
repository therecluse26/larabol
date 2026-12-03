# Blade views

Views live in `resources/views/<name>.blade.cbl`. A dot in the name is a
folder: `guestbook.index` is `resources/views/guestbook/index.blade.cbl`.
Views are read at run time, so a change needs no `make`.

```cobol
     CALL "View::with" USING "title" "Guestbook"
     CALL "View::make" USING "guestbook.index"
```

`View::with` sets a plain variable. Models and collections are visible
by their slot name: after `CALL "Query::get" USING "entries"`, the view
can use `$entries`.

## Output

```blade
{{ $entry->name }}              escaped with htmlspecialchars rules
{!! nl2br(e($entry->message)) !!}  not escaped: you escape it yourself
{{-- a comment that is not sent --}}
@@if                            prints "@if"
```

## Expressions

Expressions are a small part of PHP. Every value is text, and `""` and
`"0"` are false.

```blade
{{ $entry->name }}                       an attribute of a model
{{ $entries->count() }}                  rows in a collection
{{ $title ?? 'Untitled' }}               a default when a value is missing
{{ $errors->has('name') ? 'bad' : '' }}  a ternary
{{ $a == $b }}  {{ $a != $b }}  {{ $a > 1 && !$b }}
{{ 'Hello, ' . $name }}                  concatenation
{{ $count + 1 }}                         arithmetic
```

Collections: `count()`, `isEmpty()`, `isNotEmpty()`, `first()`,
`last()`.

Timestamps: `$entry->created_at->diffForHumans()` gives "3 minutes ago",
`->toDateString()` gives `2026-12-03`, `->format('M j, Y')` uses PHP's
date letters, and `->year` gives the year.

## Helpers

| Helper | Gives |
| --- | --- |
| `route('name', $param)` | the URL of a named route |
| `url('/path')`, `asset('css/app.css')` | a root-relative path, such as `/css/app.css` |
| `old('field', $default)` | the old input after a failed validation |
| `session('key')` | a session value |
| `config('app.name')`, `env('APP_ENV')` | config and environment |
| `csrf_token()`, `csrf_field()`, `method_field('PUT')` | form helpers |
| `e($text)`, `nl2br($text)` | escape HTML, turn newlines into `<br />` |
| `strtoupper`, `strtolower`, `ucfirst`, `ucwords`, `trim` | text case and spaces |
| `strlen`, `mb_strlen`, `str_repeat`, `count`, `range` | lengths and lists |
| `number_format($n, 2)` | `1,234,567.89` |
| `now()`, `date('Y-m-d')` | the time, in UTC |
| `isset($x)`, `empty($x)` | presence checks |
| `Str::limit($text, 40)`, `Str::slug`, `Str::plural`, `Str::title`, `Str::upper`, `Str::lower`, `Str::length` | string helpers |
| `__('text')`, `trans('text')` | the text as it is (there is one locale: COBOL) |

## Control structures

```blade
@if ($entries->count() > 10)
    ...
@elseif ($entries->isEmpty())
    ...
@else
    ...
@endif

@unless ($user) ... @endunless
@isset($title) ... @endisset

@foreach ($entries as $entry)
    {{ $loop->iteration }} of {{ $loop->count }}
    @if ($loop->last) (the last one) @endif
@endforeach

@forelse ($entries as $entry)
    <p>{{ $entry->name }}</p>
@empty
    <p>No entries yet.</p>
@endforelse
```

`$loop` has `index`, `iteration`, `count`, `remaining`, `first`, `last`,
`even`, `odd`, and `depth`. Loops can nest 8 deep. A `@foreach` can
also walk `range(1, 10)`.

## Layouts

```blade
{{-- resources/views/layouts/app.blade.cbl --}}
<title>@yield('title', config('app.name'))</title>
<main>@yield('content')</main>
```

```blade
{{-- resources/views/about.blade.cbl --}}
@extends('layouts.app')

@section('title', 'About Larabol')

@section('content')
    <h1>About</h1>
@endsection
```

`@section ... @show` defines a section and prints it at once. `@stop`
is the same as `@endsection`. `@include('partials.flash')` renders
another view with the same variables.

## Forms

```blade
<form method="POST" action="{{ route('guestbook.update', $entry) }}">
    @csrf
    @method('PUT')
    <input name="name" value="{{ old('name', $entry->name) }}">
    @error('name') <p class="error">{{ $message }}</p> @enderror
    <input type="checkbox" name="pinned" @checked(old('pinned'))>
    <option @selected($plan == 'pro')>pro</option>
    <input @disabled($locked) @readonly($locked) @required(true)>
</form>
```

## Other directives

```blade
@session('status')
    <div class="flash">{{ $value }}</div>
@endsession

@env('local') debug info @endenv
@production analytics @endproduction

@verbatim
    {{ this is not parsed }}
@endverbatim
```

## Errors

A Blade syntax error gives status 500. With `APP_DEBUG=true`, the page
names the view and the problem, for example:

```text
Blade syntax error in view [guestbook.index]: an unclosed @section.
```

The error also goes to `storage/logs/larabol.log`.
