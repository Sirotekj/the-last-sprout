# Poslední výhonek – herní a technická dokumentace

> Zdroj pravdy pro pravidla hry, rozvržení obrazovky a formát dat.
> Při každé změně pravidel se nejdřív upraví tento dokument, pak kód.

## 1. Přehled

Tahová logická hra. Bojovník (hráč) stojí na ploše 9×9 a bojuje proti výhonkům,
kteří se každý tah množí a šíří. Hráč a počítač se střídají: hráč provede jednu akci,
počítač pak nechá výhonky vyrůst a vyhodnotí výhru nebo prohru.

Jeden program **TheLastSprout** se třemi obrazovkami (kap. 8):

| Obrazovka | Účel |
|---|---|
| **Hlavní menu** | start programu, výběr Nová hra / Pokračovat / O hře / Editor / Vypnout |
| **Hra** | hraní levelů kampaně, uložené hry nebo vlastních levelů |
| **Editor** | tvorba levelů; přístupný i hráčům (vlastní levely), autorovi i pro kampaň |

Hra i editor sdílejí stejnou herní logiku a stejný formát levelů.

## 2. Technické parametry

- **Engine:** Godot 4.7.x, GDScript.
- **Platformy:** Windows a macOS.
- **Prostředí:** 2D.
- **Základní rozlišení:** 800×600.
- **Okno:** fullscreen. Obraz se škáluje se zachováním poměru stran
  (stretch mode `canvas_items`, aspect `keep`), zbytek obrazovky je černý.
- **Ovládání:** myš; klávesnice jen pro název levelu v editoru.
- **Jazyk hry:** čeština, s přípravou na angličtinu (viz kap. 14).

## 3. Rozvržení obrazovky

Podle návrhu `inspirace/Draft.png`. Rozměry jsou orientační a doladí se při tvorbě scény.

```
┌──────────────────────────────────────────────────────────┐
│ [Menu]            Level 1                     [O hře]    │  horní lišta (~70 px)
│ ┌───────────────────────────┐   ┌──────────────────────┐ │
│ │                           │   │ Pohyb                │ │
│ │                           │   │ Pistole           ∞  │ │
│ │     hrací plocha 9×9      │   │ Kulomet          12  │ │
│ │     pole 54 px            │   │ Plamenomet        8  │ │
│ │     = 486×486 px          │   │ Granáty           6  │ │
│ │                           │   │──────────────────────│ │
│ │                           │   │ Zničené výhonky: 0   │ │
│ └───────────────────────────┘   │ Tah: 1               │ │
│                                 │ Zničené celkem: 0    │ │
│                                 └──────────────────────┘ │
└──────────────────────────────────────────────────────────┘
```

- **Horní lišta:** tlačítko „Menu“, nadpis „Level N“, tlačítko „O hře“.
- **Hrací plocha vlevo:** 9×9 polí po 54 px.
- **Panel vpravo:** 5 karet (Pohyb, Pistole, Kulomet, Plamenomet, Granáty). U zbraní je
  zbývající počet použití, u pistole „∞“. Vybraná karta je zvýrazněná, karta s počtem 0
  je zašedlá. Pod kartami je „Zničené výhonky“ (počítadlo levelu), číslo tahu
  a „Zničené celkem“ (jen v kampani, viz kap. 8).
- **Vzhled:** kreslený styl na pozadí se strukturou papíru (inspirace: `inspirace/Draft.png`,
  `inspirace/Man.png`, `inspirace/Sprout.png`).

## 4. Hrací plocha

- Čtvercová plocha 9×9 polí, souřadnice `x` a `y` jsou 0–8, počátek vlevo nahoře.
- Každé pole obsahuje právě jedno z:
  - nic (prázdné),
  - bojovníka (na ploše je vždy právě jeden),
  - výhonky s počtem 1–9. Číslo udává počet výhonků na poli, nikdy nesmí být větší než 9.

## 5. Tah hráče

1. Hráč klikne na jednu z 5 karet v panelu. Plocha zvýrazní pole, kam lze akci použít.
2. Dokud hráč neklikne na cíl na ploše, může vybrat jinou kartu.
3. Kliknutím na platný cíl se akce provede a **tah hráče končí**.
4. Kartu s počtem 0 nejde vybrat a nereaguje na kliknutí.

**Dosah** (pistole a granát): pole je v dosahu, když vzdálenost jeho středu od středu
pole bojovníka je nejvýše R délek pole, tedy `dx² + dy² ≤ R²`.
- Pistole: R = 5.
- Granát: R = 4.

| Akce | Zvýraznění | Kliknutí | Spotřeba |
|---|---|---|---|
| **Pohyb** | prázdná pole z 8 okolních polí (jen uvnitř plochy) | bojovník se přesune na pole | neomezeně |
| **Pistole** | pole v dosahu 5 | jen na pole s výhonky: počet → 0, výhonky zmizí | neomezeně |
| **Kulomet** | až po najetí myší nad plochu: linie 4 polí (viz níže) | všechna zvýrazněná pole: počet → 0 | −1 |
| **Plamenomet** | až po najetí myší nad plochu: výseč 30° (viz níže) | všechna zvýrazněná pole: počet → 0 | −1 |
| **Granát** | jemně dosah 4, oblast 3×3 až pod kurzorem (viz níže) | všech 9 polí oblasti 3×3: počet → 0 | −1 |

**Kulomet:**
- Míří libovolným směrem: paprsek vede ze středu bojovníka přes kurzor.
- Paprsek se krokuje po hlavní ose (vodorovné nebo svislé, podle toho, ve které je
  delší) po jednom poli, celkem 4 kroky. V každém kroku je zasažené pole, ve kterém
  paprsek leží.
- Vodorovně, svisle i přesně šikmo tak zasáhne 4 pole v řadě, mezi těmito směry
  linie plynule „uhýbá“. Příklad: bojovník na (4,4) míří směrem (3,1) → zasáhne
  (5,4), (6,5), (7,5), (8,5).
- Na kraji plochy se linie zkrátí.
- Když je kurzor přímo nad bojovníkem, nic se nezvýrazní a kliknutí nic neudělá.

**Plamenomet:**
- Zasahuje kruhovou výseč s úhlem 30° a poloměrem 4 pole, měřeno od středu bojovníka.
- Osa výseče míří od středu bojovníka ke kurzoru (výseč sahá 15° na každou stranu).
- Zasažené je každé pole, do kterého výseč zasahuje aspoň malou částí (pouhý dotyk
  hranou nestačí). Technicky: pole se testuje mřížkou 6×6 bodů a stačí jeden bod ve výseči.
- Pole bojovníka se nepočítá. Na kraji plochy se výseč ořízne.
- Když je kurzor přímo nad bojovníkem, nic se nezvýrazní a kliknutí nic neudělá.

**Granát:**
- Po výběru karty se jemně zvýrazní dosah (pole, kam lze granát hodit).
- Pod kurzorem se výrazně zvýrazní oblast 3×3 se středem na poli pod kurzorem.
- Střed musí být v dosahu, jinak se nic nezvýrazní a kliknutí nic neudělá.
- Na kraji plochy se oblast ořízne.
- Granát bojovníka nezraní.

Počítadlo **Zničené výhonky** se po každé akci zvýší o skutečný počet odebraných výhonků,
tedy o součet úbytků na všech zasažených polích.

## 6. Tah výhonků

Proběhne automaticky hned po tahu hráče (pokud hráč tahem nevyhrál):

1. **Zdvojnásobení:** všechna pole s výhonky se najednou zdvojnásobí.
2. **Strop 9:** co přesáhne 9, se stane přebytkem a pole má 9.
3. **Šíření:** přebytek se rozděluje po jednom výhonku. Každý jde na náhodně vybrané
   sousední pole (z 8 okolních uvnitř plochy), které ještě nemá 9.
   - Pole s přebytkem se zpracovávají po řádcích shora dolů, zleva doprava.
   - Pole, kam výhonek dopadne, se v tomto tahu už znovu nezdvojnásobuje.
   - Šíření je jediný způsob, jak výhonky obsazují nová pole.
   - Když už žádný soused nemá místo, zbytek přebytku zanikne.
4. **Pole bojovníka:** je mezi sousedy, kam může výhonek dopadnout. Dopad na bojovníka
   znamená **prohru** (tah okamžitě končí).
5. **Přelidnění:** po šíření se každé pole s 9 výhonky, jehož všichni sousedé (uvnitř
   plochy) mají také 9, vyprázdní na 0. Vyhodnocuje se pro všechna pole najednou,
   takže souvislý blok plných polí zanikne celý. Tyto výhonky se nepočítají
   do počítadla „Zničené výhonky“.

Příklad: pole s 5 výhonky se zdvojnásobí na 10, zůstane na něm 9 a 1 výhonek se rozšíří
na náhodné sousední pole.

## 7. Výhra a prohra

- **Výhra levelu:** na ploše nezbyl žádný výhonek. Kontroluje se po tahu hráče.
  - Nejde-li o poslední level, zobrazí se nabídka „Další level“.
  - Po posledním levelu hráč vyhrál celou hru.
- **Prohra:** výhonek při šíření vstoupí na pole bojovníka. Zobrazí se nabídka
  „Opakovat level“ (případně „Menu“).

## 8. Průběh hry a obrazovky

Hra má tři obrazovky. Mezi všemi se přepíná krátkým ztmavením do černé a rozsvícením
(asi 0,35 s); po spuštění programu se hlavní menu rozsvítí z černé.

- **Hlavní menu:**
  - nahoře nadpis „Poslední výhonek“, uprostřed pod sebou tlačítka
    **Nová hra | Pokračovat | Editor | Moje kampaň | O hře | Vypnout**,
  - vlevo od nabídky obrázek výhonků (`inspirace/Sprout.png`), vpravo bojovník
    (`inspirace/Man.png`),
  - Nová hra spustí Level 1, Pokračovat načte uloženou hru (bez ní je zašedlé),
    při úplně první Nové hře se nad Levelem 1 zobrazí Nápověda (viz níže),
    Editor otevře editor levelů, Moje kampaň spustí 1. level Mojí kampaně (bez levelů
    je zašedlá, viz kap. 11), Vypnout ukončí program,
  - O hře je zatím zašedlé (pravidla a ovládání se doplní později).
- **Hra:** obrazovka podle kap. 3.
  - **Menu ve hře:** Pokračovat, Uložit, Nápověda, Top Ten (jen v kampaních), Hrát znovu,
    Ukončit hru. Nápověda zavře menu a spustí návod; po posledním „OK“ se hráč vrátí do hry.
    Top Ten ukáže tabulku kampaně, kterou hráč hraje; „OK“ vrátí do menu ve hře.
  - Ukončit hru v kampani ukončí hraní kampaně: zobrazí se Top Ten (viz níže) a pak hlavní
    menu. U levelu zkoušeného z editoru vrátí zpět do editoru.
- **Výhra levelu, prohra:** dialog s nabídkou dalšího kroku
  (Další level / Hrát znovu / Ukončit hru).
- **Výhra posledního levelu kampaně:** rovnou Top Ten (Hrát znovu už není), pak hlavní menu.
  Při zkoušení levelu z editoru dialog výhry (Hrát znovu / Ukončit hru).
- **Dvě kampaně:** oficiální kampaň (Nová hra, levely `levels/`) a **Moje kampaň**
  (levely, které hráč vytvořil v editoru). Jsou oddělené, hrají se stejně (Další level vede
  na další level téže kampaně) a každá má své „Zničené celkem“ a vlastní tabulku Top Ten.
  Nadpis: u oficiální kampaně „Level N“, u Mojí kampaně název levelu.
- **Zničené celkem** (v obou kampaních, při zkoušení levelu z editoru se nezobrazuje):
  součet zničených výhonků ze všech dokončených levelů dané kampaně + zničené v aktuálním
  levelu, takže roste průběžně.
  - Další level přičte k součtu dokončených levelů výsledek právě vyhraného levelu.
  - Hrát znovu zahodí aktuální pokus: počet klesne zpět na součet dokončených levelů.
  - Nová hra a Moje kampaň (i nové hraní od 1. levelu po výhře celé kampaně) začínají od 0.
  - Výhonky zaniklé přelidněním se nepočítají (stejně jako u „Zničené výhonky“).
- **Tahy kampaně:** součet tahů z dokončených levelů + tahy v aktuálním levelu; počítá se
  stejně jako Zničené celkem (Hrát znovu zahodí tahy aktuálního pokusu). Tahy levelu = počet
  akcí hráče v něm.
- **Editor:** viz kap. 11.

**Top Ten:**
- Dvě tabulky po 10 místech: oficiální kampaň a Moje kampaň (`user://top_ten.json`).
- Sloupce: pořadí | Jméno | Level | Tahů | Bodů. Volná místa ukazují „...“.
  - **Body** = Zničené celkem, **Tahů** = tahy kampaně, **Level** = level, ve kterém hráč
    skončil (po výhře celé kampaně poslední level). U Mojí kampaně „dosažený level / počet
    levelů kampaně“ v době zápisu, např. „3 / 7“.
  - Pořadí: víc bodů; při shodě méně tahů; při shodě starší záznam.
- Kdy: po výhře posledního levelu kampaně a po Ukončit hru (z menu ve hře, po prohře nebo
  po výhře levelu). Při zkoušení levelu z editoru ne.
- **Podepsat se:** když se hráč umístí (tabulka má volné místo nebo je lepší než desátý;
  0 bodů se neumístí), nejdřív se objeví malé okno „Tvoje jméno“, pole na nejvýš 6 znaků
  s počítadlem „0/6“ a tlačítko „OK“ (aktivní, až je napsán aspoň 1 znak). Pak tabulka se
  zvýrazněným novým záznamem. Kdo se neumístí, uvidí rovnou tabulku.
- Jedno hraní kampaně = nejvýš jeden záznam. Hraní dostane při startu kampaně identifikátor
  (`source.run`, ukládá se s hrou). Když hráč ukončí hru, pak ji načte přes Pokračovat
  a ukončí znovu, záznam se jen aktualizuje (bez nového podpisu).
- Pod tabulkou tlačítko „OK“: po konci hraní vede do hlavního menu.

**Nápověda (návod):**
- Zobrazí se při úplně první Nové hře na daném počítači (pak se uloží příznak
  `tutorial_seen` do `user://settings.json`) a kdykoli přes Menu ve hře → Nápověda.
- Řada 8 modálních oken. Celá obrazovka za oknem se ztmaví a nereaguje na myš.
- Každé okno: nahoře text, pod ním obrázek nebo animace v ručně kresleném rámečku
  (dvojitá linka jako okraj plochy), dole tlačítko „OK“, které přejde na další okno.
  Jiné tlačítko (přeskočit, zavřít) není.
- Obrázky se kreslí kódem ze stejných obrázků a karet jako ve hře:

| # | Text | Obrázek / animace |
|---|---|---|
| 1 | Ve tvém světě (tvořeném 9 × 9 čtverců) se přemnožují nebezpečné masožravé rostliny. A ty jsi jediný, kdo je dokáže zastavit. | ilustrační plocha 9×9: bojovník uprostřed, 8 polí kolem prázdných, na ostatních polích výhonky s různými počty 1–9 |
| 2 | Toto jsi ty. | bojovník |
| 3 | Když vybereš pohyb, můžeš se přesunout o 1 pole všemi směry. | karta Pohyb |
| 4 | Toto jsou tvé zbraně, některých máš omezeně a liší se dosahem a rozsahem. | karty Pistole, Kulomet, Plamenomet, Granáty pod sebou (s počty jako v panelu) |
| 5 | Toto jsou tví nepřátelé – nebezpečné masožravé rostliny. Když se k tobě dostanou, prohráváš. | výhonek se štítkem 1 |
| 6 | Množí se geometrickou řadou a když jich je na poli více než 9, rozšíří se do okolí. | animace na ploše 3×3: uprostřed 4 → 8 → 16 (9 zůstane, 7 se rozletí na sousední pole jako ve hře); opakuje se s prolnutím průhledností |
| 7 | Pokud je výhonků kolem sebe už moc, hynou. | animace na ploše 4×4 plné devítek: prostřední 2×2 uvadne jako při přelidnění ve hře; opakuje se s prolnutím |
| 8 | Tady je tvé skóre za jednotlivý level a za všechny dohromady. Můžeš zde vidět i počet tahů. To je vše. Šťastný lov! | jen nápisy „Zničené výhonky: 0“, „Tah: 1“, „Zničené celkem: 0“ |

## 9. Ukládání

- Jedna ukládací pozice: `user://save.json`.
- Nastavení programu (zatím jen příznak `tutorial_seen`): `user://settings.json`.
- Hráč ukládá ručně volbou **Uložit** v menu ve hře; uložení přepíše předchozí.
- Ukládá se: odkud level je (oficiální kampaň nebo Moje kampaň a číslo levelu),
  pozice a počty všech výhonků, pozice bojovníka, zbývající použití kulometu,
  plamenometu a granátů, počet zničených výhonků a číslo tahu a u kampaně součet
  zničených výhonků a tahů z dokončených levelů (`source.campaign_kills`,
  `source.campaign_turns`; ve starších uložených hrách chybí a bere se jako 0) a identifikátor
  hraní pro Top Ten (`source.run`).
- Uloženou hru načte volba **Pokračovat** v hlavním menu.
- Když hráč v editoru změní Moji kampaň (uloží nebo smaže level) a uložená hra je
  z Mojí kampaně, uložená hra se smaže (dotaz před změnou na to upozorní).

## 10. Formát levelu (JSON)

- **Kampaň:** složka `levels/`, soubory `level_01.json`, `level_02.json` atd.
  Pořadí levelů určuje číslo v názvu. Je součástí hry a hráč ji nemění.
- **Moje kampaň** (levely hráče z editoru): soubory `user://levels/<název>.json`
  (uživatelská složka Godotu). Název souboru vznikne z názvu levelu (bez diakritiky, malá
  písmena, podtržítka), při shodě se přidá číslo. Pořadí levelů je v
  `user://my_campaign.json` (`{"levels": ["soubor.json", ...]}`). Soubory ve složce, které
  v pořadí chybí (např. vlastní levely ze starší verze), se přidají na konec podle názvu
  souboru; záznamy bez souboru se vynechají.

```json
{
  "version": 1,
  "name": "Level 1",
  "player": { "x": 4, "y": 4 },
  "sprouts": [
    { "x": 0, "y": 0, "count": 1 },
    { "x": 8, "y": 0, "count": 1 },
    { "x": 0, "y": 8, "count": 1 },
    { "x": 8, "y": 8, "count": 1 }
  ],
  "ammo": { "machine_gun": 12, "flamethrower": 8, "grenade": 6 }
}
```

**Validace:** souřadnice 0–8, `count` 1–9, každé pole nejvýše jednou, bojovník není
na poli s výhonky, munice ≥ 0. Editor navíc nedovolí uložit level bez výhonků.

## 11. Editor levelů

Součást hry, otevírá se z hlavního menu. Slouží hráči k tvorbě levelů **Mojí kampaně**.
Oficiální kampaň v editoru nejde otevřít ani do ní přidávat (její levely se upravují přímo
v souborech `levels/`).

- Vlevo stejná plocha 9×9 jako ve hře, vpravo panel.
- **Výběr levelu** (nahoře v panelu, nad nástroji): tlačítko s názvem otevřeného levelu
  („Nový level“, dokud není uložený). Otevře okno se seznamem levelů Mojí kampaně v pořadí;
  u každého je **Upravit** (otevře ho v editoru) a **Smazat** (po potvrzení; nejde vrátit,
  ostatní se posunou). Bez levelů je výběr zašedlý a hráč tvoří nový. Smazání právě
  otevřeného levelu přepne editor na nový level.
- **Nástroje:**
  - **Bojovník:** klik přesune bojovníka na pole (výhonky na tom poli zmizí).
    Na ploše je vždy právě jeden bojovník.
  - **Výhonek:** klik nastaví na poli zvolený počet 1–9 (volba − / +); na bojovníka nejde.
  - **Guma:** klik pole vyprázdní. Pravé tlačítko myši maže s jakýmkoli nástrojem.
- **Munice:** počty kulometu, plamenometu a granátů (− / +, 0–99), u nového levelu 0.
- **Název levelu:** píše se z klávesnice (jediné místo ve hře s klávesnicí).
- **Tlačítka:**
  - **Nový:** editor se vynuluje: prázdná plocha, bojovník uprostřed, bez názvu, počet
    výhonků 1, munice 0, nahoře ve výběru „Nový level“.
  - **Uložit:** otevřený level přepíše, nový level přidá na konec Mojí kampaně. Po uložení
    se editor vždy vynuluje jako u Nový. Bez názvu dostane level název
    „Můj level N“ (N = jeho pořadí).
  - **Vyzkoušet:** spustí právě upravovaný stav ve hře (i neuložený); Ukončit hru vrátí
    do editoru se stejným stavem. Výsledek se nikam nepočítá (ani Zničené celkem).
  - **Menu:** návrat do hlavního menu.
- Kontrola před uložením a zkoušením: aspoň jeden výhonek a platná data podle kap. 10.
- **Neuložené změny:** Nový, Upravit jiný level a Menu se při neuložených změnách nejdřív
  zeptají „Neuložené změny se ztratí. Pokračovat?“.
- **Uložená hra:** když je uložená hra z Mojí kampaně, Uložit a Smazat se nejdřív zeptají
  a upozorní, že se uložená hra smaže (kap. 9); po potvrzení se smaže.
- **Top Ten:** když má tabulka Mojí kampaně záznamy, Uložit a Smazat se nejdřív zeptají
  s upozorněním „Změnou kampaně se mění podmínky pro Top Ten. Dosavadní výsledky zůstanou.“
  Tabulka se nemaže.

## 12. Grafika

Kreslený styl, černé linky na papíře. Písmo **Pangolin** (ručně psané, lehce kostrbaté, s českou diakritikou; licence OFL, `assets/fonts/`) nastavené jako výchozí v tématu `game_theme.tres`, takže ho používají všechny obrazovky i čísla na ploše. Potřebné assety:

- pozadí s texturou papíru, rámy tlačítek a karet,
- bojovník,
- výhonek a štítek s číslem,
- ikony karet: pohyb, pistole, kulomet, plamenomet, granát,
- zvýraznění polí (dosah, cíl pod kurzorem),
- efekty: výstřel, plamen, výbuch, růst a šíření výhonků,
- obrazovky menu, výhry a prohry.

**Podoba výhonku podle počtu** (zdroj `inspirace/Sprouts_faze.png`, kresby zleva):
- 1–3 výhonky: malý výhonek,
- 4–6 výhonků: střední výhonek,
- 7–9 výhonků: velký výhonek,
- zničené pole: uvadlý výhonek (jen během animace zničení).

Všechny fáze mají stejné měřítko, aby byl vidět růst. Editor používá stejné obrázky
(bez animací).

**Animace** (všechny trvají 0,5 s, plynulý rozjezd i dobrzdění – ease-in-out):
1. **Pohyb:** bojovník se po kliknutí přesune ze svého pole na cílové pole.
2. **Zničení:** na každém poli, kde zbraň zničila výhonky, se objeví uvadlý výhonek
   a během animace zmizí.
3. **Růst:** po tahu hráče se všechna pole zdvojnásobí (strop 9) okamžitě, bez animace.
4. **Šíření:** všechny přebytečné výhonky letí najednou (jako malý výhonek) z původního
   pole na pole, kam dopadnou. Počet na cílovém poli se změní až po dopadu.
   Když výhonek doletí na bojovníka, zobrazí se prohra až po skončení animace.
5. **Přelidnění:** pole, která přelidněním zanikla, se ukážou jako uvadlá (jako zničení).

Během animací hra nereaguje na kliknutí na plochu, karty ani tlačítko Menu.

## 13. Zvuk a hudba (návrh)

- **Zvuky:** výstřel pistole, dávka kulometu, plamenomet, výbuch granátu, krok,
  růst a šíření výhonků, kliknutí v menu, výhra, prohra.
- **Hudba:** tlumená napjatá smyčka během hry, klidnější motiv v menu.
- **Zdroje:** knihovny s licencí CC0 nebo vlastní tvorba. Na hledání a návrh zvuků
  může později vzniknout samostatný agent.
- **Nastavení:** hlasitost hudby a zvuků zvlášť.

## 14. Lokalizace

- Teď jen čeština.
- Všechny texty pro hráče se zadávají přes překladové klíče (Godot `TranslationServer`,
  překlady v CSV), aby šla později doplnit angličtina bez změn v kódu.

## 15. Otevřené otázky

- Vyvážení: počty munice a rozmístění výhonků v jednotlivých levelech.
- Pořadí, v jakém se při šíření zpracovávají pole s přebytkem (teď po řádcích; ověřit hraním).
- Náhoda: použít pevný seed pro každý level (stejná hra při opakování), nebo náhodný?
  Ukládat stav generátoru do uložené hry?
- Animace tahů: zda jde animaci přeskočit kliknutím (rychlost je zatím 0,5 s).
- Celkový počet levelů.
- Konkrétní zvuky a hudba.
- Ikona hry.
- Automatické ukládání (např. na začátku každého levelu)?
- Nastavení (hlasitost, jazyk) v hlavním menu?
