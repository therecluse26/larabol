*> ===============================================================
*> bootstrap/app.cbl
*>
*> Laravel 11 configures the application in bootstrap/app.php.
*> Larabol does the same here, one CALL at a time.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Bootstrap::app".
 PROCEDURE DIVISION.
     CALL "Application::configure"
     CALL "Application::withConfig" USING "Config::app"
     CALL "Application::withRouting" USING "web" "Routes::web"
     CALL "Application::withRouting" USING "api" "Routes::api"
     CALL "Application::withRouting" USING "health" "/up"
     CALL "Application::withMiddleware" USING "global" "PoweredByCobol"
     CALL "Application::withSeeder" USING "DatabaseSeeder"
     CALL "Application::create"
     GOBACK.
 END PROGRAM "Bootstrap::app".
