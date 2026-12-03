*> Larabol internal: the HTTP response being built.
 01 LB-RESPONSE IS EXTERNAL.
    05 RES-STATUS                PIC 9(3).
    05 RES-SET-FLAG              PIC X.
       88 RES-IS-SET             VALUE "Y".
    05 RES-ERROR-MESSAGE         PIC X(512).
    05 RES-HEADER-COUNT          PIC S9(4) COMP-5.
    05 RES-HEADER OCCURS 24.
       10 RES-HEADER-NAME        PIC X(64).
       10 RES-HEADER-VALUE       PIC X(1024).
    05 RES-BODY-LEN              PIC S9(9) COMP-5.
    05 RES-BODY                  PIC X(262144).
