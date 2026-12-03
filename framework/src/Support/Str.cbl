*> ===============================================================
*> Larabol Support: string helpers.
*>
*> Lengths cross program boundaries as PIC S9(9) COMP-5. Text
*> parameters are PIC X ANY LENGTH, so callers can pass literals.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::urldecode  SRC SRC-LEN DST DST-LEN
*> Decodes application/x-www-form-urlencoded text.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::urldecode".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-HI                PIC S9(4) COMP-5.
 01 WS-LO                PIC S9(4) COMP-5.
 01 WS-HEX-CHAR          PIC X.
 01 WS-NIBBLE            PIC S9(4) COMP-5.
 01 WS-OK                PIC X.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-SRC-LEN            PIC S9(9) COMP-5.
 01 L-DST                PIC X ANY LENGTH.
 01 L-DST-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-SRC L-SRC-LEN L-DST L-DST-LEN.
     MOVE 0 TO L-DST-LEN
     MOVE FUNCTION LENGTH(L-DST) TO WS-CAP
     MOVE SPACES TO L-DST
     MOVE 1 TO WS-I
     PERFORM UNTIL WS-I > L-SRC-LEN OR L-DST-LEN >= WS-CAP
         MOVE L-SRC(WS-I:1) TO WS-C
         EVALUATE TRUE
             WHEN WS-C = "+"
                 ADD 1 TO L-DST-LEN
                 MOVE SPACE TO L-DST(L-DST-LEN:1)
                 ADD 1 TO WS-I
             WHEN WS-C = "%" AND WS-I + 2 <= L-SRC-LEN
                 MOVE "Y" TO WS-OK
                 MOVE L-SRC(WS-I + 1:1) TO WS-HEX-CHAR
                 PERFORM HEX-VALUE
                 MOVE WS-NIBBLE TO WS-HI
                 MOVE L-SRC(WS-I + 2:1) TO WS-HEX-CHAR
                 PERFORM HEX-VALUE
                 MOVE WS-NIBBLE TO WS-LO
                 ADD 1 TO L-DST-LEN
                 IF WS-OK = "Y"
                     MOVE FUNCTION CHAR(WS-HI * 16 + WS-LO + 1)
                       TO L-DST(L-DST-LEN:1)
                     ADD 3 TO WS-I
                 ELSE
                     MOVE "%" TO L-DST(L-DST-LEN:1)
                     ADD 1 TO WS-I
                 END-IF
             WHEN OTHER
                 ADD 1 TO L-DST-LEN
                 MOVE WS-C TO L-DST(L-DST-LEN:1)
                 ADD 1 TO WS-I
         END-EVALUATE
     END-PERFORM
     GOBACK.

 HEX-VALUE.
     EVALUATE TRUE
         WHEN WS-HEX-CHAR >= "0" AND WS-HEX-CHAR <= "9"
             COMPUTE WS-NIBBLE = FUNCTION ORD(WS-HEX-CHAR)
                               - FUNCTION ORD("0")
         WHEN WS-HEX-CHAR >= "A" AND WS-HEX-CHAR <= "F"
             COMPUTE WS-NIBBLE = FUNCTION ORD(WS-HEX-CHAR)
                               - FUNCTION ORD("A") + 10
         WHEN WS-HEX-CHAR >= "a" AND WS-HEX-CHAR <= "f"
             COMPUTE WS-NIBBLE = FUNCTION ORD(WS-HEX-CHAR)
                               - FUNCTION ORD("a") + 10
         WHEN OTHER
             MOVE 0 TO WS-NIBBLE
             MOVE "N" TO WS-OK
     END-EVALUATE.
 END PROGRAM "Larabol::urldecode".

*> ---------------------------------------------------------------
*> Larabol::urlencode  SRC SRC-LEN DST DST-LEN
*> Percent-encodes everything except A-Z a-z 0-9 - _ . ~
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::urlencode".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-BYTE              PIC S9(4) COMP-5.
 01 WS-HEX               PIC X(16) VALUE "0123456789ABCDEF".
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-SRC-LEN            PIC S9(9) COMP-5.
 01 L-DST                PIC X ANY LENGTH.
 01 L-DST-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-SRC L-SRC-LEN L-DST L-DST-LEN.
     MOVE 0 TO L-DST-LEN
     MOVE FUNCTION LENGTH(L-DST) TO WS-CAP
     MOVE SPACES TO L-DST
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > L-SRC-LEN OR L-DST-LEN + 3 > WS-CAP
         MOVE L-SRC(WS-I:1) TO WS-C
         IF (WS-C >= "A" AND WS-C <= "Z") OR (WS-C >= "a" AND WS-C <= "z")
            OR (WS-C >= "0" AND WS-C <= "9")
            OR WS-C = "-" OR WS-C = "_" OR WS-C = "." OR WS-C = "~"
             ADD 1 TO L-DST-LEN
             MOVE WS-C TO L-DST(L-DST-LEN:1)
         ELSE
             COMPUTE WS-BYTE = FUNCTION ORD(WS-C) - 1
             ADD 1 TO L-DST-LEN
             MOVE "%" TO L-DST(L-DST-LEN:1)
             ADD 1 TO L-DST-LEN
             MOVE WS-HEX(WS-BYTE / 16 + 1:1) TO L-DST(L-DST-LEN:1)
             ADD 1 TO L-DST-LEN
             MOVE WS-HEX(FUNCTION MOD(WS-BYTE, 16) + 1:1)
               TO L-DST(L-DST-LEN:1)
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::urlencode".

*> ---------------------------------------------------------------
*> Larabol::escape-html  SRC SRC-LEN DST DST-LEN
*> The COBOL twin of PHP's htmlspecialchars(ENT_QUOTES).
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::escape-html".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-ENTITY            PIC X(8).
 01 WS-ENTITY-LEN        PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-SRC-LEN            PIC S9(9) COMP-5.
 01 L-DST                PIC X ANY LENGTH.
 01 L-DST-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-SRC L-SRC-LEN L-DST L-DST-LEN.
     MOVE 0 TO L-DST-LEN
     MOVE FUNCTION LENGTH(L-DST) TO WS-CAP
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > L-SRC-LEN OR L-DST-LEN + 6 > WS-CAP
         MOVE L-SRC(WS-I:1) TO WS-C
         MOVE 0 TO WS-ENTITY-LEN
         EVALUATE WS-C
             WHEN "&"  MOVE "&amp;"  TO WS-ENTITY MOVE 5 TO WS-ENTITY-LEN
             WHEN "<"  MOVE "&lt;"   TO WS-ENTITY MOVE 4 TO WS-ENTITY-LEN
             WHEN ">"  MOVE "&gt;"   TO WS-ENTITY MOVE 4 TO WS-ENTITY-LEN
             WHEN '"'  MOVE "&quot;" TO WS-ENTITY MOVE 6 TO WS-ENTITY-LEN
             WHEN "'"  MOVE "&#039;" TO WS-ENTITY MOVE 6 TO WS-ENTITY-LEN
         END-EVALUATE
         IF WS-ENTITY-LEN > 0
             MOVE WS-ENTITY(1:WS-ENTITY-LEN)
               TO L-DST(L-DST-LEN + 1:WS-ENTITY-LEN)
             ADD WS-ENTITY-LEN TO L-DST-LEN
         ELSE
             ADD 1 TO L-DST-LEN
             MOVE WS-C TO L-DST(L-DST-LEN:1)
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::escape-html".

*> ---------------------------------------------------------------
*> Larabol::escape-json  SRC SRC-LEN DST DST-LEN
*> Escapes text for use inside a JSON string. No quotes added.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::escape-json".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-BYTE              PIC S9(4) COMP-5.
 01 WS-HEX               PIC X(16) VALUE "0123456789abcdef".
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-SRC-LEN            PIC S9(9) COMP-5.
 01 L-DST                PIC X ANY LENGTH.
 01 L-DST-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-SRC L-SRC-LEN L-DST L-DST-LEN.
     MOVE 0 TO L-DST-LEN
     MOVE FUNCTION LENGTH(L-DST) TO WS-CAP
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > L-SRC-LEN OR L-DST-LEN + 6 > WS-CAP
         MOVE L-SRC(WS-I:1) TO WS-C
         COMPUTE WS-BYTE = FUNCTION ORD(WS-C) - 1
         EVALUATE TRUE
             WHEN WS-C = '"'
                 MOVE '\"' TO L-DST(L-DST-LEN + 1:2)
                 ADD 2 TO L-DST-LEN
             WHEN WS-C = "\"
                 MOVE "\\" TO L-DST(L-DST-LEN + 1:2)
                 ADD 2 TO L-DST-LEN
             WHEN WS-BYTE = 10
                 MOVE "\n" TO L-DST(L-DST-LEN + 1:2)
                 ADD 2 TO L-DST-LEN
             WHEN WS-BYTE = 13
                 MOVE "\r" TO L-DST(L-DST-LEN + 1:2)
                 ADD 2 TO L-DST-LEN
             WHEN WS-BYTE = 9
                 MOVE "\t" TO L-DST(L-DST-LEN + 1:2)
                 ADD 2 TO L-DST-LEN
             WHEN WS-BYTE < 32
                 MOVE "\u00" TO L-DST(L-DST-LEN + 1:4)
                 MOVE WS-HEX(WS-BYTE / 16 + 1:1) TO L-DST(L-DST-LEN + 5:1)
                 MOVE WS-HEX(FUNCTION MOD(WS-BYTE, 16) + 1:1)
                   TO L-DST(L-DST-LEN + 6:1)
                 ADD 6 TO L-DST-LEN
             WHEN OTHER
                 ADD 1 TO L-DST-LEN
                 MOVE WS-C TO L-DST(L-DST-LEN:1)
         END-EVALUATE
     END-PERFORM
     GOBACK.
 END PROGRAM "Larabol::escape-json".

*> ---------------------------------------------------------------
*> Str::random  DST
*> Fills DST with random letters and digits from getrandom(2).
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Str::random".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-ALPHABET          PIC X(62) VALUE
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789".
 01 WS-BYTES             PIC X(256).
 01 WS-N                 PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-RC                PIC S9(18) COMP-5.
 01 WS-BYTE              PIC S9(4) COMP-5.
 LINKAGE SECTION.
 01 L-DST                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-DST.
     MOVE FUNCTION LENGTH(L-DST) TO WS-N
     IF WS-N > 256
         MOVE 256 TO WS-N
     END-IF
     CALL "getrandom" USING BY REFERENCE WS-BYTES
                            BY VALUE WS-N
                            BY VALUE 0
                      RETURNING WS-RC
     END-CALL
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
         COMPUTE WS-BYTE = FUNCTION ORD(WS-BYTES(WS-I:1)) - 1
         MOVE WS-ALPHABET(FUNCTION MOD(WS-BYTE, 62) + 1:1) TO L-DST(WS-I:1)
     END-PERFORM
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Str::random".

*> ---------------------------------------------------------------
*> Str::snake  SRC DST      "BlogPost" -> "blog_post"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Str::snake".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-OUT               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-DST                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SRC L-DST.
     MOVE SPACES TO L-DST
     MOVE FUNCTION STORED-CHAR-LENGTH(L-SRC) TO WS-LEN
     MOVE 0 TO WS-OUT
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-LEN OR WS-OUT + 2 > FUNCTION LENGTH(L-DST)
         MOVE L-SRC(WS-I:1) TO WS-C
         IF WS-C >= "A" AND WS-C <= "Z"
             IF WS-OUT > 0 AND L-DST(WS-OUT:1) NOT = "_"
                 ADD 1 TO WS-OUT
                 MOVE "_" TO L-DST(WS-OUT:1)
             END-IF
             ADD 1 TO WS-OUT
             MOVE FUNCTION LOWER-CASE(WS-C) TO L-DST(WS-OUT:1)
         ELSE
             IF WS-C = "-" OR WS-C = SPACE
                 MOVE "_" TO WS-C
             END-IF
             ADD 1 TO WS-OUT
             MOVE WS-C TO L-DST(WS-OUT:1)
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Str::snake".

*> ---------------------------------------------------------------
*> Str::studly  SRC DST     "blog_post" -> "BlogPost"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Str::studly".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-OUT               PIC S9(9) COMP-5.
 01 WS-C                 PIC X.
 01 WS-UPPER-NEXT        PIC X.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-DST                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SRC L-DST.
     MOVE SPACES TO L-DST
     MOVE FUNCTION STORED-CHAR-LENGTH(L-SRC) TO WS-LEN
     MOVE 0 TO WS-OUT
     MOVE "Y" TO WS-UPPER-NEXT
     PERFORM VARYING WS-I FROM 1 BY 1
             UNTIL WS-I > WS-LEN OR WS-OUT >= FUNCTION LENGTH(L-DST)
         MOVE L-SRC(WS-I:1) TO WS-C
         IF WS-C = "_" OR WS-C = "-" OR WS-C = SPACE
             MOVE "Y" TO WS-UPPER-NEXT
         ELSE
             ADD 1 TO WS-OUT
             IF WS-UPPER-NEXT = "Y"
                 MOVE FUNCTION UPPER-CASE(WS-C) TO L-DST(WS-OUT:1)
                 MOVE "N" TO WS-UPPER-NEXT
             ELSE
                 MOVE WS-C TO L-DST(WS-OUT:1)
             END-IF
         END-IF
     END-PERFORM
     GOBACK.
 END PROGRAM "Str::studly".

*> ---------------------------------------------------------------
*> Str::plural  SRC DST     "entry" -> "entries", "post" -> "posts"
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Str::plural".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-LAST              PIC X.
 01 WS-LAST2             PIC XX.
 01 WS-PREV              PIC X.
 01 WS-WORD              PIC X(64).
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-DST                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SRC L-DST.
     MOVE SPACES TO L-DST
     MOVE L-SRC TO WS-WORD
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-WORD) TO WS-LEN
     IF WS-LEN = 0
         GOBACK
     END-IF
     MOVE WS-WORD(WS-LEN:1) TO WS-LAST
     IF WS-LEN > 1
         MOVE WS-WORD(WS-LEN - 1:2) TO WS-LAST2
         MOVE WS-WORD(WS-LEN - 1:1) TO WS-PREV
     ELSE
         MOVE SPACES TO WS-LAST2
         MOVE SPACE TO WS-PREV
     END-IF
     EVALUATE TRUE
         WHEN WS-LAST = "y" AND WS-LEN > 1
              AND WS-PREV NOT = "a" AND WS-PREV NOT = "e"
              AND WS-PREV NOT = "o" AND WS-PREV NOT = "u"
             STRING WS-WORD(1:WS-LEN - 1) "ies" DELIMITED BY SIZE INTO L-DST
         WHEN WS-LAST = "s" OR WS-LAST = "x" OR WS-LAST = "z"
              OR WS-LAST2 = "ch" OR WS-LAST2 = "sh"
             STRING WS-WORD(1:WS-LEN) "es" DELIMITED BY SIZE INTO L-DST
         WHEN OTHER
             STRING WS-WORD(1:WS-LEN) "s" DELIMITED BY SIZE INTO L-DST
     END-EVALUATE
     GOBACK.
 END PROGRAM "Str::plural".

*> ---------------------------------------------------------------
*> Larabol::now  DST     "2026-12-03 10:45:01" (local time)
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::now".
*> The current time in UTC as "YYYY-MM-DD HH:MM:SS". Laravel uses
*> UTC by default, so Larabol does too.
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-EPOCH             PIC S9(18) COMP-5.
 01 WS-DAYS              PIC S9(18) COMP-5.
 01 WS-SECS              PIC S9(18) COMP-5.
 01 WS-DATE              PIC 9(8).
 01 WS-HH                PIC 99.
 01 WS-MI                PIC 99.
 01 WS-SS                PIC 99.
 LINKAGE SECTION.
 01 L-DST                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-DST.
     CALL "Larabol::epoch" USING WS-EPOCH
     DIVIDE WS-EPOCH BY 86400 GIVING WS-DAYS REMAINDER WS-SECS
     COMPUTE WS-DATE = FUNCTION DATE-OF-INTEGER(
         FUNCTION INTEGER-OF-DATE(19700101) + WS-DAYS)
     COMPUTE WS-HH = WS-SECS / 3600
     COMPUTE WS-MI = FUNCTION MOD(WS-SECS, 3600) / 60
     COMPUTE WS-SS = FUNCTION MOD(WS-SECS, 60)
     MOVE SPACES TO L-DST
     STRING WS-DATE(1:4) "-" WS-DATE(5:2) "-" WS-DATE(7:2) " "
            WS-HH ":" WS-MI ":" WS-SS
            DELIMITED BY SIZE INTO L-DST
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::now".

*> ---------------------------------------------------------------
*> Larabol::epoch SECONDS    Seconds since 1970-01-01 UTC.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::epoch".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-T                 PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-SECONDS            PIC S9(18) COMP-5.
 PROCEDURE DIVISION USING L-SECONDS.
     CALL "time" USING BY VALUE 0 RETURNING WS-T
     MOVE WS-T TO L-SECONDS
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::epoch".

*> ---------------------------------------------------------------
*> Larabol::microtime MICROSECONDS    For timers, like microtime().
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::microtime".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-TIMEVAL.
    05 WS-TV-SEC         PIC S9(18) COMP-5.
    05 WS-TV-USEC        PIC S9(18) COMP-5.
 LINKAGE SECTION.
 01 L-MICROS             PIC S9(18) COMP-5.
 PROCEDURE DIVISION USING L-MICROS.
     CALL "gettimeofday" USING WS-TIMEVAL BY VALUE 0
     COMPUTE L-MICROS = WS-TV-SEC * 1000000 + WS-TV-USEC
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::microtime".

*> ---------------------------------------------------------------
*> Larabol::int-text  NUM DST DST-LEN
*> Formats a whole number without leading zeros: 42, -7, 0.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::int-text".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-EDIT              PIC -(19)9.
 01 WS-TEXT              PIC X(20).
 01 WS-LEAD              PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-NUM                PIC S9(18) COMP-5.
 01 L-DST                PIC X ANY LENGTH.
 01 L-DST-LEN            PIC S9(9) COMP-5.
 PROCEDURE DIVISION USING L-NUM L-DST L-DST-LEN.
     MOVE L-NUM TO WS-EDIT
     MOVE WS-EDIT TO WS-TEXT
     MOVE 0 TO WS-LEAD
     INSPECT WS-TEXT TALLYING WS-LEAD FOR LEADING SPACES
     MOVE SPACES TO L-DST
     COMPUTE L-DST-LEN = 20 - WS-LEAD
     MOVE WS-TEXT(WS-LEAD + 1:L-DST-LEN) TO L-DST
     GOBACK.
 END PROGRAM "Larabol::int-text".

*> ---------------------------------------------------------------
*> Larabol::is-integer  SRC FLAG
*> FLAG is "Y" when SRC (trimmed) is an optional sign and digits.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::is-integer".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-TEXT              PIC X(64).
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-START             PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-SRC L-FLAG.
     MOVE FUNCTION TRIM(L-SRC) TO WS-TEXT
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-TEXT) TO WS-LEN
     MOVE "N" TO L-FLAG
     IF WS-LEN = 0 OR WS-LEN > 18
         GOBACK
     END-IF
     MOVE 1 TO WS-START
     IF WS-TEXT(1:1) = "-" OR WS-TEXT(1:1) = "+"
         MOVE 2 TO WS-START
         IF WS-LEN = 1
             GOBACK
         END-IF
     END-IF
     PERFORM VARYING WS-I FROM WS-START BY 1 UNTIL WS-I > WS-LEN
         IF WS-TEXT(WS-I:1) < "0" OR WS-TEXT(WS-I:1) > "9"
             GOBACK
         END-IF
     END-PERFORM
     MOVE "Y" TO L-FLAG
     GOBACK.
 END PROGRAM "Larabol::is-integer".

*> ---------------------------------------------------------------
*> Larabol::is-numeric  SRC FLAG
*> Like is-integer, but one decimal point is allowed.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::is-numeric".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-TEXT              PIC X(64).
 01 WS-LEN               PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 01 WS-START             PIC S9(9) COMP-5.
 01 WS-DOTS              PIC S9(9) COMP-5.
 01 WS-DIGITS            PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SRC                PIC X ANY LENGTH.
 01 L-FLAG               PIC X.
 PROCEDURE DIVISION USING L-SRC L-FLAG.
     MOVE FUNCTION TRIM(L-SRC) TO WS-TEXT
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-TEXT) TO WS-LEN
     MOVE "N" TO L-FLAG
     IF WS-LEN = 0 OR WS-LEN > 30
         GOBACK
     END-IF
     MOVE 1 TO WS-START
     IF WS-TEXT(1:1) = "-" OR WS-TEXT(1:1) = "+"
         MOVE 2 TO WS-START
     END-IF
     MOVE 0 TO WS-DOTS WS-DIGITS
     PERFORM VARYING WS-I FROM WS-START BY 1 UNTIL WS-I > WS-LEN
         EVALUATE TRUE
             WHEN WS-TEXT(WS-I:1) = "."
                 ADD 1 TO WS-DOTS
             WHEN WS-TEXT(WS-I:1) >= "0" AND WS-TEXT(WS-I:1) <= "9"
                 ADD 1 TO WS-DIGITS
             WHEN OTHER
                 GOBACK
         END-EVALUATE
     END-PERFORM
     IF WS-DOTS <= 1 AND WS-DIGITS > 0
         MOVE "Y" TO L-FLAG
     END-IF
     GOBACK.
 END PROGRAM "Larabol::is-numeric".

*> ---------------------------------------------------------------
*> Str::replace SEARCH REPLACE SUBJECT RESULT
*> Str::replace('{{name}}', 'Grace', $subject). Trailing spaces of
*> each argument do not count. RESULT can be SUBJECT.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Str::replace".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-BUF               PIC X(16384).
 01 WS-OUT-LEN           PIC S9(9) COMP-5.
 01 WS-CAP               PIC S9(9) COMP-5.
 01 WS-SL                PIC S9(9) COMP-5.
 01 WS-RL                PIC S9(9) COMP-5.
 01 WS-N                 PIC S9(9) COMP-5.
 01 WS-I                 PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-SEARCH             PIC X ANY LENGTH.
 01 L-REPLACE            PIC X ANY LENGTH.
 01 L-SUBJECT            PIC X ANY LENGTH.
 01 L-RESULT             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-SEARCH L-REPLACE L-SUBJECT L-RESULT.
     MOVE FUNCTION STORED-CHAR-LENGTH(L-SEARCH) TO WS-SL
     MOVE FUNCTION STORED-CHAR-LENGTH(L-REPLACE) TO WS-RL
     MOVE FUNCTION STORED-CHAR-LENGTH(L-SUBJECT) TO WS-N
     MOVE FUNCTION LENGTH(L-RESULT) TO WS-CAP
     IF WS-CAP > LENGTH OF WS-BUF
         MOVE LENGTH OF WS-BUF TO WS-CAP
     END-IF
     MOVE SPACES TO WS-BUF
     MOVE 0 TO WS-OUT-LEN
     MOVE 1 TO WS-I
     PERFORM UNTIL WS-I > WS-N
         IF WS-SL > 0 AND WS-I + WS-SL - 1 <= WS-N
            AND L-SUBJECT(WS-I:WS-SL) = L-SEARCH(1:WS-SL)
             IF WS-RL > 0 AND WS-OUT-LEN + WS-RL <= WS-CAP
                 MOVE L-REPLACE(1:WS-RL) TO WS-BUF(WS-OUT-LEN + 1:WS-RL)
                 ADD WS-RL TO WS-OUT-LEN
             END-IF
             ADD WS-SL TO WS-I
         ELSE
             IF WS-OUT-LEN < WS-CAP
                 ADD 1 TO WS-OUT-LEN
                 MOVE L-SUBJECT(WS-I:1) TO WS-BUF(WS-OUT-LEN:1)
             END-IF
             ADD 1 TO WS-I
         END-IF
     END-PERFORM
     MOVE SPACES TO L-RESULT
     IF WS-OUT-LEN > 0
         MOVE WS-BUF(1:WS-OUT-LEN) TO L-RESULT
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Str::replace".
