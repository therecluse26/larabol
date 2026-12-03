*> ===============================================================
*> Larabol console output, in the style of Laravel's artisan.
*>
*>   Console::info TEXT              "   INFO  Running migrations."
*>   Console::warn TEXT / Console::error TEXT
*>   Console::task NAME DETAIL STATUS
*>                                   "  name ...... 3.21ms DONE"
*>   Console::twoColumn LEFT RIGHT   "  Left ............... Right"
*>   Console::section TITLE          "  Title ....................."
*>
*> Lines are 80 columns wide, like a punched card. Colors appear
*> only on a terminal, and NO_COLOR turns them off.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::console-colors FLAG    FLAG is "Y" when colors are on.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::console-colors".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-CHECKED           PIC X VALUE "N".
 01 WS-COLORS            PIC X VALUE "N".
 01 WS-TTY               PIC S9(9) COMP-5.
 01 WS-NO-COLOR          PIC X(16).
 LINKAGE SECTION.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-FLAG.
     IF WS-CHECKED = "N"
         MOVE "Y" TO WS-CHECKED
         CALL "isatty" USING BY VALUE 1 RETURNING WS-TTY
         MOVE SPACES TO WS-NO-COLOR
         ACCEPT WS-NO-COLOR FROM ENVIRONMENT "NO_COLOR"
             ON EXCEPTION
                 MOVE SPACES TO WS-NO-COLOR
         END-ACCEPT
         IF WS-TTY = 1 AND WS-NO-COLOR = SPACES
             MOVE "Y" TO WS-COLORS
         END-IF
     END-IF
     MOVE WS-COLORS TO L-FLAG
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::console-colors".

*> ---------------------------------------------------------------
*> Larabol::console-badge KIND TEXT
*> KIND is INFO, WARN, or ERROR.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::console-badge".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-COLORS            PIC X.
 01 WS-CODE              PIC X(8).
 01 WS-LINE              PIC X(1200).
 01 WS-KIND              PIC X(8).
 LINKAGE SECTION.
 01 L-KIND               PIC X ANY LENGTH.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-KIND L-TEXT.
     CALL "Larabol::console-colors" USING WS-COLORS
     MOVE L-KIND TO WS-KIND
     EVALUATE WS-KIND
         WHEN "INFO"
             MOVE "37;44" TO WS-CODE
         WHEN "WARN"
             MOVE "30;43" TO WS-CODE
         WHEN OTHER
             MOVE "37;41" TO WS-CODE
     END-EVALUATE
     MOVE SPACES TO WS-LINE
     IF WS-COLORS = "Y"
         STRING "  " X"1B" "[" FUNCTION TRIM(WS-CODE) ";1m "
                FUNCTION TRIM(WS-KIND) " " X"1B" "[0m "
                FUNCTION TRIM(L-TEXT)
             DELIMITED BY SIZE INTO WS-LINE
     ELSE
         STRING "   " FUNCTION TRIM(WS-KIND) "  " FUNCTION TRIM(L-TEXT)
             DELIMITED BY SIZE INTO WS-LINE
     END-IF
     DISPLAY " "
     DISPLAY FUNCTION TRIM(WS-LINE TRAILING)
     DISPLAY " "
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::console-badge".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::info".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT.
     CALL "Larabol::console-badge" USING "INFO" L-TEXT
     GOBACK.
 END PROGRAM "Console::info".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::warn".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT.
     CALL "Larabol::console-badge" USING "WARN" L-TEXT
     GOBACK.
 END PROGRAM "Console::warn".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::error".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TEXT.
     CALL "Larabol::console-badge" USING "ERROR" L-TEXT
     GOBACK.
 END PROGRAM "Console::error".

*> ---------------------------------------------------------------
*> Console::line [TEXT]
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::line".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING OPTIONAL L-TEXT.
     IF NUMBER-OF-CALL-PARAMETERS >= 1
         DISPLAY FUNCTION TRIM(L-TEXT TRAILING)
     ELSE
         DISPLAY " "
     END-IF
     GOBACK.
 END PROGRAM "Console::line".

*> ---------------------------------------------------------------
*> Larabol::console-dots LEFT LEFT-COLOR RIGHT-PLAIN RIGHT-SHOWN
*> The core of every dotted line. RIGHT-PLAIN is the text without
*> color codes, so the dots can be counted.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::console-dots".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-COLORS            PIC X.
 01 WS-LINE              PIC X(1024).
 01 WS-PTR               PIC S9(9) COMP-5.
 01 WS-LEFT-LEN          PIC S9(9) COMP-5.
 01 WS-RIGHT-LEN         PIC S9(9) COMP-5.
 01 WS-DOTS              PIC S9(9) COMP-5.
 01 WS-DOT-TEXT          PIC X(80) VALUE ALL ".".
 LINKAGE SECTION.
 01 L-LEFT               PIC X ANY LENGTH.
 01 L-LEFT-COLOR         PIC X ANY LENGTH.
 01 L-RIGHT-PLAIN        PIC X ANY LENGTH.
 01 L-RIGHT-SHOWN        PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-LEFT L-LEFT-COLOR L-RIGHT-PLAIN L-RIGHT-SHOWN.
     CALL "Larabol::console-colors" USING WS-COLORS
     MOVE FUNCTION STORED-CHAR-LENGTH(L-LEFT) TO WS-LEFT-LEN
     MOVE FUNCTION STORED-CHAR-LENGTH(L-RIGHT-PLAIN) TO WS-RIGHT-LEN
     COMPUTE WS-DOTS = 80 - 2 - WS-LEFT-LEN - 1 - 1 - WS-RIGHT-LEN
     IF WS-RIGHT-LEN = 0
         ADD 1 TO WS-DOTS
     END-IF
     IF WS-DOTS < 3
         MOVE 3 TO WS-DOTS
     END-IF
     MOVE SPACES TO WS-LINE
     MOVE 1 TO WS-PTR
     STRING "  " DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     IF WS-COLORS = "Y" AND L-LEFT-COLOR NOT = SPACES
         STRING X"1B" "[" FUNCTION TRIM(L-LEFT-COLOR) "m"
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     IF WS-LEFT-LEN > 0
         STRING L-LEFT(1:WS-LEFT-LEN)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     IF WS-COLORS = "Y"
         STRING X"1B" "[0m " X"1B" "[90m" WS-DOT-TEXT(1:WS-DOTS)
                X"1B" "[0m"
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     ELSE
         STRING " " WS-DOT-TEXT(1:WS-DOTS)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     IF WS-RIGHT-LEN > 0
         STRING " " FUNCTION TRIM(L-RIGHT-SHOWN TRAILING)
             DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
     END-IF
     DISPLAY WS-LINE(1:WS-PTR - 1)
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::console-dots".

*> ---------------------------------------------------------------
*> Console::task NAME DETAIL STATUS
*> DONE and Ran are green, FAIL is red, other words are yellow.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::task".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-COLORS            PIC X.
 01 WS-PLAIN             PIC X(256).
 01 WS-SHOWN             PIC X(320).
 01 WS-STATUS            PIC X(32).
 01 WS-CODE              PIC X(8).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-DETAIL             PIC X ANY LENGTH.
 01 L-STATUS             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-DETAIL L-STATUS.
     CALL "Larabol::console-colors" USING WS-COLORS
     MOVE FUNCTION TRIM(L-STATUS) TO WS-STATUS
     EVALUATE WS-STATUS
         WHEN "DONE"
         WHEN "Ran"
             MOVE "32;1" TO WS-CODE
         WHEN "FAIL"
             MOVE "31;1" TO WS-CODE
         WHEN OTHER
             MOVE "33;1" TO WS-CODE
     END-EVALUATE
     MOVE SPACES TO WS-PLAIN WS-SHOWN
     IF L-DETAIL = SPACES
         MOVE WS-STATUS TO WS-PLAIN
     ELSE
         STRING FUNCTION TRIM(L-DETAIL) " " FUNCTION TRIM(WS-STATUS)
             DELIMITED BY SIZE INTO WS-PLAIN
     END-IF
     IF WS-COLORS = "Y"
         IF L-DETAIL = SPACES
             STRING X"1B" "[" FUNCTION TRIM(WS-CODE) "m"
                    FUNCTION TRIM(WS-STATUS) X"1B" "[0m"
                 DELIMITED BY SIZE INTO WS-SHOWN
         ELSE
             STRING X"1B" "[90m" FUNCTION TRIM(L-DETAIL) X"1B" "[0m "
                    X"1B" "[" FUNCTION TRIM(WS-CODE) "m"
                    FUNCTION TRIM(WS-STATUS) X"1B" "[0m"
                 DELIMITED BY SIZE INTO WS-SHOWN
         END-IF
     ELSE
         MOVE WS-PLAIN TO WS-SHOWN
     END-IF
     CALL "Larabol::console-dots" USING L-NAME " " WS-PLAIN WS-SHOWN
     GOBACK.
 END PROGRAM "Console::task".

*> Console::twoColumn LEFT RIGHT
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::twoColumn".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-RIGHT             PIC X(512).
 LINKAGE SECTION.
 01 L-LEFT               PIC X ANY LENGTH.
 01 L-RIGHT              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-LEFT L-RIGHT.
     MOVE L-RIGHT TO WS-RIGHT
     CALL "Larabol::console-dots" USING L-LEFT " " L-RIGHT WS-RIGHT
     GOBACK.
 END PROGRAM "Console::twoColumn".

*> Console::section TITLE    A green title followed by dots.
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Console::section".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-TITLE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-TITLE.
     CALL "Larabol::console-dots" USING L-TITLE "32;1" " " " "
     GOBACK.
 END PROGRAM "Console::section".

*> ---------------------------------------------------------------
*> Larabol::format-ms MICROSECONDS TEXT    "3.21ms"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::format-ms".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-MS                PIC 9(9)V99.
 01 WS-EDIT              PIC Z(8)9.99.
 LINKAGE SECTION.
 01 L-MICROS             PIC S9(18) COMP-5.
 01 L-TEXT               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MICROS L-TEXT.
     IF L-MICROS < 0
         MOVE 0 TO WS-MS
     ELSE
         COMPUTE WS-MS ROUNDED = L-MICROS / 1000
     END-IF
     MOVE WS-MS TO WS-EDIT
     MOVE SPACES TO L-TEXT
     STRING FUNCTION TRIM(WS-EDIT) "ms" DELIMITED BY SIZE INTO L-TEXT
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::format-ms".
