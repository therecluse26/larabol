*> Larabol internal: model slots. A slot holds one model or a
*> collection of up to 100 models. Each row is one record from the
*> table file: an 18-digit key and 2030 bytes of column data.
 01 LB-MODELS IS EXTERNAL.
    05 MS-COUNT                  PIC S9(4) COMP-5.
    05 MS-SLOT OCCURS 8.
       10 MS-NAME                PIC X(32).
       10 MS-MODEL               PIC X(31).
       10 MS-TABLE               PIC X(32).
       10 MS-KIND                PIC X.
          88 MS-IS-COLLECTION    VALUE "C".
          88 MS-IS-MODEL         VALUE "M".
       10 MS-EXISTS-FLAG         PIC X.
          88 MS-EXISTS           VALUE "Y".
       10 MS-ROW-COUNT           PIC S9(4) COMP-5.
       10 MS-ROW OCCURS 100.
          15 MS-ROW-ID           PIC 9(18).
          15 MS-ROW-DATA         PIC X(2030).
