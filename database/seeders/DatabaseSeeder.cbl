*> ===============================================================
*> DatabaseSeeder    ./artisan db:seed
*>                   ./artisan migrate:fresh --seed
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "DatabaseSeeder".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-SEED-DATA.
    05 FILLER PIC X(40)  VALUE "Payroll Batch Job #7".
    05 FILLER PIC X(200) VALUE "I have run every night since 1983. Nobody knows who wrote me. Please do not touch me.".
    05 FILLER PIC X(40)  VALUE "A Mainframe".
    05 FILLER PIC X(200) VALUE "I processed 3 trillion dollars today. What did your framework do?".
    05 FILLER PIC X(40)  VALUE "Dave from Accounts Payable".
    05 FILLER PIC X(200) VALUE "Finally, a framework that pads my name with trailing spaces.".
    05 FILLER PIC X(40)  VALUE "Y2K Survivor".
    05 FILLER PIC X(200) VALUE "PIC 9(4) for the year. We learned our lesson. Mostly.".
 01 WS-SEED-TABLE REDEFINES WS-SEED-DATA.
    05 WS-SEED OCCURS 4.
       10 WS-SEED-NAME    PIC X(40).
       10 WS-SEED-MESSAGE PIC X(200).
 01 WS-I                 PIC S9(4) COMP-5.
 PROCEDURE DIVISION.
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
         *> Entry::create(['name' => ..., 'message' => ...])
         CALL "Model::make" USING "Entry" "entry"
         CALL "Model::set" USING "entry" "name" WS-SEED-NAME(WS-I)
         CALL "Model::set" USING "entry" "message" WS-SEED-MESSAGE(WS-I)
         CALL "Model::set" USING "entry" "ip_address" "127.0.0.1"
         CALL "Model::save" USING "entry"
     END-PERFORM
     GOBACK.
 END PROGRAM "DatabaseSeeder".
