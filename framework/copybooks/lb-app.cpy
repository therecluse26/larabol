*> Larabol internal: application state, env, config, middleware.
 01 LB-APP IS EXTERNAL.
    05 APP-BOOTED-FLAG           PIC X.
       88 APP-BOOTED             VALUE "Y".
    05 APP-TESTING-FLAG          PIC X.
       88 APP-RUNNING-TESTS      VALUE "Y".
    05 APP-SERVING-FLAG          PIC X.
       88 APP-SERVING            VALUE "Y".
    05 APP-DEBUG-FLAG            PIC X.
       88 APP-DEBUG              VALUE "Y".
    05 APP-CLIENT-FD             PIC S9(9) COMP-5.
    05 APP-DB-PATH               PIC X(256).
    05 APP-SEEDER                PIC X(31).
    05 APP-ENV-COUNT             PIC S9(4) COMP-5.
    05 APP-ENV OCCURS 64.
       10 APP-ENV-KEY            PIC X(64).
       10 APP-ENV-VALUE          PIC X(256).
    05 APP-CONFIG-COUNT          PIC S9(4) COMP-5.
    05 APP-CONFIG OCCURS 64.
       10 APP-CONFIG-KEY         PIC X(64).
       10 APP-CONFIG-VALUE       PIC X(256).
    05 APP-ROUTE-FILE-COUNT      PIC S9(4) COMP-5.
    05 APP-ROUTE-FILE OCCURS 8.
       10 APP-ROUTE-FILE-GROUP   PIC X(16).
       10 APP-ROUTE-FILE-PROGRAM PIC X(31).
    05 APP-MW-COUNT              PIC S9(4) COMP-5.
    05 APP-MW OCCURS 32.
       10 APP-MW-GROUP           PIC X(16).
       10 APP-MW-PROGRAM         PIC X(31).
