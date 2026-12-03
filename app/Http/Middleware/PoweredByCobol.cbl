*> ===============================================================
*> PoweredByCobol middleware.
*>
*> Laravel middleware wraps $next($request). COBOL has no closures,
*> so Larabol calls a middleware twice: with "before" on the way
*> in, and with "after" on the way out. The "after" calls run in
*> reverse order, like an onion.
*>
*> bootstrap/app.cbl adds this one to the "global" group.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "PoweredByCobol".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-PHASE              PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PHASE.
     IF L-PHASE = "after"
         CALL "Response::header" USING "X-Powered-By" "COBOL"
     END-IF
     GOBACK.
 END PROGRAM "PoweredByCobol".
