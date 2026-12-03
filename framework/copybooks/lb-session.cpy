*> Larabol internal: the session. SES-AGE is P (permanent),
*> N (flashed this request), or O (flashed last request).
 01 LB-SESSION IS EXTERNAL.
    05 SES-STARTED-FLAG          PIC X.
       88 SES-STARTED            VALUE "Y".
    05 SES-ID                    PIC X(40).
    05 SES-COUNT                 PIC S9(4) COMP-5.
    05 SES-ENTRY OCCURS 96.
       10 SES-KEY                PIC X(64).
       10 SES-AGE                PIC X.
       10 SES-VALUE              PIC X(4096).
