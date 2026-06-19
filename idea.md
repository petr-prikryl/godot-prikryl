# Obrana zdrojů

## Název hry

Obrana zdrojů

## Krátký popis hry

Obrana zdrojů je 2D strategická obranná hra v Godotu. Hráč řídí základnu v kampani o třech mapách: Vnější hřeben, Železný průsmyk a Jádrová brána. Získává energii, staví obranu a musí přežít celkem 18 nepřátelských vln. Nepřátelé postupují po trase k základně a při dosažení cíle ji poškozují.

## Hlavní herní mechaniky

- pravidelný příjem energie během aktivních vln,
- automatické spouštění vln po přípravném odpočtu,
- tři mapy s rozdílnou trasou, počtem stavebních míst a obtížností,
- volba typu věže před stavbou,
- laserová věž: levnější, rychlá, dlouhý dosah, útočí na jeden cíl,
- dělová věž: dražší, pomalejší, zasahuje skupiny nepřátel,
- vylepšování postavených věží kliknutím na obsazené stavební místo,
- oprava základny za energii,
- vylepšování generátoru pro vyšší příjem energie během aktivních vln,
- EMP schopnost, která poškodí a zpomalí všechny nepřátele na mapě,
- vlny nepřátel se zvyšující se obtížností,
- rychlí průzkumníci a odolní těžkooděnci v pozdějších vlnách,
- jasná podmínka vítězství a porážky.

## Herní systém

Hra obsahuje ekonomicko-obranný systém. Hráč získává energii hlavně během aktivních vln, za zničené nepřátele a jako bonus po vyčištění vlny. Mezi vlnami má krátkou přípravnou fázi s automatickým odpočtem, ale bez pasivního získávání suroviny. Musí rozhodovat, jak energii využije:

- postavit laserovou věž za 100 energie,
- postavit dělovou věž za 155 energie,
- vylepšit existující věž až na úroveň 3,
- opravit základnu za 75 energie,
- vylepšit generátor za rostoucí cenu,
- použít EMP za 150 energie.

Tyto možnosti mezi sebou soutěží o stejnou surovinu. Hráč tedy neřeší pouze rychlé klikání, ale plánování: levné lasery pomáhají proti jednotlivým rychlým cílům, děla jsou lepší proti skupinám, generátor je investice do budoucnosti a EMP je nouzová schopnost pro krizové situace.

## Cíl hráče

Cílem hráče je ubránit základnu přes všechny 3 mapy a přežít celkem 18 nepřátelských vln.

## Podmínky vítězství a porážky

- Vítězství: hráč přežije poslední vlnu a na mapě nezůstane žádný nepřítel.
- Porážka: životy základny klesnou na 0.

## Proč hra splňuje téma "Strategická hra obsahující systém"

Hra obsahuje strategické rozhodování, protože hráč pracuje s omezenou surovinou, musí volit mezi obranou, opravami, ekonomickým rozvojem a aktivní schopností EMP. Rozdílné typy věží a nepřátel vytvářejí situace, kdy se vyplatí měnit strategii podle průběhu vlny. Projekt proto obsahuje funkční ekonomický, obranný, vlnový a vítězný/proherní systém.
