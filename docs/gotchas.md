# COBOL gotchas

We hit these while we built Larabol. Each one was tested on GnuCOBOL 3.2,
Linux x86-64.

## Calls and parameters

**A program with 8 or more parameters crashes when a caller passes
fewer.** The call returns normally. Then the caller crashes with
"attempt to reference invalid memory address" at its next statement.
Programs with 6 or 7 parameters work. Larabol keeps every program with
`OPTIONAL` parameters at 6 or fewer. That is why `Request::validate`
takes 3 pairs, and `Request::rule` queues more.

**`OPTIONAL` applies to one parameter.** Write it before each one:

```cobol
 PROCEDURE DIVISION USING OPTIONAL L-NAME OPTIONAL L-VALUE.
```

If a caller leaves out a parameter that is not `OPTIONAL`, libcob stops
with "LINKAGE item L-VALUE not passed by caller". Use
`NUMBER-OF-CALL-PARAMETERS` or `IF L-VALUE OMITTED` to check.

**Do not pass a numeric literal or a `FUNCTION` result to a `COMP-5`
parameter.** The literal `15` goes in as display text, not as a binary
number. Move it to a `PIC S9(9) COMP-5` field first.

**Do not pass the same field twice in one `CALL ... USING`.** cobc warns
"duplicate USING BY REFERENCE item". Both parameters are the same
memory, so copy one of them to another field first.

**Every `CALL` sets `RETURN-CODE`.** That includes calls to C functions
and to COBOL programs. Set `RETURN-CODE` last, just before `GOBACK`.

## Names

**A program name that is a C identifier becomes a C symbol.** A program
named `abort` links with only a gcc warning. It then replaces the C
library's `abort` for the whole binary. So Larabol's `abort` is
`App::abort`. Names with `::` or `->` are safe, because GnuCOBOL encodes
them. Do not name a program `main`, `exit`, `open`, `read`, `write`, or
`close`.

**`cobc` limits a source file's base name to 31 characters.** A
migration named `2026_12_03_000000_create_entries_table` is longer, and
cobc stops with "invalid file base name". The Makefile compiles long
names through a short symlink in `build/short/`.

**Some words are reserved.** These cannot be paragraph names:
`COMMAND-LINE`, `UP`, `DOWN`, `STATUS`, `ROLLBACK`, and `RESET`.

## Text

**`-debug` checks reference modification.** `X(1:11)` on a 10-byte field
stops the program with "out of bounds". A length of 0 is allowed in 3.2.

**`STRING` does not clear its target.** `MOVE SPACES` to the target
first, or old text stays at the end.

**`STRING` must not read from its own target.** Use a second field.

**Measure text with `FUNCTION STORED-CHAR-LENGTH`.** It gives the length
without trailing spaces. `FUNCTION LENGTH` gives the declared size.

**`cobc` warns "suspicious reference-modification: always using max.
length"** for `X(POS:LEN)` on a `PIC X ANY LENGTH` item. It is a false
alarm: the move uses `LEN` at run time. The Makefile passes
`-Wno-others`.

## Shared state

**Paragraphs share all of the program's storage.** A helper paragraph
that uses a "temporary" field can change the caller's value. We had two
bugs like this. A Blade paragraph that flushed text changed the
arguments of the next directive. A migration check changed the batch
number. Give a value that must survive a `PERFORM` its own field.

**`EXTERNAL` records start as zero bytes, not spaces.** A `PIC 9` field
then holds bad data. `artisan.cbl` runs `INITIALIZE` on every one before
it does anything else.

**COBOL programs are not recursive by default.** The Blade expression
evaluator uses the shunting-yard method and a value stack, not
recursive descent.

## Processes

**Flush output before `fork`.** `DISPLAY` output waits in a buffer. If
you fork with a full buffer, both processes print it. The server calls
`fflush(NULL)` before each `fork`.

**libcob catches `SIGPIPE` and prints a crash report.** So
`./artisan route:list | head` printed one. `artisan.cbl` sets `SIGPIPE`
back to the default, so the process ends quietly, as `cat` does.

## Packages

**Debian 13's `gnucobol3` prints "Warning: program compiled against
libxml 212 using older 209"** on every run. Ubuntu 26.04 does not, so the
Dockerfile uses Ubuntu.

**Ubuntu's `cobc` defines `_FORTIFY_SOURCE` twice**, and gcc warns for
every file. The Dockerfile sets `COB_CFLAGS` to the same flags, once.
