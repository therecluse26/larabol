@extends('layouts.app')

@section('title', 'Edit entry')

@section('content')
<h1>Edit entry #{{ $entry->id }}</h1>

<form method="POST" action="{{ route('guestbook.update', $entry) }}" class="panel">
    @csrf
    @method('PUT')
    <label for="name">Name</label>
    <input id="name" name="name" type="text" maxlength="80" value="{{ old('name', $entry->name) }}">
    @error('name')
        <p class="error">{{ $message }}</p>
    @enderror

    <label for="message">Message</label>
    <textarea id="message" name="message" rows="4" maxlength="500">{{ old('message', $entry->message) }}</textarea>
    @error('message')
        <p class="error">{{ $message }}</p>
    @enderror

    <button type="submit">Save changes</button>
    <a href="{{ route('guestbook.index') }}" class="cancel">Cancel</a>
</form>
@endsection
