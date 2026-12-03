*> Larabol internal: the blueprint that a migration is building.
*> Schema::create starts it, the $table-> programs add columns, and
*> Schema::end-create stores it.
 01 LB-BLUEPRINT IS EXTERNAL.
    05 BP-ACTIVE-FLAG            PIC X.
       88 BP-ACTIVE              VALUE "Y".
    05 BP-MODE                   PIC X(8).
    05 BP-TABLE                  PIC X(32).
    05 BP-FIRST-NEW              PIC S9(4) COMP-5.
    05 BP-COL-COUNT              PIC S9(4) COMP-5.
    05 BP-COL OCCURS 32.
       10 BP-COL-NAME            PIC X(32).
       10 BP-COL-TYPE            PIC X(12).
       10 BP-COL-LENGTH          PIC S9(4) COMP-5.
       10 BP-COL-NULLABLE        PIC X.
       10 BP-COL-DEFAULT         PIC X(64).
    05 BP-ERROR                  PIC X(256).
