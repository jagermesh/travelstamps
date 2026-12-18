# Facts probe (phase 1)

Source: Wikidata (CC0), `Scripts/collect_facts.py` (wbgetentities, claims only), report by `Scripts/facts_report.py`. Places with a Wikidata id: 21407; with at least one fun field: 18831. The app, Core, tests and bundled data are not touched. Fields marked fun/dry as proposed; the owner decides.

## Coverage per field (places that have it)

| field | fun / dry | reason | places | share |
|---|---|---|---|---|
| population | fun | scale of a city at a glance | 4403 | 20.6% |
| inception | fun | age of a place or building | 12275 | 57.3% |
| opened | fun | opening date of bridges, museums, towers | 1472 | 6.9% |
| heritage | fun | UNESCO inscription year | 4133 | 19.3% |
| namedAfter | fun | story behind the name | 2677 | 12.5% |
| nickname | fun | memorable local name | 191 | 0.9% |
| motto | fun | short quotable line | 121 | 0.6% |
| architect | fun | who built the landmark | 973 | 4.5% |
| style | fun | recognisable architecture label | 894 | 4.2% |
| height | fun | records and scale | 723 | 3.4% |
| floors | fun | skyscraper trivia | 107 | 0.5% |
| length | fun | bridge and tunnel scale | 969 | 4.5% |
| elevation | fun | mountain height, altitude of a town | 6684 | 31.2% |
| prominence | fun | how much a peak stands out | 207 | 1.0% |
| area | fun | size of parks and lakes | 10905 | 50.9% |
| highestPoint | fun | the top of a park or range | 383 | 1.8% |
| visitors | fun | popularity (annual, with year) | 874 | 4.1% |
| discoverer | fun | who discovered or invented it (sparse) | 32 | 0.1% |
| significantEvent | fun candidate | events tied to a place (noisy) | 1451 | 6.8% |
| participantIn | fun candidate | hosted Olympics, expos | 23 | 0.1% |
| collectionSize | fun | museum scale | 130 | 0.6% |
| dedicatedTo | dry | church dedications read like a database row | 240 | 1.1% |
| products | dry | rarely clean | 22 | 0.1% |
| founder | fun | who founded the city or institution | 663 | 3.1% |
| dissolved | dry | mostly historic items; only useful to filter | 13 | 0.1% |

Superlative classes found in `instance of` (tallest, longest, oldest ...): 159 statements, 4 classes.

- largest city: 118 (e.g. New York City, Berlin, Zurich)
- first-level administrative division: 22 (e.g. Tashkent, Buenos Aires, Bangkok)
- highest point: 18 (e.g. Mont Blanc, Triglav, Zugspitze)
- first-class city: 1 (e.g. Milwaukee)

## Coverage per subtype (share of places having the field)

| subtype | places | population | inception | opened | heritage | area | elevation | height | length | architect | style | visitors | namedAfter | nickname |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| city | 4279 | 91% | 39% | 0% | 5% | 69% | 81% | 0% | 0% | 0% | 0% | 0% | 10% | 3% |
| state_park | 3470 | 0% | 58% | 1% | 13% | 23% | 8% | 0% | 1% | 1% | 2% | 0% | 8% | 0% |
| national_park | 3306 | 1% | 88% | 0% | 16% | 81% | 25% | 0% | 0% | 0% | 0% | 3% | 8% | 0% |
| nature_park | 1414 | 0% | 78% | 0% | 5% | 68% | 4% | 0% | 0% | 0% | 0% | 0% | 13% | 0% |
| museum | 1015 | 0% | 97% | 68% | 28% | 11% | 1% | 0% | 0% | 29% | 7% | 39% | 16% | 0% |
| provincial_park | 621 | 0% | 76% | 0% | 0% | 60% | 1% | 0% | 0% | 0% | 0% | 0% | 3% | 0% |
| lake | 539 | 0% | 3% | 0% | 19% | 97% | 90% | 1% | 74% | 0% | 0% | 0% | 13% | 0% |
| regional_park | 483 | 0% | 46% | 1% | 5% | 43% | 5% | 0% | 0% | 0% | 0% | 0% | 7% | 0% |
| landmark | 451 | 5% | 61% | 25% | 64% | 22% | 18% | 7% | 12% | 43% | 39% | 6% | 26% | 1% |
| waterfall | 421 | 0% | 1% | 0% | 5% | 2% | 23% | 59% | 2% | 0% | 0% | 0% | 4% | 0% |
| nature_reserve | 410 | 4% | 57% | 0% | 50% | 82% | 20% | 0% | 6% | 0% | 0% | 1% | 9% | 0% |
| archaeological_site | 407 | 14% | 26% | 3% | 81% | 62% | 24% | 6% | 5% | 3% | 8% | 5% | 10% | 0% |
| beach | 288 | 8% | 2% | 1% | 3% | 8% | 26% | 0% | 24% | 0% | 0% | 0% | 5% | 1% |
| monument | 264 | 2% | 62% | 16% | 62% | 20% | 10% | 30% | 8% | 28% | 27% | 7% | 21% | 1% |

## City population bands

Cities and capitals in the catalog: 4482; with a population statement: 4104; without: 378.

| band | cities |
|---|---|
| < 50k | 1326 |
| 50-150k | 700 |
| 150-500k | 989 |
| 500k-2M | 700 |
| 2M+ | 389 |

Latest-statement year: 143 with no point in time, 35 older than 2000 (stale).

## Samples (one place per kind, the richest record)

### City

```
**Washington, D.C.** (wd:Q61, capital, US)
  - population: 689,545 (None) (2020)
  - inception: +1790-07-16 (precision 11)
  - area: 177.0 km2
  - elevation: 72.0 m
  - namedAfter: George Washington; Christopher Columbus
  - nickname: Chocolate City
  - motto: Justitia Omnibus
  - highestPoint: Point Reno
  - significantEvent: curfew; public emergency
```

### Castle

```
**Neuschwanstein Castle** (wd:Q4152, castle, DE)
  - inception: +1869-00-00 (precision 9)
  - heritage: architectural heritage monument in Bavaria
  - area: 0.0 km2
  - elevation: 940.0 m
  - height: 65.0 m
  - visitors: 1,086,432 (None) (2025)
  - architect: Christian Jank; Eduard Riedel; Georg von Dollmann; Julius Hofmann
  - style: Romanesque Revival architecture; Gothic Revival
  - founder: Ludwig II of Bavaria
  - significantEvent: start of construction; topping out
  - dedicatedTo: Richard Wagner
```

### Park

```
**Mount Olympus** (wd:Q80344, national_park, GR)
  - inception: +1938-01-01 (precision 9)
  - heritage: Special Area of Conservation
  - area: 191.4 km2
  - elevation: 2,917.7 m
  - height: 2,917.7 m
  - visitors: 10,000 (None)
  - namedAfter: ranelitto
  - highestPoint: Mytikas
  - prominence: 2,355.0 m
  - significantEvent: first ascent
```

### Mountain

```
**Mount Damavand** (wd:Q40758, mountain, IR)
  - heritage: Tentative World Heritage Site
  - area: 11.9 km2
  - elevation: 5,610.0 m
  - highestPoint: Mount Damavand
  - prominence: 4,667.0 m
  - significantEvent: first ascent; c. 5350 BCE eruption of Damavand; volcanic eruption
```

### Bridge/tower

```
**Leaning Tower of Pisa** (wd:Q39054, tower, IT)
  - inception: +1173-00-00 (precision 9)
  - opened: +1373-00-00 (precision 9)
  - heritage: Italian national heritage
  - area: 0.0 km2
  - elevation: 210.0 m
  - height: 58.4 m
  - floors: 9 (None)
  - visitors: 215,099 (None) (2021)
  - architect: Bonanno Pisano; Guglielmo; Diotisalvi
  - style: Romanesque architecture
  - namedAfter: Pisa; tower; inclined tower
  - significantEvent: construction; construction interrupted; construction interrupted; construction
```

## Conflicts and oddities

| case | places | example |
|---|---|---|
| several inception statements | 1018 | New York City |
| inception coarser than a year (decade/century/millennium) | 286 | Zurich |
| BCE inception | 160 | Alexandria |
| several heights | 110 | Eiffel Tower |
| several preferred populations | 47 | Montreal |
| area in an unconverted unit | 46 | Empire State Building (Q857027) |
| elevation in an unconverted unit | 3 | Loreley (None) |

## Numbers behind the proposal

- UNESCO World Heritage statements (P1435 = World Heritage Site): 1323 places, 1148 with an inscription year (start time). The other `heritage` values are national or regional designations and are not shown.
- First ascent: 87 places carry a `significant event: first ascent` statement (year/climber only as a qualifier, not extracted here).
- Visitors with a year of 2015 or later: 695 of 874.
- Population with a year of 2015 or later: 3027 of 4104 cities.
- Nicknames with an English text: 79.


## Proposed final field list (all new fields optional in PlaceDetails, additive)

| field | verdict | shown as | where it makes sense |
|---|---|---|---|
| population (latest by point in time, year in brackets; preferred rank wins) | fun | Population 278,349 (2020) | cities, capitals; skip when the year is before 2000 (stale) or the statement has no date |
| inception | fun | Founded 1832 / Founded in the 12th century / Founded 753 BCE (precision decides the wording) | cities, sites, parks (as "Established"), museums |
| opened | fun | Opened 1889 | bridges, towers, museums, airports (only when different from inception) |
| UNESCO inscription year | fun | UNESCO World Heritage since 1979 | places with P1435 = World Heritage Site and a start time (1,148) |
| namedAfter | fun | Named after George Washington | cities, parks, mountains (2,677, but some values are generic words; filter by label length and "tower"-like items) |
| nickname (English text only) | fun | Known as "Chocolate City" | cities, landmarks (79) |
| motto | fun | Motto: Justitia Omnibus | cities (121) |
| architect, style | fun | Architect Bonanno Pisano; Romanesque | buildings, sacred sites, castles, museums (973 / 894) |
| height | fun | Height 58 m | towers, skyscrapers, lighthouses, waterfalls, cathedrals |
| floors | fun | 102 floors | skyscrapers (107) |
| length | fun | Length 2,737 m | bridges, tunnels, lakes (units converted to m / km) |
| elevation, prominence | fun | Elevation 4,478 m, prominence 1,042 m | mountains, passes, ski resorts, cities (prominence only for peaks, 207) |
| area | fun | Area 3,472 km2 | parks, lakes, reserves (convert ha, m2, acres, sq mi; hide values under 0.05 km2: tiny sites print "0.0") |
| highestPoint | fun | Highest point: Mytikas | parks, ranges (383) |
| visitors (latest by year) | fun | 1.1 million visitors a year (2025) | parks, museums, castles (874, 695 from 2015 or later) |
| collectionSize | fun | Collection of 3 million objects | museums (130) |
| founder | fun | Founded by Ludwig II | castles, cities, museums (663) |
| dissolved | dry | not shown | only used to hide historic items |
| dedicatedTo, products | dry | not shown | read like database rows |

Up to five more fields found while sampling (all fun, with coverage):
1. First ascent (from `significant event: first ascent`): 87 mountains and parks; wording "First ascent 1786" needs the point-in-time qualifier (not extracted yet).
2. UNESCO inscription year (see above): 1,148 places.
3. "Largest city" class on `instance of`: 118 places, wording "Largest city in the country" (the only clean superlative class; other classes ("highest point" 18) are a handful).
4. Waterfall height and lake length/area: waterfalls 59% have a height, lakes 97% an area and 74% a length.
5. Hosted events (`participant in`, 23: Olympics, expos): too sparse now, revisit.

## Open points for the owner

- Wording of precision: "Founded 1832" for year precision, "Founded in the 12th century" for century precision, BCE years as "753 BCE”. - LOOKS GOOD
- Several values (inception: 1,018 places, heights: 110, preferred populations: 47): we show one value (preferred rank, else the latest) and never mix metropolitan and city figures. - OK
- Everything stays CC0 Wikidata and is shown as plain facts; no text from Wikipedia is added here. - OK? NOT SURE WHAT IS THIS ABOUT...
