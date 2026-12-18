# História promptov – U9

Nástroj: Claude Code. Iba moje prompty, v poradí, ako som ich písal.

1. priprav sa na ulohu u9 zdrojak dal do app/, moje prompty do prompts/ a screenshoty do screenshots/, skontroluj či mame funkčný android emulator.
2. Appka:

   * Nazov: "Zaparkoval som tu"
   * bude tam karta "auto" - kde sa bude aktualizovať čas ako dlho parkujem
   * nové parkovanie prepíše staré len po odsuhlasení, je ale aj možnosť ukončiť aktualne parkovanie
   * reštart appky neoplyvní data - parkovanie
   * pokým sa zistuje poloha uživatel o tom vie

   Dôkazy: Screenshoty že reštart neovyplivnil data a screenshot zablokovaného povolenia.

   Miesto emulatoru napojím mobil s usb debuggingom
   quick check či sa chapeme
3. Rieš ešte permissie "denied, deniedForever, whileInUse,always,unableToDetermine"
   potom čo dokončíš daj vedieť a po odsuhlasení commitni - "U9 etepa 1".
   Otvorené otázky zatial nerieš uloha je rozdelená na 3 etapy.
4. Najprv screenshoty
5. Áno, commitni
6. Zatiaľ nie
7. Etapa 2: pridaj mapu s polohou auta a mojej polohy

   * moja poloha sa aktualizuje priebežne a posuvá sa realtime na mape
   * čiara medzi mnou a autom a vzdialenosť (350m, 1, 2 km)
   * tlačidla ktore vycentruju: "na mňa", "ukaž obe" - (mapa približené aby bolo vidieť aj mňa aj auto)
   * keď som bližšie než 20m, výrazný text "Si pri aute"
   * odber polohy sa pri dochode z obrazovky ukončí!

   Urob screenrecord so simulovanou trasou k autu až po text "Si pri aute"
   Potom check a opýtať sa na commit.
8. commit plus puš aj s commitom z prvej etapy
9. Áno, pushni všetko
10. Etapa 3: vieme prerobiť  tu čiaru k autu v mape k najdeniu Najbližšiej trasy? Neviem či je A* alebo chceme používať kombinaciu dvoch, to narvrhni v odpovedi. Idealne by som pridal takého pomocníka ktorý využíva funkciu zariadenia ako takého. Mam nothing daj mi že ked budem v situacii "Si pri aute" bude blikať glyph. Ešte chcem niečo pridať daj navrhy a či je všetko tu napísane zrealizovatelne
11. tak skusme tu mapu ale dajme to ako test branch + Glyph sdk podporujem moj "Nothing A069" je Nothing 4A, skusme to skombinovať s krokomerom a parkovací listok, idealne prepojiť s datamesta trnava ak je to možne?
12. urchli to
13. netreba video tohto ig
14. Áno, commitni
15. Áno, pushni
16. importuj to do figmy a daj link urob to a dokonči u9 však je hotova prečo nie je na maine. aj prezentáciu sprav *(zlúčenie etapy 3 do main)*
