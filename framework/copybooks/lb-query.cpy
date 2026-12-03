*> Larabol internal: the query builder.
 01 LB-QUERY IS EXTERNAL.
    05 QB-MODEL                  PIC X(31).
    05 QB-TABLE                  PIC X(32).
    05 QB-WHERE-COUNT            PIC S9(4) COMP-5.
    05 QB-WHERE OCCURS 8.
       10 QB-WHERE-COL           PIC X(32).
       10 QB-WHERE-OP            PIC X(8).
       10 QB-WHERE-VALUE         PIC X(256).
    05 QB-ORDER-COL              PIC X(32).
    05 QB-ORDER-DIR              PIC X(4).
    05 QB-LIMIT                  PIC S9(9) COMP-5.
    05 QB-OFFSET                 PIC S9(9) COMP-5.
