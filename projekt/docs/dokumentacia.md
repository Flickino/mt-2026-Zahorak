# STC – Smart Training Coach

**Názov:** STC – Smart Training Coach (na ploche telefónu *STC Coach*) · **Platforma:** Android (Flutter) · **Stav:** kontrolný bod *Aplikácia* (8. 12. 2026)

> Polož telefón na zem, zacvič si kliky a STC ich spočíta za teba. Kamera sleduje tvoje telo,
> tréner nahlas počíta a hneď povie, keď prepadávaš v bokoch alebo nejdeš dosť nízko.

## Problém a pre koho

Pri klikoch doma nik nekontroluje formu – prepadnuté boky, plytké opakovania a nevystreté ruky
sú najčastejšie chyby, ktoré znižujú účinok cvičenia a zaťažujú chrbát. STC je pre ľudí, ktorí
cvičia sami bez trénera a chcú, aby im niekto počítal a opravoval ich.

## Hlavné funkcie

1. **Počítanie klikov kamerou** – rozpoznanie postoja (Google ML Kit Pose Detection), uhol v lakti.
2. **Kontrola formy** – prepadnuté boky, zadok hore, málo dole, nevystreté ruky.
3. **Hlasový tréner** – text-to-speech nahlas počíta a hovorí, čo robíš zle.
4. **Cieľ tréningu** – nastavíš počet klikov (napr. 10), appka skončí, keď ho dosiahneš.
5. **História a štatistiky** – uložené tréningy s chybami formy, rekord, kliky za týždeň.

## Mobilný aspekt

| Funkcia zariadenia | Na čo | Stav |
|---|---|---|
| Kamera (prúd snímok) | sledovanie cvičenca | pripravuje sa (finál) |
| Strojové učenie v zariadení – ML Kit Pose Detection | 33 bodov tela zo snímky, offline, nič sa neposiela na server | pripravuje sa (finál) |
| Text-to-speech | hlasový tréner | **hotové** |
| Lokálna databáza SQLite | história tréningov | **hotové** |

Projekt je **bez backendu** – dáta sú v telefóne, rozpoznávanie beží v telefóne.

## Architektúra

```mermaid
flowchart LR
  CAM[Kamera] --> MLK[ML Kit Pose Detection]
  MLK -->|body tela| AN[PoseAnalyzer<br/>uhly]
  SIM[Simulácia] -->|PoseMetrics| RC
  AN -->|PoseMetrics| RC[RepCounter<br/>počítanie + forma]
  RC -->|udalosti| WS[WorkoutSession]
  WS --> UI[Obrazovky]
  WS --> TTS[VoiceCoach<br/>flutter_tts]
  UI --> REPO[WorkoutRepository] --> DB[(SQLite)]
  UI --> SET[SettingsStore] --> SP[(shared_preferences)]
```

| Vrstva | Súbory (`code/app/lib/`) |
|---|---|
| Rozpoznanie a logika klikov (čistý Dart, bez kamery – testovateľné) | `pose/pose_frame.dart`, `pose/pose_analyzer.dart`, `pose/rep_counter.dart` |
| Stav tréningu | `state/workout_session.dart`, `state/settings_controller.dart` |
| Služby zariadenia | `services/voice_coach.dart` (TTS); kamera + ML Kit pribudnú |
| Dáta | `data/app_database.dart`, `data/workout_repository.dart`, `data/settings_store.dart` |
| UI | `ui/app_shell.dart`, `ui/screens/*` |
| Konfigurácia | `config/app_config.dart` ← `.env` cez `--dart-define-from-file` |

**Prečo takto:** logika počítania pracuje s `PoseFrame` / `PoseMetrics`, nie priamo s typmi
ML Kit. Adaptér z ML Kit sa pripojí neskôr a celá logika sa medzitým dá testovať
na syntetických dátach (testy v `test/`). Simulácia v appke posiela do počítadla tie isté
metriky, aké vzniknú z kamery.

### Ako sa počíta klik

Uhol v lakti (rameno – lakeť – zápästie): **hore ≥ 155°** → pod 140° *ide dole* →
**≤ 95° dole** → späť ≥ 155° = 1 klik. Rozdielne prahy pre smer dole a hore bránia tomu, aby
šum detektora započítal jeden klik dvakrát.

| Chyba | Podmienka |
|---|---|
| Prepadnuté boky / zadok hore | odklon bokov od priamky rameno – členok > 20° aspoň 4 snímky za sebou |
| Málo dole | návrat hore bez toho, aby uhol v lakti klesol pod 95° (klik sa nezapočíta) |
| Nevystreté ruky | po spodku sa zdvihne nad 125°, ale znova klesne bez vystretia |

Prahy sa doladia na skutočných klikoch pri pripájaní kamery.

## Obrazovky a tok

```
Domov ──Začať tréning──▶ Nový tréning ──Štart──▶ Tréning ──koniec──▶ Výsledok ──Uložiť──▶ Domov
                              │                                                   
                              └─▶ Ako postaviť telefón                            
História ──▶ Detail tréningu (zmazať)          Nastavenia (hlas, predvolený počet)
```

| Obrazovka | Čo robí |
|---|---|
| Domov | štatistiky (týždeň, rekord, počet tréningov), štart |
| Nový tréning | počet klikov (−/+, rýchla voľba), hlas zapnúť/vypnúť |
| Ako postaviť telefón | návod na umiestnenie kamery |
| Tréning | počítadlo, priebeh, čas, upozornenie na formu, simulácia |
| Výsledok | kliky, čas, chyby formy – uložiť / zahodiť |
| História | zoznam tréningov (načítavanie, chyba, prázdny stav) |
| Detail tréningu | súhrn a zmazanie |
| Nastavenia | predvolený počet, hlas, rýchlosť reči, test hlasu |

Návrh obrazoviek z U2 zatiaľ nie je v repozitári – doplní sa odkaz a zmeny oproti návrhu.

## Screenshoty

Z telefónu Nothing (Android 17), 7. 12. 2026 – kliky sú zatiaľ zo simulácie.

| Domov | Nový tréning | Tréning – chyba formy | Výsledok | História po reštarte |
|---|---|---|---|---|
| ![](screenshots/01-domov.png) | ![](screenshots/02-novy-trening.png) | ![](screenshots/03-trening-chyba-formy.png) | ![](screenshots/04-vysledok.png) | ![](screenshots/05-historia-po-restarte.png) |

## Technológie

Flutter 3.47 / Dart 3.13, Material 3. Balíky: `sqflite` (+ `sqflite_common_ffi_web` pre náhľad
v prehliadači), `shared_preferences`, `flutter_tts`. Pribudnú `camera`,
`google_mlkit_pose_detection`, `permission_handler`. Spustenie: [`code/app/LAUNCH.md`](../code/app/LAUNCH.md).

## Stav ku kontrolnému bodu 8. 12.

- ✅ Flutter projekt, 8 obrazoviek s navigáciou (dolná lišta + toky)
- ✅ logika počítania klikov a kontroly formy + simulácia
- ✅ hlasový tréner (TTS), história v SQLite, nastavenia
- ✅ 18 automatizovaných testov (`flutter test`)
- ✅ overené na telefóne (Android 17): tok tréningu, hlas (Google TTS), uloženie a história po reštarte
- ⏳ do finálu: kamera + ML Kit, oprávnenie kamery (aj odmietnutie), kostra tela cez obraz,
  doladenie prahov, CI (GitHub Actions)

## Použitie LLM nástrojov

| Časť projektu | Nástroj a model | Spôsob použitia | Podiel AI |
|---|---|---|---|
| návrh a architektúra | Claude Code, Claude Opus 5.5 | návrh vrstiev a logiky počítania podľa mojej predstavy | čiastočný |
| obrazovky a UI | Claude Code, Claude Opus 5.5 | generovanie obrazoviek a navigácie | prevažný |
| dáta a backend | Claude Code, Claude Opus 5.5 | SQLite repozitár, nastavenia | prevažný |
| funkcia zariadenia | Claude Code, Claude Opus 5.5 | logika uhlov a stavový automat klikov, TTS | prevažný |
| dokumentácia | Claude Code, Claude Opus 5.5 | prvá verzia tohto dokumentu | prevažný |
| ladenie chýb | Claude Code, Claude Opus 5.5 | testy, kontrola v prehliadači | prevažný |

Nápad appky (kliky, kontrola formy kamerou, hlasové upozornenia, Android) je môj. História
promptov: [`prompty.md`](prompty.md). Zhodnotenie práce s nástrojom doplním vo finále.
