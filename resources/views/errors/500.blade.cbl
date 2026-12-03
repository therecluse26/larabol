@extends('layouts.app')

@section('title', 'Server Error')

@section('content')
<div class="error-page">
    <h1>500</h1>
    <p class="code">ABEND S0C7: DATA EXCEPTION</p>
    <p class="muted">Something went wrong. The details are in storage/logs/larabol.log.</p>
    @env('local')
        <pre class="panel">{{ $message }}</pre>
    @endenv
    <p><a href="{{ route('home') }}">Go home</a></p>
</div>
@endsection
