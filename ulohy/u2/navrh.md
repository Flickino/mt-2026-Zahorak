# U2 – Návrh obrazoviek STC (Smart Training Coach)

> Návrh vznikol **dodatočne 18. 12. 2026**, po implementácii appky (U2 som v termíne neodovzdal).
> Vychádza z toho, ako má hlavný tok vyzerať; odchýlky hotovej appky sú nižšie.

- **Dizajnový jazyk:** Material Design 3 (Android), tmavá téma, farebná schéma zo seedu *deepOrange*.
  Štandardné prvky M3: horná lišta, `NavigationBar` (dolná navigácia), karty, `FilledButton` /
  `OutlinedButton`, prepínače, výberové čipy, zoznam.
- **Figma:** [STC – návrh hlavného toku (U2)](https://www.figma.com/design/KGFa3lnBiuGVIbqquodJwG/STC-%E2%80%93-n%C3%A1vrh-hlavn%C3%A9ho-toku--U2-) – SVG importované ako frame 2520×1100,
  texty a tvary sú upraviteľné vrstvy.
- **Súbory:** [`stc-navrh.pdf`](stc-navrh.pdf) – obrazovky s prechodmi na jednej strane,
  [`stc-navrh.svg`](stc-navrh.svg) – zdroj importu do Figmy, [`stc-navrh.png`](stc-navrh.png) – náhľad.
  SVG generuje [`generuj_navrh.py`](generuj_navrh.py) (`python3 generuj_navrh.py stc-navrh.svg`).
- **Nástroj a model:** Claude Code, Claude Opus 5.5 – vygeneroval SVG podľa mojej appky a zadania
  a vložil ho do Figmy cez webový prehliadač (v mojom prihlásenom účte).

![Hlavný tok](stc-navrh.png)

## Obrazovky hlavného toku

1. **Domov** – dnešný počet klikov voči dennému cieľu, štatistiky (týždeň, rekord, tréningy),
   tlačidlo *Začať tréning*. Dolná lišta: Tréning / História / Nastavenia.
2. **Nový tréning** – počet klikov (−/+ a rýchla voľba), hlas zapnúť/vypnúť, návod *Ako postaviť telefón*, *Štart*.
3. **Tréning** – náhľad kamery s kostrou tela, počítadlo, uhol v lakti a odklon bokov,
   upozornenie na chybu formy, priebeh a čas, *Ukončiť tréning*.
4. **Výsledok** – kliky, čas, chyby formy; *Zahodiť* alebo *Uložiť*.
5. **História** – zoznam uložených tréningov (aj prázdny stav), ťuknutím detail.

## Prechody

| Odkiaľ | Akcia | Kam |
|---|---|---|
| Domov | *Začať tréning* | Nový tréning |
| Nový tréning | *Štart* (pýta povolenie kamery) | Tréning |
| Tréning | dosiahnutý cieľ alebo *Ukončiť* | Výsledok |
| Výsledok | *Uložiť* / *Zahodiť* | Domov (tréning je v Histórii) |
| dolná lišta | História / Nastavenia | História, Nastavenia |

## Odchýlky hotovej appky od návrhu

- Tréning je v appke **na šírku** – na výšku sa telo pri klikoch nezmestí do záberu (zistené pri teste).
- Pribudli obrazovky *Ako postaviť telefón*, *Detail tréningu*, *Nastavenia* a *Zamknuté aplikácie*.
