@extends('layouts.app')

@section('title', 'About Larabol')

@section('content')
<h1>About</h1>
<p>Larabol is a Laravel-style web framework in pure GnuCOBOL. It is a joke.
   It also works.</p>

<table class="specs">
    <tbody>
        <tr><th>HTTP server</th><td>Sockets and fork(), called from COBOL</td></tr>
        <tr><th>Routing</th><td>Named routes, parameters, resources, groups</td></tr>
        <tr><th>Middleware</th><td>Called with "before" and "after"</td></tr>
        <tr><th>Views</th><td>Blade, compiled to a tape and run by a small machine</td></tr>
        <tr><th>Database</th><td>Eloquent on GnuCOBOL indexed files</td></tr>
        <tr><th>Migrations</th><td>Schema::create ... Schema::end-create</td></tr>
        <tr><th>Sessions</th><td>File driver, CSRF, flash data, old input</td></tr>
        <tr><th>Testing</th><td>Pest-style, ./artisan test</td></tr>
        <tr><th>Rendered at</th><td>{{ date('Y-m-d H:i:s') }} UTC</td></tr>
    </tbody>
</table>

<p class="muted">Not for production. Not even for staging. Please.</p>
@endsection
