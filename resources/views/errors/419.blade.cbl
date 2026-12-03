@extends('layouts.app')

@section('title', 'Page Expired')

@section('content')
<div class="error-page">
    <h1>419</h1>
    <p class="code">PAGE EXPIRED</p>
    <p class="muted">The CSRF token did not match. Go back, reload the form, and try again.</p>
    <p><a href="{{ route('home') }}">Go home</a></p>
</div>
@endsection
