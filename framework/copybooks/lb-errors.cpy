*> Larabol internal: validation results for the current request.
 01 LB-ERRORS IS EXTERNAL.
    05 ERR-COUNT                 PIC S9(4) COMP-5.
    05 ERR-ENTRY OCCURS 32.
       10 ERR-FIELD              PIC X(64).
       10 ERR-MESSAGE            PIC X(256).
    05 VAL-COUNT                 PIC S9(4) COMP-5.
    05 VAL-FIELD OCCURS 32       PIC X(64).
    05 VAL-RULE-COUNT            PIC S9(4) COMP-5.
    05 VAL-RULE OCCURS 16.
       10 VAL-RULE-FIELD         PIC X(64).
       10 VAL-RULE-TEXT          PIC X(256).
