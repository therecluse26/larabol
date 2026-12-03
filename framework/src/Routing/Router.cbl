*> ===============================================================
*> Larabol Routing.
*>
*>   CALL "Route::get"  USING "/guestbook" "GuestbookController@index"
*>   CALL "Route::name" USING "guestbook.index"
*>
*> Route::name and Route::middleware change the route that was
*> registered last, like a chained ->name() in Laravel.
*> ===============================================================

*> ---------------------------------------------------------------
*> Larabol::add-route  METHOD URI ACTION
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::add-route".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 01 WS-URI               PIC X(256).
 01 WS-FULL              PIC X(256).
 01 WS-LEN               PIC S9(9) COMP-5.
 LINKAGE SECTION.
 01 L-METHOD             PIC X ANY LENGTH.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-METHOD L-URI L-ACTION.
     IF RT-COUNT >= 128
         DISPLAY "Larabol: route table is full (128 routes)." UPON SYSERR
         GOBACK
     END-IF
     MOVE FUNCTION TRIM(L-URI) TO WS-URI
     IF WS-URI(1:1) NOT = "/"
         MOVE SPACES TO WS-FULL
         STRING "/" WS-URI DELIMITED BY SPACE INTO WS-FULL
         MOVE WS-FULL TO WS-URI
     END-IF
     MOVE SPACES TO WS-FULL
     IF RT-CURRENT-PREFIX NOT = SPACES
         IF WS-URI = "/"
             MOVE RT-CURRENT-PREFIX TO WS-FULL
         ELSE
             STRING FUNCTION TRIM(RT-CURRENT-PREFIX) FUNCTION TRIM(WS-URI)
                 DELIMITED BY SIZE INTO WS-FULL
         END-IF
     ELSE
         MOVE WS-URI TO WS-FULL
     END-IF
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-FULL) TO WS-LEN
     IF WS-LEN > 1 AND WS-FULL(WS-LEN:1) = "/"
         MOVE SPACE TO WS-FULL(WS-LEN:1)
     END-IF
     ADD 1 TO RT-COUNT
     MOVE FUNCTION UPPER-CASE(L-METHOD) TO RT-METHOD(RT-COUNT)
     MOVE WS-FULL TO RT-URI(RT-COUNT)
     MOVE L-ACTION TO RT-ACTION(RT-COUNT)
     MOVE RT-CURRENT-GROUP TO RT-GROUP(RT-COUNT)
     MOVE SPACES TO RT-NAME(RT-COUNT) RT-MIDDLEWARE(RT-COUNT)
     GOBACK.
 END PROGRAM "Larabol::add-route".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::get".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "GET" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::get".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::post".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "POST" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::post".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::put".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "PUT" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::put".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::patch".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "PATCH" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::patch".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::delete".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "DELETE" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::delete".

 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::any".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-ACTION.
     CALL "Larabol::add-route" USING "ANY" L-URI L-ACTION
     GOBACK.
 END PROGRAM "Route::any".

*> ---------------------------------------------------------------
*> Route::view URI VIEW      Route::view('/', 'welcome')
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::view".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-ACTION            PIC X(128).
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-VIEW               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-VIEW.
     MOVE SPACES TO WS-ACTION
     STRING "view:" FUNCTION TRIM(L-VIEW) DELIMITED BY SIZE INTO WS-ACTION
     CALL "Larabol::add-route" USING "GET" L-URI WS-ACTION
     GOBACK.
 END PROGRAM "Route::view".

*> ---------------------------------------------------------------
*> Route::redirect FROM TO
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::redirect".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-ACTION            PIC X(128).
 LINKAGE SECTION.
 01 L-FROM               PIC X ANY LENGTH.
 01 L-TO                 PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-FROM L-TO.
     MOVE SPACES TO WS-ACTION
     STRING "redirect:" FUNCTION TRIM(L-TO) DELIMITED BY SIZE INTO WS-ACTION
     CALL "Larabol::add-route" USING "ANY" L-FROM WS-ACTION
     GOBACK.
 END PROGRAM "Route::redirect".

*> ---------------------------------------------------------------
*> Route::resource URI CONTROLLER
*> Registers the seven resource routes, named like Laravel:
*> index create store show edit update destroy.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::resource".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 01 WS-BASE              PIC X(128).
 01 WS-NAME-BASE         PIC X(64).
 01 WS-PARAM             PIC X(64).
 01 WS-CTL               PIC X(64).
 01 WS-URI               PIC X(256).
 01 WS-ACTION            PIC X(128).
 01 WS-VERB              PIC X(16).
 01 WS-TMP               PIC X(128).
 01 WS-NAME              PIC X(64).
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-LAST-SLASH        PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(4) COMP-5.
 01 WS-API-ONLY          PIC X.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-CONTROLLER         PIC X ANY LENGTH.
 01 L-API-ONLY           PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-CONTROLLER OPTIONAL L-API-ONLY.
     MOVE "N" TO WS-API-ONLY
     IF NUMBER-OF-CALL-PARAMETERS >= 3
         IF L-API-ONLY = "api"
             MOVE "Y" TO WS-API-ONLY
         END-IF
     END-IF
     MOVE FUNCTION TRIM(L-URI) TO WS-BASE
     IF WS-BASE(1:1) = "/"
         MOVE WS-BASE(2:) TO WS-TMP
         MOVE WS-TMP TO WS-BASE
     END-IF
     MOVE FUNCTION TRIM(L-CONTROLLER) TO WS-CTL
     *> Name base: "guestbook" -> "guestbook"; "admin/posts" -> "admin.posts"
     MOVE WS-BASE TO WS-NAME-BASE
     INSPECT WS-NAME-BASE REPLACING ALL "/" BY "."
     *> Parameter: the last segment, singular-ish: "entries" -> "entry"
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-BASE) TO WS-LEN
     MOVE 0 TO WS-LAST-SLASH
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN
         IF WS-BASE(WS-I:1) = "/"
             MOVE WS-I TO WS-LAST-SLASH
         END-IF
     END-PERFORM
     MOVE SPACES TO WS-PARAM
     MOVE WS-BASE(WS-LAST-SLASH + 1:WS-LEN - WS-LAST-SLASH) TO WS-PARAM
     PERFORM SINGULAR
     PERFORM ADD-ONE-INDEX
     IF WS-API-ONLY = "N"
         PERFORM ADD-ONE-CREATE
     END-IF
     PERFORM ADD-ONE-STORE
     PERFORM ADD-ONE-SHOW
     IF WS-API-ONLY = "N"
         PERFORM ADD-ONE-EDIT
     END-IF
     PERFORM ADD-ONE-UPDATE
     PERFORM ADD-ONE-DESTROY
     GOBACK.

 SINGULAR.
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-PARAM) TO WS-LEN
     EVALUATE TRUE
         WHEN WS-LEN > 3 AND WS-PARAM(WS-LEN - 2:3) = "ies"
             MOVE "y  " TO WS-PARAM(WS-LEN - 2:3)
         WHEN WS-LEN > 1 AND WS-PARAM(WS-LEN:1) = "s"
             MOVE SPACE TO WS-PARAM(WS-LEN:1)
     END-EVALUATE.

 MAKE-URI-ROOT.
     MOVE SPACES TO WS-URI
     STRING "/" FUNCTION TRIM(WS-BASE) DELIMITED BY SIZE INTO WS-URI.

 MAKE-URI-ITEM.
     MOVE SPACES TO WS-URI
     STRING "/" FUNCTION TRIM(WS-BASE) "/{" FUNCTION TRIM(WS-PARAM) "}"
         DELIMITED BY SIZE INTO WS-URI.

 MAKE-ACTION-AND-NAME.
     *> WS-VERB holds the controller method name on entry.
     MOVE SPACES TO WS-NAME
     STRING FUNCTION TRIM(WS-NAME-BASE) "." FUNCTION TRIM(WS-VERB)
         DELIMITED BY SIZE INTO WS-NAME
     MOVE SPACES TO WS-ACTION
     STRING FUNCTION TRIM(WS-CTL) "@" FUNCTION TRIM(WS-VERB)
         DELIMITED BY SIZE INTO WS-ACTION.

 ADD-ONE-INDEX.
     PERFORM MAKE-URI-ROOT
     MOVE "index" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "GET" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.

 ADD-ONE-CREATE.
     MOVE SPACES TO WS-URI
     STRING "/" FUNCTION TRIM(WS-BASE) "/create" DELIMITED BY SIZE INTO WS-URI
     MOVE "create" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "GET" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.

 ADD-ONE-STORE.
     PERFORM MAKE-URI-ROOT
     MOVE "store" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "POST" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.

 ADD-ONE-SHOW.
     PERFORM MAKE-URI-ITEM
     MOVE "show" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "GET" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.

 ADD-ONE-EDIT.
     MOVE SPACES TO WS-URI
     STRING "/" FUNCTION TRIM(WS-BASE) "/{" FUNCTION TRIM(WS-PARAM) "}/edit"
         DELIMITED BY SIZE INTO WS-URI
     MOVE "edit" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "GET" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.

 ADD-ONE-UPDATE.
     PERFORM MAKE-URI-ITEM
     MOVE "update" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "PUT" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME
     PERFORM MAKE-URI-ITEM
     CALL "Larabol::add-route" USING "PATCH" WS-URI WS-ACTION.

 ADD-ONE-DESTROY.
     PERFORM MAKE-URI-ITEM
     MOVE "destroy" TO WS-VERB
     PERFORM MAKE-ACTION-AND-NAME
     CALL "Larabol::add-route" USING "DELETE" WS-URI WS-ACTION
     CALL "Route::name" USING WS-NAME.
 END PROGRAM "Route::resource".

*> ---------------------------------------------------------------
*> Route::apiResource URI CONTROLLER   (no create or edit routes)
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::apiResource".
 DATA DIVISION.
 LINKAGE SECTION.
 01 L-URI                PIC X ANY LENGTH.
 01 L-CONTROLLER         PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-URI L-CONTROLLER.
     CALL "Route::resource" USING L-URI L-CONTROLLER "api"
     GOBACK.
 END PROGRAM "Route::apiResource".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::name".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 01 WS-NAME              PIC X(64).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME.
     IF RT-COUNT > 0
         MOVE L-NAME TO WS-NAME
         MOVE WS-NAME TO RT-NAME(RT-COUNT)
     END-IF
     GOBACK.
 END PROGRAM "Route::name".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::middleware".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 01 WS-LIST              PIC X(128).
 LINKAGE SECTION.
 01 L-PROGRAM            PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-PROGRAM.
     IF RT-COUNT > 0
         IF RT-MIDDLEWARE(RT-COUNT) = SPACES
             MOVE L-PROGRAM TO RT-MIDDLEWARE(RT-COUNT)
         ELSE
             MOVE SPACES TO WS-LIST
             STRING FUNCTION TRIM(RT-MIDDLEWARE(RT-COUNT)) ","
                    FUNCTION TRIM(L-PROGRAM)
                 DELIMITED BY SIZE INTO WS-LIST
             MOVE WS-LIST TO RT-MIDDLEWARE(RT-COUNT)
         END-IF
     END-IF
     GOBACK.
 END PROGRAM "Route::middleware".

*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Route::fallback".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 LINKAGE SECTION.
 01 L-ACTION             PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-ACTION.
     MOVE L-ACTION TO RT-FALLBACK
     GOBACK.
 END PROGRAM "Route::fallback".

*> ---------------------------------------------------------------
*> Larabol::match-route
*> Matches REQ-METHOD and REQ-PATH. Sets REQ-ROUTE-INDEX and the
*> route parameters. RETURN-CODE: 0 match, 1 none, 2 wrong method.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::match-route".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 COPY "lb-request.cpy".
 01 WS-R                 PIC S9(4) COMP-5.
 01 WS-S                 PIC S9(4) COMP-5.
 01 WS-METHOD-OK         PIC X.
 01 WS-PATH-OK           PIC X.
 01 WS-WRONG-METHOD      PIC X.
 01 WS-SPLIT-SRC         PIC X(1024).
 01 WS-SPLIT-COUNT       PIC S9(4) COMP-5.
 01 WS-SPLIT-SEG OCCURS 24 PIC X(256).
 01 WS-PATH-COUNT        PIC S9(4) COMP-5.
 01 WS-PATH-SEG OCCURS 24 PIC X(256).
 01 WS-URI-COUNT         PIC S9(4) COMP-5.
 01 WS-URI-SEG OCCURS 24 PIC X(256).
 01 WS-I                 PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(4) COMP-5.
 01 WS-START             PIC S9(4) COMP-5.
 01 WS-SEG-LEN           PIC S9(4) COMP-5.
 01 WS-PCOUNT            PIC S9(4) COMP-5.
 01 WS-PNAME OCCURS 8    PIC X(32).
 01 WS-PVALUE OCCURS 8   PIC X(256).
 PROCEDURE DIVISION.
     MOVE 0 TO REQ-ROUTE-INDEX REQ-PARAM-COUNT
     MOVE "N" TO WS-WRONG-METHOD
     MOVE REQ-PATH TO WS-SPLIT-SRC
     PERFORM SPLIT
     MOVE WS-SPLIT-COUNT TO WS-PATH-COUNT
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SPLIT-COUNT
         MOVE WS-SPLIT-SEG(WS-I) TO WS-PATH-SEG(WS-I)
     END-PERFORM
     PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > RT-COUNT
         MOVE RT-URI(WS-R) TO WS-SPLIT-SRC
         PERFORM SPLIT
         PERFORM MATCH-PATH
         IF WS-PATH-OK = "Y"
             MOVE "N" TO WS-METHOD-OK
             EVALUATE TRUE
                 WHEN RT-METHOD(WS-R) = "ANY"
                     MOVE "Y" TO WS-METHOD-OK
                 WHEN RT-METHOD(WS-R) = REQ-METHOD
                     MOVE "Y" TO WS-METHOD-OK
                 WHEN RT-METHOD(WS-R) = "GET" AND REQ-METHOD = "HEAD"
                     MOVE "Y" TO WS-METHOD-OK
             END-EVALUATE
             IF WS-METHOD-OK = "Y"
                 MOVE WS-R TO REQ-ROUTE-INDEX
                 MOVE RT-GROUP(WS-R) TO REQ-ROUTE-GROUP
                 MOVE RT-ACTION(WS-R) TO REQ-ROUTE-ACTION
                 MOVE WS-PCOUNT TO REQ-PARAM-COUNT
                 PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PCOUNT
                     MOVE WS-PNAME(WS-I) TO REQ-PARAM-NAME(WS-I)
                     MOVE WS-PVALUE(WS-I) TO REQ-PARAM-VALUE(WS-I)
                 END-PERFORM
                 MOVE 0 TO RETURN-CODE
                 GOBACK
             ELSE
                 MOVE "Y" TO WS-WRONG-METHOD
             END-IF
         END-IF
     END-PERFORM
     IF WS-WRONG-METHOD = "Y"
         MOVE 2 TO RETURN-CODE
     ELSE
         MOVE 1 TO RETURN-CODE
     END-IF
     GOBACK.

 SPLIT.
     *> Splits WS-SPLIT-SRC on "/" into WS-SPLIT-SEG.
     MOVE 0 TO WS-SPLIT-COUNT
     MOVE FUNCTION STORED-CHAR-LENGTH(WS-SPLIT-SRC) TO WS-LEN
     MOVE 1 TO WS-START
     PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN + 1
         IF WS-I > WS-LEN OR WS-SPLIT-SRC(WS-I:1) = "/"
             COMPUTE WS-SEG-LEN = WS-I - WS-START
             IF WS-SEG-LEN > 0 AND WS-SPLIT-COUNT < 24
                 ADD 1 TO WS-SPLIT-COUNT
                 MOVE SPACES TO WS-SPLIT-SEG(WS-SPLIT-COUNT)
                 MOVE WS-SPLIT-SRC(WS-START:WS-SEG-LEN)
                   TO WS-SPLIT-SEG(WS-SPLIT-COUNT)
             END-IF
             COMPUTE WS-START = WS-I + 1
         END-IF
     END-PERFORM.

 MATCH-PATH.
     MOVE "N" TO WS-PATH-OK
     MOVE 0 TO WS-PCOUNT
     MOVE WS-SPLIT-COUNT TO WS-URI-COUNT
     IF WS-URI-COUNT NOT = WS-PATH-COUNT
         EXIT PARAGRAPH
     END-IF
     PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-URI-COUNT
         MOVE WS-SPLIT-SEG(WS-S) TO WS-URI-SEG(WS-S)
         MOVE FUNCTION STORED-CHAR-LENGTH(WS-URI-SEG(WS-S)) TO WS-SEG-LEN
         IF WS-URI-SEG(WS-S)(1:1) = "{" AND WS-SEG-LEN > 2
            AND WS-URI-SEG(WS-S)(WS-SEG-LEN:1) = "}"
             IF WS-PCOUNT < 8
                 ADD 1 TO WS-PCOUNT
                 MOVE SPACES TO WS-PNAME(WS-PCOUNT)
                 MOVE WS-URI-SEG(WS-S)(2:WS-SEG-LEN - 2) TO WS-PNAME(WS-PCOUNT)
                 MOVE WS-PATH-SEG(WS-S) TO WS-PVALUE(WS-PCOUNT)
             END-IF
         ELSE
             IF WS-URI-SEG(WS-S) NOT = WS-PATH-SEG(WS-S)
                 EXIT PARAGRAPH
             END-IF
         END-IF
     END-PERFORM
     MOVE "Y" TO WS-PATH-OK.
 END PROGRAM "Larabol::match-route".

*> ---------------------------------------------------------------
*> Larabol::route-url  NAME PARAM URL
*> Builds the URL for a named route. The first {placeholder} gets
*> PARAM. RETURN-CODE is 1 when no route has that name.
*> ---------------------------------------------------------------
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Larabol::route-url".
 DATA DIVISION.
 WORKING-STORAGE SECTION.
 COPY "lb-routes.cpy".
 01 WS-NAME              PIC X(64).
 01 WS-R                 PIC S9(4) COMP-5.
 01 WS-URI               PIC X(256).
 01 WS-OPEN              PIC S9(4) COMP-5.
 01 WS-CLOSE             PIC S9(4) COMP-5.
 01 WS-LEN               PIC S9(4) COMP-5.
 01 WS-OUT               PIC X(512).
 LINKAGE SECTION.
 01 L-NAME               PIC X ANY LENGTH.
 01 L-PARAM              PIC X ANY LENGTH.
 01 L-URL                PIC X ANY LENGTH.
 PROCEDURE DIVISION USING L-NAME L-PARAM L-URL.
     MOVE L-NAME TO WS-NAME
     MOVE SPACES TO L-URL
     PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > RT-COUNT
         IF RT-NAME(WS-R) = WS-NAME
             MOVE RT-URI(WS-R) TO WS-URI
             MOVE FUNCTION STORED-CHAR-LENGTH(WS-URI) TO WS-LEN
             MOVE 0 TO WS-OPEN
             INSPECT WS-URI TALLYING WS-OPEN FOR CHARACTERS BEFORE INITIAL "{"
             IF WS-OPEN < WS-LEN
                 MOVE 0 TO WS-CLOSE
                 INSPECT WS-URI TALLYING WS-CLOSE FOR CHARACTERS BEFORE INITIAL "}"
                 MOVE SPACES TO WS-OUT
                 IF WS-CLOSE + 1 < WS-LEN
                     STRING WS-URI(1:WS-OPEN) FUNCTION TRIM(L-PARAM)
                            WS-URI(WS-CLOSE + 2:WS-LEN - WS-CLOSE - 1)
                         DELIMITED BY SIZE INTO WS-OUT
                 ELSE
                     STRING WS-URI(1:WS-OPEN) FUNCTION TRIM(L-PARAM)
                         DELIMITED BY SIZE INTO WS-OUT
                 END-IF
                 MOVE WS-OUT TO L-URL
             ELSE
                 MOVE WS-URI TO L-URL
             END-IF
             MOVE 0 TO RETURN-CODE
             GOBACK
         END-IF
     END-PERFORM
     MOVE 1 TO RETURN-CODE
     GOBACK.
 END PROGRAM "Larabol::route-url".
