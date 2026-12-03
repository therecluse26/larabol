*> Larabol internal: a sorted directory listing.
*> Fill it with CALL "Larabol::list-dir" USING path suffix DIR-LIST.
 01 DIR-LIST.
    05 DL-COUNT                  PIC S9(4) COMP-5.
    05 DL-NAME OCCURS 256        PIC X(128).
