*> ===============================================================
*> The Entry model: one guestbook entry.
*>
*>   class Entry extends Model {
*>       protected $fillable = ['name', 'message'];
*>       protected $hidden = ['ip_address'];
*>   }
*>
*> Larabol fills in the defaults first: the table "entries" (from
*> the program name) and timestamps on. This program changes them.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Entry".
 DATA DIVISION.
 LINKAGE SECTION.
 COPY "model.cpy".
 PROCEDURE DIVISION USING MODEL-DEFINITION.
     MOVE "name,message" TO MODEL-FILLABLE
     MOVE "ip_address" TO MODEL-HIDDEN
     GOBACK.
 END PROGRAM "Entry".
