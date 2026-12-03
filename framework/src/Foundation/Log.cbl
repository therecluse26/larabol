*> ===============================================================
*> Larabol Foundation: logging.
*>
*>   CALL "Log::info" USING "Guestbook entry created".
*>
*> Lines go to storage/logs/larabol.log in Laravel's format:
*>   [2026-12-03 10:45:01] local.INFO: Guestbook entry created
*> ===============================================================

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::log".
 ENVIRONMENT DIVISION.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT LOG-FILE ASSIGN TO WS-PATH
         ORGANIZATION IS LINE SEQUENTIAL
         FILE STATUS IS WS-FS.
 DATA DIVISION.
 FILE SECTION.
 FD LOG-FILE.
 01 LOG-REC               PIC X(4200).
 WORKING-STORAGE SECTION.
 COPY "lb-app.cpy".
 01 WS-PATH              PIC X(256) VALUE "storage/logs/larabol.log".
 01 WS-FS                PIC XX.
 01 WS-NOW               PIC X(19).
 01 WS-ENV               PIC X(32).
 LINKAGE SECTION.
 01 L-LEVEL              PIC X ANY LENGTH.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-LEVEL L-MESSAGE.
     IF APP-RUNNING-TESTS
         GOBACK
     END-IF
     CALL "Larabol::now" USING WS-NOW
     CALL "Config::get" USING "app.env" WS-ENV
     OPEN EXTEND LOG-FILE
     IF WS-FS NOT = "00"
         CALL "Larabol::mkdir-p" USING "storage/logs"
         OPEN OUTPUT LOG-FILE
     END-IF
     IF WS-FS = "00"
         MOVE SPACES TO LOG-REC
         STRING "[" WS-NOW "] " FUNCTION TRIM(WS-ENV) "."
                FUNCTION TRIM(L-LEVEL) ": " FUNCTION TRIM(L-MESSAGE TRAILING)
                DELIMITED BY SIZE INTO LOG-REC
         WRITE LOG-REC
         CLOSE LOG-FILE
     END-IF
     MOVE 0 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::log".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Log::info".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MESSAGE.
     CALL "Larabol::log" USING "INFO" L-MESSAGE
     GOBACK.
 END PROGRAM "Log::info".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Log::debug".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MESSAGE.
     CALL "Larabol::log" USING "DEBUG" L-MESSAGE
     GOBACK.
 END PROGRAM "Log::debug".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Log::warning".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MESSAGE.
     CALL "Larabol::log" USING "WARNING" L-MESSAGE
     GOBACK.
 END PROGRAM "Log::warning".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Log::error".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-MESSAGE            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-MESSAGE.
     CALL "Larabol::log" USING "ERROR" L-MESSAGE
     GOBACK.
 END PROGRAM "Log::error".
