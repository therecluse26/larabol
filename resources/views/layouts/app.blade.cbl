<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>@yield('title', config('app.name'))</title>
    <link rel="icon" href="{{ asset('favicon.svg') }}" type="image/svg+xml">
    <link rel="stylesheet" href="{{ asset('css/app.css') }}">
</head>
<body>
    <div class="screen">
        <header class="topbar">
            <a href="{{ route('home') }}" class="brand">Larabol</a>
            <nav>
                <a href="{{ route('guestbook.index') }}">Guestbook</a>
                <a href="{{ route('about') }}">About</a>
                <a href="{{ url('/api/entries') }}">API</a>
            </nav>
        </header>

        @include('partials.flash')

        <main>
            @yield('content')
        </main>

        <footer class="statusbar">
            <span>{{ config('app.name') }} &middot; {{ config('app.env') }}</span>
            <span class="blink">READY.</span>
        </footer>
    </div>
</body>
</html>
