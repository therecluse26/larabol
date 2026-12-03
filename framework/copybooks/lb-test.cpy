*> Larabol internal: test runner state.
 01 LB-TEST IS EXTERNAL.
    05 TS-FILE-NAME              PIC X(128).
    05 TS-CASE-NAME              PIC X(128).
    05 TS-CASE-ACTIVE-FLAG       PIC X.
       88 TS-CASE-ACTIVE         VALUE "Y".
    05 TS-CASE-FAILED-FLAG       PIC X.
       88 TS-CASE-FAILED         VALUE "Y".
    05 TS-CASE-MESSAGE           PIC X(512).
    05 TS-CASE-START             PIC S9(18) COMP-5.
    05 TS-CASE-ASSERTIONS        PIC S9(9) COMP-5.
    05 TS-FILE-FAILED-FLAG       PIC X.
       88 TS-FILE-FAILED         VALUE "Y".
    05 TS-REFRESH-FLAG           PIC X.
       88 TS-REFRESH-EACH        VALUE "Y".
    05 TS-PASSED                 PIC S9(9) COMP-5.
    05 TS-FAILED                 PIC S9(9) COMP-5.
    05 TS-RISKY                  PIC S9(9) COMP-5.
    05 TS-ASSERTIONS             PIC S9(9) COMP-5.
    05 TS-LINE-COUNT             PIC S9(4) COMP-5.
    05 TS-LINE OCCURS 64         PIC X(640).
    05 TS-COOKIE                 PIC X(128).
    05 TS-FAILURE-COUNT          PIC S9(4) COMP-5.
    05 TS-FAILURE OCCURS 32.
       10 TS-FAILURE-TITLE       PIC X(260).
       10 TS-FAILURE-MESSAGE     PIC X(512).
