@extends('layouts.app')

@section('title', 'Welcome to Larabol')

@section('content')
{{-- The logo is plain text. The whole page fits in 80 columns. --}}
<section class="hero">
<pre class="logo" aria-label="Larabol">
 _                     _           _
| |    __ _ _ __ __ _| |__   ___ | |
| |   / _` | '__/ _` | '_ \ / _ \| |
| |__| (_| | | | (_| | |_) | (_) | |
|_____\__,_|_|  \__,_|_.__/ \___/|_|
</pre>
    <p class="tagline">{{ config('app.tagline') }}</p>
    <p>Routing, controllers, middleware, Blade, Eloquent, migrations, validation,
       sessions, and Artisan. Written in COBOL. No PHP was harmed.</p>
</section>

<section class="cards">
    <a class="card" href="{{ route('guestbook.index') }}">
        <h2>Guestbook</h2>
        <p>A full CRUD demo. Entries in the book: <strong>{{ $entryCount }}</strong></p>
    </a>
    <a class="card" href="{{ url('/api/entries') }}">
        <h2>JSON API</h2>
        <p>Route::apiResource, validation, and $hidden. GET /api/entries</p>
    </a>
    <a class="card" href="{{ route('about') }}">
        <h2>About</h2>
        <p>What is in the box, and why it exists.</p>
    </a>
</section>

<section class="panel">
<pre>
$ ./artisan make:controller PostController --resource
$ ./artisan make:model Post -m
$ make
$ ./artisan migrate
$ ./artisan serve
</pre>
</section>
@endsection
