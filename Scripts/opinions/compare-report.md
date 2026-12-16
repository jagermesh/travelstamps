# Opinion comparison

## Distribution per model

| model | places | f=1 share | mean rg | mean rgc | mean rc | mean rcc | conf=1 | conf=2 | conf=3 |
|---|---|---|---|---|---|---|---|---|---|
| claude-sonnet | 20339 | 17.6% | 3.02 | 3.98 | 3.54 | 4.84 | 5176 | 8881 | 6282 |
| gpt-6.2 | 20339 | 42.2% | 3.8 | 4.77 | 4.81 | 5.69 | 5923 | 7426 | 6990 |

Histogram of rg (count of places with the value in [i, i+1), 10.0 in the last bin):

| model | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| claude-sonnet | 37 | 6443 | 4596 | 3648 | 2153 | 1579 | 995 | 524 | 238 | 119 | 7 |
| gpt-6.2 | 85 | 5932 | 1679 | 2688 | 3127 | 2234 | 2118 | 1361 | 747 | 324 | 44 |

Histogram of rgc (count of places with the value in [i, i+1), 10.0 in the last bin):

| model | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| claude-sonnet | 1 | 2198 | 4618 | 4164 | 3140 | 2273 | 1757 | 1219 | 682 | 279 | 8 |
| gpt-6.2 | 34 | 5899 | 93 | 1460 | 2104 | 3109 | 2632 | 2243 | 1638 | 1070 | 57 |

Histogram of rc (count of places with the value in [i, i+1), 10.0 in the last bin):

| model | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| claude-sonnet | 294 | 5427 | 3774 | 3343 | 2222 | 1718 | 1188 | 964 | 714 | 498 | 197 |
| gpt-6.2 | 38 | 5864 | 198 | 1774 | 1507 | 2550 | 1784 | 2705 | 1882 | 1591 | 446 |

Histogram of rcc (count of places with the value in [i, i+1), 10.0 in the last bin):

| model | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| claude-sonnet | 0 | 1575 | 3693 | 3295 | 2500 | 2309 | 2054 | 1529 | 1428 | 1307 | 649 |
| gpt-6.2 | 33 | 5821 | 70 | 70 | 1499 | 1397 | 2461 | 2005 | 2896 | 3213 | 874 |

## Agreement between models

Per field: Spearman / mean absolute difference. f: percent agreement and Cohen kappa.

| pair | common | f agree | kappa | rg spearman / mad | rgc spearman / mad | rc spearman / mad | rcc spearman / mad |
|---|---|---|---|---|---|---|---|
| claude-sonnet vs gpt-6.2 | 20339 | 74.4% | 0.431 | 0.884 / 1.09 | 0.859 / 1.28 | 0.883 / 1.62 | 0.873 / 1.49 |

## Agreement with our current data

Catalog feat: a place is featured unless `feat` is false. 'Art' = the named-art overrides in Scripts/overrides.json.
Spearman of each rating against the v2 ratings (rg~globalRating, rgc~categoryRating, rc~countryRating; rcc has no v2 counterpart).

### claude-sonnet

Compared: 20339; agreement on f 66.9%; Cohen kappa 0.259

| | catalog feat=1 | catalog feat=0 |
|---|---|---|
| opinion f=1 | 2667 | 909 |
| opinion f=0 | 5822 | 10941 |

Named-art overrides among this model's places: 36; opinion says yes for 34.

| field | v2 rating | n | Spearman |
|---|---|---|---|
| rg | globalRating | 19932 | 0.52 |
| rgc | categoryRating | 19932 | 0.385 |
| rc | countryRating | 19932 | 0.541 |

### gpt-6.2

Compared: 20339; agreement on f 67.2%; Cohen kappa 0.327

| | catalog feat=1 | catalog feat=0 |
|---|---|---|
| opinion f=1 | 5205 | 3383 |
| opinion f=0 | 3284 | 8467 |

Named-art overrides among this model's places: 36; opinion says yes for 35.

| field | v2 rating | n | Spearman |
|---|---|---|---|
| rg | globalRating | 19932 | 0.545 |
| rgc | categoryRating | 19932 | 0.35 |
| rc | countryRating | 19932 | 0.506 |

## 60 most disputed places

Order: share of dissenting f votes (models and catalog), then strength = rg spread between models + mean |rg - v2 globalRating| + confidence-weighted f dissent against the catalog.

| id | name | country | subtype | catalog feat | v2 global | claude-sonnet f/rg/conf | gpt-6.2 f/rg/conf |
|---|---|---|---|---|---|---|---|
| wd:Q1259626 | Al Khazneh | Jordan | monument | 0 | 2.5 | 1/8.5/3 | 1/10.0/3 |
| wd:Q1367398 | Lake Louise | Canada | lake | 0 | 1.9 | 1/8.2/3 | 1/9.2/3 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | museum | 0 | 2.7 | 1/8.5/3 | 1/9.4/3 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | museum | 0 | 4.2 | 1/8.0/3 | 1/10.0/3 |
| wd:Q1072342 | Moraine Lake | Canada | lake | 0 | 2.1 | 1/8.0/3 | 1/8.9/3 |
| wd:Q1192804 | Kyaiktiyo Pagoda | Myanmar | tower | 0 | 1.6 | 1/6.5/3 | 1/9.0/3 |
| wd:Q2123432 | Whitehaven Beach | Australia | beach | 0 | 1.3 | 1/7.5/3 | 1/8.6/3 |
| wd:Q1483099 | Mehrangarh Fort | India | castle | 0 | 2.1 | 1/7.0/3 | 1/9.0/3 |
| wd:Q499242 | Etna Park | Italy | regional_park | 0 | 1.9 | 1/6.5/3 | 1/9.0/3 |
| wd:Q864862 | Gateway of India | India | monument | 0 | 2.4 | 1/7.0/3 | 1/9.0/3 |
| wd:Q201219 | Egyptian Museum | Egypt | museum | 0 | 3.8 | 1/8.8/3 | 1/9.2/3 |
| wd:Q7473516 | Tokyo | Japan | city | 0 | 6.1 | 1/9.3/3 | 1/10.0/3 |
| wd:Q1194022 | Lake Tekapo | New Zealand | lake | 0 | 2.0 | 1/6.0/3 | 1/9.0/3 |
| wd:Q1207208 | Hiroshima Peace Memorial Park | Japan | monument | 0 | 2.4 | 1/6.5/3 | 1/9.0/3 |
| wd:Q15707827 | Hat Noppharat Thara–Mu Ko Phi Phi National Park | Thailand | national_park | 0 | 1.2 | 1/6.5/3 | 1/8.5/3 |
| wd:Q949218 | Anse Lazio | Seychelles | beach | 0 | 1.0 | 1/6.0/3 | 1/8.5/3 |
| wd:Q1200076 | Hiroshima Peace Memorial Museum | Japan | museum | 0 | 2.6 | 1/6.5/3 | 1/9.0/3 |
| wd:Q2663377 | Frida Kahlo Museum | Mexico | museum | 0 | 3.1 | 1/7.5/3 | 1/9.0/3 |
| wd:Q2234723 | Night Safari | Singapore | zoo | 0 | 0.9 | 1/5.5/3 | 1/8.5/3 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | sacred_site | 0 | 3.4 | 1/8.0/3 | 1/9.0/3 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | museum | 0 | 6.3 | 1/8.5/3 | 1/10.0/3 |
| wd:Q1202341 | Tokyo DisneySea | Japan | theme_park | 0 | 3.1 | 1/7.0/3 | 1/9.0/3 |
| wd:Q2943 | Sistine Chapel | Vatican City | cathedral | 0 | 5.6 | 1/9.5/3 | 1/9.5/3 |
| wd:Q456817 | Amber Fort | India | castle | 0 | 3.1 | 1/7.0/3 | 1/9.0/3 |
| wd:Q852546 | Monarch Butterfly Biosphere Reserve | Mexico | nature_reserve | 0 | 3.2 | 1/7.0/3 | 1/9.0/3 |
| wd:Q2460851 | Navagio | Greece | beach | 0 | 1.8 | 1/7.0/3 | 1/8.4/3 |
| wd:Q16466024 | Annapurna I | Nepal | mountain | 0 | 3.6 | 1/7.5/3 | 1/9.0/3 |
| wd:Q305419 | Basilica of Our Lady of Guadalupe | Mexico | cathedral | 0 | 3.6 | 1/7.5/3 | 1/9.0/3 |
| wd:Q683632 | Great Mosque of Djenné | Mali | mosque | 0 | 3.4 | 1/7.0/3 | 1/9.0/3 |
| wd:Q5000424 | Burren and Cliffs of Moher Geopark | Ireland | nature_park | 0 | 0.7 | 1/6.5/3 | 1/8.0/3 |
| wd:Q573558 | Vallée de Mai | Seychelles | nature_reserve | 0 | 1.7 | 1/6.0/3 | 1/8.5/3 |
| wd:Q666519 | Kerala backwaters | India | lake | 0 | 3.2 | 1/6.5/3 | 1/9.0/3 |
| wd:Q49483147 | Diamond Head State Monument | United States | state_park | 0 | 1.0 | 1/7.0/3 | 1/8.0/3 |
| wd:Q277408 | Tulum | Mexico | city | 0 | 3.6 | 1/7.0/3 | 1/9.0/3 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | museum | 0 | 4.1 | 1/8.5/3 | 1/8.9/3 |
| wd:Q3176133 | Louvre Abu Dhabi | United Arab Emirates | museum | 0 | 2.5 | 1/7.0/3 | 1/8.5/3 |
| wd:Q2209873 | Paro Taktsang | Bhutan | sacred_site | 0 | 4.1 | 1/8.0/3 | 1/8.9/3 |
| wd:Q1043461 | Inle Lake | Myanmar | lake | 0 | 3.7 | 1/6.5/3 | 1/9.0/3 |
| wd:Q23402 | Musée d'Orsay | France | museum | 0 | 6.2 | 1/9.0/3 | 1/9.5/3 |
| wd:Q605492 | Tokyo Disney Resort | Japan | theme_park | 0 | 4.2 | 1/7.5/3 | 1/9.0/3 |
| wd:Q160112 | Museo del Prado | Spain | museum | 0 | 6.5 | 1/9.0/3 | 1/9.6/3 |
| wd:Q1895953 | Musée National d'Art Moderne | France | museum | 0 | 4.0 | 1/8.0/3 | 1/8.8/3 |
| wd:Q12518845 | National Marine Conservation Areas Kepulauan Raja Ampat | Indonesia | marine_protected_area | 0 | 1.8 | 1/7.5/3 | 1/8.0/3 |
| wd:Q1570460 | Camargue Regional Natural Park | France | nature_park | 0 | 1.8 | 1/7.0/3 | 1/8.1/3 |
| wd:Q182955 | Vatican Museums | Vatican City | museum | 0 | 6.3 | 1/9.0/3 | 1/9.5/3 |
| wd:Q1690573 | Verdon Regional Natural Park | France | nature_park | 0 | 1.6 | 1/7.0/3 | 1/8.0/3 |
| wd:Q1039 | São Tomé and Príncipe | São Tomé and Príncipe | nature_reserve | 1 | 8.2 | 0/2.0/1 | 0/0.0/3 |
| wd:Q132783 | Hermitage Museum | Russia | museum | 0 | 6.6 | 1/9.3/3 | 1/9.5/3 |
| wd:Q524249 | National Museum of Anthropology | Mexico | museum | 0 | 4.7 | 1/8.0/3 | 1/9.0/3 |
| wd:Q325391 | Dal Lake | India | lake | 0 | 1.5 | 1/6.5/3 | 1/8.0/3 |
| wd:Q3545006 | USS Cairo | United States | dive_site | 1 | 2.2 | 0/3.5/3 | 0/0.0/3 |
| wd:Q421084 | Acropolis Museum | Greece | museum | 0 | 3.0 | 1/7.5/3 | 1/8.4/3 |
| wd:Q464257 | Omaha Beach | France | beach | 0 | 3.5 | 1/7.0/3 | 1/8.7/3 |
| wd:Q1918916 | Massabielle Grotto | France | cave | 0 | 2.8 | 1/6.5/3 | 1/8.5/3 |
| wd:Q856356 | Sheikh Lotfollah Mosque | Iran | landmark | 0 | 1.8 | 1/7.0/3 | 1/8.0/3 |
| wd:Q10810559 | Tràng An Scenic Landscape Complex | Vietnam | nature_reserve | 0 | 2.9 | 1/6.5/3 | 1/8.5/3 |
| wd:Q1424358 | Meenakshi Temple | India | tower | 0 | 3.2 | 1/7.0/3 | 1/8.5/3 |
| wd:Q29017001 | National Museum of Egyptian Civilization | Egypt | museum | 0 | 1.2 | 1/5.5/3 | 1/8.0/3 |
| wd:Q64495992 | Tulum National Park | Mexico | national_park | 0 | 2.2 | 1/7.5/3 | 1/8.0/3 |
| wd:Q112032100 | Samaria National Park | Greece | national_park | 0 | 2.5 | 1/6.0/3 | 1/8.4/3 |

## Agreement by subtype

Share of places where all models and the catalog flag give the same f verdict.

| subtype | places | all agree | opinion f=1 | catalog feat=1 |
|---|---|---|---|---|
| city | 3772 | 51.9% | 24.1% | 47.6% |
| state_park | 3470 | 86.8% | 6.3% | 9.1% |
| national_park | 3306 | 38.6% | 33.6% | 75.0% |
| nature_park | 1414 | 53.5% | 16.5% | 33.6% |
| museum | 729 | 19.5% | 51.6% | 4.5% |
| provincial_park | 621 | 91.3% | 4.6% | 2.7% |
| lake | 538 | 48.0% | 42.3% | 13.4% |
| regional_park | 483 | 84.7% | 5.3% | 7.2% |
| waterfall | 421 | 41.1% | 38.7% | 8.6% |
| nature_reserve | 410 | 43.7% | 44.1% | 41.5% |
| archaeological_site | 403 | 56.8% | 75.2% | 95.8% |
| beach | 288 | 37.2% | 39.4% | 17.7% |
| monument | 264 | 33.3% | 59.1% | 54.9% |
| wilderness | 246 | 27.2% | 12.6% | 69.9% |
| ski_resort | 244 | 43.4% | 44.7% | 36.5% |
| airport | 243 | 44.9% | 13.8% | 53.9% |
| wildlife_refuge | 242 | 67.8% | 10.5% | 28.9% |
| mountain | 238 | 43.3% | 73.9% | 61.8% |
| national_forest | 223 | 34.1% | 6.3% | 65.9% |
| capital | 203 | 78.3% | 97.5% | 79.8% |
| landmark | 194 | 46.9% | 60.6% | 49.0% |
| castle | 185 | 48.1% | 79.2% | 78.4% |
| historic_town | 177 | 66.7% | 82.8% | 100.0% |
| marine_protected_area | 176 | 58.0% | 27.3% | 23.3% |
| cave | 168 | 26.8% | 48.8% | 28.6% |

## Agreement by country

Share of places where all models and the catalog flag give the same f verdict.

| country | places | all agree | opinion f=1 | catalog feat=1 |
|---|---|---|---|---|
| United States | 4738 | 73.3% | 12.7% | 26.8% |
| Canada | 1683 | 64.6% | 14.7% | 34.8% |
| Australia | 1156 | 65.1% | 17.4% | 34.4% |
| People's Republic of China | 582 | 58.6% | 36.7% | 27.7% |
| Italy | 499 | 59.1% | 41.0% | 40.7% |
| France | 472 | 50.4% | 42.5% | 39.6% |
| Spain | 426 | 31.5% | 49.2% | 38.3% |
| Russia | 419 | 34.4% | 39.0% | 45.8% |
| India | 372 | 43.3% | 47.0% | 30.6% |
| Brazil | 360 | 51.9% | 27.9% | 40.6% |
| Germany | 332 | 38.0% | 48.6% | 36.4% |
| Japan | 321 | 49.5% | 38.9% | 37.7% |
| United Kingdom | 316 | 42.7% | 47.2% | 35.1% |
| Turkey | 276 | 41.3% | 34.1% | 52.9% |
| Thailand | 260 | 61.2% | 21.9% | 27.7% |

## Unknown to models (conf=1 for every model)

4017 places. Showing up to 200 (catalog feat, then g per model).

| id | name | country | subtype | catalog | claude-sonnet f/rg | gpt-6.2 f/rg |
|---|---|---|---|---|---|---|
| wd:Q1000844 | Khojavend | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1000883 | Lachin | Azerbaijan | city | 1 | 0/2.5 | 0/1.0 |
| wd:Q1001941 | San José de las Lajas | Cuba | city | 1 | 0/2.0 | 0/1.0 |
| wd:Q1002547 | Bugong National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1003529 | Bulburin National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1004326 | Bulleringa National Park | Australia | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q1004822 | Bumba | Democratic Republic of the Congo | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | marine_protected_area | 0 | 0/3.0 | 0/1.0 |
| wd:Q1006116 | Gemena | Democratic Republic of the Congo | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1006289 | Pol-e Alam | Afghanistan | city | 1 | 0/1.0 | 0/0.8 |
| wd:Q1009440 | Bungawalbin National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q101419305 | Des Grèves Régional Park | Canada | regional_park | 0 | 0/1.2 | 0/1.0 |
| wd:Q1016934 | Burrowa - Pine Mountain National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1017118 | Sobo-Katamuki Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1017630 | Oghuz | Azerbaijan | city | 0 | 0/2.5 | 0/1.0 |
| wd:Q1017678 | Salyan | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1017683 | Siyazan | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1017710 | Gubadly | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1018112 | Butterleaf National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1018160 | Xaçmaz | Azerbaijan | city | 1 | 0/2.0 | 0/1.0 |
| wd:Q1018877 | Vreed en Hoop | Guyana | city | 0 | 0/1.2 | 0/1.0 |
| wd:Q1020627 | Jalilabad | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1021029 | Bürgeralpe | Austria | ski_resort | 0 | 0/2.0 | 0/1.0 |
| wd:Q1021804 | Lukovo | North Macedonia | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q1023669 | Parun | Afghanistan | city | 1 | 0/1.0 | 0/0.7 |
| wd:Q1024669 | Moanda | Democratic Republic of the Congo | city | 0 | 0/2.0 | 0/1.0 |
| wd:Q1024888 | Voinjama | Liberia | city | 0 | 0/1.3 | 0/1.0 |
| wd:Q1024906 | Tubmanburg | Liberia | city | 0 | 0/1.2 | 0/1.0 |
| wd:Q1025617 | Obo | Central African Republic | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q1025621 | Mobaye | Central African Republic | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q1026057 | Yardımlı | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1026084 | Tovuz | Azerbaijan | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q1026631 | Goygol | Azerbaijan | city | 1 | 0/2.0 | 0/1.0 |
| wd:Q102896736 | Capital State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q10300355 | Church of Our Lady of the Good Death | Brazil | cathedral | 1 | 0/2.5 | 0/1.0 |
| wd:Q1032114 | HMS Zealous | Israel | dive_site | 0 | 0/2.0 | 0/1.0 |
| wd:Q1034246 | Cape Palmerston National Park | Australia | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q1034249 | Cape Upstart National Park | Australia | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q10344937 | Dois Irmãos State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10344944 | Parque Natural Municipal Chico Mendes | Brazil | nature_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10344983 | Altamiro de Moura Pacheco State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10344987 | Chandless State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10344988 | Charapucu State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10344989 | Parque Estadual Cunhambebe | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10344992 | Fritz Plaumann State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10344997 | Guirá State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345003 | Matas do Segredo State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345009 | Pico do Jabre State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345012 | Rio Guarani State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345014 | Rio Negro State Park North Section | Brazil | state_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q10345015 | Rio Negro State Park South Section | Brazil | state_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q10345016 | Serra de Santa Bárbara State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345017 | Serra do Aracá State Park | Brazil | nature_park | 0 | 0/3.0 | 0/1.0 |
| wd:Q10345019 | Serra do Intendente State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345020 | Sumaúma State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345026 | Fonte Grande State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345028 | Mina Velha State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345032 | Quarta Colônia State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345033 | Serra Azul State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345035 | Serra da Concórdia State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345036 | Serra Negra State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345048 | Sete Passagens State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345049 | Rio Ivinhema State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345050 | Campinhos State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345051 | Biribiri State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345054 | Itapeva State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345056 | Mata das Flores State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345059 | Parque Estadual do Papagaio-Charão (Ex-Parque Est. Rondinha) | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345060 | Vila Rica do Espírito Santo State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345063 | Acaraí State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345064 | Bacanga State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345065 | Boguaçu State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345066 | Camaquã State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345067 | Cerrado State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345070 | Parque Estadual do Espinilho | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345078 | Juquery State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345081 | Mirador State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10345089 | Parque Estadual do Prosa | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345090 | Rio Vermelho State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345092 | Parque Estadual Vale do Códo | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345093 | Tainhas State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345094 | Rio do Peixe State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345113 | Espigão Alto State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10345192 | Massairo Okamura State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1034802 | Capoompeta National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q10370334 | Parque Estadual Serra da Boa Esperança | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10370379 | Serra dos Martírios/Andorinhas State Park | Brazil | state_park | 0 | 0/2.0 | 0/1.5 |
| wd:Q1044858 | Carrai National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | national_park | 1 | 0/2.5 | 0/1.0 |
| wd:Q1046851 | Cascade National Park | Australia | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q1046863 | Cascade Recreation Area | Canada | nature_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q1048217 | Cassamata Hill National Park | Philippines | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q104865415 | Boswell Bay Beaches State Marine Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1049361 | Castle Tower National Park | Australia | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q10500256 | Furö | Sweden | nature_reserve | 0 | 0/1.0 | 0/1.0 |
| wd:Q105043985 | Forks of the Sky State Park | United States | state_park | 0 | 0/1.2 | 0/1.0 |
| wd:Q105081554 | Sept-Chutes Regional Park | Canada | regional_park | 0 | 0/1.8 | 0/1.0 |
| wd:Q105085181 | Montagne du Diable Regional Park | Canada | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q105107464 | Beauharnois-Salaberry Regional Park | Canada | regional_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q105111944 | Chute-à-Bull Regional Park | Canada | regional_park | 0 | 0/1.2 | 0/1.0 |
| wd:Q105119580 | Marécage-des-Scots Regional Park | Canada | regional_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q105121046 | Obalski Regional Park | Canada | regional_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q105130162 | Bois de Belle-Rivière Regional Park | Canada | regional_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q10531425 | Hällingsåfallet | Sweden | nature_reserve | 0 | 0/1.0 | 0/1.0 |
| wd:Q105613070 | Zamen Ahoo National Park | Iran | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q105623939 | Moana Uta (Wet Jacket Arm) Marine Reserve | New Zealand | marine_protected_area | 0 | 0/1.5 | 0/1.0 |
| wd:Q105623945 | Taipari Roa (Elizabeth Island) Marine Reserve | New Zealand | marine_protected_area | 0 | 0/1.5 | 0/1.0 |
| wd:Q105623948 | Long Island - Kokomohua Marine Reserve | New Zealand | marine_protected_area | 0 | 0/2.0 | 0/1.0 |
| wd:Q105623954 | Hikurangi Marine Reserve | New Zealand | marine_protected_area | 1 | 0/1.5 | 0/1.0 |
| wd:Q1057594 | River Cess | Liberia | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q105805604 | National Park | Seychelles | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q105929473 | Seydva National Park | Iran | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q106249372 | Glenthorne National Park-Ityamaiitpinna Yarta | Australia | national_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q106423093 | Helen McCabe State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q106530593 | Melimoyu National Park | Chile | national_park | 1 | 0/2.0 | 0/1.0 |
| wd:Q106768321 | Law Island State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1069265 | Myōgi-Arafune-Saku Kōgen Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q106944919 | Gunung Maras National Park | Indonesia | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q106945355 | Zamrud National Park | Indonesia | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q106954094 | Akaa Falls | Ghana | waterfall | 0 | 0/2.0 | 0/1.0 |
| wd:Q106957669 | Everlasting Swamp National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q106957670 | Khappinghat National Park | Australia | national_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q106959786 | Littleton National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q106959787 | Rungulla National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q106960282 | Greater Preston National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1070175 | Koumra | Chad | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q1070202 | Cherbourg National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1070790 | Chesterton Range National Park | Australia | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q107112206 | Raimona National Park | India | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1071168 | Yamato-Aogaki Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q10717330 | Vändåtberget | Sweden | nature_reserve | 0 | 0/1.0 | 0/1.0 |
| wd:Q1072818 | Nishi-Chugoku Sanchi Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072823 | Aichi Kōgen Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072827 | Ibi-Sekigahara-Yōrō Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072834 | Murō-Akame-Aoyama Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072842 | Hyōnosen-Ushiroyama-Nagisan Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072854 | Kyūshū Chūō Sanchi Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072861 | Kitakyūshū Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072867 | Nippō Kaigan Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1072908 | Hiba-Dōgo-Taishaku Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1073037 | Chiltern-Mt Pilot National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q107354183 | Lake Whitney State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q107354811 | 100th Anniversary (Gümüşkum) Nature Park | Turkey | nature_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q107407019 | Sitt er-Rum (Syria) | Syria | archaeological_site | 1 | 0/1.0 | 0/1.0 |
| wd:Q107441841 | Lagoa do Cajueiro State Park | Brazil | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1075008 | Tenryū-Okumikawa Quasi-National Park | Japan | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q107612600 | Centennial State Forest | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q107674396 | Behali Reserved Forest | India | nature_reserve | 0 | 0/1.0 | 0/1.0 |
| wd:Q10794020 | Minh Xuân | Vietnam | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q10806425 | Phước Long | Vietnam | city | 0 | 0/1.5 | 0/1.0 |
| wd:Q108101590 | Nuristan National Park | Afghanistan | national_park | 1 | 0/1.0 | 0/1.7 |
| wd:Q108278481 | Onekawa Te Mawhai Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108485811 | Porcupine Hills Provincial Park | Canada | provincial_park | 1 | 0/1.3 | 0/1.0 |
| wd:Q108530126 | Wainuiomata Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108530191 | Pākuratahi Forest | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108539989 | Parc naturel régional Corbières-Fenouillèdes | France | nature_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q1085709 | Saint-Michel-de-Chaillol | France | ski_resort | 0 | 0/1.2 | 0/1.0 |
| wd:Q1085971 | Saint-Léger-les-Mélèzes | France | ski_resort | 0 | 0/1.2 | 0/1.0 |
| wd:Q108597366 | Milltown State Park | United States | state_park | 0 | 0/1.2 | 0/1.0 |
| wd:Q1086638 | Réallon | France | ski_resort | 0 | 0/1.5 | 0/1.0 |
| wd:Q108695672 | Primeval Forest National Park | The Bahamas | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q108769914 | Syrdarya–Turkestan State Regional Natural Park | Kazakhstan | nature_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q108770270 | Tawhitokino Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770271 | Te Rau Pūriri Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770273 | Glenfern Sanctuary Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770284 | Tāpapakanga Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770292 | Orere Point Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770299 | Mutukaroa / Hamlins Hill Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770303 | Whakatīwai Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770308 | Ātiu Creek Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q108770314 | Waharau Regional Park | New Zealand | regional_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1087781 | Molines-en-Queyras | France | ski_resort | 0 | 0/1.5 | 0/1.0 |
| wd:Q1090795 | French protected cruiser Châteaurenault | Greece | dive_site | 0 | 0/2.0 | 0/1.0 |
| wd:Q109313856 | Corales de Profundidad National Natural Park | Colombia | national_park | 1 | 0/2.0 | 0/1.0 |
| wd:Q109323615 | Mount Sarıçalı National Park | Turkey | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q109421504 | LUFASI Nature Park | Nigeria | nature_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q109662193 | Pilliga CCA Zone 1 National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q109819288 | Durman National Park | Uzbekistan | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q109819320 | Xorazm National Natural Park | Uzbekistan | national_park | 1 | 0/2.0 | 0/1.0 |
| wd:Q109850072 | Ao Siam National Park | Thailand | national_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q10990541 | Dubysa Regional Park | Lithuania | regional_park | 0 | 0/1.8 | 0/1.0 |
| wd:Q110128060 | Willapa Hills State Park Trail | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q110129123 | Sweetwater Lake State Park | United States | state_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q1101913 | Basoko | Democratic Republic of the Congo | city | 0 | 0/1.0 | 0/1.0 |
| wd:Q110239878 | Nisqually State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1103359 | Clump Mountain National Park | Australia | national_park | 1 | 0/1.0 | 0/1.0 |
| wd:Q1103590 | Clyde River National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1104316 | Coalstoun Lakes National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q110459686 | Mayo River State Park | United States | state_park | 0 | 0/1.2 | 0/1.0 |
| wd:Q1104632 | Cobboboonee National Park | Australia | national_park | 0 | 0/1.5 | 0/1.0 |
| wd:Q110517149 | Taconic Mountains Ramble State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1106930 | Le Gua | France | monument | 1 | 0/1.5 | 0/1.0 |
| wd:Q110729572 | Great Falls Discovery Center | United States | state_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q1108016 | Hope Islands National Park | Australia | national_park | 0 | 0/2.5 | 0/1.0 |
| wd:Q110821007 | Naturpark Steinwald | Germany | nature_park | 0 | 0/2.0 | 0/1.0 |
| wd:Q110895677 | Shisiwani National Park | Comoros | national_park | 1 | 0/2.5 | 0/1.0 |
| wd:Q1109041 | Manda National Park | Chad | national_park | 1 | 0/2.0 | 0/1.0 |
| wd:Q1109452 | Collier Range National Park | Australia | national_park | 0 | 0/1.0 | 0/1.0 |
| wd:Q111144501 | Santiago Glaciers National Park | Chile | national_park | 1 | 0/1.5 | 0/1.0 |
| wd:Q111169387 | Banner Lakes at Summerset State Park | United States | state_park | 0 | 0/1.0 | 0/1.0 |
