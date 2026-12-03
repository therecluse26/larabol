*> ---------------------------------------------------------------
*> The entries table. ./artisan migrate wrote this copybook.
*> Do not edit it. Change the table with a new migration.
*>
*>   COPY "entries.cpy".
*>   CALL "Model::row" USING "slot" ENTRIES-ROW
*> A NULL column starts with LOW-VALUE.
*> ---------------------------------------------------------------
 01 ENTRIES-ROW.
    05 ENTRIES-ID                          PIC 9(18).
    05 ENTRIES-DATA.
       10 ENTRIES-NAME                     PIC X(80).
       10 ENTRIES-MESSAGE                  PIC X(500).
       10 ENTRIES-IP-ADDRESS               PIC X(45).
       10 ENTRIES-CREATED-AT               PIC X(19).
       10 ENTRIES-UPDATED-AT               PIC X(19).
       10 FILLER                           PIC X(1367).
