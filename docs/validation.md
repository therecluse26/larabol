# Validation

## Validate a request

```cobol
     CALL "Request::validate" USING
          "name"    "required|string|max:80"
          "message" "required|string|max:500"
     IF HALTED
         EXIT PARAGRAPH
     END-IF
```

When a rule fails, Larabol sets `HALTED` and decides the response:

- A **web request** goes back to the previous page. The errors and the
  old input are flashed to the session.
- A **JSON request** gets status 422 with the errors, in Laravel's
  format:

```json
{
  "message": "The name field is required. (and 1 more error)",
  "errors": {
    "name": ["The name field is required."],
    "message": ["The message field is required."]
  }
}
```

## More than three fields

`Request::validate` takes up to three field and rule pairs. Queue more
fields with `Request::rule` first:

```cobol
     CALL "Request::rule" USING "email" "required|email"
     CALL "Request::rule" USING "age"   "nullable|integer|min:18"
     CALL "Request::rule" USING "plan"  "required|in:free,pro,mainframe"
     CALL "Request::validate" USING "name" "required|max:80"
```

The queue holds up to 16 rules. Why the odd split? A GnuCOBOL program
that declares 8 or more parameters crashes when a caller passes fewer.
See [COBOL gotchas](gotchas.md).

## Rules

| Rule | Passes when |
| --- | --- |
| `required` | the field is present and not blank |
| `nullable` | always; the field may be blank |
| `sometimes` | always; Larabol checks only fields with a value |
| `string` | always; every value is text in COBOL |
| `integer` | the value is a whole number, such as `-12` |
| `numeric` | the value is a number, such as `3.14` |
| `boolean` | the value is `true`, `false`, `1`, or `0` |
| `alpha_num` | the value has letters and digits only |
| `email` | the value looks like `name@host.tld` |
| `min:n` | at least `n` characters, or at least `n` for a number field |
| `max:n` | at most `n` characters, or at most `n` for a number field |
| `in:a,b,c` | the value is one of the list |
| `confirmed` | the field `<name>_confirmation` has the same value |

A blank field fails only `required`. The other rules check only a value,
as Laravel's implicit rules do. A field with `integer` or `numeric` is a
number field, so `min` and `max` compare numbers. Otherwise they count
characters.

Messages use Laravel's English text. `first_name` shows as "first name".

## Validated input

`Model::fill`, `Model::create`, and `Model::update` use only the
validated fields when there are any. To read one validated value:

```cobol
     CALL "Request::validated" USING "name" WS-NAME
```

It gives a value only when the field was in the rules.

## Errors in Blade

```blade
<input name="name" value="{{ old('name') }}">
@error('name')
    <p class="error">{{ $message }}</p>
@enderror

@if ($errors->any())
    <p>Please fix the fields marked below.</p>
@endif
```

`$errors->has('name')`, `$errors->first('name')`, and
`$errors->count()` also work.
