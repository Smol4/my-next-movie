# My Next Movie

Aplikacja iOS do wyszukiwania filmów, tworzenia listy do obejrzenia i sprawdzania kin we Wrocławiu. Projekt laboratoryjny z przedmiotu Zaawansowane programowanie na platformę iOS. Bazuje na [projekcie startowym prowadzącego](https://github.com/fwsoft/my-next-movie).

## Uruchomienie

1. Otwórz `MyNextMovie.xcodeproj` w Xcode 26 lub nowszym i poczekaj na pobranie pakietów Swift.
2. Wybierz symulator z iOS 26 lub nowszym i uruchom schemat `MyNextMovie`. Testy jednostkowe uruchomisz przez Product → Test (⌘U).
3. Skopiuj `Config/Secrets.xcconfig.example` do `Config/Secrets.xcconfig`. Uzupełnij `TMDB_API_KEY`, `SUPABASE_URL` i publiczny `SUPABASE_ANON_KEY`. W adresie Supabase zachowaj zapis `https:/$()/` z przykładu. Po zmianie ustawień wyczyść folder kompilacji w Xcode (⇧⌘K).

Przy pierwszym uruchomieniu zaloguj się lub utwórz konto. Katalog i pozostałe zakładki otwierają się po zalogowaniu. **Account → Sign Out** przywraca ekran logowania. Zapisana sesja pozwala wrócić do aplikacji po jej ponownym uruchomieniu.

Testy używają przykładowych odpowiedzi i bazy w pamięci. Klucze są potrzebne do ręcznego sprawdzenia usług online. `Config/Secrets.xcconfig` jest ignorowany przez Git.

## Supabase i wyszukiwanie AI

### Baza danych i konto

Utwórz projekt w Supabase. Identyfikator projektu to fragment adresu przed `.supabase.co`. Na Macu otwórz Terminal w katalogu, w którym są `MyNextMovie.xcodeproj` i folder `supabase`. Do konfiguracji projektu w chmurze użyj Supabase CLI v3.

Na nowej bazie wykonaj poniższe polecenia. Wstaw swój identyfikator projektu w miejsce `TWOJ_PROJECT_REF`. Migracje tworzą `saved_movies`, `ai_requests` i `record_ai_request`, nadają zalogowanym użytkownikom wymagane uprawnienia i ograniczają dostęp do ich własnych wierszy za pomocą RLS.

```bash
supabase login
supabase link --project-ref TWOJ_PROJECT_REF
supabase db push --remote
```

Jeśli obie tabele i funkcja SQL powstały wcześniej ręcznie w SQL Editorze, uruchom w nim samą [migrację uprawnień](supabase/migrations/20261205120000_grant_authenticated_data_api_access.sql). Baza utworzona ręcznie może nie mieć wpisów historii wymaganych przez `db push`.

### Ask AI (Lab 7)

1. W tym samym projekcie Supabase otwórz **Edge Functions → Secrets**. Zapisz aktywny klucz OpenRoutera jako `OPENROUTER_API_KEY`. Klucze aplikacji wpisz lokalnie w `Config/Secrets.xcconfig`.
2. W Terminalu, w katalogu projektu podpiętym przez `supabase link`, wdróż funkcję. Gdy pojawi się pytanie o zgodę, sprawdź nazwę projektu i potwierdź wdrożenie. Opcja `--use-api` korzysta z kompilacji po stronie Supabase.

   ```bash
   supabase functions deploy movie-filters --use-api
   ```

3. Sprawdź, czy `movie-filters` pojawiło się w **Edge Functions**. W aplikacji zaloguj się, na karcie **Search** wpisz np. „komedia z lat 90.” i kliknij **Ask AI**. Udane wyszukiwanie pokazuje filtry rozpoznane przez AI i filmy z TMDB.

Komunikat `Requested function was not found` wskazuje, że aplikacja nie znajduje wdrożonej funkcji. Sprawdź, czy panel Supabase i `SUPABASE_URL` odnoszą się do tego samego projektu. Jeśli pojawia się `The AI search is not available now`, w **Edge Functions → movie-filters → Logs** odszukaj wpis `OpenRouter answered with` i sprawdź status oraz treść błędu. Aktualizacja sekretu w Supabase jest dostępna dla już wdrożonej funkcji.

## Laboratoria

- Lab 1 i 2 — siatka filmów, szczegóły, wyszukiwanie i filtry gatunków.
- Lab 3 — katalog, obsada, zwiastuny i dostępność z TMDB.
- Lab 4 — zapis filmów, historia wyszukiwania i pamięć podręczna w SwiftData.
- Lab 5 — konto i synchronizacja zapisanych filmów z Supabase.
- Lab 6 — kina we Wrocławiu, położenie, trasy i Look Around. Informacja o filmie w kinach wynika z daty polskiej premiery. Repertuar sprawdza się na stronach kin.
- Lab 7 — wyszukiwanie filmów na podstawie opisu z użyciem AI.

[Materiały prowadzącego](https://github.com/fwsoft/my-next-movie/tree/main/docs)
