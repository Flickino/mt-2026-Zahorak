# U7 – Počasie s pamäťou

Flutter appka nad Open-Meteo (bez API kľúča). Mestá si používateľ vyhľadá a pridá sám,
appka si pamätá mestá, nastavenia, posledné počasie aj vlastnú históriu meraní.

## Kde sú aké dáta a prečo

| Dáta | Úložisko | Prečo práve tam |
|---|---|---|
| Nastavenia (°C/°F, interval obnovy, téma) | `shared_preferences` | pár malých hodnôt kľúč–hodnota, žiadne dotazy |
| Moje mestá (pridanie, odstránenie, poradie) | **SQLite** (`sqflite`) cez `CityRepository` | relačné dáta, poradie cez stĺpec `position`, duplicitu stráži primárny kľúč (`id` z geocoding API) |
| Posledné počasie (cache) | **JSON súbory** (`weather_cache/<id>.json`) | celý blok sa vždy prepíše naraz a nikdy sa v ňom nehľadá; offline sa číta tým istým parserom ako odpoveď zo siete |
| Vlastná história meraní (časť 5) | **SQLite** tabuľka `measurements` | časový rad – dotazy „posledných 7 dní pre mesto“, počty, mazanie |

Teplota sa sťahuje aj ukladá **vždy v °C** – prepočet na °F je až v UI, takže zmena jednotky
nepotrebuje sieť a cache ostáva platná.

## Časti

1. **Počasie** – zoznam mojich miest, vyhľadanie mesta (geocoding, debounce, staré odpovede sa
   zahadzujú), detail s hodinovou a 7-dňovou predpoveďou, obnovenie potiahnutím aj automaticky,
   stavy načítania / chyby / prázdny zoznam. Počasie všetkých miest ide **jednou požiadavkou**
   (Open-Meteo prijme zoznam súradníc).
2. **Nastavenia** – °C/°F, interval obnovy **15 / 30 / 45 / 60 min**, téma. Načítajú sa ešte pred
   prvým snímkom (appka nebliká). Interval je násobkom 15 min, lebo Open-Meteo mení aktuálne
   počasie každých 15 minút – poznámka je priamo pod výberom v appke.
3. **Mestá v databáze** – rozhranie `CityRepository`; v časti 1 išla appka s
   `InMemoryCityRepository`, v časti 3 sa vymenila iba implementácia za `SqliteCityRepository`
   (UI ani controller sa nemenili). Odstránenie potiahnutím so „Späť“, poradie ťahaním.
4. **Cache a offline** – pri štarte sa **najprv ukážu uložené dáta**, až potom sa ide na sieť.
   Scenár „otvorím appku v tuneli a interval medzitým uplynul“: na obrazovke sú posledné dáta
   s časom *Aktualizované pred 3 h* a pás *Offline – zobrazujem uložené dáta*, nič sa nezmaže.
   Požiadavka má **časový limit 10 s** – v tuneli systém hlási „pripojený“, ale nič neprejde.
   Keď systém hlási, že sieť nie je vôbec, na server sa ani nejde. Po návrate siete
   (`connectivity_plus`) sa dáta obnovia hneď.
5. **Vlastné rozšírenie – Moja história** – pri každej úspešnej obnove sa zapíše aktuálna teplota
   mesta (jedno meranie na 15-minútový interval servera). Detail mesta ukazuje graf za
   posledných 7 dní, najnižšiu a najvyššiu nameranú teplotu; v nastaveniach je počet meraní
   a ich zmazanie. Drží sa najviac 30 dní. Tabuľka pribudla **migráciou databázy v1 → v2**, takže
   mestá uložené v časti 3 ostali.

Automatická obnova beží **iba keď je appka otvorená** (bez widgetu na ploche a bez obnovy na
pozadí). Keď appka ide do pozadia, časovač sa zastaví; po návrate sa staré dáta obnovia hneď.
Ručná obnova časovač resetuje a dve obnovy naraz sa nespustia.

## Rozdelenie kódu (`app/lib/`)

| Súbor | Zodpovednosť |
|---|---|
| `api/open_meteo_api.dart` | jediná trieda so sieťou: forecast + geocoding, časový limit, `ApiException` |
| `model/` | `City`, `Weather` (+ hodinová / denná predpoveď), `AppSettings`, `Measurement`, kódy WMO |
| `data/app_database.dart` | otvorenie SQLite, schéma, migrácia |
| `data/city_repository.dart` | rozhranie `CityRepository` + verzia v pamäti |
| `data/sqlite_city_repository.dart` | mestá v SQLite |
| `data/weather_cache*.dart` | cache počasia – JSON súbory (na webe úložisko prehliadača) |
| `data/settings_store.dart` | nastavenia v `shared_preferences` |
| `data/measurement_repository.dart` | história meraní |
| `state/weather_controller.dart` | mestá, počasie, časovač, životný cyklus appky, offline |
| `state/settings_controller.dart` | aktuálne nastavenia + uloženie |
| `ui/` | obrazovky (zoznam, hľadanie, detail, nastavenia) a widgety |

## Screenshoty (`screenshots/`)

Na Macu nebol nainštalovaný iOS Simulator ani Android emulátor, preto sú screenshoty z webovej
verzie tej istej appky v rozmere mobilu (375 × 812). Offline stav je nasimulovaný zablokovaním
požiadaviek na `open-meteo.com` v prehliadači – appka ide tou istou cestou ako pri výpadku siete.

| Súbor | Čo ukazuje |
|---|---|
| `cast1-01-prazdny-zoznam.jpg` | prvé spustenie – žiadne mesto, výzva na pridanie |
| `cast1-02-vyhladanie-mesta.jpg` | vyhľadanie „Trnava“ cez geocoding |
| `cast1-03-moje-mesta.jpg` | moje mestá s počasím |
| `cast1-04-detail-mesta.jpg` | detail – aktuálne počasie, hodiny, dni |
| `cast2-01-nastavenia.jpg` | °F, obnova 30 min s poznámkou o 15 min, tmavá téma, počet meraní |
| `cast2-02-po-restarte-fahrenheit-tmava-tema.jpg` | po reštarte: nastavenia aj poradie miest (Tokio presunuté na 2. miesto) ostali, počasie z cache bez novej požiadavky |
| `cast3-01-odstranenie-potiahnutim.jpg` | odstránenie mesta potiahnutím doľava |
| `cast4-01-offline-ulozene-data.jpg` | bez siete – uložené dáta + pás *Offline* |
| `cast4-02-offline-detail.jpg` | detail offline (Tokio – hodiny podľa miestneho času mesta) |
| `cast5-01-moja-historia.jpg` | vlastná história meraní – graf, počet, min/max |

Videá (reštart po zmene nastavení a miest, režim lietadlo) treba natočiť na telefóne.

## Testy

`flutter test` – 11 testov: štart v tuneli s cache, bez siete sa nejde na server a po návrate
siete sa obnoví, chyba servera nemaže dáta, časový limit, jedna požiadavka pre viac miest,
SQL repozitáre (poradie, duplicita), migrácia v1 → v2, graf.

## Spustenie

```bash
cd app
flutter pub get
flutter run
```

Webový náhľad (na pozretie z mobilu v tej istej sieti):

```bash
cd app
flutter build web
cd build/web && python3 -m http.server 8080
```

Na webe beží SQLite ako WebAssembly (`web/sqlite3.wasm`, `sqflite_common_ffi_web`) a cache
počasia je v úložisku prehliadača – web nemá súborový systém. Video s režimom lietadlo treba
natočiť z natívnej appky (telefón / Android emulátor), iOS Simulator režim lietadlo nemá.
