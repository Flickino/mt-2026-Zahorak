# STC – Smart Training Coach

**Názov:** STC – Smart Training Coach (na ploche telefónu *STC Coach*) · **Platforma:** Android (Flutter) · **Stav:** finál (18. 12. 2026)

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
6. **Denný cieľ** – koľko klikov chceš za deň; domov ukazuje, koľko ti ešte chýba.
7. **Pripomienka tréningu** – notifikácia v nastavený čas, kým denný cieľ nesplníš.
8. **Zámok aplikácií** – vybrané aplikácie (napr. sociálne siete) sa neotvoria, kým neodcvičíš denný cieľ.

## Mobilný aspekt

| Funkcia zariadenia | Na čo | Stav |
|---|---|---|
| Kamera (prúd snímok, predná kamera) | sledovanie cvičenca, náhľad s kostrou tela | **hotové** |
| Strojové učenie v zariadení – ML Kit Pose Detection | 33 bodov tela zo snímky priamo v telefóne; obraz ani body tela sa neposielajú (knižnica ML Kit odosiela Googlu len anonymné štatistiky použitia) | **hotové** |
| Oprávnenie kamery | pýta sa pri štarte tréningu; odmietnutie aj trvalé odmietnutie ošetrené | **hotové** |
| Text-to-speech | hlasový tréner | **hotové** |
| Displej nezhasne počas tréningu (wakelock) | kamera sníma celý čas | **hotové** |
| Lokálna databáza SQLite | história tréningov | **hotové** |
| Lokálne notifikácie (+ oprávnenie notifikácií) | denná pripomienka tréningu, prežije reštart telefónu | **hotové** |
| Služba prístupnosti (Android) | zámok vybraných aplikácií do splnenia denného cieľa | **hotové** |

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
| Kamera a ML Kit | `pose/pose_source.dart` (rozhranie), `pose/pose_source_mlkit.dart` (Android), `pose/pose_source_stub.dart` (web), `ui/widgets/camera_view.dart`, `ui/widgets/skeleton_painter.dart` |
| Služby zariadenia | `services/voice_coach.dart` (TTS), `services/camera_permission.dart` |
| Dáta | `data/app_database.dart`, `data/workout_repository.dart`, `data/settings_store.dart` |
| UI | `ui/app_shell.dart`, `ui/screens/*` |
| Denný cieľ, pripomienky, zámok | `state/daily_goal.dart` (logika, rozhrania), `services/reminder_notifications.dart`, `services/app_lock_channel.dart`, Android `AppLockService.kt` + `MainActivity.kt` (kanál `stc/app_lock`) |
| Konfigurácia | `config/app_config.dart` ← `.env` cez `--dart-define-from-file` |

**Prečo takto:** logika počítania pracuje s `PoseFrame` / `PoseMetrics`, nie priamo s typmi
ML Kit. Typy ML Kit sa prevádzajú len v `pose_source_mlkit.dart`, takže celá logika sa dá
testovať na syntetických dátach (testy v `test/`). Simulácia v appke posiela do počítadla tie
isté metriky, aké vzniknú z kamery. Webový náhľad ML Kit nemá (podmienený import), funguje
v ňom simulácia.

### Kamera a oprávnenie

1. Pri štarte tréningu sa appka opýta na kameru (systémový dialóg). Na obrazovke je vysvetlené,
   že obraz sa nikam neposiela.
2. **Odmietnutie** → text s vysvetlením a tlačidlo *Povoliť kameru* (opýta sa znova).
3. **Trvalé odmietnutie** → tlačidlo *Otvoriť nastavenia*; po návrate do appky sa povolenie
   skontroluje a kamera sa spustí sama.
4. Pri odchode z appky sa kamera uvoľní, po návrate znova spustí. Simulácia funguje vo všetkých
   stavoch.

Snímky z prednej kamery (NV21) idú do ML Kit v režime *stream*; kým sa jedna spracúva, ďalšie sa
zahadzujú. Rotácia snímky sa počíta zo senzora kamery a natočenia telefónu.

### Ako sa počíta klik

Uhol v lakti (rameno – lakeť – zápästie): **hore ≥ 155°** → pod 140° *ide dole* →
**≤ 95° dole** → späť ≥ 155° = 1 klik. Rozdielne prahy pre smer dole a hore bránia tomu, aby
šum detektora započítal jeden klik dvakrát.

| Chyba | Podmienka |
|---|---|
| Prepadnuté boky / zadok hore | odklon bokov od priamky rameno – členok > 20° aspoň 4 snímky za sebou |
| Málo dole | návrat hore bez toho, aby uhol v lakti klesol pod 95° (klik sa nezapočíta) |
| Nevystreté ruky | po spodku sa zdvihne nad 125°, ale znova klesne bez vystretia |
| Mimo polohy kliku | priamka rameno – členok je sklonená viac ako 45° od vodorovnej (stojí, sedí) **alebo** uhol v kolene je pod 135° (kľačí) – nič sa nepočíta, tréner povie *Zaujmi polohu kliku* |
| Telo mimo záberu | niektorý z bodov má istotu < 0,5 dlhšie ako ~1 s – *Nevidím ťa celého* |

Znamienko odklonu bokov sa určuje voči zápästiu (je na zemi), nie voči osi obrazu – výsledok
nezávisí od natočenia telefónu ani od zrkadlenia prednej kamery.

**Prvý test na telefóne (7. 12.):** pri státí pred kamerou appka započítala „klik“ a hlásila
prepadnuté boky – detektor dopočítal členky mimo záberu. Preto pribudla kontrola polohy kliku
podľa sklonu tela. Ďalší test ukázal, že **na kolenách** s predkloneným trupom a pohybom rúk
sa kliky stále počítali – sklon tela nestačil, pribudla kontrola vystretých nôh (uhol v kolene).
Tretí test (skutočné kliky) ukázal, že **na výšku sa telo do záberu nezmestí** – chodidlá boli
mimo obrazu, detektor zle odhadol koleno (44° pri vystretých nohách) a appka nepočítala.
Riešenie: tréning má rozloženie na šírku (kamera cez celú výšku displeja), appka hovorí konkrétny
dôvod (*telo nie je vodorovne* / *nohy vidím pokrčené*) a prah kolena je 135° s rezervou pre
nepresnosť detektora. Náhľad ukazuje **celý záber kamery bez orezania**, aby cvičenec hneď videl,
keď mu chodidlá vypadnú z obrazu.

**Štvrtý test (na šírku, 7. 12.):** počítanie funguje – tréning s cieľom 10 sa dopočítal do konca,
klik s prepadnutými bokmi sa započítal aj s upozornením, plytké kliky sa nezapočítali a appka
hlásila *Málo dole*. Pri rovnom tele sa raz objavil odklon bokov −24° (*zadok hore*) – prah 20° je
blízko šumu detektora, sleduje sa.
Prahy uhlov treba ešte doladiť na skutočných klikoch; na obrazovke je preto vidieť aktuálny uhol
v lakti a odklon bokov.

### Denný cieľ, pripomienky a zámok aplikácií

`DailyGoalSync` sa spustí pri štarte, pri zmene nastavení, po uložení tréningu a pri návrate do
appky. Zistí dnešné kliky zo SQLite a podľa nich:

- **naplánuje pripomienky** na 7 dní dopredu (každý deň zvlášť, v UTC) – dnešnú len vtedy, keď cieľ
  ešte nie je splnený. Po splnení cieľa sa dnešná zruší. Oprávnenie notifikácií sa pýta pri zapnutí;
  pri odmietnutí appka povie, že pripomienka nepríde, a prepínač nechá vypnutý.
- **pošle stav zámku** do Androidu: zoznam zamknutých aplikácií a deň, keď bol cieľ splnený.
  Služba prístupnosti `AppLockService` sleduje iba, ktorá aplikácia prišla do popredia (obsah okien
  nečíta). Ak je zamknutá a dnes ešte nie je splnený cieľ, vráti používateľa na plochu, ukáže
  notifikáciu a otvorí STC s hláškou *„Aplikácia Instagram je zamknutá – chýba ti ešte N klikov“*
  a tlačidlom *Začať tréning*. STC sa otvára s oneskorením 400 ms – prvá verzia ho spúšťala hneď
  a plocha (príkaz *Domov* je asynchrónny) ho na telefóne o 13 ms prekryla.
  Deň sa porovnáva priamo v službe, takže o polnoci zámok platí znova aj bez otvorenia appky.
- Služba prístupnosti sa nedá zapnúť z appky – používateľ ju zapína sám v nastaveniach telefónu
  (appka ho tam pošle a po návrate skontroluje stav). Zámok sa dá kedykoľvek vypnúť v nastaveniach STC.

### Hlasový tréner po reštarte TTS

Pri skúšaní 18. 12. tréner hovoril po anglicky. Príčina: keď Android reštartuje engine Google TTS
(napr. po jeho aktualizácii), `flutter_tts` sa pripojí nanovo a nastaví jazyk telefónu (en-GB).
`VoiceCoach` preto pred každou vetou overí jazyk; ak ho engine odmietne, pripojí sa k nemu znova
a nastaví slovenčinu. Ak slovenský hlas v telefóne chýba, nastavenia to ukážu.

## Obrazovky a tok

```
Domov ──Začať tréning──▶ Nový tréning ──Štart──▶ Tréning ──koniec──▶ Výsledok ──Uložiť──▶ Domov
                              │                                                   
                              └─▶ Ako postaviť telefón                            
História ──▶ Detail tréningu (zmazať)          Nastavenia ──▶ Zamknuté aplikácie
Zamknutá aplikácia ──(služba zámku)──▶ STC: hláška ──Začať tréning──▶ Nový tréning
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
| Nastavenia | predvolený počet, denný cieľ, pripomienka a jej čas, zámok aplikácií, hlas, rýchlosť reči, test hlasu |
| Zamknuté aplikácie | výber aplikácií do zámku (načítavanie, chyba, prázdny zoznam) |

### Návrh obrazoviek (U2)

Návrh hlavného toku (5 obrazoviek, Material Design 3) je v [`ulohy/u2/navrh.md`](../../ulohy/u2/navrh.md)
vo [Figme](https://www.figma.com/design/KGFa3lnBiuGVIbqquodJwG/STC-%E2%80%93-n%C3%A1vrh-hlavn%C3%A9ho-toku--U2-) (zdroj: [SVG](../../ulohy/u2/stc-navrh.svg)). **Vznikol dodatočne 18. 12. 2026** –
úlohu U2 som v termíne neodovzdal a obrazovky najprv vznikli priamo v kóde. Odchýlky appky od návrhu:

- **Tréning je na šírku** – na výšku sa celé telo pri klikoch do záberu nezmestí.
- **Náhľad kamery bez orezania** – cvičenec vidí, keď mu chodidlá vypadnú zo záberu.
- Pribudli obrazovky **Detail tréningu**, **Nastavenia** a **Zamknuté aplikácie** (mimo hlavného toku).

## Screenshoty

Z telefónu Nothing (Android 17), 7. 12. 2026. Prvý riadok – kliky zo simulácie (pred pripojením kamery).

| Domov | Nový tréning | Tréning – chyba formy | Výsledok | História po reštarte |
|---|---|---|---|---|
| ![](screenshots/01-domov.png) | ![](screenshots/02-novy-trening.png) | ![](screenshots/03-trening-chyba-formy.png) | ![](screenshots/04-vysledok.png) | ![](screenshots/05-historia-po-restarte.png) |

**S kamerou (na šírku, skutočné kliky):**

| Hore | Dole (lakeť 71°) |
|---|---|
| ![](screenshots/06-kamera-pocitanie.jpg) | ![](screenshots/13-kamera-dole.jpg) |

| Prepadnuté boky | Málo dole (nezapočíta sa) |
|---|---|
| ![](screenshots/07-kamera-prepadnute-boky.jpg) | ![](screenshots/08-kamera-malo-dole.jpg) |

| Mimo polohy kliku | Telo mimo záberu |
|---|---|
| ![](screenshots/09-kamera-mimo-polohy.jpg) | ![](screenshots/10-kamera-nevidim-telo.jpg) |

**Zámok aplikácií** (po otvorení Instagramu, denný cieľ nesplnený):

![](screenshots/14-zamok-aplikacie.jpg)

**Povolenie kamery:**

| Odmietnuté | Trvalo odmietnuté |
|---|---|
| ![](screenshots/11-povolenie-odmietnute.jpg) | ![](screenshots/12-povolenie-v-nastaveniach.jpg) |

## Technológie

Flutter 3.47 / Dart 3.13, Material 3. Balíky: `camera`, `google_mlkit_pose_detection`,
`permission_handler`, `flutter_tts`, `wakelock_plus`, `flutter_local_notifications`, `timezone`, `sqflite` (+ `sqflite_common_ffi_web` pre
náhľad v prehliadači), `shared_preferences`. Android: `compileSdk 37` (vyžaduje
`permission_handler`), `minSdk 24`. Spustenie: [`code/app/LAUNCH.md`](../code/app/LAUNCH.md).

## Testy a CI

29 automatizovaných testov v `code/app/test/`:

| Súbor | Čo overuje |
|---|---|
| `pose_analyzer_test.dart` | uhol v lakti, odklon bokov nezávisle od otočenia obrazu, telo mimo záberu, stojaci človek |
| `rep_counter_test.dart` | započítanie klikov, šum okolo prahu, *málo dole*, prepadnuté boky, zadok hore, nevystreté ruky |
| `workout_session_test.dart` | tréner hovorí kliky a chyby, koniec po cieli, telo mimo záberu, mimo polohy kliku |
| `workout_repository_test.dart` | uloženie a načítanie tréningu v SQLite, štatistiky (rekord, týždeň, dnes), zmazanie |
| `daily_goal_test.dart` | časy pripomienok (dnešok, prechod cez mesiac), uvoľnenie zámku po splnení cieľa, nastavenia sa prekreslia hneď po zmene |
| `voice_coach_test.dart` | po reštarte TTS enginu sa tréner pripojí znova; chýbajúci slovenský hlas |

GitHub Actions ([`.github/workflows/projekt.yml`](../../.github/workflows/projekt.yml)) pri každom
`git push` spustí `flutter analyze` a `flutter test`.

## Zhodnotenie

**Čo sa podarilo**

- Počítanie klikov kamerou priamo v telefóne (ML Kit) s kontrolou formy a hlasovým trénerom –
  overené na skutočných klikoch (tréning s cieľom 10 sa dopočítal do konca, plytké kliky sa nezapočítali).
- Logika je oddelená od kamery, takže sa dá testovať bez telefónu a v appke ju vie poháňať aj simulácia.
- Ošetrené oprávnenie kamery vrátane trvalého odmietnutia a návratu z nastavení.
- História tréningov v SQLite prežije reštart, obrazovka histórie má stav načítania, chyby aj prázdneho zoznamu.

**Čo sa nepodarilo / slabé miesta**

- Prahy uhlov sú nastavené z niekoľkých testov na jednom človeku. Prah odklonu bokov (20°) je blízko
  šumu detektora – pri rovnom tele sa raz objavil odklon −24°.
- Kamera s rozpoznávaním funguje len na Androide (iOS ani web ML Kit v tomto projekte nemajú).
- Návrh obrazoviek z U2 vznikol až dodatočne, nie pred implementáciou.
- Práca na projekte prebehla v málo týždňoch (väčšina 7. 12.), nie priebežne počas semestra.

**Možné rozšírenia**

- ďalšie cviky (drepy, plank s meraním času),
- graf pokroku v histórii,
- kalibrácia prahov podľa používateľa (prvé 3 kliky ako vzor),
- export histórie (CSV) alebo záloha do cloudu.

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
promptov: [`prompty.md`](prompty.md). Konfigurácia agenta: [`.claude/`](../../.claude/).

### Zhodnotenie práce s nástrojom

**Kde pomohol:** rýchlo pripravil Android SDK a Flutter projekt, navrhol rozdelenie na vrstvy
(logika klikov bez závislosti od ML Kit), napísal testy na syntetických dátach a ovládal telefón cez
USB (inštalácia, screenshoty, logy). Bez neho by som sa za jeden deň nedostal ku kamere s ML Kit.

**Kde navrhol nesprávne riešenie a ako som to zistil:**

- Prvá verzia počítala „klik“ aj pri státí pred kamerou – zistil som to pri prvom teste na telefóne.
- Po oprave (sklon tela) sa kliky stále počítali **na kolenách** – všimol som si to sám pri skúšaní
  a musel som to nástroju vytknúť; až potom pribudla kontrola uhla v kolene.
- Rozloženie na výšku nebolo pri klikoch použiteľné (chodidlá mimo záberu) a náhľad kamery bol orezaný –
  zistil som to pri skutočných klikoch, nie z testov.
- Zámok aplikácií v prvej verzii len zavrel zamknutú aplikáciu – STC sa síce spustilo, ale plocha
  ho hneď prekryla, a nastavenia denného cieľa sa prekreslili až po reštarte appky. Oboje som
  zistil pri skúšaní na telefóne; príčinu zámku ukázalo poradie udalostí v logoch.
- Hlasový tréner na telefóne začal hovoriť po anglicky – pôvodný kód nekontroloval, či engine
  jazyk prijal. Príčinu (reštart TTS enginu) sme našli až v logoch telefónu.
- Testy prechádzali aj vtedy, keď appka na telefóne nefungovala správne – syntetické dáta nezachytili
  šum skutočného detektora. Rozhodujúce bolo skúšanie na telefóne.

**Čo som musel kontrolovať sám:** správanie na skutočných klikoch, či sa nepočítajú zlé kliky a či
hlasový tréner hovorí v správnej chvíli.
