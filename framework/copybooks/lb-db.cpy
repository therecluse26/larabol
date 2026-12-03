*> Larabol internal: the call area of the storage engine.
*> One table is one indexed file: an 18-digit key (the id) and
*> 2030 bytes of column data.
 01 LB-DB IS EXTERNAL.
    05 DB-TABLE                  PIC X(32).
    05 DB-TABLE-INDEX            PIC S9(9) COMP-5.
    05 DB-ID                     PIC 9(18).
    05 DB-DATA                   PIC X(2030).
    05 DB-AFFECTED               PIC S9(9) COMP-5.
    05 DB-OK-FLAG                PIC X.
       88 DB-OK                  VALUE "Y".
    05 DB-MESSAGE                PIC X(256).
