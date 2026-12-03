*> ===============================================================
*> routes/web.cbl
*>
*> These routes get the "web" middleware group: sessions and CSRF
*> protection. Route::name names the route that was added last.
*> ===============================================================
 IDENTIFICATION DIVISION.
 PROGRAM-ID. "Routes::web".
 PROCEDURE DIVISION.
     CALL "Route::get" USING "/" "WelcomeController"
     CALL "Route::name" USING "home"

     CALL "Route::get" USING "/guestbook" "GuestbookController@index"
     CALL "Route::name" USING "guestbook.index"
     CALL "Route::post" USING "/guestbook" "GuestbookController@store"
     CALL "Route::name" USING "guestbook.store"
     CALL "Route::get" USING "/guestbook/{entry}/edit"
          "GuestbookController@edit"
     CALL "Route::name" USING "guestbook.edit"
     CALL "Route::put" USING "/guestbook/{entry}" "GuestbookController@update"
     CALL "Route::name" USING "guestbook.update"
     CALL "Route::delete" USING "/guestbook/{entry}"
          "GuestbookController@destroy"
     CALL "Route::name" USING "guestbook.destroy"

     CALL "Route::view" USING "/about" "about"
     CALL "Route::name" USING "about"
     CALL "Route::redirect" USING "/home" "/"
     GOBACK.
 END PROGRAM "Routes::web".
