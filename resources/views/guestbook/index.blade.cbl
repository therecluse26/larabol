@extends('layouts.app')

@section('title', 'Guestbook')

@section('content')
<h1>Guestbook</h1>
<p class="muted">Sign it. Your words go into a GnuCOBOL indexed file, as nature intended.</p>

<form method="POST" action="{{ route('guestbook.store') }}" class="panel">
    @csrf
    <label for="name">Name</label>
    <input id="name" name="name" type="text" maxlength="80" value="{{ old('name') }}">
    @error('name')
        <p class="error">{{ $message }}</p>
    @enderror

    <label for="message">Message</label>
    <textarea id="message" name="message" rows="4" maxlength="500">{{ old('message') }}</textarea>
    @error('message')
        <p class="error">{{ $message }}</p>
    @enderror

    <button type="submit">Sign the guestbook</button>
</form>

<h2>Entries ({{ $entries->count() }})</h2>

@forelse ($entries as $entry)
    <article class="entry">
        <header>
            <strong>{{ $entry->name }}</strong>
            <time datetime="{{ $entry->created_at }}">{{ $entry->created_at->diffForHumans() }}</time>
        </header>
        <p>{!! nl2br(e($entry->message)) !!}</p>
        <footer>
            <a href="{{ route('guestbook.edit', $entry) }}">Edit</a>
            <form method="POST" action="{{ route('guestbook.destroy', $entry) }}">
                @csrf
                @method('DELETE')
                <button type="submit" class="link">Delete</button>
            </form>
        </footer>
    </article>
@empty
    <p class="muted">No entries yet. Be the first to sign.</p>
@endforelse
@endsection
