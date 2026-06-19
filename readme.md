# Obrana zdrojů

Obrana zdrojů je jednoduchá 2D strategická hra v enginu Godot. Hráč brání základnu před vlnami nepřátel, spravuje energii, staví obranné věže, opravuje základnu, vylepšuje generátor a používá EMP schopnost.

## Spuštění projektu

1. Otevři Godot 4.x.
2. Zvol `Import`.
3. Vyber soubor `project.godot` v kořenové složce projektu.
4. Otevři projekt.
5. Spusť hlavní scénu tlačítkem `Run Project`.

Hlavní scéna je nastavená na `res://scenes/main.tscn`.

## Verze Godotu

Projekt byl připraven a otestován v Godotu 4.6.3. Používá GDScript a procedurálně kreslené 2D scény.

## Ovládání

- `Laser (100)`: vybere rychlou věž s dlouhým dosahem.
- `Dělo (155)`: vybere pomalejší věž s plošným poškozením.
- Levé tlačítko myši na prázdné stavební místo: postaví vybranou věž.
- Levé tlačítko myši na obsazené stavební místo: vylepší danou věž, pokud máš dost energie.
- `Oprava (75)`: opraví základnu.
- `Generátor`: zvýší příjem energie během aktivních vln. Cena roste podle úrovně.
- `EMP (150)`: poškodí a zpomalí všechny nepřátele na mapě.
- `Restart`: restartuje hru po vítězství nebo porážce.

## Jak hra funguje

Hra má 3 mapy a celkem 18 vln. Po přežití všech vln na aktuální mapě se obrana resetuje a hra přejde na další mapu s těžší trasou a méně pohodlnými stavebními místy. První vlna začne automaticky po krátké přípravě a další vlny startují samy po odpočtu mezi vlnami.

Energie přibývá hlavně během aktivní vlny, za zničené nepřátele a jako bonus po vyčištění vlny, takže nejde jen neomezeně čekat na peníze. V pozdějších vlnách se objevují rychlí průzkumníci a odolní těžkooděnci. Laserová věž je vhodná na rychlé cíle, dělová věž je vhodná proti skupinám. Pokud nepřítel dojde k základně, ubere jí životy. Hráč vyhraje po přežití všech map a prohraje při zničení základny.

## Poznámky k projektu

Projekt používá vlastní 2D grafiku kreslenou v GDScriptu a nevyžaduje žádné externí assety. Struktura projektu je rozdělená na `scenes/`, `scripts/` a `assets/`, aby byla přehledná pro školní odevzdání i nahrání na GitHub.
