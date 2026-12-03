*> ===============================================================
*> Larabol Artisan: the command-line interface.
*>
*>   ./artisan list              ./artisan migrate --seed
*>   ./artisan serve             ./artisan make:controller PostController
*>   ./artisan test              ./artisan route:list
*>
*> Larabol is compiled, so there is no tinker. There is make.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Artisan::handle".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 COPY "lb-routes.cpy".
 01 WS-VERSION           PIC X(16) VALUE "1.0.0".
 01 WS-ARGC              PIC 9(4).
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-J                 PIC S9(4) COMP-5.
 01 WS-ARG               PIC X(256).
 01 WS-COMMAND           PIC X(64).
 01 WS-POS-COUNT         PIC S9(4) COMP-5.
 01 WS-POSITIONAL.
    05 WS-POS            PIC X(256) OCCURS 8.
 01 WS-OPT-COUNT         PIC S9(4) COMP-5.
 01 WS-OPTIONS.
    05 WS-OPT OCCURS 16.
       10 WS-OPT-NAME    PIC X(32).
       10 WS-OPT-VALUE   PIC X(256).
 01 WS-WANT              PIC X(32).
 01 WS-WANT-2            PIC X(32).
 01 WS-HAS-OPT           PIC X.
 01 WS-OPT-RESULT        PIC X(256).
 01 WS-EQ                PIC S9(4) COMP-5.
 01 WS-RC                PIC S9(9) COMP-5.
 01 WS-COLORS            PIC X.
 01 WS-MESSAGE           PIC X(512).
 01 WS-VALUE             PIC X(256).
 01 WS-FLAGS             PIC X(128).
 01 WS-LEFT              PIC X(300).
 01 WS-RIGHT-PLAIN       PIC X(300).
 01 WS-RIGHT-SHOWN       PIC X(300).
 01 WS-URI               PIC X(256).
 01 WS-METHOD            PIC X(16).
 01 WS-COUNT-EDIT        PIC Z(4)9.
 01 WS-FOOTER            PIC X(80).
 01 WS-FOOT-LEN          PIC S9(4) COMP-5.
 01 WS-MICROS            PIC S9(18) COMP-5.
 01 WS-PICK              PIC S9(4) COMP-5.
 01 WS-QUOTES.
    05 FILLER PIC X(160) VALUE "It's easier to ask forgiveness than it is to get permission.".
    05 FILLER PIC X(40)  VALUE "Grace Hopper".
    05 FILLER PIC X(160) VALUE "The most dangerous phrase in the language is: we've always done it this way.".
    05 FILLER PIC X(40)  VALUE "Grace Hopper".
    05 FILLER PIC X(160) VALUE "A ship in port is safe, but that's not what ships are built for.".
    05 FILLER PIC X(40)  VALUE "Grace Hopper".
    05 FILLER PIC X(160) VALUE "The use of COBOL cripples the mind; its teaching should, therefore, be regarded as a criminal offense.".
    05 FILLER PIC X(40)  VALUE "Edsger W. Dijkstra".
    05 FILLER PIC X(160) VALUE "Simplicity is the ultimate sophistication.".
    05 FILLER PIC X(40)  VALUE "Leonardo da Vinci".
    05 FILLER PIC X(160) VALUE "Well begun is half done.".
    05 FILLER PIC X(40)  VALUE "Aristotle".
    05 FILLER PIC X(160) VALUE "Nothing in life is to be feared, it is only to be understood.".
    05 FILLER PIC X(40)  VALUE "Marie Curie".
    05 FILLER PIC X(160) VALUE "Very little is needed to make a happy life.".
    05 FILLER PIC X(40)  VALUE "Marcus Aurelius".
 01 WS-QUOTE-TABLE REDEFINES WS-QUOTES.
    05 WS-QUOTE OCCURS 8.
       10 WS-QUOTE-TEXT  PIC X(160).
       10 WS-QUOTE-BY    PIC X(40).
 PROCEDURE DIVISION.
     CALL "Larabol::console-colors" USING WS-COLORS
     PERFORM READ-ARGUMENTS
     MOVE 0 TO WS-RC
     EVALUATE WS-COMMAND
         WHEN SPACES
         WHEN "list"
         WHEN "help"
         WHEN "--help"
         WHEN "-h"
             PERFORM COMMAND-LIST
         WHEN "--version"
         WHEN "-V"
             PERFORM SHOW-VERSION
         WHEN "about"
             PERFORM COMMAND-ABOUT
         WHEN "inspire"
             PERFORM COMMAND-INSPIRE
         WHEN "serve"
             PERFORM COMMAND-SERVE
         WHEN "test"
             PERFORM COMMAND-TEST
         WHEN "route:list"
             PERFORM COMMAND-ROUTE-LIST
         WHEN "migrate"
             CALL "Larabol::migrator" USING "migrate"
             MOVE RETURN-CODE TO WS-RC
             PERFORM SEED-IF-ASKED
         WHEN "migrate:fresh"
             CALL "Larabol::migrator" USING "fresh"
             MOVE RETURN-CODE TO WS-RC
             PERFORM SEED-IF-ASKED
         WHEN "migrate:refresh"
             CALL "Larabol::migrator" USING "refresh"
             MOVE RETURN-CODE TO WS-RC
             PERFORM SEED-IF-ASKED
         WHEN "migrate:reset"
             CALL "Larabol::migrator" USING "reset"
             MOVE RETURN-CODE TO WS-RC
         WHEN "migrate:rollback"
             CALL "Larabol::migrator" USING "rollback"
             MOVE RETURN-CODE TO WS-RC
         WHEN "migrate:status"
             CALL "Larabol::migrator" USING "status"
             MOVE RETURN-CODE TO WS-RC
         WHEN "db:seed"
             MOVE "class" TO WS-WANT
             MOVE SPACES TO WS-WANT-2
             PERFORM FIND-OPTION
             CALL "Larabol::seed" USING WS-OPT-RESULT
             MOVE RETURN-CODE TO WS-RC
         WHEN "make:controller"
         WHEN "make:model"
         WHEN "make:migration"
         WHEN "make:middleware"
         WHEN "make:test"
         WHEN "make:seeder"
             PERFORM COMMAND-MAKE
         WHEN "tinker"
             CALL "Console::warn" USING
                  "Tinker needs a REPL. COBOL has a compiler. Edit a file, run make, try again."
         WHEN OTHER
             MOVE SPACES TO WS-MESSAGE
             STRING 'Command "' FUNCTION TRIM(WS-COMMAND) '" is not defined.'
                 DELIMITED BY SIZE INTO WS-MESSAGE
             CALL "Console::error" USING WS-MESSAGE
             MOVE 1 TO WS-RC
     END-EVALUATE
     MOVE WS-RC TO RETURN-CODE
     GOBACK.

 READ-ARGUMENTS.
     MOVE SPACES TO WS-COMMAND WS-POSITIONAL WS-OPTIONS
     MOVE 0 TO WS-POS-COUNT WS-OPT-COUNT
     ACCEPT WS-ARGC FROM ARGUMENT-NUMBER
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ARGC
         DISPLAY WS-I UPON ARGUMENT-NUMBER
         MOVE SPACES TO WS-ARG
         ACCEPT WS-ARG FROM ARGUMENT-VALUE
         EVALUATE TRUE
             WHEN WS-ARG(1:1) = "-" AND WS-COMMAND NOT = SPACES
                 PERFORM STORE-OPTION
             WHEN WS-ARG(1:1) = "-"
                 *> "--version" or "-h" with no command.
                 MOVE WS-ARG TO WS-COMMAND
             WHEN WS-COMMAND = SPACES
                 MOVE WS-ARG TO WS-COMMAND
             WHEN WS-POS-COUNT < 8
                 ADD 1 TO WS-POS-COUNT
                 MOVE WS-ARG TO WS-POS(WS-POS-COUNT)
         END-EVALUATE
     END-PERFORM.

 STORE-OPTION.
     IF WS-OPT-COUNT >= 16
         EXIT PARAGRAPH
     END-IF
     ADD 1 TO WS-OPT-COUNT
     MOVE 0 TO WS-EQ
     INSPECT WS-ARG TALLYING WS-EQ FOR CHARACTERS BEFORE INITIAL "="
     IF WS-EQ < FUNCTION STORED-CHAR-LENGTH(WS-ARG)
         MOVE WS-ARG(1:WS-EQ) TO WS-OPT-NAME(WS-OPT-COUNT)
         MOVE WS-ARG(WS-EQ + 2:) TO WS-OPT-VALUE(WS-OPT-COUNT)
     ELSE
         MOVE WS-ARG TO WS-OPT-NAME(WS-OPT-COUNT)
         MOVE "true" TO WS-OPT-VALUE(WS-OPT-COUNT)
     END-IF
     *> --name and -n are stored without the dashes.
     PERFORM UNTIL WS-OPT-NAME(WS-OPT-COUNT)(1:1) NOT = "-"
         MOVE WS-OPT-NAME(WS-OPT-COUNT)(2:) TO WS-OPT-NAME(WS-OPT-COUNT)
     END-PERFORM.

 *> In: WS-WANT and WS-WANT-2 (a short name). Out: WS-HAS-OPT,
 *> WS-OPT-RESULT.
 FIND-OPTION.
     MOVE "N" TO WS-HAS-OPT
     MOVE SPACES TO WS-OPT-RESULT
     PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-OPT-COUNT
         IF WS-OPT-NAME(WS-J) = WS-WANT
            OR (WS-WANT-2 NOT = SPACES AND WS-OPT-NAME(WS-J) = WS-WANT-2)
             MOVE "Y" TO WS-HAS-OPT
             MOVE WS-OPT-VALUE(WS-J) TO WS-OPT-RESULT
         END-IF
     END-PERFORM.

 SEED-IF-ASKED.
     MOVE "seed" TO WS-WANT
     MOVE SPACES TO WS-WANT-2
     PERFORM FIND-OPTION
     IF WS-HAS-OPT = "Y" AND WS-RC = 0
         CALL "Larabol::seed"
         MOVE RETURN-CODE TO WS-RC
     END-IF.

 SHOW-VERSION.
     IF WS-COLORS = "Y"
         DISPLAY "Larabol Framework " X"1B" "[32m" FUNCTION TRIM(WS-VERSION)
                 X"1B" "[0m"
     ELSE
         DISPLAY "Larabol Framework " FUNCTION TRIM(WS-VERSION)
     END-IF.

 COMMAND-LIST.
     PERFORM SHOW-VERSION
     DISPLAY " "
     PERFORM HEADING-USAGE
     DISPLAY "  command [options] [arguments]"
     DISPLAY " "
     MOVE "Available commands:" TO WS-VALUE
     PERFORM YELLOW-LINE
     MOVE "about" TO WS-LEFT
     MOVE "Display basic information about your application" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "inspire" TO WS-LEFT
     MOVE "Display an inspiring quote" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "list" TO WS-LEFT
     MOVE "List commands" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "migrate" TO WS-LEFT
     MOVE "Run the database migrations" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "serve" TO WS-LEFT
     MOVE "Serve the application on the COBOL development server" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "test" TO WS-LEFT
     MOVE "Run the application tests" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE " db" TO WS-VALUE
     PERFORM YELLOW-LINE
     MOVE "db:seed" TO WS-LEFT
     MOVE "Seed the database with records" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE " make" TO WS-VALUE
     PERFORM YELLOW-LINE
     MOVE "make:controller" TO WS-LEFT
     MOVE "Create a new controller program" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "make:middleware" TO WS-LEFT
     MOVE "Create a new middleware program" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "make:migration" TO WS-LEFT
     MOVE "Create a new migration file" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "make:model" TO WS-LEFT
     MOVE "Create a new Eloquent model program" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "make:seeder" TO WS-LEFT
     MOVE "Create a new seeder program" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "make:test" TO WS-LEFT
     MOVE "Create a new test program" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE " migrate" TO WS-VALUE
     PERFORM YELLOW-LINE
     MOVE "migrate:fresh" TO WS-LEFT
     MOVE "Drop all tables and re-run all migrations" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "migrate:refresh" TO WS-LEFT
     MOVE "Reset and re-run all migrations" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "migrate:reset" TO WS-LEFT
     MOVE "Rollback all database migrations" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "migrate:rollback" TO WS-LEFT
     MOVE "Rollback the last database migration" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE "migrate:status" TO WS-LEFT
     MOVE "Show the status of each migration" TO WS-VALUE
     PERFORM LIST-ENTRY
     MOVE " route" TO WS-VALUE
     PERFORM YELLOW-LINE
     MOVE "route:list" TO WS-LEFT
     MOVE "List all registered routes" TO WS-VALUE
     PERFORM LIST-ENTRY.

 HEADING-USAGE.
     MOVE "Usage:" TO WS-VALUE
     PERFORM YELLOW-LINE.

 YELLOW-LINE.
     IF WS-COLORS = "Y"
         DISPLAY X"1B" "[33m" FUNCTION TRIM(WS-VALUE TRAILING) X"1B" "[0m"
     ELSE
         DISPLAY FUNCTION TRIM(WS-VALUE TRAILING)
     END-IF.

 LIST-ENTRY.
     IF WS-COLORS = "Y"
         DISPLAY "  " X"1B" "[32m" WS-LEFT(1:18) X"1B" "[0m"
                 FUNCTION TRIM(WS-VALUE)
     ELSE
         DISPLAY "  " WS-LEFT(1:18) FUNCTION TRIM(WS-VALUE)
     END-IF.

 COMMAND-ABOUT.
     DISPLAY " "
     CALL "Console::section" USING "Environment"
     CALL "Config::get" USING "app.name" WS-VALUE
     CALL "Console::twoColumn" USING "Application Name" WS-VALUE
     CALL "Console::twoColumn" USING "Larabol Version" WS-VERSION
     CALL "Console::twoColumn" USING "COBOL Version" "GnuCOBOL 3.2"
     CALL "Console::twoColumn" USING "PHP Version" "None. Not one line."
     CALL "Config::get" USING "app.env" WS-VALUE
     CALL "Console::twoColumn" USING "Environment" WS-VALUE
     IF APP-DEBUG
         CALL "Console::twoColumn" USING "Debug Mode" "ENABLED"
     ELSE
         CALL "Console::twoColumn" USING "Debug Mode" "OFF"
     END-IF
     CALL "Config::get" USING "app.url" WS-VALUE
     CALL "Console::twoColumn" USING "URL" WS-VALUE
     CALL "Console::twoColumn" USING "Timezone" "UTC"
     CALL "Console::twoColumn" USING "Locale" "en"
     CALL "Console::twoColumn" USING "Line Width" "80 columns"
     DISPLAY " "
     CALL "Console::section" USING "Drivers"
     CALL "Console::twoColumn" USING "Database" "isam (GnuCOBOL indexed files)"
     CALL "Console::twoColumn" USING "Database Path" APP-DB-PATH
     CALL "Console::twoColumn" USING "Logs" "single"
     CALL "Console::twoColumn" USING "Session" "file"
     MOVE RT-COUNT TO WS-COUNT-EDIT
     MOVE SPACES TO WS-VALUE
     MOVE FUNCTION TRIM(WS-COUNT-EDIT) TO WS-VALUE
     CALL "Console::twoColumn" USING "Routes" WS-VALUE
     DISPLAY " ".

 COMMAND-INSPIRE.
     CALL "Larabol::microtime" USING WS-MICROS
     COMPUTE WS-PICK = FUNCTION MOD(WS-MICROS / 1000, 8) + 1
     DISPLAY " "
     DISPLAY "  " X"E2809C" " " FUNCTION TRIM(WS-QUOTE-TEXT(WS-PICK)) " " X"E2809D"
     IF WS-COLORS = "Y"
         DISPLAY "  " X"1B" "[90m" X"E28094" " "
                 FUNCTION TRIM(WS-QUOTE-BY(WS-PICK)) X"1B" "[0m"
     ELSE
         DISPLAY "  " X"E28094" " " FUNCTION TRIM(WS-QUOTE-BY(WS-PICK))
     END-IF
     DISPLAY " ".

 COMMAND-SERVE.
     MOVE "host" TO WS-WANT
     MOVE SPACES TO WS-WANT-2
     PERFORM FIND-OPTION
     MOVE WS-OPT-RESULT TO WS-VALUE
     MOVE "port" TO WS-WANT
     PERFORM FIND-OPTION
     CALL "Larabol::serve" USING WS-VALUE WS-OPT-RESULT
     MOVE RETURN-CODE TO WS-RC.

 COMMAND-TEST.
     MOVE "filter" TO WS-WANT
     MOVE SPACES TO WS-WANT-2
     PERFORM FIND-OPTION
     CALL "Larabol::test-runner" USING WS-OPT-RESULT
     MOVE RETURN-CODE TO WS-RC.

 COMMAND-ROUTE-LIST.
     IF RT-COUNT = 0
         CALL "Console::error" USING "Your application doesn't have any routes."
         EXIT PARAGRAPH
     END-IF
     DISPLAY " "
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RT-COUNT
         MOVE SPACES TO WS-METHOD WS-URI WS-LEFT WS-RIGHT-PLAIN WS-RIGHT-SHOWN
         IF RT-METHOD(WS-I) = "GET"
             MOVE "GET|HEAD" TO WS-METHOD
         ELSE
             MOVE RT-METHOD(WS-I) TO WS-METHOD
         END-IF
         IF RT-URI(WS-I) = "/"
             MOVE "/" TO WS-URI
         ELSE
             IF RT-URI(WS-I)(1:1) = "/"
                 MOVE RT-URI(WS-I)(2:) TO WS-URI
             ELSE
                 MOVE RT-URI(WS-I) TO WS-URI
             END-IF
         END-IF
         STRING WS-METHOD(1:15) FUNCTION TRIM(WS-URI)
             DELIMITED BY SIZE INTO WS-LEFT
         IF RT-NAME(WS-I) NOT = SPACES
             STRING FUNCTION TRIM(RT-NAME(WS-I)) " > "
                    FUNCTION TRIM(RT-ACTION(WS-I))
                 DELIMITED BY SIZE INTO WS-RIGHT-PLAIN
             STRING FUNCTION TRIM(RT-NAME(WS-I)) " " X"E280BA" " "
                    FUNCTION TRIM(RT-ACTION(WS-I))
                 DELIMITED BY SIZE INTO WS-RIGHT-SHOWN
         ELSE
             MOVE RT-ACTION(WS-I) TO WS-RIGHT-PLAIN WS-RIGHT-SHOWN
         END-IF
         CALL "Larabol::console-dots" USING WS-LEFT " " WS-RIGHT-PLAIN
              WS-RIGHT-SHOWN
     END-PERFORM
     DISPLAY " "
     MOVE RT-COUNT TO WS-COUNT-EDIT
     MOVE SPACES TO WS-VALUE
     STRING "Showing [" FUNCTION TRIM(WS-COUNT-EDIT) "] routes"
         DELIMITED BY SIZE INTO WS-VALUE
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-VALUE) TO WS-FOOT-LEN
     MOVE SPACES TO WS-FOOTER
     MOVE WS-VALUE(1:WS-FOOT-LEN) TO WS-FOOTER(80 - WS-FOOT-LEN:WS-FOOT-LEN)
     IF WS-COLORS = "Y"
         DISPLAY WS-FOOTER(1:79 - WS-FOOT-LEN) X"1B" "[34;1m"
                 WS-VALUE(1:WS-FOOT-LEN) X"1B" "[0m"
     ELSE
         DISPLAY FUNCTION TRIM(WS-FOOTER TRAILING)
     END-IF
     DISPLAY " ".

 COMMAND-MAKE.
     IF WS-POS-COUNT = 0
         MOVE SPACES TO WS-MESSAGE
         STRING 'Not enough arguments (missing: "name"). Try: ./artisan '
                FUNCTION TRIM(WS-COMMAND) " Name"
             DELIMITED BY SIZE INTO WS-MESSAGE
         CALL "Console::error" USING WS-MESSAGE
         MOVE 1 TO WS-RC
         EXIT PARAGRAPH
     END-IF
     MOVE SPACES TO WS-FLAGS
     MOVE "," TO WS-FLAGS(1:1)
     MOVE "resource" TO WS-WANT
     MOVE "r" TO WS-WANT-2
     PERFORM FIND-OPTION
     IF WS-HAS-OPT = "Y"
         MOVE SPACES TO WS-VALUE
         STRING WS-FLAGS DELIMITED BY SPACE "resource," DELIMITED BY SIZE
             INTO WS-VALUE
         MOVE WS-VALUE TO WS-FLAGS
     END-IF
     MOVE "api" TO WS-WANT
     MOVE SPACES TO WS-WANT-2
     PERFORM FIND-OPTION
     IF WS-HAS-OPT = "Y"
         MOVE SPACES TO WS-VALUE
         STRING WS-FLAGS DELIMITED BY SPACE "api," DELIMITED BY SIZE
             INTO WS-VALUE
         MOVE WS-VALUE TO WS-FLAGS
     END-IF
     MOVE "migration" TO WS-WANT
     MOVE "m" TO WS-WANT-2
     PERFORM FIND-OPTION
     IF WS-HAS-OPT = "Y"
         MOVE SPACES TO WS-VALUE
         STRING WS-FLAGS DELIMITED BY SPACE "migration," DELIMITED BY SIZE
             INTO WS-VALUE
         MOVE WS-VALUE TO WS-FLAGS
     END-IF
     MOVE "unit" TO WS-WANT
     MOVE "u" TO WS-WANT-2
     PERFORM FIND-OPTION
     IF WS-HAS-OPT = "Y"
         MOVE SPACES TO WS-VALUE
         STRING WS-FLAGS DELIMITED BY SPACE "unit," DELIMITED BY SIZE
             INTO WS-VALUE
         MOVE WS-VALUE TO WS-FLAGS
     END-IF
     CALL "Larabol::make" USING WS-COMMAND(6:) WS-POS(1) WS-FLAGS
     MOVE RETURN-CODE TO WS-RC.
 END PROGRAM "Artisan::handle".
