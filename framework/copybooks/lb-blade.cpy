*> Larabol internal: Blade runtime state. The template engine and
*> the expression evaluator share it.
*>   BL-LOOP-KIND  S = rows of a model slot, L = lines of a list.
 01 LB-BLADE IS EXTERNAL.
    05 BL-LOOP-DEPTH             PIC S9(4) COMP-5.
    05 BL-LOOP OCCURS 8.
       10 BL-LOOP-KIND           PIC X.
       10 BL-LOOP-SLOT           PIC S9(9) COMP-5.
       10 BL-LOOP-ROW            PIC S9(9) COMP-5.
       10 BL-LOOP-COUNT          PIC S9(9) COMP-5.
       10 BL-LOOP-START          PIC S9(9) COMP-5.
       10 BL-LOOP-VAR            PIC X(32).
       10 BL-LOOP-KEY            PIC X(32).
       10 BL-LOOP-ITEM           PIC X(1024).
       10 BL-LOOP-LIST           PIC X(8192).
    05 BL-MESSAGE-FLAG           PIC X.
    05 BL-MESSAGE                PIC X(512).
    05 BL-VALUE-FLAG             PIC X.
    05 BL-VALUE                  PIC X(4096).
