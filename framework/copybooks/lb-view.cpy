*> Larabol internal: scalar data shared with views.
 01 LB-VIEW IS EXTERNAL.
    05 VW-COUNT                  PIC S9(4) COMP-5.
    05 VW-VAR OCCURS 64.
       10 VW-NAME                PIC X(64).
       10 VW-VALUE               PIC X(4096).
