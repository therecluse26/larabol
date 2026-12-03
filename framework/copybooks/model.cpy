*> ---------------------------------------------------------------
*> Eloquent model definition.
*>
*> COPY "model.cpy". in the LINKAGE SECTION of a model program.
*> Larabol fills in the defaults, then calls your model so it can
*> change them. This is the COBOL version of $table and $fillable.
*> ---------------------------------------------------------------
 01 MODEL-DEFINITION.
    05 MODEL-TABLE               PIC X(32).
    05 MODEL-FILLABLE            PIC X(512).
    05 MODEL-HIDDEN              PIC X(512).
    05 MODEL-TIMESTAMPS-FLAG     PIC X.
       88 MODEL-USES-TIMESTAMPS  VALUE "Y".
       88 MODEL-NO-TIMESTAMPS    VALUE "N".
