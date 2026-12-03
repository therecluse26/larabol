@session('status')
    <div class="flash" role="status">{{ $value }}</div>
@endsession
@if ($errors->any())
    <div class="flash flash-error" role="alert">Please fix the fields marked below.</div>
@endif
