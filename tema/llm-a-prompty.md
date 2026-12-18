# Téma: cvičenie – Mobil ako osobný tréner

- **Prezentácia:** [`prezentacia-cvicenie.pptx`](prezentacia-cvicenie.pptx) (PowerPoint, s poznámkami
  pre rečníka) a [`prezentacia-cvicenie.pdf`](prezentacia-cvicenie.pdf). Zoznam zdrojov je na
  poslednej snímke.
- **Generátor:** [`generuj_prezentaciu.js`](generuj_prezentaciu.js) (pptxgenjs), screenshoty berie
  z `projekt/docs/screenshots/`.

## Použitie LLM

| | |
|---|---|
| Nástroj | Claude Code (desktop), model Claude Opus 5.5 |
| Na čo | výber obsahu k téme „cvičenie“, overenie faktov cez webové vyhľadávanie, návrh a vygenerovanie snímok (pptxgenjs), vizuálna kontrola renderu |
| Čo je overené | každé číslo v prezentácii má zdroj zo zoznamu: WHO 150–300 min a 2 dni posilňovania, BlazePose 33 bodov a 30+ fps na Pixel 2 (arXiv 2006.10204), ML Kit – jedna osoba a tvár v zábere, Apple Vision 19 bodov, TYPE_STEP_COUNTER od reštartu, Health Connect na Androide 14, koniec Google Fit API v roku 2026 (zdroje overené 18. 12. 2026) |
| Z vlastnej práce | prahy uhlov (155° / 95°, boky 20°, koleno 135°), chyby formy, limity (záber na šírku, šum −24°, TTS v angličtine) a screenshoty pochádzajú z mojej appky STC a jej skúšania na telefóne Nothing Phone (4a) |
| Čo treba skontrolovať pred prednáškou | prezentáciu si prejsť v PowerPointe – render som kontroloval cez Keynote, písmo Calibri môže v inom programe vyzerať trochu inak |

Interpretácia témy je moja: „cvičenie“ som spracoval ako **mobilné technológie pri cvičení**
(senzory, rozpoznávanie postoja kamerou, zdravotné dáta, súkromie) s ukážkou vlastnej appky.

## História promptov

Iba to, čo som písal ja (z konverzácie, v ktorej vznikla aj appka STC):

1. pridaj tie pripomienky, pridajme to že by appka vedela locknut ine appky ak si neodklikuješ tebou nastavený denný počet, plus TTS sa pokazil a v mobile je v angličtine, mam ho pripojiť? tema je čvičnie
2. importuj to do figmy a daj link urob to a dokonči u9 však je hotova prečo nie je na maine. aj prezentáciu sprav
