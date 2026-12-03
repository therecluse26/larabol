*> ===============================================================
*> config/app.cbl
*>
*> Config::env KEY ENV-NAME DEFAULT is the COBOL form of
*>   'name' => env('APP_NAME', 'Larabol'),
*> Read a value anywhere with:
*>   CALL "Config::get" USING "app.name" WS-NAME
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Config::app".
 PROCEDURE DIVISION.
     CALL "Config::env" USING "app.name"  "APP_NAME"  "Larabol"
     CALL "Config::env" USING "app.env"   "APP_ENV"   "production"
     CALL "Config::env" USING "app.debug" "APP_DEBUG" "false"
     CALL "Config::env" USING "app.url"   "APP_URL"   "http://127.0.0.1:8000"
     CALL "Config::env" USING "app.tagline" "APP_TAGLINE"
          "The COBOL Framework for Web Artisans"
     CALL "Config::set" USING "guestbook.per_page" "50"
     GOBACK.
 END PROGRAM "Config::app".
