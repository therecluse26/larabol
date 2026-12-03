*> Larabol internal: the route table.
 01 LB-ROUTES IS EXTERNAL.
    05 RT-COUNT                  PIC S9(4) COMP-5.
    05 RT-CURRENT-GROUP          PIC X(16).
    05 RT-CURRENT-PREFIX         PIC X(64).
    05 RT-FALLBACK               PIC X(128).
    05 RT-HEALTH                 PIC X(64).
    05 RT-ROUTE OCCURS 128.
       10 RT-METHOD              PIC X(8).
       10 RT-URI                 PIC X(256).
       10 RT-ACTION              PIC X(128).
       10 RT-GROUP               PIC X(16).
       10 RT-NAME                PIC X(64).
       10 RT-MIDDLEWARE          PIC X(128).
