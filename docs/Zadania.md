# Laboratorium – Wykład 6: Zaawansowany PowerShell i Analiza Zdarzeń

---

## Zadanie 1

Napisz funkcję PowerShell o nazwie **`Find-ProcessByName`**, która przyjmuje jako parametr nazwę
procesu (lub wzorzec nazwy) i wykonuje następujące czynności:

1. Wyszukuje wszystkie uruchomione procesy, których nazwa pasuje do podanego wzorca (np. z użyciem
   maski wieloznacznej `*wzorzec*`). W przypadku braku pasujących procesów funkcja wycisza błąd
   systemowy (`-ErrorAction SilentlyContinue`) i wypisuje czytelny komunikat informacyjny.
2. Dla każdego znalezionego procesu wyświetla:
   - nazwę procesu (`Name`),
   - identyfikator procesu (`PID` / `Id`),
   - ilość pamięci fizycznej RAM w megabajtach (**MB**, zaokrąglone do 2 miejsc po przecinku),
     którą proces aktualnie zajmuje (`WorkingSet`).
3. Na końcu funkcja wyświetla podsumowanie zawierające:
   - łączną liczbę znalezionych procesów,
   - łączne zużycie pamięci RAM (w MB) przez te procesy,
   - średnie zużycie pamięci RAM (w MB) przypadające na jeden proces.
4. Umieść w skrypcie przykładowe wywołania funkcji dla wzorców takich jak `"powershell"`,
   `"msedge"` oraz `"svchost"` (a także dla nieistniejącego procesu, np. `"brak_procesu"`).

---

## Zadanie 2

Napisz skrypt PowerShell przeprowadzający audyt zmiennych środowiskowych bieżącej sesji oraz
podpisów cyfrowych skryptów PowerShell we wskazanym katalogu (parametr `-ScriptsPath`, domyślnie
katalog skryptu `$PSScriptRoot`):

1. **Audyt zmiennej `PATH`:**
   - Rozbija wartość zmiennej `$env:PATH` względem separatora `;`, a następnie za pomocą cmdletu
     `Test-Path` sprawdza każdy wpis i wyświetla listę ścieżek katalogów, które fizycznie **nie
     istnieją** na dysku (np. pozostałości po odinstalowanych aplikacjach).
   - Odczytuje osobno zmienną `PATH` dla zakresu systemowego (`Machine`) oraz użytkownika (`User`)
     za pomocą klasy `[Environment]` i wypisuje liczbę ścieżek zdefiniowanych w każdym zakresie.
2. **Wykrywanie potencjalnych sekretów w środowisku (`Env:`):**
   - Przeszukuje wirtualny dysk `Env:` i wyszukuje zmienne, których nazwa zawiera wzorce mogące
     wskazywać na dane wrażliwe (`KEY`, `TOKEN`, `SECRET`, `PASS`).
   - Zgodnie z zasadami bezpieczeństwa wyświetla **wyłącznie nazwy** znalezionych zmiennych
     (`Name`), bez ujawniania ich wartości (`Value`) na ekranie.
3. **Weryfikacja podpisów cyfrowych skryptów (`Authenticode`):**
   - Wyszukuje wszystkie pliki `*.ps1` w katalogu `-ScriptsPath` i dla każdego sprawdza podpis
     cyfrowy za pomocą `Get-AuthenticodeSignature`.
   - Wyświetla w konsoli tabelę zawierającą: nazwę pliku, status podpisu (`Status`, np. `Valid`,
     `NotSigned`) oraz podmiot certyfikatu wystawcy (`SignerCertificate.Subject` lub informację
     `"(brak podpisu)"`).

---

## Zadanie 3

Napisz skrypt PowerShell analizujący i anonimizujący tekstowy plik logu (jako parametr `-LogPath`
przyjmuje ścieżkę do pliku wejściowego — do testów wykorzystaj dołączony plik `app_security.log`):

1. **Wyszukiwanie incydentów (`Select-String`):**
   - Przeszukuje wskazany plik logu pod kątem wierszy zawierających słowa kluczowe `ERROR`,
     `FAILED` lub `UNAUTHORIZED`.
   - Wyświetla w konsoli tabelę z właściwościami obiektów dopasowań: nazwą pliku (`Filename`),
     numerem linii (`LineNumber`) oraz treścią dopasowanego wiersza (`Line`).
2. **Ekstrakcja wszystkich adresów IPv4 (`[regex]::Matches`):**
   - Wczytuje treść logu i za pomocą metody `[regex]::Matches(...)` wyodrębnia wszystkie
     wystąpienia adresów IPv4 (uwzględniając wiersze, w których występują dwa adresy IP naraz).
   - Zlicza i wyświetla zestawienie unikalnych adresów IP wraz z liczbą ich wystąpień
     (posortowane malejąco według liczby trafień).
3. **Anonimizacja danych wrażliwych (`-replace`):**
   - Tworzy zanonimizowaną kopię logu i zapisuje ją w katalogu skryptu pod nazwą
     `app_security_anon.log`, zastępując za pomocą operatora `-replace` wszystkie adresy IPv4
     ciągiem `[UKRYTE_IP]`, a wszystkie adresy e-mail ciągiem `[UKRYTY_EMAIL]`.

---

## Zadanie 4

Napisz skrypt PowerShell zawierający udokumentowaną funkcję **`Get-SystemHealth`** (opatrzoną
blokiem **Comment-Based Help**: `.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`), która
zbiera i zwraca aktualne metryki zasobów, usług oraz bezpieczeństwa sesji systemu Windows:

1. **Procesor (CPU):** Pobiera za pomocą `Get-CimInstance` (klasa `Win32_Processor`) aktualne
   procentowe obciążenie procesora (`LoadPercentage` – z uśrednieniem wyniku na wypadek wielu
   gniazd CPU).
2. **Pamięć fizyczna (RAM):** Pobiera za pomocą `Get-CimInstance` (klasa `Win32_OperatingSystem`)
   informacje o pamięci RAM i przelicza je z kilobajtów (KB) na gigabajty (**GB**, zaokrąglone do
   2 miejsc po przecinku):
   - całkowity RAM,
   - wolny RAM,
   - zajęty RAM,
   - procent zajętości pamięci RAM.
3. **Dysk systemowy:** Przyjmuje parametr `-DriveLetter` (domyślnie `"C"`) i pobiera za pomocą
   `Get-PSDrive` informacje o wybranym dysku, przeliczając wartości z bajtów na gigabajty (**GB**,
   zaokrąglone do 2 miejsc po przecinku):
   - zajęte miejsce na dysku,
   - wolne miejsce na dysku,
   - procent wolnego miejsca na dysku.
4. **Usługi systemowe (`Get-Service`):** Oblicza łączną liczbę usług aktualnie działających w tle
   (`Status -eq 'Running'`).
5. **Polityka wykonywania skryptów (`ExecutionPolicy`):** Sprawdza za pomocą `Get-ExecutionPolicy`
   aktualnie obowiązującą (efektywną) politykę w bieżącej sesji:
   - dołącza jej nazwę jako właściwość `ExecutionPolicy` w zwracanym obiekcie,
   - jeśli aktywna polityka to `Bypass` lub `Unrestricted`, wyświetla ostrzeżenie
     (`Write-Warning`) informujące o obniżonym poziomie ochrony przed niepodpisanymi skryptami
     *(porównaj zachowanie funkcji w terminalu VS Code oraz w zwykłym oknie `powershell.exe`)*.
6. **Obiekt wynikowy i demonstracja użycia w skrypcie:**
   - Funkcja zwraca zebrane metryki jako pojedynczy obiekt `[PSCustomObject]` ze znacznikiem czasu
     (`Timestamp`).
   - Podobnie jak w Zadaniu 1, na końcu skryptu umieść przykładowe wywołania funkcji `Get-SystemHealth`:
     wyświetlenie metryk w konsoli, dopisanie pomiaru w potoku do pliku CSV (`Export-Csv -Append`,
     ścieżka przekazywana jako opcjonalny parametr skryptu, domyślnie `system_health.csv`) oraz
     zapis aktualnego stanu do pliku JSON (`ConvertTo-Json`).

---

## Zadanie 5

Napisz skrypt PowerShell, który analizuje błędy i ostrzeżenia w dzienniku `Application` bez
konieczności parsowania struktury XML (jako parametry przyjmuje liczbę dni wstecz `-Days`,
domyślnie `7`, oraz ścieżkę do pliku wynikowego CSV):

1. Pobiera z dziennika `Application` zdarzenia z zadanego okresu o poziomach ważności:
   - **`2`** (*Error* / *Błędy*),
   - **`3`** (*Warning* / *Ostrzeżenia*).
2. Dopasowuje odpowiednie właściwości standardowe obiektów zdarzeń oraz przetwarza tekst opisu
   wyrażeniem regularnym, budując raport o następujących kolumnach:

   | Kolumna w raporcie | Opis zawartości |
   | :--- | :--- |
   | **`TimeCreated`** | Data i godzina wystąpienia zdarzenia |
   | **`ProviderName`** | Nazwa dostawcy / źródła zdarzenia (aplikacja lub usługa) |
   | **`EventID`** | Identyfikator zdarzenia |
   | **`Level`** | Czytelna nazwa poziomu zdarzenia (*Error*/*Warning* lub *Błędy*/*Ostrzeżenia*) |
   | **`RelatedFile`** | Nazwa pliku `*.exe` lub `*.dll` wyłapana z pola `Message` operatorem `-match` |
   | **`Message`** | Treść zdarzenia (oczyszczona ze znaków nowej linii za pomocą `-replace`) |

   - **Wymaganie dla kolumny `RelatedFile`:** użyj operatora **`-match`** oraz zmiennej
     automatycznej **`$Matches`**, aby wyszukać w treści wiadomości (`Message`) pierwszą nazwę
     pliku wykonywalnego (`.exe`) lub biblioteki (`.dll`), np. `Vpn.exe`, `vssvc.exe`,
     `qmgr.dll`. Jeśli wiadomość nie zawiera takiego pliku, wstaw wartość `"-"`.
3. Wyświetla raport w konsoli oraz zapisuje go do pliku CSV o wskazanej ścieżce.
4. Wypisuje na ekranie liczbę zdarzeń pogrupowanych według dostawcy zdarzenia (`ProviderName`),
   posortowaną malejąco.
5. Wypisuje na ekranie liczbę zdarzeń dla każdego poziomu (`Level`).

---

## Zadanie 6

Napisz skrypt PowerShell, który kompleksowo analizuje nieudane próby uwierzytelnienia w systemie
Windows na podstawie dziennika `Security`:

1. Jako parametr przyjmuje liczbę dni wstecz (`-Days`, domyślnie `14`) i pobiera z dziennika
   `Security` zdarzenia o identyfikatorze **`4625`** (nieudane logowanie).
   - *Uwaga:* Odczyt dziennika `Security` wymaga uruchomienia konsoli jako **Administrator**.
   - Do wygenerowania testowych zdarzeń sieciowych możesz użyć w terminalu polecenia:
     `net use \\127.0.0.1\IPC$ /user:test_intruz "ZleHaslo123!"`
2. Parsuje dane XML każdego zdarzenia (sekcję `<EventData>`), mapuje numeryczny kod `LogonType`
   na czytelny opis słowny za pomocą słownika **`Hashtable`** lub instrukcji **`switch`** i buduje
   raport zawierający następujące kolumny:

   | Kolumna w raporcie | Opis zawartości |
   | :--- | :--- |
   | **`TimeCreated`** | Data i godzina wystąpienia zdarzenia |
   | **`TargetUserName`** | Nazwa konta, które próbowało się zalogować |
   | **`TargetDomainName`** | Domena lub komputer, do którego próbowano się zalogować |
   | **`IpAddress`** | Adres IP źródła logowania (jeśli dostępny) |
   | **`WorkstationName`** | Nazwa komputera, z którego próbowano się zalogować |
   | **`LogonType`** | Surowy kod typu logowania (np. `2`, `3`, `10`) |
   | **`LogonTypeDesc`** | Opis typu logowania ze słownika/`switch` (np. `2` ➔ `Interaktywne`, `3` ➔ `Sieciowe`, `5` ➔ `Usługa`, `7` ➔ `Odblokowanie`, `10` ➔ `RDP`) |
   | **`FailureReason`** | Przyczyna niepowodzenia (kod słownikowy, np. `%%2313`) |
   | **`SubStatus`** | Kod błędu `NTSTATUS` (umożliwia szczegółową analizę przyczyny) |

3. Wyświetla raport w konsoli oraz zapisuje go w katalogu skryptu do pliku CSV o nazwie
   `failed_logons_<timestamp>.csv`, gdzie `<timestamp>` to aktualna data i godzina w formacie
   `"yyyy-MM-dd-HH-mm"` (lub pod ścieżką nadpisaną opcjonalnym parametrem `-OutputPath`).
4. **Obsługuje błędy za pomocą bloku `try / catch`:** zarówno pobieranie zdarzeń z dziennika
   `Security`, jak i zapis raportu do pliku CSV muszą być zabezpieczone blokiem
   `try { ... } catch { ... }` z wymuszeniem błędów terminujących (`-ErrorAction Stop`), tak aby
   w razie braku uprawnień Administratora, braku pasujących zdarzeń lub błędu zapisu pliku skrypt
   wyświetlił czytelny komunikat diagnostyczny zamiast surowego wyjątku.
5. Ustala, z jakiego adresu IP (z pominięciem pustych wpisów oraz `"-"`) było **najwięcej**
   nieudanych prób logowania oraz **o której godzinie** wystąpiła ostatnia próba z tego adresu.
6. Wypisuje na ekranie zestawienie liczby nieudanych logowań pogrupowanych według adresów IP
   (posortowane malejąco według liczby prób).

---

## Wymagania ogólne i implementacyjne

- **Czytelność i standardy kodu:** W skryptach i funkcjach stosuj pełne nazwy cmdletów oraz
  parametrów (bez aliasów konsolowych takich jak `?`, `%`, `gci`, `ft`, `sls`).
- **Parametryzacja:** Do przekazywania argumentów wejściowych używaj bloku `param(...)`
  z określonymi typami danych (np. `[string]`, `[int]`) i wartościami domyślnymi.
- **Bezpieczne ścieżki:** Ścieżki do plików wyjściowych buduj z użyciem cmdletu `Join-Path` oraz
  zmiennej automatycznej `$PSScriptRoot`.
- **Kodowanie i format CSV:** Pliki wynikowe CSV zapisuj bez nagłówka typu (`-NoTypeInformation`)
  oraz z kodowaniem `UTF-8` (`-Encoding UTF8`). Skrypty `.ps1` zapisuj w kodowaniu `UTF-8 with BOM`.
