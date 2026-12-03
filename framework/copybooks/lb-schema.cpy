*> Larabol internal: the schema registry. Column offsets are
*> 1-based positions in the 2030-byte row data. The id column
*> has offset 0, because it lives in the record key.
 01 LB-SCHEMA IS EXTERNAL.
    05 SC-LOADED-FLAG            PIC X.
       88 SC-LOADED              VALUE "Y".
    05 SC-TABLE-COUNT            PIC S9(4) COMP-5.
    05 SC-TABLE OCCURS 32.
       10 SC-TABLE-NAME          PIC X(32).
       10 SC-ROW-WIDTH           PIC S9(4) COMP-5.
       10 SC-COL-COUNT           PIC S9(4) COMP-5.
       10 SC-COL OCCURS 32.
          15 SC-COL-NAME         PIC X(32).
          15 SC-COL-TYPE         PIC X(12).
          15 SC-COL-LENGTH       PIC S9(4) COMP-5.
          15 SC-COL-OFFSET       PIC S9(4) COMP-5.
          15 SC-COL-NULLABLE     PIC X.
          15 SC-COL-DEFAULT      PIC X(64).
