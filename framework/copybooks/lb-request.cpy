*> Larabol internal: the current HTTP request.
 01 LB-REQUEST IS EXTERNAL.
    05 REQ-METHOD                PIC X(8).
    05 REQ-REAL-METHOD           PIC X(8).
    05 REQ-PATH                  PIC X(1024).
    05 REQ-QUERY                 PIC X(2048).
    05 REQ-PROTOCOL              PIC X(16).
    05 REQ-CLIENT-IP             PIC X(46).
    05 REQ-CONTENT-TYPE          PIC X(128).
    05 REQ-WANTS-JSON-FLAG       PIC X.
       88 REQ-WANTS-JSON         VALUE "Y".
    05 REQ-HEADER-COUNT          PIC S9(4) COMP-5.
    05 REQ-HEADER OCCURS 48.
       10 REQ-HEADER-NAME        PIC X(64).
       10 REQ-HEADER-VALUE       PIC X(1024).
    05 REQ-COOKIE-COUNT          PIC S9(4) COMP-5.
    05 REQ-COOKIE OCCURS 16.
       10 REQ-COOKIE-NAME        PIC X(64).
       10 REQ-COOKIE-VALUE       PIC X(512).
    05 REQ-INPUT-COUNT           PIC S9(4) COMP-5.
    05 REQ-INPUT OCCURS 48.
       10 REQ-INPUT-NAME         PIC X(64).
       10 REQ-INPUT-VALUE        PIC X(4096).
    05 REQ-PARAM-COUNT           PIC S9(4) COMP-5.
    05 REQ-PARAM OCCURS 8.
       10 REQ-PARAM-NAME         PIC X(32).
       10 REQ-PARAM-VALUE        PIC X(256).
    05 REQ-ROUTE-INDEX           PIC S9(4) COMP-5.
    05 REQ-ROUTE-GROUP           PIC X(16).
    05 REQ-ROUTE-ACTION          PIC X(128).
    05 REQ-BODY-LEN              PIC S9(9) COMP-5.
    05 REQ-BODY                  PIC X(65536).
