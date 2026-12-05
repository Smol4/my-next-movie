# My Next Movie

Aplikacja iOS do wyszukiwania filmów, tworzenia listy do obejrzenia i sprawdzania kin we Wrocławiu. Projekt laboratoryjny z przedmiotu Zaawansowane programowanie na platformę iOS. Bazuje na [projekcie startowym prowadzącego](https://github.com/fwsoft/my-next-movie).

## Uruchomienie

1. Otwórz `MyNextMovie.xcodeproj` w Xcode 26 lub nowszym i poczekaj na pobranie pakietów Swift.
2. Wybierz symulator z iOS 26 lub nowszym i uruchom schemat `MyNextMovie`. Testy jednostkowe uruchomisz przez Product → Test (⌘U).
3. Skopiuj `Config/Secrets.xcconfig.example` do `Config/Secrets.xcconfig`. Uzupełnij `TMDB_API_KEY`, `SUPABASE_URL` i publiczny `SUPABASE_ANON_KEY`. W adresie Supabase zachowaj zapis `https:/$()/` z przykładu. Po zmianie ustawień wyczyść folder kompilacji w Xcode (⇧⌘K).

Przy pierwszym uruchomieniu zaloguj się lub utwórz konto. Katalog i pozostałe zakładki otwierają się po zalogowaniu. **Account → Sign Out** przywraca ekran logowania. Zapisana sesja pozwala wrócić do aplikacji po jej ponownym uruchomieniu.

Testy używają przykładowych odpowiedzi i bazy w pamięci. Klucze są potrzebne do ręcznego sprawdzenia usług online. `Config/Secrets.xcconfig` jest ignorowany przez Git.

## Supabase i wyszukiwanie AI

Załóż projekt Supabase. Po zalogowaniu w Supabase CLI połącz katalog projektu z instancją poleceniem `supabase link --project-ref <ref>` i wykonaj `supabase db push`. Migracje ustawiają m.in. dostęp do zapisanych filmów na poziomie właściciela konta.

Dla Lab 7 wybrano ścieżkę A (Supabase i OpenRouter). Ustaw sekret `OPENROUTER_API_KEY` wyłącznie w Supabase i wdróż funkcję poleceniem `supabase functions deploy movie-filters`. Aplikacja używa zalogowanej sesji Supabase do wywołania funkcji. Na karcie Search wpisz opis, wybierz **Ask AI** i sprawdź filtry oraz wyniki. Gdy AI jest niedostępne, aplikacja szuka po wpisanym tekście.

## Laboratoria

- Lab 1 i 2 — siatka filmów, szczegóły, wyszukiwanie i filtry gatunków.
- Lab 3 — katalog, obsada, zwiastuny i dostępność z TMDB.
- Lab 4 — zapis filmów, historia wyszukiwania i pamięć podręczna w SwiftData.
- Lab 5 — konto i synchronizacja zapisanych filmów z Supabase.
- Lab 6 — kina we Wrocławiu, położenie, trasy i Look Around. Informacja o filmie w kinach wynika z daty polskiej premiery. Repertuar sprawdza się na stronach kin.
- Lab 7 — wyszukiwanie filmów na podstawie opisu z użyciem AI.

[Materiały prowadzącego](https://github.com/fwsoft/my-next-movie/tree/main/docs)
