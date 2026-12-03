@extends('layouts.app')

@section('title', 'Not Found')

@section('content')
<div class="error-page">
    <h1>404</h1>
    <p class="code">FILE STATUS 23: RECORD NOT FOUND</p>
    <p class="muted">The page you asked for is not in any indexed file.</p>
    <p><a href="{{ route('home') }}">Go home</a></p>
</div>
@endsection
