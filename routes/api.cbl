*> ===============================================================
*> routes/api.cbl
*>
*> These routes get the "/api" prefix and the "api" middleware
*> group. They answer in JSON.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Routes::api".
 PROCEDURE DIVISION.
     *> GET /api/entries, POST /api/entries, GET /api/entries/{entry},
     *> PUT|PATCH /api/entries/{entry}, DELETE /api/entries/{entry}
     CALL "Route::apiResource" USING "/entries" "EntryApiController"
     GOBACK.
 END PROGRAM "Routes::api".
