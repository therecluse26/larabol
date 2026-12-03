*> ---------------------------------------------------------------
*> Larabol prelude.
*>
*> COPY "prelude.cpy". in the WORKING-STORAGE SECTION of any
*> controller, middleware, seeder, or test. It gives you the
*> condition names that framework calls set.
*>
*>   HALTED     A response is ready (abort, failed validation,
*>              findOrFail, redirect from middleware). Stop and
*>              GOBACK. COBOL has no exceptions, so check this.
*>   FOUND      The last find or first call returned a model.
*>   NOT-FOUND  The last find or first call returned nothing.
*> ---------------------------------------------------------------
 01 LARABOL-PRELUDE IS EXTERNAL.
    05 LB-FLOW-FLAG              PIC X.
       88 HALTED                 VALUE "H".
       88 NOT-HALTED             VALUE " ".
    05 LB-FOUND-FLAG             PIC X.
       88 FOUND                  VALUE "Y".
       88 NOT-FOUND              VALUE "N".
