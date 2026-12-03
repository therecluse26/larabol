*> ===============================================================
*> Migration 2026_12_03_000000_create_entries_table
*>
*> ./artisan migrate calls this program with "up".
*> ./artisan migrate:rollback calls it with "down".
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "create_entries_table".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-DIRECTION          PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-DIRECTION.
     IF L-DIRECTION = "up"
         CALL "Schema::create" USING "entries"
             CALL "$table->id"
             CALL "$table->string" USING "name" "80"
             CALL "$table->text" USING "message" "500"
             CALL "$table->string" USING "ip_address" "45"
             CALL "$column->nullable"
             CALL "$table->timestamps"
         CALL "Schema::end-create"
     ELSE
         CALL "Schema::dropIfExists" USING "entries"
     END-IF
     GOBACK.
 END PROGRAM "create_entries_table".
