# ai_featured preview

Analysis only. Inputs: claude-sonnet (20607 places), gpt-6.2 (20339 places). UNESCO, named art and old feat are not inputs; manual overrides (feat true/false) win.

## Summary

| preset | target | real count | threshold | needs review | UNESCO left out | named art left out by score | both (old+new) | only new | only old | decided by one model | countries with 0 | categories with 0 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| strict-6000 | 6000 | 6019 | 5.69 | 4019 | 189 | 16 | 4070 | 1949 | 4509 | 7277 | 2 | 0 |
| balanced-7500 | 7500 | 7671 | 4.90 | 4019 | 136 | 15 | 4904 | 2767 | 3675 | 7277 | 1 | 0 |
| calibrated-7500 | 7500 | 7512 | 4.97 | 4019 | 137 | 14 | 4836 | 2676 | 3743 | 7277 | 2 | 0 |
| calibrated-8500 | 8500 | 8502 | 4.58 | 4019 | 118 | 5 | 5260 | 3242 | 3319 | 7277 | 2 | 0 |
| inclusive-10000 | 10000 | 10011 | 3.63 | 4019 | 91 | 2 | 5902 | 4109 | 2677 | 7277 | 0 | 0 |
| diag-rg-rc-7500 (diagnostic) | 7500 | 7508 | 4.56 | 4019 | 138 | 14 | 4840 | 2668 | 3739 | 7277 | 1 | 0 |
| superseded-quota-7500 (SUPERSEDED, quotas) | 7500 | 7524 | 4.97 | 4019 | 139 | 15 | 4835 | 2689 | 3744 | 7277 | 0 | 0 |

Overlap between presets (places featured in both / smaller preset size):

|  | strict-6000 | balanced-7500 | calibrated-7500 | calibrated-8500 | inclusive-10000 | diag-rg-rc-7500 | superseded-quota-7500 |
|---|---|---|---|---|---|---|---|
| strict-6000 | 6019 | 6019 | 5999 | 6003 | 6019 | 6001 | 6019 |
| balanced-7500 | 6019 | 7671 | 7398 | 7626 | 7671 | 7429 | 7521 |
| calibrated-7500 | 5999 | 7398 | 7512 | 7512 | 7512 | 7289 | 7354 |
| calibrated-8500 | 6003 | 7626 | 7512 | 8502 | 8487 | 7464 | 7480 |
| inclusive-10000 | 6019 | 7671 | 7512 | 8487 | 10011 | 7508 | 7523 |
| diag-rg-rc-7500 | 6001 | 7429 | 7289 | 7464 | 7508 | 7508 | 7356 |
| superseded-quota-7500 | 6019 | 7521 | 7354 | 7480 | 7523 | 7356 | 7524 |

### Zero featured, to check manually (nothing is raised automatically)

- `strict-6000`: countries 2: Anguilla, Isle of Man; categories 0
- `balanced-7500`: countries 1: Isle of Man; categories 0
- `calibrated-7500`: countries 2: Isle of Man, Niue; categories 0
- `calibrated-8500`: countries 2: Isle of Man, Niue; categories 0
- `inclusive-10000`: countries 0; categories 0
- `diag-rg-rc-7500`: countries 1: Isle of Man; categories 0
- `superseded-quota-7500`: countries 0; categories 0

- `diag-rg-rc-7500`: diagnostic: same as balanced-7500 but only rg and rc (rgc, rcc weight 0), to test whether category-relative ratings inflate shares
- `superseded-quota-7500`: SUPERSEDED: earlier variant with hard quotas (2 per country, 5 per category); kept only for comparison

## Check: are the high shares inflated by category-relative ratings?

`balanced-7500` uses all four ratings; `diag-rg-rc-7500` is the same preset with only rg and rc (rgc and rcc weight 0). Real counts: 7671 vs 7508.

| category | balanced-7500 featured / total | share | diag-rg-rc-7500 featured / total | share | change |
|---|---|---|---|---|---|
| State or regional park | 562 / 5988 | 9% | 497 / 5988 | 8% | -65 |
| City | 990 / 3769 | 26% | 1014 / 3769 | 27% | +24 |
| National park | 1416 / 3333 | 42% | 1424 / 3333 | 43% | +8 |
| Nature reserve | 350 / 1165 | 30% | 313 / 1165 | 27% | -37 |
| Landmark | 742 / 1106 | 67% | 741 / 1106 | 67% | -1 |
| Historic site | 708 / 853 | 83% | 710 / 853 | 83% | +2 |
| Museum | 537 / 729 | 74% | 531 / 729 | 73% | -6 |
| Lake | 289 / 539 | 54% | 283 / 539 | 53% | -6 |
| Waterfall | 218 / 421 | 52% | 212 / 421 | 50% | -6 |
| Sacred place | 379 / 405 | 94% | 379 / 405 | 94% | +0 |
| Beach | 147 / 289 | 51% | 144 / 289 | 50% | -3 |
| Ski resort | 138 / 244 | 57% | 136 / 244 | 56% | -2 |
| Airport | 103 / 243 | 42% | 59 / 243 | 24% | -44 |
| Mountain | 217 / 238 | 91% | 215 / 238 | 90% | -2 |
| Zoo or garden | 162 / 237 | 68% | 151 / 237 | 64% | -11 |
| Capital | 204 / 206 | 99% | 204 / 206 | 99% | +0 |
| Castle | 180 / 185 | 97% | 179 / 185 | 97% | -1 |
| Marine protected area | 62 / 176 | 35% | 59 / 176 | 34% | -3 |
| Cave | 112 / 169 | 66% | 110 / 169 | 65% | -2 |
| Entertainment park | 116 / 156 | 74% | 114 / 156 | 73% | -2 |
| Dive site | 16 / 100 | 16% | 14 / 100 | 14% | -2 |
| Lighthouse | 23 / 56 | 41% | 19 / 56 | 34% | -4 |

High-share categories (castle, sacred, mountain, capital): Castle 180/185 -> 179/185 (-1); Sacred place 379/405 -> 379/405 (+0); Mountain 217/238 -> 215/238 (-2); Capital 204/206 -> 204/206 (+0).

Together these four lose 3 of 980 featured places (0.3%) when category-relative ratings are removed, against 163 overall. A small loss means the share comes from a small, already well-selected set (these categories hold few places and mostly famous ones); a large loss would mean rgc/rcc inflate them.

## Review queue (needs_review)

Places no model knows (every model has conf 1 or the GPT sentinel): **4019**. They are not featured by score and nothing is deleted or excluded automatically; the preview file carries `needs_review` and a reason code.

Reason codes: both_conf1 74, conf1_and_sentinel 3945

### Per kind

| kind | review / total |
|---|---|
| landmark | 395 / 9815 |
| regional | 2633 / 5988 |
| national | 757 / 3306 |
| protected | 234 / 1498 |

### Per country (30 with the most review places)

| country | review / total |
|---|---|
| United States | 1594 / 4777 |
| Canada | 791 / 1684 |
| Australia | 510 / 1158 |
| Brazil | 118 / 362 |
| Thailand | 75 / 262 |
| Azerbaijan | 59 / 108 |
| Germany | 54 / 349 |
| Democratic Republic of the Congo | 48 / 88 |
| France | 44 / 501 |
| North Macedonia | 44 / 98 |
| Japan | 38 / 323 |
| Peru | 34 / 110 |
| Latvia | 28 / 96 |
| Turkey | 26 / 281 |
| New Zealand | 24 / 130 |
| Finland | 21 / 119 |
| Chad | 20 / 34 |
| Argentina | 19 / 125 |
| Austria | 19 / 129 |
| Iran | 19 / 138 |
| Ukraine | 17 / 171 |
| India | 16 / 372 |
| Israel | 16 / 134 |
| Lithuania | 16 / 109 |
| Philippines | 16 / 150 |
| Mexico | 15 / 187 |
| Algeria | 14 / 83 |
| Bangladesh | 13 / 43 |
| Central African Republic | 13 / 28 |
| Colombia | 13 / 90 |

Overlap with the old feat: **658** of the 4019 review places were featured before (old feat), 3361 were not. In terms of the old set (8579 places) that is 7.7% of it now waiting for review.

## Calibration: is one model stricter?

Computed on the 13256 places both models know (conf 2 or 3, not the GPT sentinel). Fields: rg, rgc, rc, rcc. Diff = gpt-6.2 minus claude-sonnet.

### Overall distribution

| field | model | mean | p10 | p25 | median | p75 | p90 |
|---|---|---|---|---|---|---|---|
| rg | claude-sonnet | 3.82 | 2.0 | 2.5 | 3.5 | 5.0 | 6.5 |
| rg | gpt-6.2 | 5.10 | 3.0 | 3.8 | 5.0 | 6.2 | 7.6 |
| rgc | claude-sonnet | 4.87 | 2.5 | 3.5 | 4.5 | 6.0 | 7.5 |
| rgc | gpt-6.2 | 6.25 | 4.0 | 5.0 | 6.0 | 7.5 | 8.7 |
| rc | claude-sonnet | 4.56 | 2.0 | 3.0 | 4.0 | 6.0 | 8.0 |
| rc | gpt-6.2 | 6.53 | 3.8 | 5.0 | 6.8 | 8.0 | 9.0 |
| rcc | claude-sonnet | 6.04 | 3.0 | 4.5 | 6.0 | 8.0 | 9.0 |
| rcc | gpt-6.2 | 7.54 | 5.0 | 6.1 | 8.0 | 9.0 | 9.7 |

### By category

Cells: mean claude-sonnet/gpt-6.2 (diff); median claude-sonnet/gpt-6.2. Last column: mean absolute mean-difference over the four fields.

| category | n | rg | rgc | rc | rcc | avg abs diff |
|---|---|---|---|---|---|---|
| City | 2987 | 3.0/4.3 (+1.4); med 2.5/4.0 | 3.6/5.3 (+1.7); med 3.0/5.0 | 3.8/5.7 (+1.9); med 3.0/5.5 | 4.8/6.7 (+1.8); med 4.5/6.5 | 1.70 |
| National park | 2034 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.58 |
| State or regional park | 1918 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| Landmark | 821 | 4.8/5.7 (+0.9); med 4.5/5.7 | 5.8/6.7 (+1.0); med 5.5/6.8 | 5.5/7.1 (+1.7); med 5.5/7.3 | 6.7/7.9 (+1.2); med 7.0/8.2 | 1.18 |
| Historic site | 768 | 5.4/6.7 (+1.3); med 5.5/6.5 | 6.2/7.7 (+1.4); med 6.5/7.7 | 6.6/8.1 (+1.5); med 7.0/8.4 | 7.4/8.7 (+1.3); med 7.5/9.0 | 1.39 |
| Museum | 715 | 4.3/5.7 (+1.4); med 4.0/5.9 | 5.5/6.8 (+1.3); med 5.5/7.0 | 5.0/7.4 (+2.4); med 5.0/7.5 | 6.8/8.3 (+1.5); med 6.5/8.5 | 1.66 |
| Nature reserve | 694 | 3.3/4.9 (+1.6); med 3.0/4.5 | 4.5/6.2 (+1.8); med 4.0/6.0 | 3.6/6.3 (+2.7); med 3.0/6.0 | 5.4/7.6 (+2.2); med 5.0/7.7 | 2.06 |
| Lake | 492 | 4.0/5.2 (+1.2); med 3.5/5.0 | 5.2/6.3 (+1.1); med 5.0/6.0 | 4.9/6.7 (+1.8); med 4.5/7.0 | 6.7/7.7 (+1.0); med 6.5/8.0 | 1.29 |
| Sacred place | 388 | 6.0/7.0 (+1.0); med 6.0/7.0 | 7.0/8.0 (+1.0); med 7.0/8.0 | 6.9/8.3 (+1.3); med 7.0/8.5 | 8.1/8.9 (+0.9); med 8.5/9.0 | 1.04 |
| Waterfall | 342 | 3.7/5.2 (+1.5); med 3.5/5.0 | 5.1/6.5 (+1.4); med 5.0/6.2 | 4.6/7.0 (+2.4); med 4.0/7.0 | 6.8/8.1 (+1.3); med 6.5/8.0 | 1.66 |
| Airport | 243 | 3.6/3.9 (+0.3); med 3.5/4.0 | 5.9/6.2 (+0.2); med 6.0/6.0 | 3.5/4.8 (+1.4); med 3.5/5.0 | 7.1/7.2 (+0.1); med 7.0/7.0 | 0.50 |
| Beach | 243 | 3.9/5.0 (+1.2); med 3.5/5.0 | 5.1/6.2 (+1.1); med 5.0/6.0 | 4.5/6.6 (+2.1); med 4.0/6.8 | 6.3/7.6 (+1.2); med 6.0/8.0 | 1.38 |
| Mountain | 238 | 5.3/6.5 (+1.2); med 5.0/6.7 | 6.5/7.6 (+1.1); med 6.5/8.0 | 6.4/8.1 (+1.6); med 6.5/8.4 | 8.1/8.8 (+0.8); med 8.5/9.0 | 1.18 |
| Zoo or garden | 233 | 4.2/5.4 (+1.2); med 4.0/5.1 | 5.7/6.6 (+1.0); med 5.5/6.5 | 4.7/7.0 (+2.3); med 4.5/7.0 | 7.2/8.1 (+1.0); med 7.0/8.4 | 1.37 |
| Ski resort | 216 | 3.9/5.6 (+1.8); med 3.5/5.6 | 5.3/6.9 (+1.7); med 5.0/7.0 | 4.3/6.9 (+2.6); med 4.0/7.1 | 6.5/8.1 (+1.6); med 6.7/8.4 | 1.93 |
| Capital | 206 | 5.5/7.1 (+1.5); med 5.5/7.0 | 5.8/7.9 (+2.1); med 5.5/8.0 | 8.8/9.2 (+0.5); med 9.0/9.2 | 9.6/9.7 (+0.1); med 10.0/10.0 | 1.04 |
| Castle | 184 | 5.7/6.8 (+1.1); med 5.5/6.8 | 6.7/7.8 (+1.0); med 6.5/8.0 | 6.9/8.4 (+1.5); med 6.5/8.5 | 8.1/9.0 (+0.9); med 8.0/9.0 | 1.14 |
| Cave | 153 | 4.0/5.6 (+1.5); med 4.0/5.7 | 5.5/6.8 (+1.3); med 5.5/7.0 | 4.8/7.2 (+2.5); med 4.5/7.5 | 7.1/8.3 (+1.2); med 7.0/8.5 | 1.60 |
| Entertainment park | 153 | 4.5/5.9 (+1.4); med 4.5/6.0 | 5.6/7.1 (+1.5); med 5.5/7.1 | 4.9/7.1 (+2.2); med 4.8/7.3 | 6.8/8.2 (+1.4); med 7.0/8.8 | 1.64 |
| Marine protected area | 114 | 3.5/4.9 (+1.3); med 3.0/4.5 | 5.0/6.1 (+1.1); med 5.0/5.8 | 3.9/6.5 (+2.6); med 3.2/6.6 | 6.2/7.6 (+1.4); med 5.5/8.0 | 1.62 |
| Dive site | 67 | 2.5/3.3 (+0.7); med 2.5/3.5 | 4.0/4.1 (+0.1); med 4.0/4.5 | 2.6/4.5 (+1.9); med 2.0/5.0 | 4.5/5.3 (+0.9); med 4.0/6.0 | 0.89 |
| Lighthouse | 47 | 3.4/4.7 (+1.3); med 3.5/4.5 | 5.2/6.1 (+0.9); med 5.0/6.0 | 4.1/6.4 (+2.4); med 4.0/6.4 | 6.9/7.9 (+1.0); med 6.5/8.0 | 1.37 |

Largest differences by category (n at least 20): Nature reserve (2.06, n=694); Ski resort (1.93, n=216); City (1.70, n=2987); Museum (1.66, n=715); Waterfall (1.66, n=342).
Smallest: Airport (0.50, n=243); Dive site (0.89, n=67); Capital (1.04, n=206).

### By kind

Cells: mean claude-sonnet/gpt-6.2 (diff); median claude-sonnet/gpt-6.2. Last column: mean absolute mean-difference over the four fields.

| kind | n | rg | rgc | rc | rcc | avg abs diff |
|---|---|---|---|---|---|---|
| landmark | 8372 | 4.0/5.3 (+1.3); med 3.5/5.1 | 5.0/6.4 (+1.4); med 5.0/6.5 | 4.9/6.8 (+1.9); med 4.5/7.0 | 6.3/7.7 (+1.3); med 6.5/8.0 | 1.46 |
| national | 2007 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.59 |
| regional | 1918 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| protected | 959 | 3.4/4.8 (+1.4); med 3.0/4.5 | 4.6/6.1 (+1.5); med 4.5/6.0 | 3.7/6.4 (+2.7); med 3.2/6.1 | 5.5/7.6 (+2.1); med 5.0/7.9 | 1.92 |

Largest differences by kind (n at least 20): protected (1.92, n=959); regional (1.60, n=1918); national (1.59, n=2007); landmark (1.46, n=8372).
Smallest: landmark (1.46, n=8372); national (1.59, n=2007); regional (1.60, n=1918).

Overall mean difference per field (gpt-6.2 minus claude-sonnet): rg +1.27, rgc +1.38, rc +1.97, rcc +1.51. On the shared known places **claude-sonnet** is the stricter model.

## Places both models do not know

Definition: every model has conf 1 or (GPT) the sentinel pair rg 1.0 / rgc 1.5. Count: **4019** of 20607.

By kind: regional 2633, national 757, landmark 395, protected 234

By category: State or regional park 2633, National park 757, City 268, Nature reserve 196, Historic site 45, Marine protected area 37, Waterfall 33, Ski resort 18, Dive site 10, Beach 6, Cave 3, Landmark 3, Zoo or garden 3, Lake 2, Sacred place 2, Entertainment park 1, Lighthouse 1, Museum 1

Top 20 countries: United States 1594/4777, Canada 791/1684, Australia 510/1158, Brazil 118/362, Thailand 75/262, Azerbaijan 59/108, Germany 54/349, Democratic Republic of the Congo 48/88, France 44/501, North Macedonia 44/98, Japan 38/323, Peru 34/110, Latvia 28/96, Turkey 26/281, New Zealand 24/130, Finland 21/119, Chad 20/34, Argentina 19/125, Austria 19/129, Iran 19/138

Guess for all of them (rules over model notes `n` and catalog fields only, no web): gem? 1101, junk? 98, unclear 2820.
Rules: `junk?` if a note mentions duplicate, district, variant, wrong country, not a destination (or similar), if the name is an administrative unit, or it is an airport; `gem?` if it is a natural or heritage category with no such flag; `unclear` for small settlements and local parks.

### 60 examples (20 per guess group)

| id | name | country | category | kind | guess | why | notes n |
|---|---|---|---|---|---|---|---|
| wd:Q115273895 | Mavinga National Park | Angola | National park | national | junk? | model note flags it: possible duplicate of longa-mavinga | Possible duplicate of Longa-Mavinga |
| wd:Q58233041 | Aconguija National Park | Argentina | National park | national | junk? | model note flags it: likely duplicate/variant of aconquija np likely duplicate of | likely duplicate/variant of Aconquija NP / Likely duplicate of Aconquija National Park. |
| wd:Q1438571 | Lake Sev | Armenia | Lake | landmark | junk? | model note flags it: black lake; location listed as lachin district, unclear coun | Black Lake; location listed as Lachin District, unclear / Country attribution disputed; transboundary lake. |
| wd:Q1143404 | Culgoa Floodplain National Park | Australia | National park | national | junk? | model note flags it: likely duplicate of culgoa national park | likely duplicate of Culgoa National Park |
| wd:Q1849093 | Givrag | Azerbaijan | City | landmark | junk? | model note flags it: village, not a city | village, not a city |
| wd:Q126902614 | Marktplein (Sint-Lievens-Houtem) | Belgium | Historic site | landmark | junk? | model note flags it: village square, doubtful classification | village square, doubtful classification |
| wd:Q10370379 | Serra dos Martírios/Andorinhas State Park | Brazil | State or regional park | regional | junk? | model note flags it: duplicate of q28221008 duplicate of next row | duplicate of Q28221008 / duplicate of next row |
| wd:Q117444806 | Winagami Wildland Provincial Park | Canada | State or regional park | regional | junk? | model note flags it: duplicate of winagami wildland provincial park duplicate nam | duplicate of Winagami Wildland Provincial Park / duplicate name |
| wd:Q54806811 | Confluence Beach | France | Historic site | landmark | junk? | model note flags it: part of loire/nantes area listing; not a real destination | Part of Loire/Nantes area listing; not a real destination |
| wd:Q1614027 | Marceau-Denkmal | Germany | Historic site | landmark | junk? | model note flags it: marceau monument, koblenz area; doubtful | Marceau monument, Koblenz area; doubtful |
| wd:Q112032638 | National Park of Messolonghi - Aitoliko lagoons | Greece | National park | national | junk? | model note flags it: duplicate of missolonghi lagoons park duplicates missolonghi | duplicate of Missolonghi lagoons park / duplicates Missolonghi–Aitoliko Lagoons |
| wd:Q1018877 | Vreed en Hoop | Guyana | City | landmark | junk? | model note flags it: village or district, not a destination | village or district, not a destination |
| wd:Q12502026 | Pahandut | Indonesia | City | landmark | junk? | model note flags it: district of palangka raya | district of Palangka Raya |
| wd:Q4853814 | Banana | Kiribati | City | landmark | junk? | model note flags it: small village rather than city | Small village rather than city |
| wd:Q2166757 | Fabricator | Russia | Nature reserve | protected | junk? | model note flags it: unclear, likely not a destination | unclear, likely not a destination |
| wd:Q105805604 | National Park | Seychelles | National park | national | junk? | model note flags it: generic name; likely duplicate or unclear generic park name, | generic name; likely duplicate or unclear / generic park name, ambiguous |
| wd:Q113140909 | Seven Streams Staging Area | United States | State or regional park | regional | junk? | model note flags it: staging area, not a destination | staging area, not a destination |
| wd:Q10794020 | Minh Xuân | Vietnam | City | landmark | junk? | model note flags it: commune, not a destination possible ward rather than city | commune, not a destination / Possible ward rather than city |
| wd:Q1741227 | Quilamba Quiaxi | Angola | City | landmark | junk? | model note flags it: luanda district, not a destination district or municipality  | Luanda district, not a destination / District or municipality of Luanda, not separate major destination. |
| wd:Q6699586 | Luenge National Park | Angola | National park | national | junk? | model note flags it: possible variant of luengue-luiana possibly overlaps luengue | Possible variant of Luengue-Luiana / Possibly overlaps Luengue-Luiana National Park. |
| wd:Q108101590 | Nuristan National Park | Afghanistan | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1969108 | Zall-Gjoçaj National Park | Albania | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q21484382 | Djebel Aissa National Park | Algeria | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q115275295 | Maiombe National Park | Angola | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q24789632 | Islote Lobos National Park | Argentina | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q20517733 | Armenian Railways Museum | Armenia | Museum | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | Marine protected area | protected | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1002547 | Bugong National Park | Australia | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1021029 | Bürgeralpe | Austria | Ski resort | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q12844337 | Qax State Nature Reserve | Azerbaijan | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q112764820 | Dharmapur National Forest | Bangladesh | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1469140 | HMS Basilisk | Belgium | Dive site | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | wreck; country likely wrong |
| wd:Q14201448 | Aguas Turbias National Park | Belize | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q65164168 | Llica National Park | Bolivia | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q16110042 | Govještica | Bosnia and Herzegovina | Cave | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q10300355 | Church of Our Lady of the Good Death | Brazil | Sacred place | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q12271645 | Alibotoush | Bulgaria | Nature reserve | protected | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q137756657 | O'Yadav National Park | Cambodia | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1573021 | Mbéré Valley National Park | Cameroon | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q111370664 | Ship Harbour Long Lake Wilderness Area | Canada | Nature reserve | protected | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q1006289 | Pol-e Alam | Afghanistan | City | landmark | unclear | small settlement, no notes | - |
| wd:Q39060585 | Korab-Koritnik Nature Park | Albania | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q131674985 | Bordj Badji Mokhtar | Algeria | City | landmark | unclear | small settlement, no notes | - |
| wd:Q1620590 | Mavinga | Angola | City | landmark | unclear | small settlement, no notes | - |
| wd:Q23825106 | Parque provincial Cumbres Calchaquíes | Argentina | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q124416446 | Harrington Beach State Park | Australia | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q1373109 | Naturpark Landseer Berge | Austria | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q1000844 | Khojavend | Azerbaijan | City | landmark | unclear | small settlement, no notes | - |
| wd:Q1970640 | Parc naturel des Plaines de l'Escaut | Belgium | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q4505681 | Tsimasham | Bhutan | City | landmark | unclear | small settlement, no notes | Tsimasham is Chhukha town, not clearly a destination |
| wd:Q10344937 | Dois Irmãos State Park | Brazil | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q2344811 | Chbar Mon | Cambodia | City | landmark | unclear | small settlement, no notes | - |
| wd:Q101419305 | Des Grèves Régional Park | Canada | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q1025617 | Obo | Central African Republic | City | landmark | unclear | small settlement, no notes | - |
| wd:Q1070175 | Koumra | Chad | City | landmark | unclear | small settlement, no notes | - |
| wd:Q2431720 | Corozal | Colombia | City | landmark | unclear | small settlement, no notes | - |
| wd:Q1001941 | San José de las Lajas | Cuba | City | landmark | unclear | small settlement, no notes | - |
| wd:Q12048280 | Nature park Údolí Bílého potoka | Czech Republic | State or regional park | regional | unclear | local park, no notes | - |
| wd:Q1004822 | Bumba | Democratic Republic of the Congo | City | landmark | unclear | small settlement, no notes | - |
| wd:Q2754082 | Hosaena | Ethiopia | City | landmark | unclear | small settlement, no notes | - |

## Boundary of preset `balanced-7500` (threshold 4.9)

Ranked by ai_rating rounded to 2 decimals; ids order places inside a tie group for display only. The cut-off never splits a tie group, so the two lists are the groups on either side of it. Review places (no model knows them) are never featured by score.

### 40 just above the threshold (lowest rated that are featured by score)

| id | name | country | category | ai_rating | scores claude-sonnet/gpt-6.2 | conf | review | override | old feat | notes n |
|---|---|---|---|---|---|---|---|---|---|---|
| wd:Q936482 | Murray - Sunset National Park | Australia | National park | 4.898 | 3.4 / 6.4 | 2 / 2 |  |  | 1 | - |
| wd:Q894653 | N.V. Tsitsin Main Botanical Garden | Russia | Zoo or garden | 4.902 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | - |
| wd:Q7259254 | Pulau Tiga National Park | Malaysia | National park | 4.898 | 3.9 / 6.5 | 3 / 2 |  |  | 1 | - |
| wd:Q7057261 | North West Highlands Geopark | United Kingdom | State or regional park | 4.898 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q680501 | Berlin–Ichthyosaur State Park | United States | State or regional park | 4.898 | 3.5 / 6.3 | 2 / 2 |  |  | 1 | - |
| wd:Q6106259 | Illa de Tabarca | Spain | Marine protected area | 4.898 | 3.9 / 5.9 | 2 / 2 |  |  | 0 | - |
| wd:Q582128 | Gyachung Kang | People's Republic of China | Mountain | 4.900 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | On China-Nepal border |
| wd:Q5579923 | Golden Trout Wilderness | United States | Nature reserve | 4.895 | 2.0 / 4.9 | 1 / 2 |  |  | 1 | - |
| wd:Q4953665 | Brackendale Eagles Provincial Park | Canada | State or regional park | 4.903 | 2.9 / 6.1 | 2 / 3 |  |  | 1 | - |
| wd:Q262958 | Bash Bish Falls State Park | United States | State or regional park | 4.898 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q243293 | Sekondi-Takoradi | Ghana | City | 4.898 | 3.6 / 6.2 | 2 / 2 |  |  | 0 | - |
| wd:Q2016654 | Avtovo | Russia | Landmark | 4.902 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | St Petersburg metro station |
| wd:Q1990013 | Peter the Great Botanical Garden | Russia | Zoo or garden | 4.902 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | - |
| wd:Q17339437 | Wereldmuseum Leiden | Kingdom of the Netherlands | Museum | 4.898 | 3.9 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q157034 | Kruševo | North Macedonia | City | 4.898 | 3.2 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q15122 | Weisshorn | Switzerland | Mountain | 4.898 | 4.7 / 5.1 | 3 / 3 |  |  | 1 | - |
| wd:Q1475 | Quezon City | Philippines | City | 4.903 | 4.2 / 6.0 | 3 / 2 |  |  | 1 | - |
| wd:Q132272 | Kish | Iraq | Historic site | 4.898 | 3.9 / 6.5 | 3 / 2 |  |  | 1 | - |
| wd:Q1131589 | Wereldmuseum Amsterdam | Kingdom of the Netherlands | Museum | 4.898 | 3.9 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q1011711 | Phōnsavan | Laos | City | 4.898 | 3.2 / 6.5 | 2 / 2 |  |  | 0 | - |
| wd:Q994312 | Tena | Ecuador | City | 4.909 | 2.6 / 6.3 | 2 / 3 |  |  | 1 | - |
| wd:Q932964 | Yanchep National Park | Australia | National park | 4.906 | 3.5 / 5.7 | 2 / 3 |  |  | 1 | - |
| wd:Q855376 | Shanghai Science and Technology Museum | People's Republic of China | Museum | 4.911 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | - |
| wd:Q7797070 | Thousand Springs State Park | United States | State or regional park | 4.906 | 3.0 / 6.1 | 2 / 3 |  |  | 0 | - |
| wd:Q690122 | Pulkovo Airport | Russia | Airport | 4.912 | 4.4 / 5.8 | 3 / 2 |  |  | 0 | - |
| wd:Q5149849 | Columbia State Historic Park | United States | State or regional park | 4.909 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q4940563 | Bombay Hook National Wildlife Refuge | United States | Nature reserve | 4.910 | 2.4 / 6.4 | 2 / 3 |  |  | 0 | - |
| wd:Q476313 | Dykh-Tau | Russia | Mountain | 4.909 | 4.1 / 5.7 | 2 / 2 |  |  | 0 | - |
| wd:Q397919 | Malam Jabba | Pakistan | Ski resort | 4.906 | 4.0 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q34921434 | Charles Towne Landing State Historic Site | United States | State or regional park | 4.909 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q3331373 | Phrumsengla National Park | Bhutan | National park | 4.909 | 3.0 / 6.8 | 2 / 2 |  |  | 1 | - |
| wd:Q2916397 | Beth Alpha synagogue | Israel | National park | 4.909 | 3.3 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q29098237 | Kota Falls | Benin | Waterfall | 4.911 | 3.8 / 6.0 | 2 / 2 |  |  | 0 | - |
| wd:Q2525890 | Laguna Atascosa National Wildlife Refuge | United States | Nature reserve | 4.910 | 2.4 / 6.4 | 2 / 3 |  |  | 0 | - |
| wd:Q209270 | Appenzell | Switzerland | City | 4.909 | 3.9 / 5.9 | 3 / 3 |  |  | 1 | - |
| wd:Q185458 | Quetta | Pakistan | City | 4.906 | 4.0 / 6.5 | 3 / 2 |  |  | 1 | - |
| wd:Q1444264 | Loch Morar | United Kingdom | Lake | 4.909 | 4.1 / 6.3 | 3 / 2 |  |  | 0 | - |
| wd:Q1363409 | Loch Tay | United Kingdom | Lake | 4.909 | 4.1 / 6.3 | 3 / 2 |  |  | 0 | - |
| wd:Q1310646 | Loch Maree | United Kingdom | Lake | 4.909 | 4.1 / 6.3 | 3 / 2 |  |  | 0 | - |
| wd:Q1164871 | Mutawintji National Park | Australia | National park | 4.911 | 3.9 / 6.0 | 2 / 2 |  |  | 1 | - |

### 40 just below the threshold (highest rated that are not featured by score)

| id | name | country | category | ai_rating | scores claude-sonnet/gpt-6.2 | conf | review | override | old feat | notes n |
|---|---|---|---|---|---|---|---|---|---|---|
| wd:Q10345055 | Itaúnas State Park | Brazil | State or regional park | 4.891 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q1050185 | Les Escaldes | Andorra | City | 4.889 | 4.4 / 5.8 | 3 / 2 |  |  | 0 | - |
| wd:Q12061368 | Longhorn Cavern State Park | United States | State or regional park | 4.888 | 2.9 / 6.1 | 2 / 3 |  |  | 0 | - |
| wd:Q12808845 | Lake Beyşehir National Park | Turkey | National park | 4.886 | 3.6 / 5.6 | 2 / 3 |  |  | 1 | Overlaps Lake Beyşehir |
| wd:Q1355749 | Gorham's Cave | United Kingdom | Cave | 4.886 | 3.6 / 5.6 | 2 / 3 |  |  | 0 | Gibraltar; duplicates Gorham's Cave complex / Overlaps Gorham's Cave complex |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q15253271 | Metropolitan Natural Park | Panama | State or regional park | 4.892 | 4.0 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.893 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q160884 | Keetmanshoop | Namibia | City | 4.886 | 3.2 / 6.5 | 2 / 2 |  |  | 0 | - |
| wd:Q170693 | Keflavík | Iceland | City | 4.886 | 3.6 / 6.2 | 2 / 2 |  |  | 1 | - |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q1744024 | Slovak National Gallery | Slovakia | Museum | 4.889 | 4.2 / 5.6 | 2 / 2 |  |  | 0 | - |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.887 | 2.4 / 6.4 | 2 / 3 |  |  | 1 | - |
| wd:Q21283530 | Chelmos-Vouraikos National Park | Greece | National park | 4.886 | 3.6 / 6.2 | 2 / 2 |  |  | 0 | - |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q28465241 | Laje de Santos Marine State Park | Brazil | State or regional park | 4.891 | 3.7 / 6.1 | 2 / 2 |  |  | 0 | - |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.886 | 3.2 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q3364596 | Serras de Aire e Candeeiros Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 0 | - |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q3646784 | Cerro Cora National Park | Paraguay | National park | 4.886 | 3.3 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q3672499 | Tribune Bay Provincial Park | Canada | State or regional park | 4.891 | 4.0 / 5.8 | 2 / 2 |  |  | 0 | - |
| wd:Q38437 | Vettisfossen | Norway | Waterfall | 4.886 | 3.6 / 6.2 | 2 / 2 |  |  | 0 | - |
| wd:Q387818 | Świętokrzyski National Park | Poland | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q5842992 | International Douro Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q586673 | Madang | Papua New Guinea | City | 4.892 | 4.0 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.886 | 3.5 / 6.3 | 2 / 2 |  |  | 1 | - |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.893 | 4.3 / 5.8 | 3 / 2 |  |  | 1 | - |
| wd:Q776956 | Lake Pamvotida | Greece | Lake | 4.886 | 3.6 / 6.2 | 2 / 2 |  |  | 0 | - |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.878 | 1.8 / 6.7 | 2 / 3 |  |  | 0 | - |
| wd:Q1021638 | Port Mathurin | Mauritius | City | 4.875 | 3.2 / 6.5 | 2 / 2 |  |  | 0 | - |
| wd:Q1165291 | Tomaree National Park | Australia | National park | 4.884 | 3.8 / 6.0 | 2 / 2 |  |  | 1 | - |
| wd:Q15905964 | Northern Sierra Madre Natural Park | Philippines | State or regional park | 4.882 | 3.8 / 6.0 | 2 / 2 |  |  | 0 | - |
| wd:Q1708121 | Gokak Falls | India | Waterfall | 4.882 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |
| wd:Q1761007 | Songkhla Lake | Thailand | Lake | 4.875 | 3.5 / 6.3 | 2 / 2 |  |  | 0 | - |

## Preset `strict-6000`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.0, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 6000, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.69
- Featured total: **6019** (by score 6003, added by minimum guarantees 0, forced in by overrides 16, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 6000, real count by score 6003 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.72 | 27 | 5927 | yes |
| 5.71 | 30 | 5957 | yes |
| 5.7 | 17 | 5974 | yes |
| 5.69 | 29 | 6003 | yes |
| 5.68 | 18 | 6021 | no |
| 5.67 | 19 | 6040 | no |
| 5.66 | 18 | 6058 | no |


- Information only: UNESCO places 1100, left out by this preset 189; named-art places 50, left out by score alone (before overrides) 16, left out finally 0
- Overlap with old feat (information only): old 8579; both 4070; only new 1949; only old 4509

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 536 / 4777 | 11% |
| Canada | 195 / 1684 | 12% |
| Australia | 147 / 1158 | 13% |
| People's Republic of China | 188 / 584 | 32% |
| Italy | 212 / 515 | 41% |
| France | 277 / 501 | 55% |
| Spain | 194 / 433 | 45% |
| Russia | 126 / 418 | 30% |
| United Kingdom | 178 / 377 | 47% |
| India | 174 / 372 | 47% |
| Brazil | 115 / 362 | 32% |
| Germany | 168 / 349 | 48% |
| Japan | 134 / 323 | 41% |
| Turkey | 93 / 281 | 33% |
| Thailand | 60 / 262 | 23% |
| Slovenia | 32 / 240 | 13% |
| Mexico | 98 / 187 | 52% |
| Greece | 99 / 173 | 57% |
| Ukraine | 50 / 171 | 29% |
| Indonesia | 46 / 165 | 28% |
| Norway | 60 / 163 | 37% |
| Philippines | 30 / 150 | 20% |
| Sweden | 33 / 146 | 23% |
| Iran | 58 / 138 | 42% |
| Israel | 44 / 134 | 33% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 2 / 23 | 9% |
| Maldives | 2 / 22 | 9% |
| United States | 536 / 4777 | 11% |
| North Macedonia | 11 / 98 | 11% |
| Canada | 195 / 1684 | 12% |
| Algeria | 10 / 83 | 12% |
| Australia | 147 / 1158 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Slovenia | 32 / 240 | 13% |
| Moldova | 6 / 44 | 14% |
| Paraguay | 4 / 29 | 14% |
| Chad | 5 / 34 | 15% |
| Angola | 6 / 37 | 16% |
| Latvia | 16 / 96 | 17% |
| Azerbaijan | 19 / 108 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Democratic Republic of the Congo | 16 / 88 | 18% |
| Philippines | 30 / 150 | 20% |
| South Sudan | 4 / 20 | 20% |
| Lithuania | 22 / 109 | 20% |
| Libya | 7 / 33 | 21% |
| Afghanistan | 10 / 45 | 22% |
| Sweden | 33 / 146 | 23% |
| Thailand | 60 / 262 | 23% |
| Mauritania | 5 / 21 | 24% |

Country with zero featured (check manually, nothing is raised automatically): 2: Anguilla, Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 303 / 5988 | 5% |
| City | 699 / 3769 | 19% |
| National park | 1055 / 3333 | 32% |
| Nature reserve | 237 / 1165 | 20% |
| Landmark | 638 / 1106 | 58% |
| Historic site | 657 / 853 | 77% |
| Museum | 435 / 729 | 60% |
| Lake | 220 / 539 | 41% |
| Waterfall | 157 / 421 | 37% |
| Sacred place | 365 / 405 | 90% |
| Beach | 106 / 289 | 37% |
| Ski resort | 118 / 244 | 48% |
| Airport | 75 / 243 | 31% |
| Mountain | 196 / 238 | 82% |
| Zoo or garden | 123 / 237 | 52% |
| Capital | 199 / 206 | 97% |
| Castle | 172 / 185 | 93% |
| Marine protected area | 42 / 176 | 24% |
| Cave | 94 / 169 | 56% |
| Entertainment park | 99 / 156 | 63% |
| Dive site | 12 / 100 | 12% |
| Lighthouse | 17 / 56 | 30% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 4357 / 9815 | 44% |
| regional | 303 / 5988 | 5% |
| national | 1040 / 3306 | 31% |
| protected | 319 / 1498 | 21% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q743584 | Wichita Mountains Wildlife Refuge | United States | Nature reserve | 5.68 | 4.6 / 6.8 | 1.00 | 1 |
| wd:Q12757025 | Nature Park "Šargan– Mokra Gora" | Serbia | State or regional park | 5.68 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q549295 | Rāzna National Park | Latvia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q38177 | Dhuandhar Falls | India | Waterfall | 5.68 | 4.5 / 6.4 | 0.80 | 0 |
| wd:Q12335729 | National Park Skjoldungernes Land | Denmark | National park | 5.68 | 2.9 / 5.7 | 0.30 | 1 |
| wd:Q695880 | Kellerwald-Edersee National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q702528 | Hainich National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q1509547 | Lake George | Uganda | Lake | 5.68 | 4.5 / 6.4 | 0.80 | 0 |
| wd:Q142874 | Yugyd Va National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q18408135 | Land of the Leopard National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q4915544 | Bir Hima Rock Petroglyphs and Inscriptions | Saudi Arabia | Historic site | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q7162965 | Peninsula State Park | United States | State or regional park | 5.68 | 5.5 / 5.8 | 1.00 | 1 |
| wd:Q37426 | Valaste Waterfall | Estonia | Waterfall | 5.68 | 4.5 / 6.9 | 0.60 | 0 |
| wd:Q4420168 | Synevyr National Nature Park | Ukraine | National park | 5.68 | 5.2 / 6.2 | 1.00 | 1 |
| wd:Q5994097 | Troy Museum | Turkey | Museum | 5.68 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q897623 | Fertő-Hanság National Park | Hungary | National park | 5.68 | 5.2 / 6.2 | 0.60 | 1 |
| wd:Q912192 | Hôtel Matignon | France | Landmark | 5.68 | 5.3 / 6.1 | 1.00 | 1 |
| wd:Q918349 | Lough Derg | Ireland | Lake | 5.68 | 5.2 / 6.2 | 0.60 | 1 |
| wd:Q2634943 | Sukhumi botanical garden | Georgia | Zoo or garden | 5.67 | 3.9 / 6.8 | 0.80 | 0 |
| wd:Q385655 | Walls of Jerusalem National Park | Australia | National park | 5.67 | 5.7 / 5.6 | 1.00 | 1 |
| wd:Q6612760 | Mariana Trench Marine National Monument | United States | Marine protected area | 5.67 | 4.5 / 6.9 | 1.00 | 1 |
| wd:Q7703142 | Terra Ronca State Park | Brazil | State or regional park | 5.67 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q843241 | Antalya Museum | Turkey | Museum | 5.67 | 4.5 / 6.9 | 1.00 | 0 |
| wd:Q144983 | Banská Bystrica | Slovakia | City | 5.67 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q145002 | Trenčín | Slovakia | City | 5.67 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q26397 | Nitra | Slovakia | City | 5.67 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q593464 | Djurs Sommerland | Denmark | Entertainment park | 5.67 | 4.7 / 6.7 | 1.00 | 1 |
| wd:Q1134517 | Ba Vi National Park | Vietnam | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q1321012 | Shatsk National Natural Park | Ukraine | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q1749057 | Tam Dao National Park | Vietnam | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q4411701 | National Nature Park Holy Mountains | Ukraine | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q51678 | Pago Pago | United States | City | 5.67 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q170287 | Subotica | Serbia | City | 5.67 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q20808678 | Kazungula Bridge | Botswana | Landmark | 5.67 | 4.5 / 6.8 | 1.00 | 1 |
| wd:Q1139153 | Three-Country Cairn | Finland | Landmark | 5.67 | 3.8 / 6.8 | 0.80 | 0 |
| wd:Q37774 | Great Falls | United States | Waterfall | 5.67 | 4.2 / 6.6 | 0.80 | 0 |
| wd:Q7127675 | Palić Lake | Serbia | Lake | 5.67 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q1144576 | Little Hagia Sophia | Turkey | Sacred place | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q125050 | Manhattan Bridge | United States | Landmark | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q466786 | Newark Liberty International Airport | United States | Airport | 5.66 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q740804 | Maaloula | Syria | Historic site | 5.66 | 4.6 / 6.7 | 1.00 | 0 |
| wd:Q756189 | Fatih Istanbul Mosque | Turkey | Sacred place | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q894579 | Boston Public Garden | United States | Zoo or garden | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q964035 | Computer History Museum | United States | Museum | 5.66 | 4.9 / 6.4 | 1.00 | 0 |
| wd:Q168372 | Cheile Nerei-Beușnița National Park | Romania | National park | 5.66 | 3.9 / 6.7 | 0.80 | 1 |
| wd:Q2985193 | Singalila National Park | India | National park | 5.66 | 3.6 / 6.9 | 0.80 | 0 |
| wd:Q186853 | Gasherbrum II | People's Republic of China | Mountain | 5.66 | 4.8 / 6.5 | 1.00 | 1 |
| wd:Q661235 | Lagoa dos Patos | Brazil | Lake | 5.66 | 4.8 / 6.5 | 1.00 | 0 |
| wd:Q6912732 | Morne Diablotin National Park | Dominica | National park | 5.66 | 4.9 / 6.4 | 0.60 | 1 |
| wd:Q1759349 | Alberto de Agostini National Park | Chile | National park | 5.66 | 5.2 / 6.4 | 0.80 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.57 | 3.3 / 3.8 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 4.05 | 3.5 / 5.0 | 0.80 | 1 |
| wd:Q31683747 | Mount Sunday | New Zealand | Landmark | 4.42 | 4.4 / - | 0.50 | 1 |
| wd:Q18013 | Sacramento | United States | City | 4.49 | 3.6 / 5.9 | 0.80 | 1 |
| wd:Q615337 | Mount Mitchell | United States | Mountain | 4.52 | 3.7 / 5.9 | 0.80 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.64 | 4.1 / 5.2 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.77 | 4.3 / 5.2 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.77 | 4.3 / 5.2 | 1.00 | 1 |
| wd:Q16682903 | Oleshky Sands National Nature Park | Ukraine | National park | 4.83 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q156711 | Uzhhorod | Ukraine | City | 4.95 | 4.4 / 5.9 | 0.80 | 1 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 5.04 | 4.9 / 5.2 | 1.00 | 1 |
| wd:Q8703 | London Gatwick Airport | United Kingdom | Airport | 5.06 | 5.0 / 5.2 | 1.00 | 1 |
| wd:Q319654 | LaGuardia Airport | United States | Airport | 5.09 | 5.0 / 5.2 | 1.00 | 1 |
| wd:Q289972 | Geneva International Airport | Switzerland | Airport | 5.35 | 5.3 / 5.3 | 1.00 | 1 |
| wd:Q912916 | Phoenix Sky Harbor International Airport | United States | Airport | 5.36 | 4.3 / 6.4 | 1.00 | 1 |
| wd:Q2305375 | Bell Rock Lighthouse | United Kingdom | Lighthouse | 5.49 | 4.6 / 6.4 | 1.00 | 1 |
| wd:Q10345030 | Pedra da Boca State Park | Brazil | State or regional park | 5.69 | 2.9 / 5.7 | 0.30 | 0 |
| wd:Q5709006 | Hells Canyon Wilderness | United States | Nature reserve | 5.69 | 3.3 / 7.1 | 0.80 | 1 |
| wd:Q6981621 | Yedigöller National Park | Turkey | National park | 5.69 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q534206 | Saint-Gervais-les-Bains | France | Ski resort | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q935116 | Sandringham House | United Kingdom | Landmark | 5.69 | 4.5 / 6.9 | 1.00 | 1 |
| wd:Q739364 | Westminster Cathedral | United Kingdom | Sacred place | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q684594 | Porte Saint-Denis | France | Landmark | 5.69 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q581526 | Menai Suspension Bridge | United Kingdom | Landmark | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q44057 | Millennium Bridge | United Kingdom | Landmark | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q272380 | Lake Managua | Nicaragua | Lake | 5.69 | 4.8 / 6.6 | 1.00 | 0 |
| wd:Q225896 | Silbury Hill | United Kingdom | Landmark | 5.69 | 5.2 / 6.2 | 1.00 | 0 |
| wd:Q220083 | Beijing Zoo | People's Republic of China | Zoo or garden | 5.69 | 4.9 / 6.5 | 1.00 | 0 |
| wd:Q2119741 | Palace of Peace and Reconciliation | Kazakhstan | Landmark | 5.69 | 4.8 / 6.6 | 1.00 | 1 |
| wd:Q2060860 | Sir John Soane's Museum | United Kingdom | Museum | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q173596 | Vänern | Sweden | Lake | 5.69 | 4.6 / 6.8 | 1.00 | 0 |
| wd:Q117923 | Lake Chūzenji | Japan | Lake | 5.69 | 4.6 / 6.8 | 1.00 | 0 |
| wd:Q1043983 | Carnegie Museum of Natural History | United States | Museum | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q102217 | Vitebsk | Belarus | City | 5.69 | 4.5 / 6.9 | 1.00 | 0 |
| wd:Q6343582 | Kaas Plateau | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q3530830 | Nilgiri Biosphere Reserve | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q2930683 | Suối Tiên Theme Park | Vietnam | Entertainment park | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q1207543 | Indian Wild Ass Sanctuary | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q808934 | Barrington Tops National Park | Australia | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q1060962 | Lake Chamo | Ethiopia | Lake | 5.69 | 4.4 / 6.5 | 0.80 | 0 |
| wd:Q184184 | Nouadhibou | Mauritania | City | 5.69 | 4.2 / 6.6 | 0.80 | 0 |
| wd:Q14704332 | Johnson's Shut-Ins State Park | United States | State or regional park | 5.69 | 5.9 / 5.5 | 1.00 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.69 | 2.9 / 7.4 | 0.80 | 1 |
| wd:Q16579288 | Baie Ternay Marine National Park | Seychelles | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q163255 | Botanic Garden and Botanical Museum Berlin | Germany | Zoo or garden | 5.69 | 5.9 / 5.4 | 0.80 | 0 |
| wd:Q591878 | Northern Velebit National Park | Croatia | National park | 5.70 | 4.4 / 7.0 | 1.00 | 1 |
| wd:Q5471946 | Fort Ross State Historic Park | United States | State or regional park | 5.70 | 5.5 / 5.9 | 1.00 | 1 |
| wd:Q110218 | Mwanza | Tanzania | City | 5.70 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q6923450 | Mount San Jacinto State Park | United States | State or regional park | 5.70 | 4.1 / 6.7 | 0.80 | 0 |
| wd:Q5047540 | Korean Central History Museum | North Korea | Museum | 5.70 | 4.2 / 6.6 | 0.80 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.24 | 6.5 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.53 | 7.5 / 1.2 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.45 | 2.7 / 8.4 | 0.50 | 1 |
| wd:Q16665897 | Metropolis of Lyon | France | City | 5.87 | 3.0 / 8.7 | 1.00 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 7.87 | 2.3 / 7.9 | 0.50 | 1 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.55 | 6.5 / 1.2 | 0.30 | 0 |
| wd:Q26087 | Tromsø Municipality | Norway | City | 7.41 | 4.1 / 9.4 | 0.80 | 0 |
| wd:Q256933 | Mesa Verde Wilderness | United States | Nature reserve | 7.17 | 1.9 / 7.2 | 0.50 | 1 |
| wd:Q3326033 | Mount Rainier Wilderness | United States | Nature reserve | 6.66 | 3.4 / 8.6 | 0.80 | 1 |
| wd:Q4883649 | Belle Isle State Park | United States | State or regional park | 6.40 | 1.2 / 6.4 | 0.50 | 0 |
| wd:Q557383 | Deir al-Balah | Palestine | City | 5.85 | 2.7 / 7.8 | 0.80 | 1 |
| wd:Q5683178 | Havasu Wilderness | United States | Nature reserve | 7.27 | 2.2 / 7.3 | 0.50 | 0 |
| wd:Q4806958 | Asilomar State Marine Reserve | United States | State or regional park | 4.32 | 1.2 / 6.2 | 0.80 | 0 |
| wd:Q24024872 | Alcazaba y Murallas del Cerro de San Cristóbal | Spain | Landmark | 7.06 | 2.1 / 7.1 | 0.50 | 1 |
| wd:Q278512 | Cerrado | Brazil | Nature reserve | 8.17 | 3.3 / 8.2 | 0.50 | 1 |
| wd:Q134721311 | Cambodian Memorial Sites: From centres of repression to places of peace and reflection | Cambodia | Landmark | 8.79 | 3.9 / 8.8 | 0.50 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.37 | 3.0 / 7.8 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.37 | 3.0 / 7.8 | 1.00 | 1 |
| wd:Q3457508 | French Southern and Antarctic Lands nature reserve | France | Nature reserve | 6.58 | 3.6 / 8.4 | 0.80 | 1 |
| wd:Q114299816 | Sierra de la Macarena National Nature Park | Colombia | National park | 8.13 | 3.4 / 8.1 | 0.50 | 1 |
| wd:Q5284765 | Dix National Forest | United States | Nature reserve | 6.20 | 1.5 / 6.2 | 0.50 | 0 |
| wd:Q6363198 | Kaniksu National Forest | United States | Nature reserve | 6.20 | 1.5 / 6.2 | 0.50 | 1 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.61 | 1.9 / 6.6 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.97 | 2.6 / 7.3 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.38 | 2.5 / 7.1 | 0.80 | 0 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 6.47 | 3.6 / 8.2 | 0.80 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.06 | 2.5 / 7.1 | 0.50 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.46 | 3.2 / 7.8 | 1.00 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.78 | 3.2 / 7.8 | 0.30 | 1 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.72 | 4.6 / 0.0 | 0.80 | 0 |
| wd:Q4966630 | Bridger National Forest | United States | Nature reserve | 6.20 | 1.6 / 6.2 | 0.50 | 1 |
| wd:Q695774 | Georgetown | United Kingdom | City | 6.40 | 1.8 / 6.4 | 0.50 | 0 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.77 | 5.8 / 1.2 | 0.30 | 1 |
| wd:Q543593 | SMS Dresden | United Kingdom | Dive site | 4.61 | 2.3 / 6.9 | 1.00 | 0 |
| wd:Q38339 | Seven Sisters Waterfall | Norway | Waterfall | 7.12 | 4.8 / 9.4 | 1.00 | 0 |
| wd:Q1969954 | Natural Bridge State Park | United States | State or regional park | 4.54 | 1.7 / 6.2 | 0.80 | 0 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 6.30 | 3.5 / 8.0 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 5.71 | 1.2 / 5.7 | 0.30 | 0 |
| wd:Q2468771 | Saint Catherine Area | Egypt | Sacred place | 7.64 | 4.8 / 9.3 | 0.80 | 1 |
| wd:Q5149727 | Columbia Hills | United States | State or regional park | 6.20 | 1.7 / 6.2 | 0.50 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.69 | 2.9 / 7.4 | 0.80 | 1 |
| wd:Q3575594 | Zion Wilderness | United States | Nature reserve | 7.34 | 4.5 / 9.0 | 0.80 | 1 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 6.15 | 1.7 / 6.1 | 0.50 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.74 | 2.0 / 6.4 | 0.80 | 0 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 6.14 | 3.4 / 7.8 | 0.80 | 0 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 6.14 | 3.4 / 7.8 | 0.80 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.20 | 2.8 / 7.2 | 0.50 | 1 |
| wd:Q3572639 | Yosemite Wilderness | United States | Nature reserve | 7.71 | 5.0 / 9.3 | 0.80 | 1 |
| wd:Q8011223 | Tolmin | Slovenia | City | 5.49 | 2.8 / 7.1 | 0.80 | 0 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 5.71 | 1.4 / 5.7 | 0.30 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.30 | 5.3 / 1.2 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.10 | 4.1 / 1.2 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.97 | 4.0 / 1.2 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.95 | 4.0 / 1.2 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.82 | 3.8 / 1.2 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.80 | 3.8 / 1.2 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 3.77 | 3.8 / 1.2 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 3.77 | 3.8 / 1.2 | 0.10 | 1 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 3.77 | 3.8 / 1.2 | 0.10 | 0 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 3.77 | 3.8 / 1.2 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 3.67 | 3.7 / 1.2 | 0.10 | 1 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 3.67 | 3.7 / 1.2 | 0.10 | 0 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 3.67 | 3.7 / 1.2 | 0.10 | 1 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 3.60 | 3.6 / 1.2 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 3.58 | 3.6 / 1.2 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 3.55 | 3.5 / 1.2 | 0.10 | 1 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 3.53 | 3.5 / 1.2 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 3.50 | 3.5 / 1.2 | 0.10 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 3.47 | 3.5 / 1.2 | 0.10 | 0 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 3.45 | 3.5 / 1.2 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 3.45 | 3.5 / 1.2 | 0.10 | 1 |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | Marine protected area | 3.45 | 4.7 / 2.2 | 0.20 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 3.40 | 3.4 / 1.2 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.40 | 3.4 / 1.2 | 0.10 | 1 |
| wd:Q884758 | Upper Bavarian Forest Nature Park | Germany | State or regional park | 3.40 | 3.4 / 1.2 | 0.10 | 0 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 3.38 | 3.4 / 1.2 | 0.10 | 0 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.38 | 3.4 / 1.2 | 0.10 | 1 |
| wd:Q21539804 | Kay Rala Xanana Gusmão National Park | Timor-Leste | National park | 3.35 | 3.3 / 1.2 | 0.10 | 1 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 3.31 | 3.3 / 1.2 | 0.10 | 0 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.30 | 3.3 / 1.2 | 0.10 | 1 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.84 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.71 | 9.7 / 9.7 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.70 | 9.6 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.62 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.59 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.57 | 9.1 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.57 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.53 | 9.5 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.51 | 9.3 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.50 | 9.2 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.38 | 9.2 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.36 | 8.7 / 10.0 | 1.00 | 0 |
| wd:Q116170766 | Madrid city | Spain | City | 9.36 | 8.7 / 9.7 | 0.80 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.32 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.31 | 8.9 / 9.7 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.30 | 9.3 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.29 | 9.1 / 9.4 | 1.00 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.22 | 9.2 / - | 0.50 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.22 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.20 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.10 | 8.8 / 9.4 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.06 | 8.7 / 9.4 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.05 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 8.96 | 8.8 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 8.93 | 8.4 / 9.4 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 8.91 | 8.4 / 9.4 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.88 | 8.6 / 9.2 | 1.00 | 0 |
| wd:Q183562 | Umayyad Mosque | Syria | Sacred place | 8.88 | 8.6 / 9.2 | 1.00 | 0 |
| wd:Q390275 | Bran Castle | Romania | Castle | 8.88 | 8.3 / 9.4 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.87 | 8.5 / 9.3 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q743584 | Wichita Mountains Wildlife Refuge | United States | Nature reserve | 5.68 | 4.6 / 6.8 | 1.00 | 1 |
| wd:Q549295 | Rāzna National Park | Latvia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q12335729 | National Park Skjoldungernes Land | Denmark | National park | 5.68 | 2.9 / 5.7 | 0.30 | 1 |
| wd:Q695880 | Kellerwald-Edersee National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q702528 | Hainich National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q142874 | Yugyd Va National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q18408135 | Land of the Leopard National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q4915544 | Bir Hima Rock Petroglyphs and Inscriptions | Saudi Arabia | Historic site | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q7162965 | Peninsula State Park | United States | State or regional park | 5.68 | 5.5 / 5.8 | 1.00 | 1 |
| wd:Q4420168 | Synevyr National Nature Park | Ukraine | National park | 5.68 | 5.2 / 6.2 | 1.00 | 1 |
| wd:Q897623 | Fertő-Hanság National Park | Hungary | National park | 5.68 | 5.2 / 6.2 | 0.60 | 1 |
| wd:Q912192 | Hôtel Matignon | France | Landmark | 5.68 | 5.3 / 6.1 | 1.00 | 1 |
| wd:Q918349 | Lough Derg | Ireland | Lake | 5.68 | 5.2 / 6.2 | 0.60 | 1 |
| wd:Q385655 | Walls of Jerusalem National Park | Australia | National park | 5.67 | 5.7 / 5.6 | 1.00 | 1 |
| wd:Q6612760 | Mariana Trench Marine National Monument | United States | Marine protected area | 5.67 | 4.5 / 6.9 | 1.00 | 1 |
| wd:Q593464 | Djurs Sommerland | Denmark | Entertainment park | 5.67 | 4.7 / 6.7 | 1.00 | 1 |
| wd:Q1134517 | Ba Vi National Park | Vietnam | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q1321012 | Shatsk National Natural Park | Ukraine | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q1749057 | Tam Dao National Park | Vietnam | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q4411701 | National Nature Park Holy Mountains | Ukraine | National park | 5.67 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q51678 | Pago Pago | United States | City | 5.67 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q170287 | Subotica | Serbia | City | 5.67 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q20808678 | Kazungula Bridge | Botswana | Landmark | 5.67 | 4.5 / 6.8 | 1.00 | 1 |
| wd:Q1144576 | Little Hagia Sophia | Turkey | Sacred place | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q125050 | Manhattan Bridge | United States | Landmark | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q466786 | Newark Liberty International Airport | United States | Airport | 5.66 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q756189 | Fatih Istanbul Mosque | Turkey | Sacred place | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q894579 | Boston Public Garden | United States | Zoo or garden | 5.66 | 4.9 / 6.4 | 1.00 | 1 |
| wd:Q168372 | Cheile Nerei-Beușnița National Park | Romania | National park | 5.66 | 3.9 / 6.7 | 0.80 | 1 |
| wd:Q186853 | Gasherbrum II | People's Republic of China | Mountain | 5.66 | 4.8 / 6.5 | 1.00 | 1 |

## Preset `balanced-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": 4.9}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.9
- Featured total: **7671** (by score 7656, added by minimum guarantees 0, forced in by overrides 15, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 7500, real count by score 7656 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.93 | 27 | 7596 | yes |
| 4.92 | 19 | 7615 | yes |
| 4.91 | 21 | 7636 | yes |
| 4.9 | 20 | 7656 | yes |
| 4.89 | 34 | 7690 | no |
| 4.88 | 19 | 7709 | no |
| 4.87 | 15 | 7724 | no |


- Information only: UNESCO places 1100, left out by this preset 136; named-art places 50, left out by score alone (before overrides) 15, left out finally 0
- Overlap with old feat (information only): old 8579; both 4904; only new 2767; only old 3675

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 802 / 4777 | 17% |
| Canada | 264 / 1684 | 16% |
| Australia | 222 / 1158 | 19% |
| People's Republic of China | 240 / 584 | 41% |
| Italy | 267 / 515 | 52% |
| France | 313 / 501 | 62% |
| Spain | 215 / 433 | 50% |
| Russia | 167 / 418 | 40% |
| United Kingdom | 228 / 377 | 60% |
| India | 215 / 372 | 58% |
| Brazil | 155 / 362 | 43% |
| Germany | 198 / 349 | 57% |
| Japan | 165 / 323 | 51% |
| Turkey | 131 / 281 | 47% |
| Thailand | 74 / 262 | 28% |
| Slovenia | 38 / 240 | 16% |
| Mexico | 112 / 187 | 60% |
| Greece | 118 / 173 | 68% |
| Ukraine | 73 / 171 | 43% |
| Indonesia | 65 / 165 | 39% |
| Norway | 75 / 163 | 46% |
| Philippines | 45 / 150 | 30% |
| Sweden | 53 / 146 | 36% |
| Iran | 67 / 138 | 49% |
| Israel | 57 / 134 | 43% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 264 / 1684 | 16% |
| Slovenia | 38 / 240 | 16% |
| United States | 802 / 4777 | 17% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| North Macedonia | 18 / 98 | 18% |
| Australia | 222 / 1158 | 19% |
| Moldova | 9 / 44 | 20% |
| Algeria | 17 / 83 | 20% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 88 | 22% |
| Lithuania | 24 / 109 | 22% |
| Azerbaijan | 26 / 108 | 24% |
| South Sudan | 5 / 20 | 25% |
| Afghanistan | 12 / 45 | 27% |
| Angola | 10 / 37 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 74 / 262 | 28% |
| Philippines | 45 / 150 | 30% |
| Peru | 35 / 110 | 32% |
| Dominican Republic | 15 / 47 | 32% |

Country with zero featured (check manually, nothing is raised automatically): 1: Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 562 / 5988 | 9% |
| City | 990 / 3769 | 26% |
| National park | 1416 / 3333 | 42% |
| Nature reserve | 350 / 1165 | 30% |
| Landmark | 742 / 1106 | 67% |
| Historic site | 708 / 853 | 83% |
| Museum | 537 / 729 | 74% |
| Lake | 289 / 539 | 54% |
| Waterfall | 218 / 421 | 52% |
| Sacred place | 379 / 405 | 94% |
| Beach | 147 / 289 | 51% |
| Ski resort | 138 / 244 | 57% |
| Airport | 103 / 243 | 42% |
| Mountain | 217 / 238 | 91% |
| Zoo or garden | 162 / 237 | 68% |
| Capital | 204 / 206 | 99% |
| Castle | 180 / 185 | 97% |
| Marine protected area | 62 / 176 | 35% |
| Cave | 112 / 169 | 66% |
| Entertainment park | 116 / 156 | 74% |
| Dive site | 16 / 100 | 16% |
| Lighthouse | 23 / 56 | 41% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5235 / 9815 | 53% |
| regional | 562 / 5988 | 9% |
| national | 1397 / 3306 | 42% |
| protected | 477 / 1498 | 32% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.89 | 4.3 / 5.8 | 0.80 | 1 |
| wd:Q15253271 | Metropolitan Natural Park | Panama | State or regional park | 4.89 | 4.0 / 6.5 | 0.80 | 0 |
| wd:Q586673 | Madang | Papua New Guinea | City | 4.89 | 4.0 / 6.5 | 0.80 | 0 |
| wd:Q3672499 | Tribune Bay Provincial Park | Canada | State or regional park | 4.89 | 4.0 / 5.8 | 0.60 | 0 |
| wd:Q10345055 | Itaúnas State Park | Brazil | State or regional park | 4.89 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q28465241 | Laje de Santos Marine State Park | Brazil | State or regional park | 4.89 | 3.7 / 6.1 | 0.60 | 0 |
| wd:Q1050185 | Les Escaldes | Andorra | City | 4.89 | 4.4 / 5.8 | 0.80 | 0 |
| wd:Q1744024 | Slovak National Gallery | Slovakia | Museum | 4.89 | 4.2 / 5.6 | 0.60 | 0 |
| wd:Q12061368 | Longhorn Cavern State Park | United States | State or regional park | 4.89 | 2.9 / 6.1 | 0.80 | 0 |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.89 | 2.4 / 6.4 | 0.80 | 1 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q160884 | Keetmanshoop | Namibia | City | 4.89 | 3.2 / 6.5 | 0.60 | 0 |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3364596 | Serras de Aire e Candeeiros Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 0 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3646784 | Cerro Cora National Park | Paraguay | National park | 4.89 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q387818 | Świętokrzyski National Park | Poland | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5842992 | International Douro Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.89 | 3.5 / 6.3 | 0.60 | 1 |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q12808845 | Lake Beyşehir National Park | Turkey | National park | 4.89 | 3.6 / 5.6 | 0.80 | 1 |
| wd:Q1355749 | Gorham's Cave | United Kingdom | Cave | 4.89 | 3.6 / 5.6 | 0.80 | 0 |
| wd:Q170693 | Keflavík | Iceland | City | 4.89 | 3.6 / 6.2 | 0.60 | 1 |
| wd:Q21283530 | Chelmos-Vouraikos National Park | Greece | National park | 4.89 | 3.6 / 6.2 | 0.60 | 0 |
| wd:Q38437 | Vettisfossen | Norway | Waterfall | 4.89 | 3.6 / 6.2 | 0.60 | 0 |
| wd:Q776956 | Lake Pamvotida | Greece | Lake | 4.89 | 3.6 / 6.2 | 0.60 | 0 |
| wd:Q5146971 | Collegiate Peaks Wilderness | United States | Nature reserve | 4.88 | 2.7 / 6.2 | 0.80 | 1 |
| wd:Q1165291 | Tomaree National Park | Australia | National park | 4.88 | 3.8 / 6.0 | 0.60 | 1 |
| wd:Q206161 | Mount Herzl | Israel | Mountain | 4.88 | 3.9 / 6.5 | 0.80 | 0 |
| wd:Q15905964 | Northern Sierra Madre Natural Park | Philippines | State or regional park | 4.88 | 3.8 / 6.0 | 0.60 | 0 |
| wd:Q1708121 | Gokak Falls | India | Waterfall | 4.88 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q3694612 | Hundru Falls | India | Waterfall | 4.88 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q271733 | Moshi | Tanzania | City | 4.88 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q5462165 | Flower Garden Banks National Marine Sanctuary | United States | Marine protected area | 4.88 | 4.0 / 6.3 | 0.80 | 0 |
| wd:Q790938 | Aviemore | United Kingdom | Ski resort | 4.88 | 4.0 / 6.3 | 0.80 | 0 |
| wd:Q520675 | Erlebnispark Tripsdrill | Germany | Entertainment park | 4.88 | 4.3 / 5.8 | 0.80 | 0 |
| wd:Q571557 | Hansa Park | Germany | Entertainment park | 4.88 | 4.3 / 5.8 | 0.80 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.88 | 1.8 / 6.7 | 0.80 | 0 |
| wd:Q911885 | Taba Heights | Egypt | Beach | 4.88 | 3.3 / 5.8 | 0.80 | 0 |
| wd:Q3410394 | Pu'uka'oku Falls | United States | Waterfall | 4.88 | 3.0 / 4.9 | 0.30 | 0 |
| wd:Q1021638 | Port Mathurin | Mauritius | City | 4.88 | 3.2 / 6.5 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.68 | 3.2 / 4.5 | 0.80 | 1 |
| wd:Q31683747 | Mount Sunday | New Zealand | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 3.7 / 4.7 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 3.9 / 4.7 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 3.9 / 4.7 | 1.00 | 1 |
| wd:Q18013 | Sacramento | United States | City | 4.43 | 3.3 / 6.3 | 0.80 | 1 |
| wd:Q615337 | Mount Mitchell | United States | Mountain | 4.45 | 3.4 / 6.3 | 0.80 | 1 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 4.58 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q8703 | London Gatwick Airport | United Kingdom | Airport | 4.60 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q319654 | LaGuardia Airport | United States | Airport | 4.63 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q156711 | Uzhhorod | Ukraine | City | 4.84 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q16682903 | Oleshky Sands National Nature Park | Ukraine | National park | 4.84 | 3.4 / 6.3 | 0.60 | 1 |
| wd:Q289972 | Geneva International Airport | Switzerland | Airport | 4.86 | 4.9 / 4.9 | 1.00 | 1 |
| wd:Q912916 | Phoenix Sky Harbor International Airport | United States | Airport | 4.87 | 3.9 / 5.8 | 1.00 | 1 |
| wd:Q5579923 | Golden Trout Wilderness | United States | Nature reserve | 4.90 | 2.0 / 4.9 | 0.30 | 1 |
| wd:Q936482 | Murray - Sunset National Park | Australia | National park | 4.90 | 3.4 / 6.4 | 0.60 | 1 |
| wd:Q243293 | Sekondi-Takoradi | Ghana | City | 4.90 | 3.6 / 6.2 | 0.60 | 0 |
| wd:Q7259254 | Pulau Tiga National Park | Malaysia | National park | 4.90 | 3.9 / 6.5 | 0.80 | 1 |
| wd:Q7057261 | North West Highlands Geopark | United Kingdom | State or regional park | 4.90 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q680501 | Berlin–Ichthyosaur State Park | United States | State or regional park | 4.90 | 3.5 / 6.3 | 0.60 | 1 |
| wd:Q6106259 | Illa de Tabarca | Spain | Marine protected area | 4.90 | 3.9 / 5.9 | 0.60 | 0 |
| wd:Q262958 | Bash Bish Falls State Park | United States | State or regional park | 4.90 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q17339437 | Wereldmuseum Leiden | Kingdom of the Netherlands | Museum | 4.90 | 3.9 / 6.5 | 0.80 | 0 |
| wd:Q157034 | Kruševo | North Macedonia | City | 4.90 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q15122 | Weisshorn | Switzerland | Mountain | 4.90 | 4.7 / 5.1 | 1.00 | 1 |
| wd:Q132272 | Kish | Iraq | Historic site | 4.90 | 3.9 / 6.5 | 0.80 | 1 |
| wd:Q1131589 | Wereldmuseum Amsterdam | Kingdom of the Netherlands | Museum | 4.90 | 3.9 / 6.5 | 0.80 | 0 |
| wd:Q1011711 | Phōnsavan | Laos | City | 4.90 | 3.2 / 6.5 | 0.60 | 0 |
| wd:Q582128 | Gyachung Kang | People's Republic of China | Mountain | 4.90 | 4.0 / 5.8 | 0.60 | 0 |
| wd:Q894653 | N.V. Tsitsin Main Botanical Garden | Russia | Zoo or garden | 4.90 | 4.0 / 5.8 | 0.60 | 0 |
| wd:Q2016654 | Avtovo | Russia | Landmark | 4.90 | 4.0 / 5.8 | 0.60 | 0 |
| wd:Q1990013 | Peter the Great Botanical Garden | Russia | Zoo or garden | 4.90 | 4.0 / 5.8 | 0.60 | 0 |
| wd:Q1475 | Quezon City | Philippines | City | 4.90 | 4.2 / 6.0 | 0.80 | 1 |
| wd:Q4953665 | Brackendale Eagles Provincial Park | Canada | State or regional park | 4.90 | 2.9 / 6.1 | 0.80 | 1 |
| wd:Q932964 | Yanchep National Park | Australia | National park | 4.91 | 3.5 / 5.7 | 0.80 | 1 |
| wd:Q7797070 | Thousand Springs State Park | United States | State or regional park | 4.91 | 3.0 / 6.1 | 0.80 | 0 |
| wd:Q397919 | Malam Jabba | Pakistan | Ski resort | 4.91 | 4.0 / 6.5 | 0.80 | 0 |
| wd:Q185458 | Quetta | Pakistan | City | 4.91 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q994312 | Tena | Ecuador | City | 4.91 | 2.6 / 6.3 | 0.80 | 1 |
| wd:Q2916397 | Beth Alpha synagogue | Israel | National park | 4.91 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q209270 | Appenzell | Switzerland | City | 4.91 | 3.9 / 5.9 | 1.00 | 1 |
| wd:Q1444264 | Loch Morar | United Kingdom | Lake | 4.91 | 4.1 / 6.3 | 0.80 | 0 |
| wd:Q1363409 | Loch Tay | United Kingdom | Lake | 4.91 | 4.1 / 6.3 | 0.80 | 0 |
| wd:Q1310646 | Loch Maree | United Kingdom | Lake | 4.91 | 4.1 / 6.3 | 0.80 | 0 |
| wd:Q5149849 | Columbia State Historic Park | United States | State or regional park | 4.91 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q476313 | Dykh-Tau | Russia | Mountain | 4.91 | 4.1 / 5.7 | 0.60 | 0 |
| wd:Q34921434 | Charles Towne Landing State Historic Site | United States | State or regional park | 4.91 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q3331373 | Phrumsengla National Park | Bhutan | National park | 4.91 | 3.0 / 6.8 | 0.60 | 1 |
| wd:Q1101379 | Ruacana Falls | Angola | Waterfall | 4.91 | 3.5 / 6.3 | 0.60 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.40 | 6.8 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.75 | 7.8 / 1.1 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.59 | 2.4 / 8.6 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.06 | 2.0 / 8.1 | 0.50 | 1 |
| wd:Q26087 | Tromsø Municipality | Norway | City | 7.31 | 3.7 / 9.5 | 0.80 | 0 |
| wd:Q256933 | Mesa Verde Wilderness | United States | Nature reserve | 7.42 | 1.7 / 7.4 | 0.50 | 1 |
| wd:Q3326033 | Mount Rainier Wilderness | United States | Nature reserve | 6.62 | 3.1 / 8.7 | 0.80 | 1 |
| wd:Q4883649 | Belle Isle State Park | United States | State or regional park | 6.73 | 1.1 / 6.7 | 0.50 | 0 |
| wd:Q557383 | Deir al-Balah | Palestine | City | 5.89 | 2.4 / 8.0 | 0.80 | 1 |
| wd:Q5683178 | Havasu Wilderness | United States | Nature reserve | 7.52 | 2.0 / 7.5 | 0.50 | 0 |
| wd:Q24024872 | Alcazaba y Murallas del Cerro de San Cristóbal | Spain | Landmark | 7.33 | 1.9 / 7.3 | 0.50 | 1 |
| wd:Q278512 | Cerrado | Brazil | Nature reserve | 8.34 | 3.0 / 8.3 | 0.50 | 1 |
| wd:Q134721311 | Cambodian Memorial Sites: From centres of repression to places of peace and reflection | Cambodia | Landmark | 8.90 | 3.6 / 8.9 | 0.50 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.33 | 2.7 / 8.0 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.33 | 2.7 / 8.0 | 1.00 | 1 |
| wd:Q3457508 | French Southern and Antarctic Lands nature reserve | France | Nature reserve | 6.55 | 3.3 / 8.5 | 0.80 | 1 |
| wd:Q16665897 | Metropolis of Lyon | France | City | 5.34 | 2.7 / 7.9 | 1.00 | 1 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.92 | 1.7 / 6.9 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.4 / 7.6 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.46 | 2.2 / 7.4 | 0.80 | 0 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 6.45 | 3.3 / 8.4 | 0.80 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.33 | 2.2 / 7.3 | 0.50 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.98 | 2.9 / 8.0 | 0.30 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.42 | 2.9 / 8.0 | 1.00 | 1 |
| wd:Q695774 | Georgetown | United Kingdom | City | 6.73 | 1.7 / 6.7 | 0.50 | 0 |
| wd:Q543593 | SMS Dresden | United Kingdom | Dive site | 4.65 | 2.1 / 7.2 | 1.00 | 0 |
| wd:Q1969954 | Natural Bridge State Park | United States | State or regional park | 4.70 | 1.5 / 6.6 | 0.80 | 0 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 6.30 | 3.2 / 8.2 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 6.10 | 1.1 / 6.1 | 0.30 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.74 | 2.6 / 7.6 | 0.80 | 1 |
| wd:Q3575594 | Zion Wilderness | United States | Nature reserve | 7.24 | 4.1 / 9.1 | 0.80 | 1 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 6.50 | 1.5 / 6.5 | 0.50 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.88 | 1.8 / 6.7 | 0.80 | 0 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 6.15 | 3.1 / 8.0 | 0.80 | 0 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 6.15 | 3.1 / 8.0 | 0.80 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.45 | 2.5 / 7.5 | 0.50 | 1 |
| wd:Q3572639 | Yosemite Wilderness | United States | Nature reserve | 7.58 | 4.5 / 9.4 | 0.80 | 1 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 5.95 | 6.0 / 1.1 | 0.30 | 0 |
| wd:Q8011223 | Tolmin | Slovenia | City | 5.56 | 2.5 / 7.4 | 0.80 | 0 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.20 | 4.2 / 9.0 | 0.80 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.0 / 3.2 | 0.80 | 1 |
| wd:Q10589778 | Mount Elgons national park | Kenya | National park | 8.23 | 3.5 / 8.2 | 0.50 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.03 | 3.0 / 7.8 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 6.83 | 2.1 / 6.8 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.15 | 2.2 / 6.9 | 0.80 | 0 |
| wd:Q203476 | Srivijayapuram | India | City | 5.32 | 2.4 / 7.1 | 0.80 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.73 | 3.7 / 1.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.61 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.59 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.48 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.45 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 3.43 | 3.4 / 1.1 | 0.10 | 0 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 3.34 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 3.34 | 3.3 / 1.1 | 0.10 | 0 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 3.34 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 3.27 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 3.25 | 3.2 / 1.1 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 3.23 | 3.2 / 1.1 | 0.10 | 1 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 3.20 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 3.18 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 3.16 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 3.14 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 3.14 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | Marine protected area | 3.14 | 4.3 / 2.0 | 0.20 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 3.09 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.09 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q884758 | Upper Bavarian Forest Nature Park | Germany | State or regional park | 3.09 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 3.07 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.07 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q21539804 | Kay Rala Xanana Gusmão National Park | Timor-Leste | National park | 3.05 | 3.0 / 1.1 | 0.10 | 1 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 3.00 | 3.0 / 1.1 | 0.10 | 0 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.00 | 3.0 / 1.1 | 0.10 | 1 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.85 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.72 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.66 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.57 | 9.6 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.55 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.54 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.43 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 8.8 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.1 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 9.0 / 9.7 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.36 | 9.4 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.35 | 9.2 / 9.5 | 1.00 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.30 | 9.3 / - | 0.50 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.15 | 8.8 / 9.5 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 9.0 / 9.2 | 1.00 | 0 |
| wd:Q116170766 | Madrid city | Spain | City | 9.08 | 7.9 / 9.8 | 0.80 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 9.01 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q183562 | Umayyad Mosque | Syria | Sacred place | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q390275 | Bran Castle | Romania | Castle | 8.98 | 8.5 / 9.5 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 8.6 / 9.3 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.89 | 4.3 / 5.8 | 0.80 | 1 |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.89 | 2.4 / 6.4 | 0.80 | 1 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3646784 | Cerro Cora National Park | Paraguay | National park | 4.89 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q387818 | Świętokrzyski National Park | Poland | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5842992 | International Douro Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.89 | 3.5 / 6.3 | 0.60 | 1 |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q12808845 | Lake Beyşehir National Park | Turkey | National park | 4.89 | 3.6 / 5.6 | 0.80 | 1 |
| wd:Q170693 | Keflavík | Iceland | City | 4.89 | 3.6 / 6.2 | 0.60 | 1 |
| wd:Q5146971 | Collegiate Peaks Wilderness | United States | Nature reserve | 4.88 | 2.7 / 6.2 | 0.80 | 1 |
| wd:Q1165291 | Tomaree National Park | Australia | National park | 4.88 | 3.8 / 6.0 | 0.60 | 1 |
| wd:Q271733 | Moshi | Tanzania | City | 4.88 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q498153 | Edinburgh of the Seven Seas | United Kingdom | City | 4.88 | 2.6 / 7.2 | 1.00 | 1 |
| wd:Q34205 | Cockburn Town | United Kingdom | City | 4.87 | 3.0 / 6.7 | 1.00 | 1 |
| wd:Q925217 | El Tuparro National Natural Park | Colombia | National park | 4.87 | 3.1 / 6.7 | 0.60 | 1 |
| wd:Q103377 | Alexandrov | Russia | Historic site | 4.87 | 3.9 / 5.8 | 0.60 | 1 |
| wd:Q535534 | Hohhot | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q58401 | Shijiazhuang | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q863593 | Santa Maria della Vittoria | Italy | Sacred place | 4.87 | 4.3 / 5.8 | 0.80 | 1 |

## Preset `calibrated-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.97
- Featured total: **7512** (by score 7498, added by minimum guarantees 0, forced in by overrides 14, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 7500, real count by score 7498 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.0 | 57 | 7419 | yes |
| 4.99 | 34 | 7453 | yes |
| 4.98 | 19 | 7472 | yes |
| 4.97 | 26 | 7498 | yes |
| 4.96 | 19 | 7517 | no |
| 4.95 | 25 | 7542 | no |
| 4.94 | 26 | 7568 | no |


- Information only: UNESCO places 1100, left out by this preset 137; named-art places 50, left out by score alone (before overrides) 14, left out finally 0
- Overlap with old feat (information only): old 8579; both 4836; only new 2676; only old 3743

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 740 / 4777 | 15% |
| Canada | 239 / 1684 | 14% |
| Australia | 206 / 1158 | 18% |
| People's Republic of China | 233 / 584 | 40% |
| Italy | 275 / 515 | 53% |
| France | 315 / 501 | 63% |
| Spain | 213 / 433 | 49% |
| Russia | 155 / 418 | 37% |
| United Kingdom | 238 / 377 | 63% |
| India | 213 / 372 | 57% |
| Brazil | 149 / 362 | 41% |
| Germany | 205 / 349 | 59% |
| Japan | 168 / 323 | 52% |
| Turkey | 127 / 281 | 45% |
| Thailand | 73 / 262 | 28% |
| Slovenia | 38 / 240 | 16% |
| Mexico | 113 / 187 | 60% |
| Greece | 118 / 173 | 68% |
| Ukraine | 72 / 171 | 42% |
| Indonesia | 65 / 165 | 39% |
| Norway | 73 / 163 | 45% |
| Philippines | 45 / 150 | 30% |
| Sweden | 52 / 146 | 36% |
| Iran | 69 / 138 | 50% |
| Israel | 57 / 134 | 43% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Maldives | 3 / 22 | 14% |
| Moldova | 6 / 44 | 14% |
| Canada | 239 / 1684 | 14% |
| United States | 740 / 4777 | 15% |
| Slovenia | 38 / 240 | 16% |
| North Macedonia | 17 / 98 | 17% |
| Liberia | 4 / 23 | 17% |
| Chad | 6 / 34 | 18% |
| Australia | 206 / 1158 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Algeria | 15 / 83 | 18% |
| Democratic Republic of the Congo | 18 / 88 | 20% |
| Latvia | 20 / 96 | 21% |
| Angola | 8 / 37 | 22% |
| Lithuania | 25 / 109 | 23% |
| Azerbaijan | 26 / 108 | 24% |
| South Sudan | 5 / 20 | 25% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 73 / 262 | 28% |
| Mauritania | 6 / 21 | 29% |
| Philippines | 45 / 150 | 30% |
| Papua New Guinea | 7 / 23 | 30% |
| Peru | 34 / 110 | 31% |

Country with zero featured (check manually, nothing is raised automatically): 2: Isle of Man, Niue

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 488 / 5988 | 8% |
| City | 985 / 3769 | 26% |
| National park | 1380 / 3333 | 41% |
| Nature reserve | 301 / 1165 | 26% |
| Landmark | 781 / 1106 | 71% |
| Historic site | 709 / 853 | 83% |
| Museum | 534 / 729 | 73% |
| Lake | 287 / 539 | 53% |
| Waterfall | 208 / 421 | 49% |
| Sacred place | 383 / 405 | 95% |
| Beach | 140 / 289 | 48% |
| Ski resort | 138 / 244 | 57% |
| Airport | 100 / 243 | 41% |
| Mountain | 217 / 238 | 91% |
| Zoo or garden | 157 / 237 | 66% |
| Capital | 203 / 206 | 99% |
| Castle | 180 / 185 | 97% |
| Marine protected area | 60 / 176 | 34% |
| Cave | 110 / 169 | 65% |
| Entertainment park | 117 / 156 | 75% |
| Dive site | 12 / 100 | 12% |
| Lighthouse | 22 / 56 | 39% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5235 / 9815 | 53% |
| regional | 488 / 5988 | 8% |
| national | 1362 / 3306 | 41% |
| protected | 427 / 1498 | 29% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q6120482 | Jacques Cartier Provincial Park | Canada | State or regional park | 4.96 | 2.0 / 5.0 | 0.30 | 1 |
| wd:Q5031230 | Canaveral National Seashore | United States | National park | 4.96 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q384565 | Alappuzha Beach | India | Beach | 4.96 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q4068420 | Araguaia National Park | Brazil | National park | 4.96 | 4.5 / 5.4 | 0.60 | 1 |
| wd:Q192176 | Bender | Moldova | City | 4.96 | 5.4 / 4.2 | 0.80 | 1 |
| wd:Q849108 | Lake Ngami | Botswana | Lake | 4.96 | 4.0 / 5.6 | 0.80 | 0 |
| wd:Q1661216 | Say Nuth Khaw Yum Provincial Park | Canada | State or regional park | 4.96 | 2.6 / 5.0 | 0.30 | 1 |
| wd:Q22379972 | Saint Victor Petroglyphs Provincial Park | Canada | State or regional park | 4.96 | 3.6 / 5.0 | 0.30 | 0 |
| wd:Q22410094 | Sandbanks Provincial Park | Canada | State or regional park | 4.96 | 2.2 / 5.0 | 0.30 | 1 |
| wd:Q22427131 | Saskatchewan Landing Provincial Park | Canada | State or regional park | 4.96 | 2.9 / 5.0 | 0.30 | 1 |
| wd:Q37593 | Pyramid Creek Falls Provincial Park | Canada | State or regional park | 4.96 | 3.4 / 5.0 | 0.30 | 1 |
| wd:Q7178913 | Petroglyph Provincial Park | Canada | State or regional park | 4.96 | 3.0 / 5.0 | 0.30 | 1 |
| wd:Q7304907 | Red Rock Coulée | Canada | State or regional park | 4.96 | 2.6 / 5.0 | 0.30 | 0 |
| wd:Q7356621 | Tsútswecw Provincial Park | Canada | State or regional park | 4.96 | 2.6 / 5.0 | 0.30 | 0 |
| wd:Q7426999 | Sauble Falls Provincial Park | Canada | State or regional park | 4.96 | 3.0 / 5.0 | 0.30 | 0 |
| wd:Q7492427 | Sheep River Provincial Park | Canada | State or regional park | 4.96 | 3.5 / 5.0 | 0.30 | 1 |
| wd:Q7849276 | Ts'ilʔos Provincial Park | Canada | State or regional park | 4.96 | 3.0 / 5.0 | 0.30 | 1 |
| wd:Q6629785 | Picacho Peak State Park | United States | State or regional park | 4.96 | 4.3 / 5.3 | 0.80 | 0 |
| wd:Q7208013 | Point Dume State Beach | United States | State or regional park | 4.96 | 4.3 / 5.4 | 0.80 | 0 |
| wd:Q1335466 | Llyn Tegid | United Kingdom | Lake | 4.95 | 4.4 / 5.5 | 0.60 | 0 |
| wd:Q998997 | Mónsul Beach | Spain | Beach | 4.95 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q167862 | Taforalt Cave | Morocco | Cave | 4.95 | 4.4 / 5.5 | 0.60 | 0 |
| wd:Q1894197 | Mount Barney National Park | Australia | National park | 4.95 | 4.8 / 5.1 | 0.60 | 1 |
| wd:Q1194336 | Field of Mars | Russia | Landmark | 4.95 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q1577987 | Polytechnical Museum in Moscow | Russia | Museum | 4.95 | 5.2 / 4.7 | 0.60 | 0 |
| wd:Q1810964 | Walpole-Nornalup National Park | Australia | National park | 4.95 | 5.3 / 4.6 | 1.00 | 1 |
| wd:Q1979112 | Blue Mosque | Armenia | Sacred place | 4.95 | 4.9 / 5.0 | 1.00 | 1 |
| wd:Q2548788 | Terem Palace | Russia | Landmark | 4.95 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q461190 | Padre Island National Seashore | United States | National park | 4.95 | 5.2 / 4.7 | 1.00 | 1 |
| wd:Q559807 | Kubinka Tank Museum | Russia | Museum | 4.95 | 5.2 / 4.7 | 0.60 | 0 |
| wd:Q6025863 | Karatepe-Aslantaş National Park | Turkey | National park | 4.95 | 4.5 / 5.4 | 0.60 | 1 |
| wd:Q676093 | Tauride Palace | Russia | Landmark | 4.95 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q1333875 | Yarra Ranges National Park | Australia | National park | 4.95 | 5.1 / 4.9 | 0.80 | 1 |
| wd:Q787298 | Deux Balés National Park | Burkina Faso | National park | 4.95 | 4.3 / 5.6 | 0.60 | 1 |
| wd:Q148543 | Kyushu National Museum | Japan | Museum | 4.95 | 4.8 / 5.1 | 0.80 | 0 |
| wd:Q261233 | Museo del Novecento | Italy | Museum | 4.95 | 4.8 / 5.1 | 0.80 | 0 |
| wd:Q2977589 | Ohara Museum of Art | Japan | Museum | 4.95 | 4.8 / 5.1 | 0.80 | 0 |
| wd:Q985290 | Museum Meiji-mura | Japan | Museum | 4.95 | 4.8 / 5.1 | 0.80 | 0 |
| wd:Q2342375 | Stellwagen Bank National Marine Sanctuary | United States | Marine protected area | 4.95 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q1576543 | Quechee State Park | United States | State or regional park | 4.95 | 4.3 / 5.3 | 0.80 | 0 |
| wd:Q156732 | Kherson | Ukraine | City | 4.95 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q4045 | Fujairah | United Arab Emirates | City | 4.95 | 4.7 / 5.4 | 0.80 | 0 |
| wd:Q4923543 | Blackwater National Wildlife Refuge | United States | Nature reserve | 4.95 | 3.8 / 5.6 | 0.80 | 1 |
| wd:Q686220 | Nuremberg Zoo | Germany | Zoo or garden | 4.95 | 5.0 / 4.9 | 0.80 | 0 |
| wd:Q12062240 | Muzhappilangad Beach | India | Beach | 4.94 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q14375 | Lake Neuchâtel | Switzerland | Lake | 4.94 | 4.4 / 5.5 | 1.00 | 0 |
| wd:Q4393351 | Repetek Biosphere State Reserve | Turkmenistan | Nature reserve | 4.94 | 4.7 / 5.2 | 0.60 | 0 |
| wd:Q744001 | Tarxien | Malta | City | 4.94 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q1517567 | Taka Bone Rate National Park | Indonesia | National park | 4.94 | 4.2 / 5.6 | 0.60 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.85 | 3.8 / 3.9 | 0.80 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 4.0 / 4.4 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 4.58 | 4.7 / 4.4 | 1.00 | 1 |
| wd:Q8703 | London Gatwick Airport | United Kingdom | Airport | 4.60 | 4.8 / 4.4 | 1.00 | 1 |
| wd:Q319654 | LaGuardia Airport | United States | Airport | 4.63 | 4.8 / 4.4 | 1.00 | 1 |
| wd:Q615337 | Mount Mitchell | United States | Mountain | 4.64 | 4.1 / 5.5 | 0.80 | 1 |
| wd:Q18013 | Sacramento | United States | City | 4.65 | 4.2 / 5.4 | 0.80 | 1 |
| wd:Q31683747 | Mount Sunday | New Zealand | Landmark | 4.71 | 4.7 / - | 0.50 | 1 |
| wd:Q16682903 | Oleshky Sands National Nature Park | Ukraine | National park | 4.84 | 4.3 / 5.4 | 0.60 | 1 |
| wd:Q289972 | Geneva International Airport | Switzerland | Airport | 4.86 | 5.1 / 4.6 | 1.00 | 1 |
| wd:Q912916 | Phoenix Sky Harbor International Airport | United States | Airport | 4.87 | 4.2 / 5.5 | 1.00 | 1 |
| wd:Q738716 | Kenozero National Park | Russia | National park | 4.97 | 5.1 / 4.8 | 0.60 | 1 |
| wd:Q3888315 | Pribaikalsky National Park | Russia | National park | 4.97 | 5.1 / 4.8 | 0.60 | 1 |
| wd:Q179431 | Road Town | United Kingdom | City | 4.97 | 3.6 / 6.3 | 1.00 | 1 |
| wd:Q839630 | Koryaksky | Russia | Mountain | 4.97 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q640980 | Magdeburg Canal Bridge | Germany | Landmark | 4.97 | 4.9 / 5.1 | 0.80 | 0 |
| wd:Q3364527 | Mahatma Gandhi Marine National Park | India | National park | 4.97 | 3.5 / 5.8 | 0.80 | 0 |
| wd:Q2985148 | Gorumara National Park | India | National park | 4.97 | 3.5 / 5.8 | 0.80 | 0 |
| wd:Q2724481 | Marine National Park, Gulf of Kutch | India | National park | 4.97 | 3.5 / 5.8 | 0.80 | 0 |
| wd:Q2373398 | Kali Tiger Reserve | India | National park | 4.97 | 3.5 / 5.8 | 0.80 | 0 |
| wd:Q1209353 | Dibru-Saikhowa National Park | India | National park | 4.97 | 3.5 / 5.8 | 0.80 | 0 |
| wd:Q289427 | Mausoleum of Theodoric | Italy | Landmark | 4.97 | 4.9 / 5.1 | 0.80 | 0 |
| wd:Q893407 | Border Ranges National Park | Australia | National park | 4.97 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q85787055 | Five-country Biosphere Reserve Mura-Drava-Danube | Austria | Nature reserve | 4.97 | 5.0 / 5.0 | 0.60 | 1 |
| wd:Q3043 | Belmopan | Belize | Capital | 4.97 | 3.5 / 6.4 | 1.00 | 1 |
| wd:Q619061 | Kampinos National Park | Poland | National park | 4.97 | 4.9 / 5.0 | 0.80 | 1 |
| wd:Q1236908 | Gizo | Solomon Islands | City | 4.97 | 4.9 / 5.0 | 0.60 | 0 |
| wd:Q8774216 | San Juan Islands National Monument | United States | Landmark | 4.97 | 4.6 / 5.6 | 0.80 | 1 |
| wd:Q1983417 | Newberry National Volcanic Monument | United States | Landmark | 4.97 | 4.6 / 5.6 | 0.80 | 1 |
| wd:Q1972239 | Navajo National Monument | United States | Landmark | 4.97 | 4.6 / 5.6 | 0.80 | 1 |
| wd:Q7675357 | Tagus Estuary Natural Reserve | Portugal | Nature reserve | 4.97 | 5.1 / 4.8 | 0.80 | 0 |
| wd:Q761535 | Pyramid Lake | United States | Lake | 4.97 | 4.6 / 5.5 | 0.80 | 0 |
| wd:Q190377 | Central Radio and Television Tower | People's Republic of China | Landmark | 4.97 | 4.9 / 5.1 | 0.80 | 0 |
| wd:Q828918 | El Palmar National Park | Argentina | National park | 4.97 | 5.0 / 4.9 | 0.60 | 1 |
| wd:Q4907986 | Bill Baggs Cape Florida State Park | United States | State or regional park | 4.97 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q466835 | Washington Dulles International Airport | United States | Airport | 4.97 | 4.4 / 5.5 | 1.00 | 1 |
| wd:Q319104 | Röthbach Waterfall | Germany | Waterfall | 4.97 | 5.1 / 4.8 | 0.60 | 0 |
| wd:Q7616927 | Stikine River Provincial Park | Canada | State or regional park | 4.98 | 4.0 / 5.6 | 0.80 | 0 |
| wd:Q24953272 | Dadia-Lefkimi-Soufli Forest National Park | Greece | National park | 4.98 | 4.7 / 5.3 | 0.60 | 1 |
| wd:Q2469996 | Domogled-Valea Cernei National Park | Romania | National park | 4.98 | 4.9 / 5.0 | 0.60 | 1 |
| wd:Q662173 | Mabira Forest | Uganda | Nature reserve | 4.98 | 4.8 / 5.2 | 0.60 | 0 |
| wd:Q6399178 | Khakaborazi National Park | Myanmar | National park | 4.98 | 4.3 / 5.6 | 0.60 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 3.3 / 6.7 | 1.00 | 1 |
| wd:Q116341 | Korçë | Albania | City | 4.98 | 5.3 / 4.6 | 1.00 | 1 |
| wd:Q5681288 | Hateg Country Dinosaur Geopark | Romania | State or regional park | 4.98 | 4.9 / 5.1 | 0.60 | 0 |
| wd:Q223499 | Stockholm Arlanda Airport | Sweden | Airport | 4.98 | 5.2 / 4.7 | 1.00 | 0 |
| wd:Q690035 | Kadesh | Syria | Historic site | 4.98 | 3.8 / 5.7 | 0.80 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 8.59 | 8.6 / 0.2 | 0.50 | 0 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.89 | 7.8 / 0.0 | 1.00 | 0 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.84 | 6.8 / 0.2 | 0.30 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.43 | 8.9 / 2.3 | 0.80 | 1 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.94 | 5.9 / 0.4 | 0.30 | 1 |
| wd:Q328623 | Nunos porsche Museum | Germany | Museum | 5.56 | 5.6 / 0.1 | 0.50 | 0 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.89 | 5.0 / 0.0 | 0.80 | 0 |
| wd:Q1867900 | Lofa-Mano National Park | Liberia | National park | 5.17 | 5.2 / 0.2 | 0.30 | 1 |
| wd:Q193439 | Dubai International Airport | United Arab Emirates | Airport | 6.86 | 9.3 / 4.4 | 1.00 | 1 |
| wd:Q700216 | Staatliche Museen zu Berlin | Germany | Museum | 4.86 | 4.9 / 0.1 | 0.30 | 0 |
| wd:Q37505 | Yellala Falls | Democratic Republic of the Congo | Waterfall | 4.80 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q120730 | Kyoto Prefecture | Japan | Historic site | 5.14 | 5.1 / 0.5 | 0.30 | 1 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q1427206 | Aketajawe-Lolobata National Park | Indonesia | National park | 4.81 | 4.8 / 0.2 | 0.30 | 1 |
| wd:Q41286 | Derna waterfalls | Libya | Waterfall | 4.70 | 4.7 / 0.1 | 0.30 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 7.81 | 3.2 / 7.8 | 0.50 | 1 |
| wd:Q2047301 | Zagatala State Reserve | Azerbaijan | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q4390628 | Roztochya Biosphere Reserve | Ukraine | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q3622012 | Area marina protetta Penisola del Sinis - Isola Mal di Ventre | Italy | Marine protected area | 4.76 | 4.8 / 0.2 | 0.50 | 0 |
| wd:Q10998128 | Moricsala Nature Reserve | Latvia | Nature reserve | 4.53 | 4.5 / 0.0 | 0.30 | 1 |
| wd:Q498583 | Kiipsaare Lighthouse | Estonia | Lighthouse | 4.72 | 4.7 / 0.2 | 0.50 | 1 |
| wd:Q5018617 | Calaveras Big Tree National Forest | United States | Nature reserve | 4.51 | 4.5 / 0.0 | 0.30 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q15632519 | National Natural Reserve of Saint Martin | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q15632531 | National Natural Reserve of Saint Barthélemy | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q1230882 | Charioteer of Delphi | Greece | Landmark | 4.87 | 4.9 / 0.4 | 0.30 | 0 |
| wd:Q487912 | Ripon Falls | Uganda | Waterfall | 1.66 | 4.4 / 0.0 | 0.80 | 0 |
| wd:Q4356937 | Kaldoaivi Wilderness Area | Finland | Nature reserve | 4.42 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q22542581 | Lake of the Woods Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 0 |
| wd:Q29000417 | Clearwater Lake Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 1 |
| wd:Q3100269 | Kneiss | Tunisia | Nature reserve | 4.40 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q14228860 | Parque Nacional La Güira | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q5028518 | Campos Gerais National Park | Brazil | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q966464 | Crystal Peak National Park | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q134392411 | Disneyland Abu Dhabi | United Arab Emirates | Entertainment park | 1.62 | 4.3 / 0.0 | 0.80 | 0 |
| wd:Q4288990 | Mezyn National Nature Park | Ukraine | National park | 4.49 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q1101416 | Waka National Park | Gabon | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q12871562 | Javakheti National Park | Georgia | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q662606 | Birougou National Park | Gabon | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q3364493 | Serra de Itabaiana National Park | Brazil | National park | 4.45 | 4.4 / 0.2 | 0.30 | 1 |
| wd:Q1046847 | Cascade Blanche | France | Waterfall | 4.34 | 4.3 / 0.1 | 0.30 | 0 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 4.34 | 4.3 / 0.1 | 0.10 | 0 |
| wd:Q2940841 | Glandieu Fall | France | Waterfall | 4.34 | 4.3 / 0.1 | 0.30 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 4.24 | 4.2 / 0.0 | 0.10 | 0 |
| wd:Q897253 | Taubergießen | Germany | Nature reserve | 4.24 | 4.2 / 0.0 | 0.30 | 0 |
| wd:Q16396 | Tsing Ma Bridge | People's Republic of China | Landmark | 5.70 | 7.3 / 3.1 | 0.80 | 0 |
| wd:Q55140228 | ancient village of Northern Syria | Syria | Historic site | 4.53 | 4.5 / 0.3 | 0.30 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 4.44 | 4.4 / 0.3 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 4.34 | 4.3 / 0.1 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 4.24 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 4.24 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 4.24 | 4.2 / 0.0 | 0.10 | 0 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 4.20 | 4.2 / 0.1 | 0.10 | 0 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 4.17 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 4.15 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 4.13 | 4.1 / 0.2 | 0.10 | 1 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 4.07 | 4.1 / 0.1 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 4.04 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 4.03 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 4.02 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 4.00 | 4.0 / 0.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.99 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.97 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q2060096 | Ilisu State Reserve | Azerbaijan | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2650842 | Hammastunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2784242 | Pöyrisjärvi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q4356944 | Vätsärin erämaa-alue | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q6305899 | Muotkatunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2326924 | Pitsusköngäs | Finland | Waterfall | 3.95 | 4.0 / 0.1 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 10.00 | 10.0 / - | 0.50 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 10.00 | 10.0 / - | 0.50 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.99 | 10.0 / - | 0.50 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.9 / 9.3 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.59 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q7473516 | Tokyo | Japan | City | 9.56 | 10.0 / 9.1 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.48 | 10.0 / 9.0 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 9.9 / 9.0 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.8 / 8.9 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.38 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.36 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.36 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.35 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q125474 | The Bund | People's Republic of China | Landmark | 9.35 | 9.3 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.35 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.6 / 9.0 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.28 | 10.0 / 8.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.8 / 8.8 | 1.00 | 0 |
| wd:Q208495 | Sognefjord | Norway | Landmark | 9.26 | 9.3 / - | 0.50 | 0 |
| wd:Q746223 | Preikestolen | Norway | Landmark | 9.26 | 9.3 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.22 | 10.0 / 8.4 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 9.9 / 8.4 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.15 | 9.4 / 8.8 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.11 | 10.0 / 8.2 | 1.00 | 0 |
| wd:Q2350404 | Sassi di Matera | Italy | Landmark | 9.08 | 9.1 / - | 0.50 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 9.6 / 8.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 9.2 / 8.8 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 9.01 | 9.3 / 8.7 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 9.4 / 8.6 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q6120482 | Jacques Cartier Provincial Park | Canada | State or regional park | 4.96 | 2.0 / 5.0 | 0.30 | 1 |
| wd:Q5031230 | Canaveral National Seashore | United States | National park | 4.96 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q4068420 | Araguaia National Park | Brazil | National park | 4.96 | 4.5 / 5.4 | 0.60 | 1 |
| wd:Q192176 | Bender | Moldova | City | 4.96 | 5.4 / 4.2 | 0.80 | 1 |
| wd:Q1661216 | Say Nuth Khaw Yum Provincial Park | Canada | State or regional park | 4.96 | 2.6 / 5.0 | 0.30 | 1 |
| wd:Q22410094 | Sandbanks Provincial Park | Canada | State or regional park | 4.96 | 2.2 / 5.0 | 0.30 | 1 |
| wd:Q22427131 | Saskatchewan Landing Provincial Park | Canada | State or regional park | 4.96 | 2.9 / 5.0 | 0.30 | 1 |
| wd:Q37593 | Pyramid Creek Falls Provincial Park | Canada | State or regional park | 4.96 | 3.4 / 5.0 | 0.30 | 1 |
| wd:Q7178913 | Petroglyph Provincial Park | Canada | State or regional park | 4.96 | 3.0 / 5.0 | 0.30 | 1 |
| wd:Q7492427 | Sheep River Provincial Park | Canada | State or regional park | 4.96 | 3.5 / 5.0 | 0.30 | 1 |
| wd:Q7849276 | Ts'ilʔos Provincial Park | Canada | State or regional park | 4.96 | 3.0 / 5.0 | 0.30 | 1 |
| wd:Q1894197 | Mount Barney National Park | Australia | National park | 4.95 | 4.8 / 5.1 | 0.60 | 1 |
| wd:Q1810964 | Walpole-Nornalup National Park | Australia | National park | 4.95 | 5.3 / 4.6 | 1.00 | 1 |
| wd:Q1979112 | Blue Mosque | Armenia | Sacred place | 4.95 | 4.9 / 5.0 | 1.00 | 1 |
| wd:Q461190 | Padre Island National Seashore | United States | National park | 4.95 | 5.2 / 4.7 | 1.00 | 1 |
| wd:Q6025863 | Karatepe-Aslantaş National Park | Turkey | National park | 4.95 | 4.5 / 5.4 | 0.60 | 1 |
| wd:Q1333875 | Yarra Ranges National Park | Australia | National park | 4.95 | 5.1 / 4.9 | 0.80 | 1 |
| wd:Q787298 | Deux Balés National Park | Burkina Faso | National park | 4.95 | 4.3 / 5.6 | 0.60 | 1 |
| wd:Q2342375 | Stellwagen Bank National Marine Sanctuary | United States | Marine protected area | 4.95 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q156732 | Kherson | Ukraine | City | 4.95 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q4923543 | Blackwater National Wildlife Refuge | United States | Nature reserve | 4.95 | 3.8 / 5.6 | 0.80 | 1 |
| wd:Q1517567 | Taka Bone Rate National Park | Indonesia | National park | 4.94 | 4.2 / 5.6 | 0.60 | 1 |
| wd:Q1702815 | Weerribben-Wieden National Park | Kingdom of the Netherlands | National park | 4.94 | 4.2 / 5.6 | 0.60 | 1 |
| wd:Q620407 | Wigry National Park | Poland | National park | 4.94 | 4.9 / 5.0 | 0.60 | 1 |
| wd:Q6799898 | Sierra del Lacandón | Guatemala | National park | 4.94 | 4.6 / 5.3 | 0.60 | 1 |
| wd:Q828353 | Lago Puelo National Park | Argentina | National park | 4.94 | 5.5 / 4.6 | 0.80 | 1 |
| wd:Q549267 | Laacher See | Germany | Lake | 4.94 | 4.9 / 5.1 | 0.80 | 1 |
| wd:Q1651467 | Carrasco National Park | Bolivia | National park | 4.94 | 4.2 / 5.7 | 0.60 | 1 |
| wd:Q35188 | La Thuile | Italy | Ski resort | 4.94 | 4.8 / 5.1 | 0.80 | 1 |
| wd:Q485496 | Shymkent | Kazakhstan | City | 4.93 | 4.2 / 5.7 | 0.60 | 1 |

## Preset `calibrated-8500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 8500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.58
- Featured total: **8502** (by score 8497, added by minimum guarantees 0, forced in by overrides 5, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 8500, real count by score 8497 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.61 | 20 | 8408 | yes |
| 4.6 | 35 | 8443 | yes |
| 4.59 | 20 | 8463 | yes |
| 4.58 | 34 | 8497 | yes |
| 4.57 | 49 | 8546 | no |
| 4.56 | 23 | 8569 | no |
| 4.55 | 27 | 8596 | no |


- Information only: UNESCO places 1100, left out by this preset 118; named-art places 50, left out by score alone (before overrides) 5, left out finally 0
- Overlap with old feat (information only): old 8579; both 5260; only new 3242; only old 3319

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 882 / 4777 | 18% |
| Canada | 287 / 1684 | 17% |
| Australia | 254 / 1158 | 22% |
| People's Republic of China | 281 / 584 | 48% |
| Italy | 292 / 515 | 57% |
| France | 326 / 501 | 65% |
| Spain | 277 / 433 | 64% |
| Russia | 199 / 418 | 48% |
| United Kingdom | 273 / 377 | 72% |
| India | 232 / 372 | 62% |
| Brazil | 162 / 362 | 45% |
| Germany | 252 / 349 | 72% |
| Japan | 180 / 323 | 56% |
| Turkey | 139 / 281 | 49% |
| Thailand | 90 / 262 | 34% |
| Slovenia | 48 / 240 | 20% |
| Mexico | 117 / 187 | 63% |
| Greece | 138 / 173 | 80% |
| Ukraine | 80 / 171 | 47% |
| Indonesia | 75 / 165 | 45% |
| Norway | 87 / 163 | 53% |
| Philippines | 50 / 150 | 33% |
| Sweden | 60 / 146 | 41% |
| Iran | 76 / 138 | 55% |
| Israel | 64 / 134 | 48% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 287 / 1684 | 17% |
| Liberia | 4 / 23 | 17% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Moldova | 8 / 44 | 18% |
| United States | 882 / 4777 | 18% |
| North Macedonia | 19 / 98 | 19% |
| Slovenia | 48 / 240 | 20% |
| Algeria | 18 / 83 | 22% |
| Australia | 254 / 1158 | 22% |
| Maldives | 5 / 22 | 23% |
| Lithuania | 25 / 109 | 23% |
| Latvia | 23 / 96 | 24% |
| Democratic Republic of the Congo | 22 / 88 | 25% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 108 | 26% |
| Afghanistan | 12 / 45 | 27% |
| Mauritania | 6 / 21 | 29% |
| Angola | 12 / 37 | 32% |
| Libya | 11 / 33 | 33% |
| Philippines | 50 / 150 | 33% |
| Dominican Republic | 16 / 47 | 34% |
| Honduras | 13 / 38 | 34% |
| Thailand | 90 / 262 | 34% |
| Republic of the Congo | 7 / 20 | 35% |

Country with zero featured (check manually, nothing is raised automatically): 2: Isle of Man, Niue

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 665 / 5988 | 11% |
| City | 1164 / 3769 | 31% |
| National park | 1552 / 3333 | 47% |
| Nature reserve | 373 / 1165 | 32% |
| Landmark | 851 / 1106 | 77% |
| Historic site | 726 / 853 | 85% |
| Museum | 599 / 729 | 82% |
| Lake | 325 / 539 | 60% |
| Waterfall | 245 / 421 | 58% |
| Sacred place | 389 / 405 | 96% |
| Beach | 170 / 289 | 59% |
| Ski resort | 149 / 244 | 61% |
| Airport | 124 / 243 | 51% |
| Mountain | 225 / 238 | 95% |
| Zoo or garden | 183 / 237 | 77% |
| Capital | 205 / 206 | 100% |
| Castle | 181 / 185 | 98% |
| Marine protected area | 72 / 176 | 41% |
| Cave | 132 / 169 | 78% |
| Entertainment park | 121 / 156 | 78% |
| Dive site | 19 / 100 | 19% |
| Lighthouse | 32 / 56 | 57% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5781 / 9815 | 59% |
| regional | 665 / 5988 | 11% |
| national | 1531 / 3306 | 46% |
| protected | 525 / 1498 | 35% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q356518 | Mambajao | Philippines | City | 4.57 | 4.0 / 5.1 | 0.60 | 1 |
| wd:Q626721 | Kalibo | Philippines | City | 4.57 | 4.0 / 5.1 | 0.60 | 1 |
| wd:Q527157 | Kuwait International Airport | Kuwait | Airport | 4.57 | 4.6 / 4.5 | 0.80 | 0 |
| wd:Q4921711 | Black Rock Desert Wilderness | United States | Nature reserve | 4.57 | 3.7 / 5.1 | 0.80 | 0 |
| wd:Q3132732 | Kmeťov | Slovakia | Waterfall | 4.57 | 3.3 / 4.6 | 0.30 | 0 |
| wd:Q1358069 | Tully Gorge National Park | Australia | National park | 4.57 | 4.2 / 4.9 | 0.60 | 1 |
| wd:Q3492331 | Billy Frank Jr. Nisqually National Wildlife Refuge | United States | Nature reserve | 4.57 | 3.3 / 5.4 | 0.80 | 1 |
| wd:Q121087198 | Emmett Till and Mamie Till-Mobley National Monument | United States | Landmark | 4.57 | 3.6 / 5.6 | 0.60 | 1 |
| wd:Q121323959 | Baaj Nwaavjo I'tah Kukveni – Ancestral Footprints of the Grand Canyon National Monument | United States | Landmark | 4.57 | 3.6 / 5.6 | 0.60 | 1 |
| wd:Q28126147 | President Lincoln and Soldiers’ Home National Monument | United States | Landmark | 4.57 | 3.6 / 5.6 | 0.60 | 0 |
| wd:Q442279 | Cape Arid National Park | Australia | National park | 4.57 | 4.1 / 5.0 | 0.60 | 1 |
| wd:Q47069184 | Gabal Elba National Park | Egypt | National park | 4.57 | 4.8 / 4.3 | 0.60 | 1 |
| wd:Q1114231 | Fontana della Barcaccia | Italy | Landmark | 4.57 | 5.3 / 3.3 | 0.80 | 1 |
| wd:Q3238222 | Hong Kong Wetland Park | People's Republic of China | Nature reserve | 4.57 | 4.5 / 4.7 | 0.80 | 0 |
| wd:Q605796 | Lake Toplitz | Austria | Lake | 4.57 | 5.2 / 3.5 | 0.80 | 0 |
| wd:Q4808549 | Assateague State Park | United States | State or regional park | 4.57 | 4.2 / 4.8 | 0.80 | 0 |
| wd:Q49473444 | Baker Beach State Park | United States | State or regional park | 4.57 | 4.2 / 4.8 | 0.80 | 0 |
| wd:Q338834 | Igel Column | Germany | Landmark | 4.57 | 4.2 / 5.1 | 0.80 | 0 |
| wd:Q1002786 | Janjanbureh | The Gambia | City | 4.57 | 3.8 / 5.4 | 0.60 | 0 |
| wd:Q215516 | Mount Helicon | Greece | Mountain | 4.57 | 3.7 / 5.5 | 0.60 | 0 |
| wd:Q421811 | Shanghai Hongqiao International Airport | People's Republic of China | Airport | 4.57 | 5.3 / 3.9 | 1.00 | 0 |
| wd:Q5823 | Ceuta | Spain | City | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q130628 | National Maritime Museum | South Korea | Museum | 4.57 | 4.3 / 4.8 | 0.60 | 0 |
| wd:Q1560973 | Mirima National Park | Australia | National park | 4.57 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q25395425 | Dream Island | Russia | Entertainment park | 4.57 | 4.4 / 4.7 | 0.60 | 0 |
| wd:Q34562 | Cathedral of La Laguna | Spain | Sacred place | 4.57 | 3.9 / 5.3 | 0.60 | 1 |
| wd:Q6378140 | El Chico National Park | Mexico | National park | 4.57 | 5.3 / 3.8 | 0.60 | 0 |
| wd:Q972962 | Sturt National Park | Australia | National park | 4.57 | 4.3 / 4.8 | 0.60 | 1 |
| wd:Q183185 | Canyons of the Ancients National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q2223242 | Santa Rosa and San Jacinto Mountains National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q5099407 | Chimney Rock National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q942676 | Cascade–Siskiyou National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q7680127 | Tallgrass Prairie National Preserve | United States | National park | 4.57 | 4.1 / 5.4 | 0.80 | 1 |
| wd:Q15117 | Dom | Switzerland | Mountain | 4.57 | 5.1 / 4.0 | 1.00 | 1 |
| wd:Q1331394 | Elk Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1342877 | Englishman River Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1395482 | Monts-Valin National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1625209 | Frontenac National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q164074 | Fort Carlton | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q2051982 | Kuururjuaq National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q22477787 | Five Islands Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 0 |
| wd:Q3364670 | La Verendrye Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q3364752 | Mount Carleton Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q37272 | Nairn Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q6350328 | Kalamalka Lake Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q6900925 | Monkman Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q7017867 | Newfoundland T'Railway | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.85 | 3.8 / 3.9 | 0.80 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 4.0 / 4.4 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q1420909 | President Lincoln's Cottage at the Soldiers' Home | United States | Landmark | 4.58 | 4.0 / 4.9 | 0.80 | 1 |
| wd:Q1407274 | Baku TV Tower | Azerbaijan | Landmark | 4.58 | 5.2 / 3.5 | 0.80 | 0 |
| wd:Q366985 | Lake Simcoe | Canada | Lake | 4.58 | 4.9 / 4.4 | 0.80 | 0 |
| wd:Q99648 | Ibb | Yemen | City | 4.58 | 3.8 / 5.4 | 0.60 | 0 |
| wd:Q991395 | Saada | Yemen | City | 4.58 | 3.8 / 5.4 | 0.60 | 0 |
| wd:Q913533 | Bridal Veil Falls State Scenic Viewpoint | United States | State or regional park | 4.58 | 3.7 / 5.4 | 0.60 | 0 |
| wd:Q562341 | Muju Resort | South Korea | Ski resort | 4.58 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q49755159 | Saipan | United States | City | 4.58 | 5.5 / 3.7 | 0.60 | 0 |
| wd:Q4929898 | Blue Spring State Park | United States | State or regional park | 4.58 | 3.7 / 5.4 | 0.60 | 1 |
| wd:Q4890670 | Bentsen-Rio Grande Valley State Park | United States | State or regional park | 4.58 | 3.7 / 5.4 | 0.60 | 0 |
| wd:Q4861485 | Barnegat Lighthouse State Park | United States | State or regional park | 4.58 | 3.7 / 5.4 | 0.60 | 0 |
| wd:Q4306061 | Pirogov's Estate Museum in Vinnytsia | Ukraine | Museum | 4.58 | 3.9 / 5.2 | 0.60 | 0 |
| wd:Q202776 | Ziguinchor | Senegal | City | 4.58 | 4.3 / 4.8 | 0.60 | 0 |
| wd:Q1968824 | Khao Khitchakut National Park | Thailand | National park | 4.58 | 3.8 / 5.4 | 0.60 | 1 |
| wd:Q1968761 | Chae Son National Park | Thailand | National park | 4.58 | 3.8 / 5.4 | 0.60 | 0 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 4.58 | 4.7 / 4.4 | 1.00 | 1 |
| wd:Q271695 | Aon Center | United States | Landmark | 4.58 | 4.8 / 4.3 | 1.00 | 1 |
| wd:Q156726 | Ivano-Frankivsk | Ukraine | City | 4.58 | 5.0 / 4.1 | 1.00 | 1 |
| wd:Q6921965 | Mount Magazine State Park | United States | State or regional park | 4.58 | 3.5 / 5.2 | 0.80 | 0 |
| wd:Q5894671 | Hong Kong Heritage Museum | People's Republic of China | Museum | 4.58 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q245246 | CITIC Plaza | People's Republic of China | Landmark | 4.58 | 4.0 / 5.1 | 0.60 | 0 |
| wd:Q1145412 | Curtain Fig National Park | Australia | National park | 4.58 | 4.2 / 4.9 | 0.60 | 0 |
| wd:Q1144740 | Hong Kong Space Museum | People's Republic of China | Museum | 4.58 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q716287 | Jingpo Lake | People's Republic of China | Lake | 4.58 | 4.1 / 5.1 | 0.60 | 0 |
| wd:Q537374 | Hulun Lake | People's Republic of China | Nature reserve | 4.58 | 4.4 / 4.7 | 0.60 | 1 |
| wd:Q2052005 | Oka National Park | Canada | State or regional park | 4.58 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1626871 | Honeymoon Island State Park | United States | State or regional park | 4.58 | 3.5 / 5.2 | 0.80 | 1 |
| wd:Q935054 | Parlee Beach Provincial Park | Canada | State or regional park | 4.58 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q2604365 | Arbatskaya | Russia | Landmark | 4.58 | 4.0 / 5.1 | 0.60 | 0 |
| wd:Q1521388 | Mokala National Park | South Africa | National park | 4.58 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1476888 | Tankwa Karoo National Park | South Africa | National park | 4.58 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q833759 | Brücke Museum | Germany | Museum | 4.58 | 4.5 / 4.8 | 0.80 | 0 |
| wd:Q700222 | Berlinische Galerie | Germany | Museum | 4.58 | 4.5 / 4.8 | 0.80 | 0 |
| wd:Q463748 | Karl-Marx-House museum | Germany | Museum | 4.58 | 4.5 / 4.8 | 0.80 | 0 |
| wd:Q955433 | Mohammed V International Airport | Morocco | Airport | 4.59 | 4.7 / 4.4 | 0.80 | 1 |
| wd:Q588136 | Candanchú ski resort | Spain | Ski resort | 4.59 | 4.2 / 5.0 | 0.60 | 0 |
| wd:Q2747063 | Boí Taüll Resort | Spain | Ski resort | 4.59 | 4.2 / 5.0 | 0.60 | 0 |
| wd:Q257264 | Kochelsee | Germany | Lake | 4.59 | 4.3 / 5.1 | 0.80 | 0 |
| wd:Q7007061 | New Echota | United States | State or regional park | 4.59 | 3.5 / 5.2 | 0.80 | 1 |
| wd:Q678082 | Herzog Anton Ulrich Museum | Germany | Museum | 4.59 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q566661 | Museum der bildenden Künste | Germany | Museum | 4.59 | 4.4 / 4.8 | 0.60 | 0 |
| wd:Q6699917 | Luengue-Luiana National Park | Angola | National park | 4.59 | 4.6 / 4.6 | 0.60 | 1 |
| wd:Q312522 | Venus of Hohle Fels | Germany | Landmark | 4.59 | 4.1 / 5.1 | 0.60 | 0 |
| wd:Q311217 | Lake Schwerin | Germany | Lake | 4.59 | 4.1 / 5.1 | 0.60 | 0 |
| wd:Q693608 | Polish Army Museum | Poland | Museum | 4.59 | 4.3 / 4.9 | 0.60 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 8.59 | 8.6 / 0.2 | 0.50 | 0 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.89 | 7.8 / 0.0 | 1.00 | 0 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.84 | 6.8 / 0.2 | 0.30 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.43 | 8.9 / 2.3 | 0.80 | 1 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.94 | 5.9 / 0.4 | 0.30 | 1 |
| wd:Q328623 | Nunos porsche Museum | Germany | Museum | 5.56 | 5.6 / 0.1 | 0.50 | 0 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.89 | 5.0 / 0.0 | 0.80 | 0 |
| wd:Q1867900 | Lofa-Mano National Park | Liberia | National park | 5.17 | 5.2 / 0.2 | 0.30 | 1 |
| wd:Q193439 | Dubai International Airport | United Arab Emirates | Airport | 6.86 | 9.3 / 4.4 | 1.00 | 1 |
| wd:Q700216 | Staatliche Museen zu Berlin | Germany | Museum | 4.86 | 4.9 / 0.1 | 0.30 | 0 |
| wd:Q37505 | Yellala Falls | Democratic Republic of the Congo | Waterfall | 4.80 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q120730 | Kyoto Prefecture | Japan | Historic site | 5.14 | 5.1 / 0.5 | 0.30 | 1 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q1427206 | Aketajawe-Lolobata National Park | Indonesia | National park | 4.81 | 4.8 / 0.2 | 0.30 | 1 |
| wd:Q41286 | Derna waterfalls | Libya | Waterfall | 4.70 | 4.7 / 0.1 | 0.30 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 7.81 | 3.2 / 7.8 | 0.50 | 1 |
| wd:Q2047301 | Zagatala State Reserve | Azerbaijan | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q4390628 | Roztochya Biosphere Reserve | Ukraine | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q3622012 | Area marina protetta Penisola del Sinis - Isola Mal di Ventre | Italy | Marine protected area | 4.76 | 4.8 / 0.2 | 0.50 | 0 |
| wd:Q10998128 | Moricsala Nature Reserve | Latvia | Nature reserve | 4.53 | 4.5 / 0.0 | 0.30 | 1 |
| wd:Q498583 | Kiipsaare Lighthouse | Estonia | Lighthouse | 4.72 | 4.7 / 0.2 | 0.50 | 1 |
| wd:Q5018617 | Calaveras Big Tree National Forest | United States | Nature reserve | 4.51 | 4.5 / 0.0 | 0.30 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q15632519 | National Natural Reserve of Saint Martin | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q15632531 | National Natural Reserve of Saint Barthélemy | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q1230882 | Charioteer of Delphi | Greece | Landmark | 4.87 | 4.9 / 0.4 | 0.30 | 0 |
| wd:Q487912 | Ripon Falls | Uganda | Waterfall | 1.66 | 4.4 / 0.0 | 0.80 | 0 |
| wd:Q4356937 | Kaldoaivi Wilderness Area | Finland | Nature reserve | 4.42 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q22542581 | Lake of the Woods Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 0 |
| wd:Q29000417 | Clearwater Lake Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 1 |
| wd:Q3100269 | Kneiss | Tunisia | Nature reserve | 4.40 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q14228860 | Parque Nacional La Güira | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q5028518 | Campos Gerais National Park | Brazil | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q966464 | Crystal Peak National Park | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q134392411 | Disneyland Abu Dhabi | United Arab Emirates | Entertainment park | 1.62 | 4.3 / 0.0 | 0.80 | 0 |
| wd:Q4288990 | Mezyn National Nature Park | Ukraine | National park | 4.49 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q1101416 | Waka National Park | Gabon | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q12871562 | Javakheti National Park | Georgia | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q662606 | Birougou National Park | Gabon | National park | 4.47 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q3364493 | Serra de Itabaiana National Park | Brazil | National park | 4.45 | 4.4 / 0.2 | 0.30 | 1 |
| wd:Q1046847 | Cascade Blanche | France | Waterfall | 4.34 | 4.3 / 0.1 | 0.30 | 0 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 4.34 | 4.3 / 0.1 | 0.10 | 0 |
| wd:Q2940841 | Glandieu Fall | France | Waterfall | 4.34 | 4.3 / 0.1 | 0.30 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 4.24 | 4.2 / 0.0 | 0.10 | 0 |
| wd:Q897253 | Taubergießen | Germany | Nature reserve | 4.24 | 4.2 / 0.0 | 0.30 | 0 |
| wd:Q16396 | Tsing Ma Bridge | People's Republic of China | Landmark | 5.70 | 7.3 / 3.1 | 0.80 | 0 |
| wd:Q55140228 | ancient village of Northern Syria | Syria | Historic site | 4.53 | 4.5 / 0.3 | 0.30 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 4.44 | 4.4 / 0.3 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 4.34 | 4.3 / 0.1 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 4.33 | 4.3 / 0.2 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 4.24 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 4.24 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 4.24 | 4.2 / 0.0 | 0.10 | 0 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 4.20 | 4.2 / 0.1 | 0.10 | 0 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 4.17 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 4.15 | 4.2 / 0.2 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 4.13 | 4.1 / 0.2 | 0.10 | 1 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 4.07 | 4.1 / 0.1 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 4.04 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 4.03 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 4.02 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 4.00 | 4.0 / 0.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.99 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.97 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q2060096 | Ilisu State Reserve | Azerbaijan | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2650842 | Hammastunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2784242 | Pöyrisjärvi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q4356944 | Vätsärin erämaa-alue | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q6305899 | Muotkatunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2326924 | Pitsusköngäs | Finland | Waterfall | 3.95 | 4.0 / 0.1 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 10.00 | 10.0 / - | 0.50 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 10.00 | 10.0 / - | 0.50 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.99 | 10.0 / - | 0.50 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.9 / 9.3 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.59 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q7473516 | Tokyo | Japan | City | 9.56 | 10.0 / 9.1 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.48 | 10.0 / 9.0 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 9.9 / 9.0 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.8 / 8.9 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.38 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.36 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.36 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.35 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q125474 | The Bund | People's Republic of China | Landmark | 9.35 | 9.3 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.35 | 10.0 / 8.7 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.6 / 9.0 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.28 | 10.0 / 8.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.8 / 8.8 | 1.00 | 0 |
| wd:Q208495 | Sognefjord | Norway | Landmark | 9.26 | 9.3 / - | 0.50 | 0 |
| wd:Q746223 | Preikestolen | Norway | Landmark | 9.26 | 9.3 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.22 | 10.0 / 8.4 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 9.9 / 8.4 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.15 | 9.4 / 8.8 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.11 | 10.0 / 8.2 | 1.00 | 0 |
| wd:Q2350404 | Sassi di Matera | Italy | Landmark | 9.08 | 9.1 / - | 0.50 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 9.6 / 8.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 9.2 / 8.8 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 9.01 | 9.3 / 8.7 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 9.4 / 8.6 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q356518 | Mambajao | Philippines | City | 4.57 | 4.0 / 5.1 | 0.60 | 1 |
| wd:Q626721 | Kalibo | Philippines | City | 4.57 | 4.0 / 5.1 | 0.60 | 1 |
| wd:Q1358069 | Tully Gorge National Park | Australia | National park | 4.57 | 4.2 / 4.9 | 0.60 | 1 |
| wd:Q3492331 | Billy Frank Jr. Nisqually National Wildlife Refuge | United States | Nature reserve | 4.57 | 3.3 / 5.4 | 0.80 | 1 |
| wd:Q121087198 | Emmett Till and Mamie Till-Mobley National Monument | United States | Landmark | 4.57 | 3.6 / 5.6 | 0.60 | 1 |
| wd:Q121323959 | Baaj Nwaavjo I'tah Kukveni – Ancestral Footprints of the Grand Canyon National Monument | United States | Landmark | 4.57 | 3.6 / 5.6 | 0.60 | 1 |
| wd:Q442279 | Cape Arid National Park | Australia | National park | 4.57 | 4.1 / 5.0 | 0.60 | 1 |
| wd:Q47069184 | Gabal Elba National Park | Egypt | National park | 4.57 | 4.8 / 4.3 | 0.60 | 1 |
| wd:Q1114231 | Fontana della Barcaccia | Italy | Landmark | 4.57 | 5.3 / 3.3 | 0.80 | 1 |
| wd:Q5823 | Ceuta | Spain | City | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q34562 | Cathedral of La Laguna | Spain | Sacred place | 4.57 | 3.9 / 5.3 | 0.60 | 1 |
| wd:Q972962 | Sturt National Park | Australia | National park | 4.57 | 4.3 / 4.8 | 0.60 | 1 |
| wd:Q183185 | Canyons of the Ancients National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q2223242 | Santa Rosa and San Jacinto Mountains National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q5099407 | Chimney Rock National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q942676 | Cascade–Siskiyou National Monument | United States | Landmark | 4.57 | 4.0 / 5.6 | 0.80 | 1 |
| wd:Q7680127 | Tallgrass Prairie National Preserve | United States | National park | 4.57 | 4.1 / 5.4 | 0.80 | 1 |
| wd:Q15117 | Dom | Switzerland | Mountain | 4.57 | 5.1 / 4.0 | 1.00 | 1 |
| wd:Q1331394 | Elk Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1342877 | Englishman River Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1395482 | Monts-Valin National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q1625209 | Frontenac National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q164074 | Fort Carlton | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q2051982 | Kuururjuaq National Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q3364670 | La Verendrye Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q3364752 | Mount Carleton Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q37272 | Nairn Falls Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q6350328 | Kalamalka Lake Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q6900925 | Monkman Provincial Park | Canada | State or regional park | 4.57 | 4.2 / 5.0 | 0.60 | 1 |
| wd:Q7424622 | Sarstoon-Temash National Park | Belize | National park | 4.57 | 3.7 / 5.4 | 0.60 | 1 |

## Preset `inclusive-10000`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.2, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 10000, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 3.63
- Featured total: **10011** (by score 10009, added by minimum guarantees 0, forced in by overrides 2, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 10000, real count by score 10009 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 3.66 | 14 | 9949 | yes |
| 3.65 | 17 | 9966 | yes |
| 3.64 | 14 | 9980 | yes |
| 3.63 | 29 | 10009 | yes |
| 3.62 | 17 | 10026 | no |
| 3.61 | 32 | 10058 | no |
| 3.6 | 30 | 10088 | no |


- Information only: UNESCO places 1100, left out by this preset 91; named-art places 50, left out by score alone (before overrides) 2, left out finally 0
- Overlap with old feat (information only): old 8579; both 5902; only new 4109; only old 2677

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 1114 / 4777 | 23% |
| Canada | 402 / 1684 | 24% |
| Australia | 299 / 1158 | 26% |
| People's Republic of China | 315 / 584 | 54% |
| Italy | 324 / 515 | 63% |
| France | 377 / 501 | 75% |
| Spain | 350 / 433 | 81% |
| Russia | 252 / 418 | 60% |
| United Kingdom | 299 / 377 | 79% |
| India | 277 / 372 | 74% |
| Brazil | 189 / 362 | 52% |
| Germany | 273 / 349 | 78% |
| Japan | 219 / 323 | 68% |
| Turkey | 161 / 281 | 57% |
| Thailand | 110 / 262 | 42% |
| Slovenia | 76 / 240 | 32% |
| Mexico | 141 / 187 | 75% |
| Greece | 142 / 173 | 82% |
| Ukraine | 89 / 171 | 52% |
| Indonesia | 91 / 165 | 55% |
| Norway | 99 / 163 | 61% |
| Philippines | 56 / 150 | 37% |
| Sweden | 67 / 146 | 46% |
| Iran | 82 / 138 | 59% |
| Israel | 93 / 134 | 69% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Central African Republic | 5 / 28 | 18% |
| North Macedonia | 20 / 98 | 20% |
| United States | 1114 / 4777 | 23% |
| Chad | 8 / 34 | 24% |
| Canada | 402 / 1684 | 24% |
| Australia | 299 / 1158 | 26% |
| Liberia | 6 / 23 | 26% |
| Maldives | 6 / 22 | 27% |
| Moldova | 12 / 44 | 27% |
| Afghanistan | 13 / 45 | 29% |
| Algeria | 24 / 83 | 29% |
| Azerbaijan | 33 / 108 | 31% |
| Slovenia | 76 / 240 | 32% |
| Lithuania | 37 / 109 | 34% |
| Democratic Republic of the Congo | 30 / 88 | 34% |
| South Sudan | 7 / 20 | 35% |
| Latvia | 34 / 96 | 35% |
| Dominican Republic | 17 / 47 | 36% |
| Philippines | 56 / 150 | 37% |
| Paraguay | 11 / 29 | 38% |
| Mauritania | 8 / 21 | 38% |
| Libya | 13 / 33 | 39% |
| Republic of the Congo | 8 / 20 | 40% |
| Angola | 15 / 37 | 41% |
| Peru | 46 / 110 | 42% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 998 / 5988 | 17% |
| City | 1450 / 3769 | 38% |
| National park | 1819 / 3333 | 55% |
| Nature reserve | 520 / 1165 | 45% |
| Landmark | 907 / 1106 | 82% |
| Historic site | 754 / 853 | 88% |
| Museum | 661 / 729 | 91% |
| Lake | 384 / 539 | 71% |
| Waterfall | 305 / 421 | 72% |
| Sacred place | 395 / 405 | 98% |
| Beach | 199 / 289 | 69% |
| Ski resort | 183 / 244 | 75% |
| Airport | 176 / 243 | 72% |
| Mountain | 230 / 238 | 97% |
| Zoo or garden | 210 / 237 | 89% |
| Capital | 205 / 206 | 100% |
| Castle | 184 / 185 | 99% |
| Marine protected area | 81 / 176 | 46% |
| Cave | 148 / 169 | 88% |
| Entertainment park | 139 / 156 | 89% |
| Dive site | 26 / 100 | 26% |
| Lighthouse | 37 / 56 | 66% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 6521 / 9815 | 66% |
| regional | 998 / 5988 | 17% |
| national | 1796 / 3306 | 54% |
| protected | 696 / 1498 | 46% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.08 | 6.1 / 1.0 | 0.10 | 0 |
| wd:Q1630749 | Hot Springs State Park | United States | State or regional park | 3.62 | 3.2 / 4.1 | 0.60 | 1 |
| wd:Q2382013 | Asviejskaje Lake | Belarus | Lake | 3.62 | 3.0 / 3.6 | 0.30 | 0 |
| wd:Q576856 | Lake of Tunis | Tunisia | Lake | 3.62 | 3.5 / 3.8 | 0.60 | 0 |
| wd:Q22548267 | Cultus Lake Provincial Park | Canada | State or regional park | 3.62 | 3.1 / 4.2 | 0.60 | 0 |
| wd:Q1323525 | Lake Washington | United States | Lake | 3.62 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q200733 | Nikšić | Montenegro | City | 3.62 | 3.4 / 4.0 | 0.80 | 1 |
| wd:Q328518 | Armenia | Colombia | City | 3.62 | 3.0 / 4.3 | 1.00 | 1 |
| wd:Q3078936 | Forest of Retz | France | Nature reserve | 3.62 | 3.3 / 3.9 | 0.60 | 0 |
| wd:Q516769 | Faya-Largeau | Chad | City | 3.62 | 2.3 / 3.6 | 0.30 | 0 |
| wd:Q946384 | Ibarra | Ecuador | City | 3.62 | 2.2 / 4.5 | 0.80 | 1 |
| wd:Q180215 | Macapá | Brazil | City | 3.62 | 2.7 / 4.6 | 1.00 | 1 |
| wd:Q1968999 | Restinga de Jurubatiba National Park | Brazil | National park | 3.62 | 3.3 / 3.9 | 0.60 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q10345232 | Mãe Bonifácia State Park | Brazil | State or regional park | 3.62 | 1.5 / 3.6 | 0.30 | 0 |
| wd:Q5263873 | Deseret Peak Wilderness | United States | Nature reserve | 3.62 | 1.8 / 3.6 | 0.30 | 1 |
| wd:Q6083013 | Island Beach State Park | United States | State or regional park | 3.62 | 3.2 / 3.9 | 0.80 | 1 |
| wd:Q1058886 | Carmel Hai-Bar Nature Reserve | Israel | Nature reserve | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q1064892 | Koishikawa Botanical Garden | Japan | Zoo or garden | 3.61 | 3.2 / 4.0 | 0.60 | 0 |
| wd:Q1089516 | Mária Valéria Bridge | Hungary | Landmark | 3.61 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q1140672 | Lake Inawashiro | Japan | Lake | 3.61 | 3.2 / 4.0 | 0.60 | 0 |
| wd:Q1363820 | Sirente-Velino Regional Park | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q1503573 | Parco dei Nebrodi | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q1885849 | Bamingui-Bangoran National Park and Biosphere Reserve | Central African Republic | National park | 3.61 | 3.1 / 4.1 | 0.60 | 1 |
| wd:Q19746970 | Pandawa Beach | Indonesia | Beach | 3.61 | 3.2 / 4.0 | 0.60 | 0 |
| wd:Q248543 | Parco Regionale di Gallipoli Cognato Piccole Dolomiti Lucane | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q2566561 | Whatipu Beach | New Zealand | Beach | 3.61 | 3.2 / 4.0 | 0.60 | 1 |
| wd:Q2776670 | Nahal Ayun | Israel | Nature reserve | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3364601 | Mont Avic Natural Park | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3652636 | Ellenborough Falls | Australia | Waterfall | 3.61 | 3.4 / 3.8 | 0.60 | 0 |
| wd:Q3895400 | Parco Geominerario della Sardegna | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3895555 | Parco regionale delle Orobie Bergamasche | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3895674 | Parco naturale regionale del complesso lacuale Bracciano - Martignano | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3895676 | Parco naturale regionale della Lessinia | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q3895744 | Alto Garda Bresciano Regional Park | Italy | State or regional park | 3.61 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q4898101 | Bethpage State Park | United States | State or regional park | 3.61 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q700908 | Yubu Island | Japan | Zoo or garden | 3.61 | 3.2 / 4.0 | 0.60 | 0 |
| wd:Q5594893 | Grand Portage State Park | United States | State or regional park | 3.61 | 3.0 / 4.0 | 0.80 | 0 |
| wd:Q751318 | Porta Maggiore | Italy | Landmark | 3.61 | 3.6 / 3.7 | 0.80 | 0 |
| wd:Q82128 | Temuco | Chile | City | 3.61 | 3.0 / 4.2 | 1.00 | 1 |
| wd:Q5641710 | Half Moon Bay State Beach | United States | State or regional park | 3.61 | 3.2 / 3.9 | 0.80 | 0 |
| wd:Q1764854 | Cabo Orange National Park | Brazil | National park | 3.61 | 3.3 / 3.9 | 0.60 | 1 |
| wd:Q7185634 | Phillip Burton Wilderness | United States | Nature reserve | 3.61 | 2.8 / 4.4 | 0.60 | 0 |
| wd:Q2459274 | Kyiv Zoo | Ukraine | Zoo or garden | 3.61 | 3.5 / 3.8 | 0.80 | 0 |
| wd:Q17053782 | Miri-Sibuti Coral Reef National Park | Malaysia | National park | 3.61 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q38428 | El-Ourit Waterfalls | Algeria | Waterfall | 3.61 | 3.5 / 3.8 | 0.60 | 0 |
| wd:Q1489775 | Gulaga National Park | Australia | National park | 3.61 | 3.5 / 3.7 | 0.60 | 0 |
| wd:Q5039480 | Cariboo Mountains Provincial Park | Canada | State or regional park | 3.61 | 3.6 / 3.6 | 0.60 | 1 |
| wd:Q84055 | La Tania | France | Ski resort | 3.61 | 2.6 / 4.6 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.98 | 2.8 / 3.2 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.37 | 2.9 / 4.2 | 0.80 | 1 |
| wd:Q28402604 | Sahamalaza National Park | Madagascar | National park | 3.63 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q132676 | Mamoudzou | France | City | 3.63 | 2.7 / 4.2 | 0.80 | 1 |
| wd:Q1107161 | Okomu National Park | Nigeria | National park | 3.63 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q109123298 | Ivrea, industrial city of the 20th century | Italy | Historic site | 3.63 | 2.8 / 4.5 | 0.60 | 1 |
| wd:Q2104652 | Canasvieiras | Brazil | Beach | 3.63 | 3.3 / 3.9 | 0.60 | 0 |
| wd:Q154835 | Mahilyow | Belarus | City | 3.63 | 2.6 / 4.7 | 1.00 | 0 |
| wd:Q1014783 | Lake Burgas | Bulgaria | Lake | 3.63 | 3.3 / 4.0 | 0.60 | 0 |
| wd:Q5110818 | Christina Lake Provincial Park | Canada | State or regional park | 3.63 | 2.1 / 3.6 | 0.30 | 0 |
| wd:Q791836 | Ax 3 Domaines | France | Ski resort | 3.63 | 2.6 / 4.6 | 0.60 | 0 |
| wd:Q110943876 | Agramonte Park (Camaguey) | Cuba | Historic site | 3.63 | 2.8 / 4.4 | 0.60 | 1 |
| wd:Q828386 | Linate Airport | Italy | Airport | 3.63 | 3.7 / 3.5 | 0.80 | 0 |
| wd:Q1197455 | Naha Airport | Japan | Airport | 3.63 | 3.6 / 3.7 | 0.80 | 0 |
| wd:Q165341 | Teresina | Brazil | City | 3.63 | 2.7 / 4.5 | 1.00 | 1 |
| wd:Q37754 | Purlingbrook Falls | Australia | Waterfall | 3.63 | 3.4 / 3.8 | 0.60 | 0 |
| wd:Q933000 | Forth Road Bridge | United Kingdom | Landmark | 3.63 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q918066 | Britannia Bridge | United Kingdom | Landmark | 3.63 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q823412 | St Margaret's Church, Westminster | United Kingdom | Sacred place | 3.63 | 3.3 / 4.2 | 0.80 | 1 |
| wd:Q684879 | Baker Beach | United States | Beach | 3.63 | 3.6 / 3.8 | 0.80 | 1 |
| wd:Q565521 | Clarence House | United Kingdom | Landmark | 3.63 | 3.3 / 4.2 | 0.80 | 1 |
| wd:Q1850537 | Severn Bridge | United Kingdom | Landmark | 3.63 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q1573860 | Hammersmith Bridge | United Kingdom | Landmark | 3.63 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q1130266 | Lambeth Palace | United Kingdom | Sacred place | 3.63 | 3.6 / 3.8 | 0.80 | 1 |
| wd:Q965973 | Lake Gairdner | Australia | Lake | 3.63 | 3.5 / 3.7 | 0.60 | 0 |
| wd:Q5940240 | Humboldt–Toiyabe National Forest | United States | Nature reserve | 3.63 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q427858 | Shoshone National Forest | United States | Nature reserve | 3.63 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q2447196 | Dixie National Forest | United States | Nature reserve | 3.63 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q1738788 | Kennedy Range National Park | Australia | National park | 3.63 | 3.5 / 3.8 | 0.60 | 1 |
| wd:Q14708092 | New River State Park | United States | State or regional park | 3.63 | 1.3 / 3.6 | 0.30 | 0 |
| wd:Q1165341 | Siuslaw National Forest | United States | Nature reserve | 3.63 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q894659 | Reykjavík Botanic Garden | Iceland | Zoo or garden | 3.64 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q68481 | Fuzhou | People's Republic of China | City | 3.64 | 4.3 / 3.0 | 0.60 | 1 |
| wd:Q6760660 | Margoon Waterfall | Iran | Waterfall | 3.64 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q37823 | Tolmer Falls | Australia | Waterfall | 3.64 | 3.4 / 3.9 | 0.60 | 0 |
| wd:Q178993 | Palmas | Brazil | City | 3.64 | 2.7 / 4.6 | 1.00 | 1 |
| wd:Q4955401 | Bragg Creek Provincial Park | Canada | State or regional park | 3.64 | 2.1 / 3.6 | 0.30 | 1 |
| wd:Q3112812 | Government Museum and Art Gallery, Chandigarh | India | Museum | 3.64 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q20060539 | Parque da Cidade | Brazil | State or regional park | 3.64 | 1.8 / 3.6 | 0.30 | 0 |
| wd:Q1428044 | Patna Museum | India | Museum | 3.64 | 2.9 / 4.3 | 0.60 | 0 |
| wd:Q7589353 | St. Joseph Peninsula State Park | United States | State or regional park | 3.64 | 3.2 / 4.1 | 0.60 | 0 |
| wd:Q3364617 | Oise-Pays de France regional natural park | France | State or regional park | 3.64 | 2.9 / 4.4 | 0.60 | 0 |
| wd:Q1800949 | Lake Hauroko | New Zealand | Lake | 3.64 | 3.2 / 4.3 | 0.80 | 0 |
| wd:Q179830 | Jelgava | Latvia | City | 3.64 | 3.2 / 4.3 | 0.80 | 1 |
| wd:Q19460644 | Bras d'Eau National Park | Mauritius | National park | 3.64 | 2.6 / 4.7 | 0.60 | 1 |
| wd:Q974552 | Juxtlahuaca | Mexico | Cave | 3.65 | 3.0 / 4.3 | 0.60 | 0 |
| wd:Q943839 | Loch Rannoch | United Kingdom | Lake | 3.65 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q7084977 | Old Sitka | United States | State or regional park | 3.65 | 2.2 / 3.6 | 0.30 | 0 |
| wd:Q684231 | Loch Lochy | United Kingdom | Lake | 3.65 | 3.3 / 4.2 | 0.80 | 0 |
| wd:Q4406086 | Forest of la Coubre | France | Nature reserve | 3.65 | 3.3 / 4.0 | 0.60 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.53 | 7.1 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.94 | 7.9 / 1.0 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.71 | 2.2 / 8.7 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.22 | 1.9 / 8.2 | 0.50 | 1 |
| wd:Q26087 | Tromsø Municipality | Norway | City | 7.22 | 3.4 / 9.5 | 0.80 | 0 |
| wd:Q256933 | Mesa Verde Wilderness | United States | Nature reserve | 7.64 | 1.6 / 7.6 | 0.50 | 1 |
| wd:Q3326033 | Mount Rainier Wilderness | United States | Nature reserve | 6.59 | 2.8 / 8.8 | 0.80 | 1 |
| wd:Q4883649 | Belle Isle State Park | United States | State or regional park | 7.00 | 1.0 / 7.0 | 0.50 | 0 |
| wd:Q557383 | Deir al-Balah | Palestine | City | 5.92 | 2.2 / 8.1 | 0.80 | 1 |
| wd:Q5683178 | Havasu Wilderness | United States | Nature reserve | 7.73 | 1.8 / 7.7 | 0.50 | 0 |
| wd:Q24024872 | Alcazaba y Murallas del Cerro de San Cristóbal | Spain | Landmark | 7.55 | 1.7 / 7.5 | 0.50 | 1 |
| wd:Q278512 | Cerrado | Brazil | Nature reserve | 8.47 | 2.7 / 8.5 | 0.50 | 1 |
| wd:Q134721311 | Cambodian Memorial Sites: From centres of repression to places of peace and reflection | Cambodia | Landmark | 8.99 | 3.3 / 9.0 | 0.50 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.30 | 2.5 / 8.1 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.30 | 2.5 / 8.1 | 1.00 | 1 |
| wd:Q3457508 | French Southern and Antarctic Lands nature reserve | France | Nature reserve | 6.53 | 3.0 / 8.6 | 0.80 | 1 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 7.17 | 1.6 / 7.2 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.2 / 7.8 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.52 | 2.1 / 7.6 | 0.80 | 0 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 6.43 | 3.0 / 8.5 | 0.80 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.55 | 2.1 / 7.5 | 0.50 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 8.15 | 2.7 / 8.2 | 0.30 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.39 | 2.6 / 8.1 | 1.00 | 1 |
| wd:Q695774 | Georgetown | United Kingdom | City | 7.00 | 1.5 / 7.0 | 0.50 | 0 |
| wd:Q543593 | SMS Dresden | United Kingdom | Dive site | 4.68 | 1.9 / 7.4 | 1.00 | 0 |
| wd:Q1969954 | Natural Bridge State Park | United States | State or regional park | 4.83 | 1.4 / 6.9 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 6.43 | 1.0 / 6.4 | 0.30 | 0 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 6.29 | 2.9 / 8.3 | 0.80 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.79 | 2.4 / 7.8 | 0.80 | 1 |
| wd:Q3575594 | Zion Wilderness | United States | Nature reserve | 7.16 | 3.8 / 9.2 | 0.80 | 1 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 6.79 | 1.4 / 6.8 | 0.50 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.99 | 1.6 / 7.0 | 0.80 | 0 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 6.16 | 2.8 / 8.2 | 0.80 | 0 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 6.16 | 2.8 / 8.2 | 0.80 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.67 | 2.3 / 7.7 | 0.50 | 1 |
| wd:Q3572639 | Yosemite Wilderness | United States | Nature reserve | 7.47 | 4.1 / 9.5 | 0.80 | 1 |
| wd:Q8011223 | Tolmin | Slovenia | City | 5.62 | 2.3 / 7.6 | 0.80 | 0 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.43 | 1.2 / 6.4 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.43 | 1.2 / 6.4 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.12 | 3.8 / 9.1 | 0.80 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q10589778 | Mount Elgons national park | Kenya | National park | 8.38 | 3.2 / 8.4 | 0.50 | 1 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.2 / 3.0 | 0.80 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.04 | 2.8 / 8.0 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 7.10 | 1.9 / 7.1 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.24 | 2.0 / 7.2 | 0.80 | 0 |
| wd:Q203476 | Srivijayapuram | India | City | 5.39 | 2.2 / 7.3 | 0.80 | 1 |
| wd:Q3364115 | Mount Washington State Park | United States | State or regional park | 5.68 | 2.5 / 7.6 | 0.80 | 0 |
| wd:Q3423293 | Lower Klamath National Wildlife Refuge | United States | Nature reserve | 4.71 | 1.5 / 6.7 | 0.80 | 0 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.08 | 6.1 / 1.0 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.42 | 3.4 / 1.0 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.31 | 3.3 / 1.0 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.29 | 3.3 / 1.0 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.19 | 3.2 / 1.0 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.17 | 3.2 / 1.0 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 3.15 | 3.1 / 1.0 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 3.15 | 3.1 / 1.0 | 0.10 | 1 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 3.15 | 3.1 / 1.0 | 0.10 | 0 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 3.15 | 3.1 / 1.0 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 3.06 | 3.1 / 1.0 | 0.10 | 1 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 3.06 | 3.1 / 1.0 | 0.10 | 0 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 3.06 | 3.1 / 1.0 | 0.10 | 1 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 3.00 | 3.0 / 1.0 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 2.98 | 3.0 / 1.0 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 2.96 | 3.0 / 1.0 | 0.10 | 1 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 2.94 | 2.9 / 1.0 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 2.92 | 2.9 / 1.0 | 0.10 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 2.90 | 2.9 / 1.0 | 0.10 | 0 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 2.88 | 2.9 / 1.0 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 2.88 | 2.9 / 1.0 | 0.10 | 1 |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | Marine protected area | 2.87 | 3.9 / 1.8 | 0.20 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 2.83 | 2.8 / 1.0 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 2.83 | 2.8 / 1.0 | 0.10 | 1 |
| wd:Q884758 | Upper Bavarian Forest Nature Park | Germany | State or regional park | 2.83 | 2.8 / 1.0 | 0.10 | 0 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 2.81 | 2.8 / 1.0 | 0.10 | 0 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 2.81 | 2.8 / 1.0 | 0.10 | 1 |
| wd:Q21539804 | Kay Rala Xanana Gusmão National Park | Timor-Leste | National park | 2.79 | 2.8 / 1.0 | 0.10 | 1 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 2.75 | 2.8 / 1.0 | 0.10 | 0 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 2.75 | 2.8 / 1.0 | 0.10 | 1 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.87 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.76 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.75 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.69 | 9.6 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.66 | 9.3 / 10.0 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.65 | 9.3 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.64 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.60 | 9.6 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.59 | 9.4 / 9.8 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.58 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.48 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.47 | 8.9 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.43 | 9.2 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.42 | 9.1 / 9.8 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.42 | 9.4 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.40 | 9.3 / 9.5 | 1.00 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.35 | 9.4 / - | 0.50 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.35 | 9.1 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.33 | 9.1 / 9.6 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.25 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.22 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.21 | 9.1 / 9.3 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.14 | 9.0 / 9.3 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.10 | 8.7 / 9.5 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 9.09 | 8.7 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 9.07 | 8.8 / 9.3 | 1.00 | 0 |
| wd:Q183562 | Umayyad Mosque | Syria | Sacred place | 9.06 | 8.8 / 9.3 | 1.00 | 0 |
| wd:Q390275 | Bran Castle | Romania | Castle | 9.06 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 9.06 | 8.7 / 9.4 | 1.00 | 0 |
| wd:Q9213 | Lumbini | Nepal | Sacred place | 9.04 | 8.6 / 9.5 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1630749 | Hot Springs State Park | United States | State or regional park | 3.62 | 3.2 / 4.1 | 0.60 | 1 |
| wd:Q200733 | Nikšić | Montenegro | City | 3.62 | 3.4 / 4.0 | 0.80 | 1 |
| wd:Q328518 | Armenia | Colombia | City | 3.62 | 3.0 / 4.3 | 1.00 | 1 |
| wd:Q946384 | Ibarra | Ecuador | City | 3.62 | 2.2 / 4.5 | 0.80 | 1 |
| wd:Q180215 | Macapá | Brazil | City | 3.62 | 2.7 / 4.6 | 1.00 | 1 |
| wd:Q1968999 | Restinga de Jurubatiba National Park | Brazil | National park | 3.62 | 3.3 / 3.9 | 0.60 | 1 |
| wd:Q5263873 | Deseret Peak Wilderness | United States | Nature reserve | 3.62 | 1.8 / 3.6 | 0.30 | 1 |
| wd:Q6083013 | Island Beach State Park | United States | State or regional park | 3.62 | 3.2 / 3.9 | 0.80 | 1 |
| wd:Q1089516 | Mária Valéria Bridge | Hungary | Landmark | 3.61 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q1885849 | Bamingui-Bangoran National Park and Biosphere Reserve | Central African Republic | National park | 3.61 | 3.1 / 4.1 | 0.60 | 1 |
| wd:Q2566561 | Whatipu Beach | New Zealand | Beach | 3.61 | 3.2 / 4.0 | 0.60 | 1 |
| wd:Q4898101 | Bethpage State Park | United States | State or regional park | 3.61 | 3.1 / 4.2 | 0.60 | 1 |
| wd:Q82128 | Temuco | Chile | City | 3.61 | 3.0 / 4.2 | 1.00 | 1 |
| wd:Q1764854 | Cabo Orange National Park | Brazil | National park | 3.61 | 3.3 / 3.9 | 0.60 | 1 |
| wd:Q17053782 | Miri-Sibuti Coral Reef National Park | Malaysia | National park | 3.61 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q5039480 | Cariboo Mountains Provincial Park | Canada | State or regional park | 3.61 | 3.6 / 3.6 | 0.60 | 1 |
| wd:Q1093592 | Carpenters' Hall | United States | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q1241943 | Narragansett Bay | United States | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q1435790 | Fontainebleau Miami Beach | United States | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q2068997 | Alexander Hamilton U.S. Custom House | United States | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q24861 | Albany | United States | City | 3.60 | 2.6 / 4.6 | 1.00 | 1 |
| wd:Q28218 | Baton Rouge | United States | City | 3.60 | 2.6 / 4.6 | 1.00 | 1 |
| wd:Q324541 | Eldey | Iceland | Nature reserve | 3.60 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q3325973 | Neris Regional Park | Lithuania | State or regional park | 3.60 | 2.9 / 4.3 | 0.60 | 1 |
| wd:Q41087 | Raleigh | United States | City | 3.60 | 2.6 / 4.6 | 1.00 | 1 |
| wd:Q797693 | Dzharylhach National Nature Park | Ukraine | National park | 3.60 | 3.5 / 3.8 | 0.60 | 1 |
| wd:Q1164803 | Deua National Park | Australia | National park | 3.60 | 3.5 / 3.7 | 0.60 | 1 |
| wd:Q1206843 | Devils Punch Bowl State Natural Area | United States | State or regional park | 3.59 | 3.7 / 3.5 | 0.60 | 1 |
| wd:Q388928 | Yukon–Charley Rivers National Preserve | United States | National park | 3.59 | 3.5 / 3.8 | 0.80 | 1 |
| wd:Q4845617 | Guatopo National Park | Venezuela | National park | 3.59 | 3.4 / 3.8 | 0.60 | 1 |

## Preset `diag-rg-rc-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "diagnostic": true, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "diagnostic: same as balanced-7500 but only rg and rc (rgc, rcc weight 0), to test whether category-relative ratings inflate shares", "ratingWeights": {"rc": 0.5, "rcc": 0.0, "rg": 0.5, "rgc": 0.0}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.56
- Featured total: **7508** (by score 7494, added by minimum guarantees 0, forced in by overrides 14, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 7500, real count by score 7494 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.59 | 26 | 7463 | yes |
| 4.58 | 2 | 7465 | yes |
| 4.57 | 28 | 7493 | yes |
| 4.56 | 1 | 7494 | yes |
| 4.55 | 193 | 7687 | no |
| 4.54 | 1 | 7688 | no |
| 4.53 | 1 | 7689 | no |


- Information only: UNESCO places 1100, left out by this preset 138; named-art places 50, left out by score alone (before overrides) 14, left out finally 0
- Overlap with old feat (information only): old 8579; both 4840; only new 2668; only old 3739

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 710 / 4777 | 15% |
| Canada | 255 / 1684 | 15% |
| Australia | 211 / 1158 | 18% |
| People's Republic of China | 214 / 584 | 37% |
| Italy | 265 / 515 | 51% |
| France | 303 / 501 | 60% |
| Spain | 208 / 433 | 48% |
| Russia | 162 / 418 | 39% |
| United Kingdom | 222 / 377 | 59% |
| India | 216 / 372 | 58% |
| Brazil | 151 / 362 | 42% |
| Germany | 193 / 349 | 55% |
| Japan | 165 / 323 | 51% |
| Turkey | 133 / 281 | 47% |
| Thailand | 73 / 262 | 28% |
| Slovenia | 37 / 240 | 15% |
| Mexico | 112 / 187 | 60% |
| Greece | 117 / 173 | 68% |
| Ukraine | 71 / 171 | 42% |
| Indonesia | 67 / 165 | 41% |
| Norway | 73 / 163 | 45% |
| Philippines | 45 / 150 | 30% |
| Sweden | 52 / 146 | 36% |
| Iran | 68 / 138 | 49% |
| Israel | 58 / 134 | 43% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| United States | 710 / 4777 | 15% |
| Canada | 255 / 1684 | 15% |
| Slovenia | 37 / 240 | 15% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Australia | 211 / 1158 | 18% |
| North Macedonia | 18 / 98 | 18% |
| Algeria | 17 / 83 | 20% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 88 | 22% |
| Moldova | 10 / 44 | 23% |
| Lithuania | 25 / 109 | 23% |
| Azerbaijan | 26 / 108 | 24% |
| South Sudan | 5 / 20 | 25% |
| Afghanistan | 12 / 45 | 27% |
| Angola | 10 / 37 | 27% |
| Libya | 9 / 33 | 27% |
| Thailand | 73 / 262 | 28% |
| Philippines | 45 / 150 | 30% |
| Peru | 34 / 110 | 31% |
| Dominican Republic | 15 / 47 | 32% |
| Mauritania | 7 / 21 | 33% |
| Honduras | 13 / 38 | 34% |

Country with zero featured (check manually, nothing is raised automatically): 1: Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 497 / 5988 | 8% |
| City | 1014 / 3769 | 27% |
| National park | 1424 / 3333 | 43% |
| Nature reserve | 313 / 1165 | 27% |
| Landmark | 741 / 1106 | 67% |
| Historic site | 710 / 853 | 83% |
| Museum | 531 / 729 | 73% |
| Lake | 283 / 539 | 53% |
| Waterfall | 212 / 421 | 50% |
| Sacred place | 379 / 405 | 94% |
| Beach | 144 / 289 | 50% |
| Ski resort | 136 / 244 | 56% |
| Airport | 59 / 243 | 24% |
| Mountain | 215 / 238 | 90% |
| Zoo or garden | 151 / 237 | 64% |
| Capital | 204 / 206 | 99% |
| Castle | 179 / 185 | 97% |
| Marine protected area | 59 / 176 | 34% |
| Cave | 110 / 169 | 65% |
| Entertainment park | 114 / 156 | 73% |
| Dive site | 14 / 100 | 14% |
| Lighthouse | 19 / 56 | 34% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5169 / 9815 | 53% |
| regional | 497 / 5988 | 8% |
| national | 1405 / 3306 | 42% |
| protected | 437 / 1498 | 29% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.45 | 5.5 / 0.9 | 0.10 | 0 |
| wd:Q1841445 | Pelican Island National Wildlife Refuge | United States | Nature reserve | 4.55 | 2.1 / 6.0 | 0.80 | 1 |
| wd:Q258559 | Alaska Peninsula National Wildlife Refuge | United States | Nature reserve | 4.55 | 1.9 / 6.1 | 0.80 | 1 |
| wd:Q1817735 | Bayanaul National Park | Kazakhstan | National park | 4.55 | 4.1 / 5.0 | 0.60 | 1 |
| wd:Q637237 | National Archaeological Museum | Italy | Museum | 4.55 | 4.1 / 5.0 | 0.60 | 0 |
| wd:Q1006457 | Ustaoset | Norway | Ski resort | 4.55 | 1.6 / 4.5 | 0.30 | 0 |
| wd:Q1012424 | Nakhon Si Thammarat | Thailand | City | 4.55 | 3.0 / 6.1 | 0.60 | 0 |
| wd:Q1017113 | Shimokita Hanto Quasi-National Park | Japan | State or regional park | 4.55 | 2.0 / 4.5 | 0.30 | 0 |
| wd:Q1020241 | Børgefjell National Park | Norway | National park | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q1021638 | Port Mathurin | Mauritius | City | 4.55 | 2.7 / 6.4 | 0.60 | 0 |
| wd:Q105624140 | Parangtritis Beach | Indonesia | Beach | 4.55 | 3.6 / 5.5 | 0.60 | 0 |
| wd:Q1071023 | Tsugaru Quasi-National Park | Japan | State or regional park | 4.55 | 1.6 / 4.5 | 0.30 | 0 |
| wd:Q1071028 | Tanzawa-Ōyama Quasi-National Park | Japan | State or regional park | 4.55 | 2.0 / 4.5 | 0.30 | 0 |
| wd:Q1071139 | Nichinan Kaigan Quasi-National Park | Japan | State or regional park | 4.55 | 1.6 / 4.5 | 0.30 | 0 |
| wd:Q1072511 | Chōkai Quasi-National Park | Japan | State or regional park | 4.55 | 2.0 / 4.5 | 0.30 | 0 |
| wd:Q1072585 | Oga Quasi-National Park | Japan | State or regional park | 4.55 | 2.5 / 4.5 | 0.30 | 0 |
| wd:Q1072765 | Iki-Tsushima Quasi-National Park | Japan | State or regional park | 4.55 | 2.0 / 4.5 | 0.30 | 0 |
| wd:Q1072799 | Muroto-Anan Kaigan Quasi-National Park | Japan | State or regional park | 4.55 | 1.6 / 4.5 | 0.30 | 0 |
| wd:Q1072878 | Tsurugisan Quasi-National Park | Japan | State or regional park | 4.55 | 2.0 / 4.5 | 0.30 | 0 |
| wd:Q1073135 | Minami Bōsō Quasi-National Park | Japan | State or regional park | 4.55 | 1.6 / 4.5 | 0.30 | 0 |
| wd:Q1076666 | Khosrov State Reserve | Armenia | Nature reserve | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q10806542 | Mỹ Tho | Vietnam | City | 4.55 | 3.0 / 6.1 | 0.60 | 0 |
| wd:Q108531545 | Wairarapa Moana Wetlands | New Zealand | State or regional park | 4.55 | 1.8 / 4.5 | 0.30 | 0 |
| wd:Q108907996 | Omo forest reserve | Nigeria | National park | 4.55 | 1.1 / 4.5 | 0.30 | 1 |
| wd:Q109356 | Hamhung | North Korea | City | 4.55 | 2.7 / 6.4 | 0.60 | 0 |
| wd:Q10993300 | Seaside Regional Park | Lithuania | State or regional park | 4.55 | 2.4 / 4.5 | 0.30 | 1 |
| wd:Q1101379 | Ruacana Falls | Angola | Waterfall | 4.55 | 3.0 / 6.1 | 0.60 | 0 |
| wd:Q110516565 | Imphal Peace Museum | India | Museum | 4.55 | 2.3 / 4.5 | 0.30 | 0 |
| wd:Q112114452 | Ulytau national park | Kazakhstan | National park | 4.55 | 2.7 / 4.5 | 0.30 | 1 |
| wd:Q11291936 | Oshinkoshin Falls | Japan | Waterfall | 4.55 | 1.4 / 4.5 | 0.30 | 0 |
| wd:Q1164871 | Mutawintji National Park | Australia | National park | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q1196295 | Lake Shikotsu | Japan | Lake | 4.55 | 3.2 / 5.9 | 0.60 | 0 |
| wd:Q1203756 | Lake Yamanaka | Japan | Lake | 4.55 | 3.2 / 5.9 | 0.60 | 0 |
| wd:Q12183776 | Castle Clinton National Monument | United States | Landmark | 4.55 | 3.6 / 5.5 | 1.00 | 0 |
| wd:Q1218874 | Novohrad – Nograd Geopark | Hungary | State or regional park | 4.55 | 2.5 / 4.5 | 0.30 | 0 |
| wd:Q1277657 | Hovden | Norway | Ski resort | 4.55 | 2.7 / 6.4 | 0.60 | 0 |
| wd:Q1287859 | Mussenden Temple | United Kingdom | Landmark | 4.55 | 4.5 / - | 0.50 | 0 |
| wd:Q131155425 | Ramon Colors National Park | Israel | National park | 4.55 | 2.5 / 4.5 | 0.30 | 1 |
| wd:Q1313342 | Sierra Mazateca | Mexico | Nature reserve | 4.55 | 2.7 / 4.5 | 0.30 | 0 |
| wd:Q1322836 | Doi Phu Kha National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |
| wd:Q1335466 | Llyn Tegid | United Kingdom | Lake | 4.55 | 3.0 / 6.1 | 0.60 | 0 |
| wd:Q1340614 | Griffith Park | United States | Landmark | 4.55 | 4.5 / - | 0.50 | 1 |
| wd:Q1404574 | Femundsmarka National Park | Norway | National park | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q140877582 | Tynwald National Park and Arboretum | Isle of Man | National park | 4.55 | 2.7 / 4.5 | 0.30 | 1 |
| wd:Q1424460 | Ubari | Libya | City | 4.55 | 2.7 / 6.4 | 0.60 | 0 |
| wd:Q14375 | Lake Neuchâtel | Switzerland | Lake | 4.55 | 3.0 / 6.1 | 1.00 | 0 |
| wd:Q1500087 | Geopark Ries | Germany | State or regional park | 4.55 | 3.6 / 5.5 | 0.60 | 0 |
| wd:Q15114 | Zurich Airport | Switzerland | Airport | 4.55 | 4.8 / 4.3 | 1.00 | 1 |
| wd:Q1517688 | Jotapata | Israel | National park | 4.55 | 2.3 / 4.5 | 0.30 | 1 |
| wd:Q1519989 | Thung Salaeng Luang National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.39 | 2.0 / 2.7 | 1.00 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 3.07 | 2.5 / 3.6 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.32 | 2.7 / 4.3 | 0.80 | 1 |
| wd:Q319654 | LaGuardia Airport | United States | Airport | 3.48 | 3.3 / 3.6 | 1.00 | 1 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 3.52 | 3.2 / 3.9 | 1.00 | 1 |
| wd:Q912916 | Phoenix Sky Harbor International Airport | United States | Airport | 3.57 | 2.7 / 4.4 | 1.00 | 1 |
| wd:Q8703 | London Gatwick Airport | United Kingdom | Airport | 3.66 | 3.5 / 3.9 | 1.00 | 1 |
| wd:Q31683747 | Mount Sunday | New Zealand | Landmark | 3.86 | 3.9 / - | 0.50 | 1 |
| wd:Q289972 | Geneva International Airport | Switzerland | Airport | 3.86 | 3.9 / 3.9 | 1.00 | 1 |
| wd:Q615337 | Mount Mitchell | United States | Mountain | 4.15 | 3.0 / 6.1 | 0.80 | 1 |
| wd:Q18013 | Sacramento | United States | City | 4.23 | 3.1 / 6.1 | 0.80 | 1 |
| wd:Q16682903 | Oleshky Sands National Nature Park | Ukraine | National park | 4.43 | 2.7 / 6.1 | 0.60 | 1 |
| wd:Q3885480 | Ordino | Andorra | City | 4.56 | 3.6 / 6.1 | 0.80 | 0 |
| wd:Q918211 | Mbam Djerem National Park | Cameroon | National park | 4.57 | 3.0 / 6.2 | 0.60 | 1 |
| wd:Q828918 | El Palmar National Park | Argentina | National park | 4.57 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q540250 | Washington-on-the-Brazos | United States | State or regional park | 4.57 | 3.4 / 5.7 | 1.00 | 1 |
| wd:Q4362259 | Orda Cave | Russia | Cave | 4.57 | 3.6 / 5.5 | 0.60 | 0 |
| wd:Q384788 | Ministro Pistarini International Airport | Argentina | Airport | 4.57 | 3.4 / 5.7 | 1.00 | 0 |
| wd:Q320015 | Pasto | Colombia | City | 4.57 | 3.0 / 6.2 | 1.00 | 1 |
| wd:Q2580089 | Djurdjura National Park | Algeria | National park | 4.57 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q1051476 | KV7 | Egypt | Landmark | 4.57 | 3.4 / 5.7 | 0.60 | 0 |
| wd:Q103377 | Alexandrov | Russia | Historic site | 4.57 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q2170687 | Rowley Shoals Marine Park | Australia | Marine protected area | 4.57 | 3.2 / 6.0 | 0.60 | 0 |
| wd:Q12061017 | Kinzua Bridge State Park | United States | State or regional park | 4.57 | 3.5 / 5.6 | 1.00 | 0 |
| wd:Q880724 | Blackbuck National Park | India | National park | 4.57 | 3.5 / 6.4 | 0.80 | 1 |
| wd:Q72818 | Haiphong | Vietnam | City | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q6113737 | Jack London State Historic Park | United States | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q5589777 | Governors Island National Monument | United States | Landmark | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q4841007 | Badlands Wilderness | United States | Nature reserve | 4.57 | 1.8 / 6.2 | 0.80 | 1 |
| wd:Q3312744 | Sea Life London Aquarium | United Kingdom | Zoo or garden | 4.57 | 3.6 / 6.1 | 0.80 | 0 |
| wd:Q2665933 | Snowbasin | United States | Ski resort | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q2566990 | White River National Forest | United States | Nature reserve | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q21933611 | Parramatta Park | Australia | State or regional park | 4.57 | 3.2 / 5.4 | 0.80 | 0 |
| wd:Q2170717 | Roxborough State Park | United States | State or regional park | 4.57 | 3.2 / 5.4 | 0.80 | 0 |
| wd:Q16890300 | Chihsingtan Beach | Taiwan | Beach | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q156711 | Uzhhorod | Ukraine | City | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q1131688 | Coquihalla Canyon Provincial Park | Canada | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q1128074 | Yuma Territorial Prison | United States | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q1121848 | Quoddy Head State Park | United States | State or regional park | 4.57 | 3.4 / 5.3 | 0.80 | 0 |
| wd:Q1069148 | Chelsea Physic Garden | United Kingdom | Zoo or garden | 4.57 | 3.6 / 6.1 | 0.80 | 0 |
| wd:Q1024971 | Cabrillo National Monument | United States | Landmark | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q5354093 | Eldorado Canyon State Park | United States | State or regional park | 4.58 | 3.3 / 5.4 | 0.80 | 0 |
| wd:Q1475 | Quezon City | Philippines | City | 4.58 | 3.9 / 5.8 | 0.80 | 1 |
| wd:Q211516 | Võrtsjärv | Estonia | Lake | 4.59 | 3.4 / 6.5 | 0.80 | 0 |
| wd:Q770357 | Sohoton Natural Bridge National Park | Philippines | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q705557 | Art Gallery of South Australia | Australia | Museum | 4.59 | 3.2 / 6.0 | 1.00 | 0 |
| wd:Q6904489 | Montauk Point State Park | United States | State or regional park | 4.59 | 3.4 / 5.8 | 1.00 | 0 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.64 | 2.3 / 8.6 | 0.50 | 1 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.07 | 6.1 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.05 | 7.0 / 0.9 | 0.50 | 0 |
| wd:Q26087 | Tromsø Municipality | Norway | City | 7.33 | 3.6 / 9.5 | 0.80 | 0 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 7.82 | 2.0 / 7.8 | 0.50 | 1 |
| wd:Q3326033 | Mount Rainier Wilderness | United States | Nature reserve | 6.08 | 2.5 / 8.2 | 0.80 | 1 |
| wd:Q4883649 | Belle Isle State Park | United States | State or regional park | 6.59 | 0.9 / 6.6 | 0.50 | 0 |
| wd:Q557383 | Deir al-Balah | Palestine | City | 5.77 | 2.3 / 7.9 | 0.80 | 1 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.36 | 6.4 / 0.9 | 0.30 | 0 |
| wd:Q24024872 | Alcazaba y Murallas del Cerro de San Cristóbal | Spain | Landmark | 7.05 | 1.6 / 7.0 | 0.50 | 1 |
| wd:Q256933 | Mesa Verde Wilderness | United States | Nature reserve | 6.82 | 1.4 / 6.8 | 0.50 | 1 |
| wd:Q543593 | SMS Dresden | United Kingdom | Dive site | 4.32 | 1.6 / 7.0 | 1.00 | 0 |
| wd:Q134721311 | Cambodian Memorial Sites: From centres of repression to places of peace and reflection | Cambodia | Landmark | 8.77 | 3.4 / 8.8 | 0.50 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.18 | 2.5 / 7.9 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.18 | 2.5 / 7.9 | 1.00 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.82 | 2.1 / 7.5 | 1.00 | 1 |
| wd:Q278512 | Cerrado | Brazil | Nature reserve | 8.09 | 2.7 / 8.1 | 0.50 | 1 |
| wd:Q3575594 | Zion Wilderness | United States | Nature reserve | 6.73 | 3.4 / 8.7 | 0.80 | 1 |
| wd:Q3457508 | French Southern and Antarctic Lands nature reserve | France | Nature reserve | 6.05 | 2.7 / 8.0 | 0.80 | 1 |
| wd:Q3572639 | Yosemite Wilderness | United States | Nature reserve | 7.16 | 3.9 / 9.1 | 0.80 | 1 |
| wd:Q5683178 | Havasu Wilderness | United States | Nature reserve | 6.91 | 1.6 / 6.9 | 0.50 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.63 | 1.4 / 6.6 | 0.80 | 0 |
| wd:Q695774 | Georgetown | United Kingdom | City | 6.59 | 1.4 / 6.6 | 0.50 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.05 | 1.8 / 7.0 | 0.50 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.28 | 2.0 / 7.2 | 0.80 | 0 |
| wd:Q374748 | Jenin | Palestine | City | 5.30 | 2.7 / 7.9 | 1.00 | 1 |
| wd:Q155159 | SMS Cöln | United Kingdom | Dive site | 4.50 | 2.0 / 7.0 | 1.00 | 0 |
| wd:Q16665897 | Metropolis of Lyon | France | City | 5.27 | 2.7 / 7.8 | 1.00 | 1 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 5.91 | 2.7 / 7.8 | 0.80 | 0 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.64 | 1.6 / 6.6 | 0.50 | 1 |
| wd:Q10589778 | Mount Elgons national park | Kenya | National park | 8.18 | 3.2 / 8.2 | 0.50 | 1 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 5.85 | 2.7 / 7.7 | 0.80 | 0 |
| wd:Q498153 | Edinburgh of the Seven Seas | United Kingdom | City | 4.55 | 2.0 / 7.0 | 1.00 | 1 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 5.85 | 2.7 / 7.7 | 0.80 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.73 | 2.7 / 7.7 | 0.30 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.27 | 2.3 / 7.3 | 0.50 | 1 |
| wd:Q698414 | SMS Kaiser | United Kingdom | Dive site | 4.09 | 1.6 / 6.6 | 1.00 | 0 |
| wd:Q3079045 | Forêt domaniale de Verdun | France | Nature reserve | 4.69 | 1.6 / 6.5 | 0.80 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.57 | 2.5 / 7.4 | 0.80 | 1 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 5.77 | 2.7 / 7.6 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 5.77 | 0.9 / 5.8 | 0.30 | 0 |
| wd:Q26270929 | Courchevel | France | Ski resort | 6.65 | 3.6 / 8.5 | 0.80 | 0 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 5.95 | 1.1 / 6.0 | 0.50 | 0 |
| wd:Q2603814 | World Heritage Rock Art Centre - Alta Museum | Norway | Museum | 6.39 | 3.4 / 8.2 | 0.80 | 0 |
| wd:Q728230 | Geilo | Norway | Ski resort | 6.39 | 3.4 / 8.2 | 0.80 | 0 |
| wd:Q1072760 | Zaō Quasi-National Park | Japan | State or regional park | 7.27 | 2.5 / 7.3 | 0.50 | 0 |
| wd:Q154002 | Melekeok | Palau | City | 3.98 | 1.6 / 6.4 | 0.60 | 0 |
| wd:Q179431 | Road Town | United Kingdom | City | 4.66 | 2.3 / 7.0 | 1.00 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.30 | 0.9 / 5.7 | 0.60 | 0 |
| wd:Q2642108 | Bonaire National Marine Park | Kingdom of the Netherlands | National park | 7.30 | 4.3 / 9.1 | 0.80 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.45 | 5.5 / 0.9 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 3.41 | 3.4 / 0.9 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 3.41 | 3.4 / 0.9 | 0.10 | 1 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.41 | 3.4 / 0.9 | 0.10 | 0 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 3.18 | 3.2 / 0.9 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 3.18 | 3.2 / 0.9 | 0.10 | 1 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.18 | 3.2 / 0.9 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 2.95 | 3.0 / 0.9 | 0.10 | 0 |
| wd:Q21539804 | Kay Rala Xanana Gusmão National Park | Timor-Leste | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 2.95 | 3.0 / 0.9 | 0.10 | 0 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 2.95 | 3.0 / 0.9 | 0.10 | 0 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 2.95 | 3.0 / 0.9 | 0.10 | 0 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 2.95 | 3.0 / 0.9 | 0.10 | 1 |
| wd:Q10345017 | Serra do Aracá State Park | Brazil | State or regional park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1109041 | Manda National Park | Chad | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q132891238 | Anacaona National Park | Dominican Republic | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q139559732 | Cabo Cabrón National Park | Dominican Republic | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1588750 | Furna Feia National Park | Brazil | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q16668926 | Sacromonte National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q17265421 | Campos Amazônicos National Park | Brazil | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q1764926 | Fuentes Brotantes de Tlalpan National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.84 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.70 | 9.7 / 9.7 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.55 | 9.1 / 10.0 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.55 | 9.5 / - | 0.50 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.52 | 9.3 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.43 | 9.1 / 9.8 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.43 | 9.2 / 9.6 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.32 | 9.2 / 9.4 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.32 | 9.1 / 9.5 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.32 | 8.6 / 10.0 | 1.00 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.32 | 9.3 / - | 0.50 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.32 | 9.3 / - | 0.50 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.30 | 9.1 / 9.5 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.27 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.25 | 8.9 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.14 | 8.9 / 9.4 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.09 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q116170766 | Madrid city | Spain | City | 9.06 | 8.0 / 9.7 | 0.80 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.05 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.00 | 8.8 / 9.2 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 8.98 | 8.4 / 9.5 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 8.98 | 8.4 / 9.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 8.98 | 8.4 / 9.5 | 1.00 | 0 |
| wd:Q643098 | Shah Mosque | Iran | Landmark | 8.86 | 8.6 / 9.1 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.86 | 8.6 / 9.1 | 1.00 | 0 |
| wd:Q9213 | Lumbini | Nepal | Sacred place | 8.86 | 8.2 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.84 | 8.5 / 9.2 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1841445 | Pelican Island National Wildlife Refuge | United States | Nature reserve | 4.55 | 2.1 / 6.0 | 0.80 | 1 |
| wd:Q258559 | Alaska Peninsula National Wildlife Refuge | United States | Nature reserve | 4.55 | 1.9 / 6.1 | 0.80 | 1 |
| wd:Q1817735 | Bayanaul National Park | Kazakhstan | National park | 4.55 | 4.1 / 5.0 | 0.60 | 1 |
| wd:Q1020241 | Børgefjell National Park | Norway | National park | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q1076666 | Khosrov State Reserve | Armenia | Nature reserve | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q108907996 | Omo forest reserve | Nigeria | National park | 4.55 | 1.1 / 4.5 | 0.30 | 1 |
| wd:Q10993300 | Seaside Regional Park | Lithuania | State or regional park | 4.55 | 2.4 / 4.5 | 0.30 | 1 |
| wd:Q112114452 | Ulytau national park | Kazakhstan | National park | 4.55 | 2.7 / 4.5 | 0.30 | 1 |
| wd:Q1164871 | Mutawintji National Park | Australia | National park | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q131155425 | Ramon Colors National Park | Israel | National park | 4.55 | 2.5 / 4.5 | 0.30 | 1 |
| wd:Q1322836 | Doi Phu Kha National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |
| wd:Q1340614 | Griffith Park | United States | Landmark | 4.55 | 4.5 / - | 0.50 | 1 |
| wd:Q1404574 | Femundsmarka National Park | Norway | National park | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q140877582 | Tynwald National Park and Arboretum | Isle of Man | National park | 4.55 | 2.7 / 4.5 | 0.30 | 1 |
| wd:Q15114 | Zurich Airport | Switzerland | Airport | 4.55 | 4.8 / 4.3 | 1.00 | 1 |
| wd:Q1517688 | Jotapata | Israel | National park | 4.55 | 2.3 / 4.5 | 0.30 | 1 |
| wd:Q1519989 | Thung Salaeng Luang National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |
| wd:Q1536858 | Khao Phra Wihan National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |
| wd:Q15877 | Izola | Slovenia | City | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q1600845 | Reinheimen National Park | Norway | National park | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q170693 | Keflavík | Iceland | City | 4.55 | 3.2 / 5.9 | 0.60 | 1 |
| wd:Q1740891 | San Lorenzo Marine Archipelago National Park | Mexico | National park | 4.55 | 3.2 / 4.5 | 0.30 | 1 |
| wd:Q175708 | Doi Pha Hom Pok National Park | Thailand | National park | 4.55 | 3.0 / 6.1 | 0.60 | 1 |
| wd:Q180078 | Kermanshah | Iran | City | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q180103 | Ardabil | Iran | City | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q181578 | Qazvin | Iran | City | 4.55 | 2.7 / 6.4 | 0.60 | 1 |
| wd:Q185591 | Pietermaritzburg | South Africa | City | 4.55 | 3.4 / 5.7 | 0.60 | 1 |
| wd:Q189059 | Mytilene | Greece | City | 4.55 | 3.2 / 5.9 | 0.60 | 1 |
| wd:Q1894197 | Mount Barney National Park | Australia | National park | 4.55 | 3.3 / 5.8 | 0.60 | 1 |
| wd:Q194316 | Suvarnabhumi Airport | Thailand | Airport | 4.55 | 5.2 / 3.9 | 1.00 | 1 |

## Preset `superseded-quota-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "SUPERSEDED: earlier variant with hard quotas (2 per country, 5 per category); kept only for comparison", "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 5, "minPerCountry": 2, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "superseded": true, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.97
- Featured total: **7524** (by score 7506, added by minimum guarantees 3, forced in by overrides 15, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7277
- Needs review (no model knows the place; never featured by score): 4019
- Target 7500, real count by score 7506 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.0 | 42 | 7443 | yes |
| 4.99 | 23 | 7466 | yes |
| 4.98 | 23 | 7489 | yes |
| 4.97 | 17 | 7506 | yes |
| 4.96 | 8 | 7514 | no |
| 4.95 | 23 | 7537 | no |
| 4.94 | 32 | 7569 | no |


- Information only: UNESCO places 1100, left out by this preset 139; named-art places 50, left out by score alone (before overrides) 15, left out finally 0
- Overlap with old feat (information only): old 8579; both 4835; only new 2689; only old 3744

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 775 / 4777 | 16% |
| Canada | 261 / 1684 | 15% |
| Australia | 214 / 1158 | 18% |
| People's Republic of China | 236 / 584 | 40% |
| Italy | 266 / 515 | 52% |
| France | 312 / 501 | 62% |
| Spain | 210 / 433 | 48% |
| Russia | 157 / 418 | 38% |
| United Kingdom | 221 / 377 | 59% |
| India | 213 / 372 | 57% |
| Brazil | 153 / 362 | 42% |
| Germany | 191 / 349 | 55% |
| Japan | 164 / 323 | 51% |
| Turkey | 127 / 281 | 45% |
| Thailand | 74 / 262 | 28% |
| Slovenia | 38 / 240 | 16% |
| Mexico | 111 / 187 | 59% |
| Greece | 116 / 173 | 67% |
| Ukraine | 72 / 171 | 42% |
| Indonesia | 61 / 165 | 37% |
| Norway | 71 / 163 | 44% |
| Philippines | 44 / 150 | 29% |
| Sweden | 53 / 146 | 36% |
| Iran | 67 / 138 | 49% |
| Israel | 56 / 134 | 42% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 261 / 1684 | 15% |
| Slovenia | 38 / 240 | 16% |
| United States | 775 / 4777 | 16% |
| North Macedonia | 17 / 98 | 17% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Algeria | 15 / 83 | 18% |
| Australia | 214 / 1158 | 18% |
| Moldova | 9 / 44 | 20% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 88 | 22% |
| Angola | 8 / 37 | 22% |
| Lithuania | 24 / 109 | 22% |
| Azerbaijan | 26 / 108 | 24% |
| South Sudan | 5 / 20 | 25% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 74 / 262 | 28% |
| Philippines | 44 / 150 | 29% |
| Peru | 34 / 110 | 31% |
| Dominican Republic | 15 / 47 | 32% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 544 / 5988 | 9% |
| City | 977 / 3769 | 26% |
| National park | 1388 / 3333 | 42% |
| Nature reserve | 337 / 1165 | 29% |
| Landmark | 727 / 1106 | 66% |
| Historic site | 703 / 853 | 82% |
| Museum | 526 / 729 | 72% |
| Lake | 278 / 539 | 52% |
| Waterfall | 216 / 421 | 51% |
| Sacred place | 378 / 405 | 93% |
| Beach | 143 / 289 | 49% |
| Ski resort | 137 / 244 | 56% |
| Airport | 98 / 243 | 40% |
| Mountain | 214 / 238 | 90% |
| Zoo or garden | 156 / 237 | 66% |
| Capital | 204 / 206 | 99% |
| Castle | 179 / 185 | 97% |
| Marine protected area | 61 / 176 | 35% |
| Cave | 109 / 169 | 64% |
| Entertainment park | 113 / 156 | 72% |
| Dive site | 14 / 100 | 14% |
| Lighthouse | 22 / 56 | 39% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5151 / 9815 | 52% |
| regional | 544 / 5988 | 9% |
| national | 1370 / 3306 | 41% |
| protected | 459 / 1498 | 31% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q175404 | Alpsee | Germany | Lake | 4.96 | 4.5 / 5.8 | 0.80 | 0 |
| wd:Q321789 | Einstein Tower | Germany | Landmark | 4.96 | 4.5 / 5.8 | 0.80 | 0 |
| wd:Q688353 | Ethnological Museum Berlin | Germany | Museum | 4.96 | 4.5 / 5.8 | 0.80 | 0 |
| wd:Q384565 | Alappuzha Beach | India | Beach | 4.96 | 3.4 / 6.5 | 0.60 | 0 |
| wd:Q44217 | San Salvador de Jujuy | Argentina | City | 4.96 | 3.2 / 6.0 | 0.80 | 0 |
| wd:Q5523621 | Garner State Park | United States | State or regional park | 4.96 | 3.2 / 6.0 | 0.80 | 1 |
| wd:Q4068420 | Araguaia National Park | Brazil | National park | 4.96 | 3.6 / 6.3 | 0.60 | 1 |
| wd:Q6698805 | Ludington State Park | United States | State or regional park | 4.96 | 3.3 / 5.9 | 0.80 | 0 |
| wd:Q1335466 | Llyn Tegid | United Kingdom | Lake | 4.95 | 3.6 / 6.3 | 0.60 | 0 |
| wd:Q167862 | Taforalt Cave | Morocco | Cave | 4.95 | 3.4 / 6.5 | 0.60 | 0 |
| wd:Q1894197 | Mount Barney National Park | Australia | National park | 4.95 | 3.9 / 6.0 | 0.60 | 1 |
| wd:Q6025863 | Karatepe-Aslantaş National Park | Turkey | National park | 4.95 | 3.6 / 6.3 | 0.60 | 1 |
| wd:Q998997 | Mónsul Beach | Spain | Beach | 4.95 | 4.0 / 5.9 | 0.60 | 0 |
| wd:Q1194336 | Field of Mars | Russia | Landmark | 4.95 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q1577987 | Polytechnical Museum in Moscow | Russia | Museum | 4.95 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q1810964 | Walpole-Nornalup National Park | Australia | National park | 4.95 | 4.4 / 5.5 | 1.00 | 1 |
| wd:Q1979112 | Blue Mosque | Armenia | Sacred place | 4.95 | 4.3 / 5.6 | 1.00 | 1 |
| wd:Q2548788 | Terem Palace | Russia | Landmark | 4.95 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q461190 | Padre Island National Seashore | United States | National park | 4.95 | 4.3 / 5.6 | 1.00 | 1 |
| wd:Q559807 | Kubinka Tank Museum | Russia | Museum | 4.95 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q676093 | Tauride Palace | Russia | Landmark | 4.95 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q787298 | Deux Balés National Park | Burkina Faso | National park | 4.95 | 3.4 / 6.5 | 0.60 | 1 |
| wd:Q139743355 | Tessellated Pavement State Reserve | Australia | State or regional park | 4.95 | 3.2 / 6.0 | 0.80 | 0 |
| wd:Q1866643 | Lizard Lighthouse | United Kingdom | Lighthouse | 4.95 | 4.2 / 6.3 | 0.80 | 0 |
| wd:Q192369 | Lake İznik | Turkey | Lake | 4.95 | 4.2 / 6.3 | 0.80 | 0 |
| wd:Q192680 | New York Times Building | United States | Landmark | 4.95 | 4.2 / 6.3 | 0.80 | 1 |
| wd:Q503301 | Salton Sea | United States | Lake | 4.95 | 4.2 / 6.3 | 0.80 | 0 |
| wd:Q546221 | Trump International Hotel and Tower | United States | Landmark | 4.95 | 4.2 / 6.3 | 0.80 | 1 |
| wd:Q5135680 | Cloud Peak Wilderness | United States | Nature reserve | 4.95 | 2.7 / 6.3 | 0.80 | 0 |
| wd:Q214248 | Benguela | Angola | City | 4.95 | 3.8 / 5.6 | 0.80 | 0 |
| wd:Q3162686 | Manor d'Eyrignac Gardens | France | Zoo or garden | 4.95 | 4.7 / 5.3 | 0.80 | 0 |
| wd:Q4393351 | Repetek Biosphere State Reserve | Turkmenistan | Nature reserve | 4.94 | 3.6 / 6.3 | 0.60 | 0 |
| wd:Q620407 | Wigry National Park | Poland | National park | 4.94 | 4.0 / 5.9 | 0.60 | 1 |
| wd:Q849786 | Trajan's Bridge | Romania | Landmark | 4.94 | 4.0 / 5.9 | 0.60 | 0 |
| wd:Q12062240 | Muzhappilangad Beach | India | Beach | 4.94 | 3.3 / 6.5 | 0.60 | 0 |
| wd:Q14375 | Lake Neuchâtel | Switzerland | Lake | 4.94 | 3.6 / 6.3 | 1.00 | 0 |
| wd:Q1517567 | Taka Bone Rate National Park | Indonesia | National park | 4.94 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q1702815 | Weerribben-Wieden National Park | Kingdom of the Netherlands | National park | 4.94 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q2580424 | Creswell Crags | United Kingdom | Cave | 4.94 | 3.6 / 6.3 | 0.60 | 0 |
| wd:Q2669590 | Portugal dos Pequenitos | Portugal | Entertainment park | 4.94 | 4.4 / 5.9 | 0.80 | 0 |
| wd:Q744001 | Tarxien | Malta | City | 4.94 | 3.3 / 6.5 | 0.60 | 0 |
| wd:Q24953273 | Amvrakikos Wetlands National Park | Greece | National park | 4.94 | 3.7 / 6.2 | 0.60 | 0 |
| wd:Q6799898 | Sierra del Lacandón | Guatemala | National park | 4.94 | 3.7 / 6.2 | 0.60 | 1 |
| wd:Q935991 | Idaean Cave | Greece | Cave | 4.94 | 3.7 / 6.2 | 0.60 | 0 |
| wd:Q1500087 | Geopark Ries | Germany | State or regional park | 4.94 | 4.1 / 5.8 | 0.60 | 0 |
| wd:Q1970642 | Siebengebirge Nature Park | Germany | State or regional park | 4.94 | 4.1 / 5.8 | 0.60 | 0 |
| wd:Q278616 | Thuringian Forest Nature Park | Germany | State or regional park | 4.94 | 4.1 / 5.8 | 0.60 | 0 |
| wd:Q314045 | Spreepark | Germany | Entertainment park | 4.94 | 4.1 / 5.8 | 0.60 | 0 |
| wd:Q1121835 | Wouda pumping station | Kingdom of the Netherlands | Historic site | 4.94 | 4.0 / 6.5 | 0.80 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1220518 | Diego Martin | Trinidad and Tobago | City | 3.16 | 2.2 / 4.1 | 0.60 | 0 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.68 | 3.2 / 4.5 | 0.80 | 1 |
| wd:Q31683747 | Mount Sunday | New Zealand | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q3267362 | Hillsborough | Grenada | City | 4.08 | 2.0 / 6.2 | 0.60 | 0 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 3.7 / 4.7 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 3.9 / 4.7 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 3.9 / 4.7 | 1.00 | 1 |
| wd:Q18013 | Sacramento | United States | City | 4.43 | 3.3 / 6.3 | 0.80 | 1 |
| wd:Q615337 | Mount Mitchell | United States | Mountain | 4.45 | 3.4 / 6.3 | 0.80 | 1 |
| wd:Q140877582 | Tynwald National Park and Arboretum | Isle of Man | National park | 4.55 | 2.8 / 4.5 | 0.30 | 1 |
| wd:Q477677 | Boryspil International Airport | Ukraine | Airport | 4.58 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q8703 | London Gatwick Airport | United Kingdom | Airport | 4.60 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q319654 | LaGuardia Airport | United States | Airport | 4.63 | 4.5 / 4.7 | 1.00 | 1 |
| wd:Q156711 | Uzhhorod | Ukraine | City | 4.84 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q16682903 | Oleshky Sands National Nature Park | Ukraine | National park | 4.84 | 3.4 / 6.3 | 0.60 | 1 |
| wd:Q289972 | Geneva International Airport | Switzerland | Airport | 4.86 | 4.9 / 4.9 | 1.00 | 1 |
| wd:Q912916 | Phoenix Sky Harbor International Airport | United States | Airport | 4.87 | 3.9 / 5.8 | 1.00 | 1 |
| wd:Q179431 | Road Town | United Kingdom | City | 4.97 | 2.7 / 7.2 | 1.00 | 1 |
| wd:Q839630 | Koryaksky | Russia | Mountain | 4.97 | 4.2 / 5.7 | 0.60 | 0 |
| wd:Q738716 | Kenozero National Park | Russia | National park | 4.97 | 4.2 / 5.7 | 0.60 | 1 |
| wd:Q3888315 | Pribaikalsky National Park | Russia | National park | 4.97 | 4.2 / 5.7 | 0.60 | 1 |
| wd:Q14711842 | Mount Timpanogos Wilderness | United States | Nature reserve | 4.97 | 2.6 / 6.4 | 0.80 | 1 |
| wd:Q3043 | Belmopan | Belize | Capital | 4.97 | 3.0 / 7.0 | 1.00 | 1 |
| wd:Q893407 | Border Ranges National Park | Australia | National park | 4.97 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q85787055 | Five-country Biosphere Reserve Mura-Drava-Danube | Austria | Nature reserve | 4.97 | 3.9 / 6.0 | 0.60 | 1 |
| wd:Q702726 | Jewish Museum | Kingdom of the Netherlands | Museum | 4.97 | 4.0 / 6.5 | 0.80 | 0 |
| wd:Q1010032 | Bunya Mountains National Park | Australia | National park | 4.97 | 3.2 / 6.0 | 0.80 | 1 |
| wd:Q1236908 | Gizo | Solomon Islands | City | 4.97 | 4.0 / 5.9 | 0.60 | 0 |
| wd:Q7450805 | Senkelle Swayne's Hartebeest Sanctuary | Ethiopia | National park | 4.97 | 2.7 / 5.0 | 0.30 | 1 |
| wd:Q828918 | El Palmar National Park | Argentina | National park | 4.97 | 4.1 / 5.8 | 0.60 | 1 |
| wd:Q1190657 | Museo Poldi Pezzoli | Italy | Museum | 4.97 | 4.2 / 6.2 | 0.80 | 0 |
| wd:Q2509245 | Giza Zoo | Egypt | Zoo or garden | 4.97 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q466835 | Washington Dulles International Airport | United States | Airport | 4.97 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q319104 | Röthbach Waterfall | Germany | Waterfall | 4.97 | 4.1 / 5.8 | 0.60 | 0 |
| wd:Q42751 | Palikir | Federated States of Micronesia | Capital | 4.98 | 2.9 / 6.2 | 0.80 | 0 |
| wd:Q24953272 | Dadia-Lefkimi-Soufli Forest National Park | Greece | National park | 4.98 | 3.8 / 6.2 | 0.60 | 1 |
| wd:Q662173 | Mabira Forest | Uganda | Nature reserve | 4.98 | 3.7 / 6.3 | 0.60 | 0 |
| wd:Q6399178 | Khakaborazi National Park | Myanmar | National park | 4.98 | 3.4 / 6.5 | 0.60 | 1 |
| wd:Q5681288 | Hateg Country Dinosaur Geopark | Romania | State or regional park | 4.98 | 4.0 / 5.9 | 0.60 | 0 |
| wd:Q5453179 | First Landing State Park | United States | State or regional park | 4.98 | 3.6 / 5.8 | 0.80 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.4 / 7.6 | 1.00 | 1 |
| wd:Q2469996 | Domogled-Valea Cernei National Park | Romania | National park | 4.98 | 4.0 / 5.9 | 0.60 | 1 |
| wd:Q223499 | Stockholm Arlanda Airport | Sweden | Airport | 4.98 | 5.0 / 5.0 | 1.00 | 0 |
| wd:Q116341 | Korçë | Albania | City | 4.98 | 4.5 / 5.5 | 1.00 | 1 |
| wd:Q691480 | Brière Regional Natural Park | France | State or regional park | 4.98 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q583184 | Antsirabe | Madagascar | City | 4.98 | 3.4 / 6.5 | 0.60 | 1 |
| wd:Q568666 | Arnold Arboretum | United States | Zoo or garden | 4.98 | 4.2 / 6.3 | 0.80 | 1 |
| wd:Q7284715 | Rainbow Springs State Park | United States | State or regional park | 4.98 | 3.0 / 6.2 | 0.80 | 0 |
| wd:Q771612 | Aulavik National Park | Canada | National park | 4.98 | 3.7 / 6.2 | 0.60 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.40 | 6.8 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.75 | 7.8 / 1.1 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.59 | 2.4 / 8.6 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.06 | 2.0 / 8.1 | 0.50 | 1 |
| wd:Q26087 | Tromsø Municipality | Norway | City | 7.31 | 3.7 / 9.5 | 0.80 | 0 |
| wd:Q256933 | Mesa Verde Wilderness | United States | Nature reserve | 7.42 | 1.7 / 7.4 | 0.50 | 1 |
| wd:Q3326033 | Mount Rainier Wilderness | United States | Nature reserve | 6.62 | 3.1 / 8.7 | 0.80 | 1 |
| wd:Q4883649 | Belle Isle State Park | United States | State or regional park | 6.73 | 1.1 / 6.7 | 0.50 | 0 |
| wd:Q557383 | Deir al-Balah | Palestine | City | 5.89 | 2.4 / 8.0 | 0.80 | 1 |
| wd:Q5683178 | Havasu Wilderness | United States | Nature reserve | 7.52 | 2.0 / 7.5 | 0.50 | 0 |
| wd:Q24024872 | Alcazaba y Murallas del Cerro de San Cristóbal | Spain | Landmark | 7.33 | 1.9 / 7.3 | 0.50 | 1 |
| wd:Q278512 | Cerrado | Brazil | Nature reserve | 8.34 | 3.0 / 8.3 | 0.50 | 1 |
| wd:Q134721311 | Cambodian Memorial Sites: From centres of repression to places of peace and reflection | Cambodia | Landmark | 8.90 | 3.6 / 8.9 | 0.50 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.33 | 2.7 / 8.0 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.33 | 2.7 / 8.0 | 1.00 | 1 |
| wd:Q3457508 | French Southern and Antarctic Lands nature reserve | France | Nature reserve | 6.55 | 3.3 / 8.5 | 0.80 | 1 |
| wd:Q16665897 | Metropolis of Lyon | France | City | 5.34 | 2.7 / 7.9 | 1.00 | 1 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.92 | 1.7 / 6.9 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.4 / 7.6 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.46 | 2.2 / 7.4 | 0.80 | 0 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 6.45 | 3.3 / 8.4 | 0.80 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.33 | 2.2 / 7.3 | 0.50 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.98 | 2.9 / 8.0 | 0.30 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.42 | 2.9 / 8.0 | 1.00 | 1 |
| wd:Q695774 | Georgetown | United Kingdom | City | 6.73 | 1.7 / 6.7 | 0.50 | 0 |
| wd:Q543593 | SMS Dresden | United Kingdom | Dive site | 4.65 | 2.1 / 7.2 | 1.00 | 0 |
| wd:Q1969954 | Natural Bridge State Park | United States | State or regional park | 4.70 | 1.5 / 6.6 | 0.80 | 0 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 6.30 | 3.2 / 8.2 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 6.10 | 1.1 / 6.1 | 0.30 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.74 | 2.6 / 7.6 | 0.80 | 1 |
| wd:Q3575594 | Zion Wilderness | United States | Nature reserve | 7.24 | 4.1 / 9.1 | 0.80 | 1 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 6.50 | 1.5 / 6.5 | 0.50 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.88 | 1.8 / 6.7 | 0.80 | 0 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 6.15 | 3.1 / 8.0 | 0.80 | 0 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 6.15 | 3.1 / 8.0 | 0.80 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.45 | 2.5 / 7.5 | 0.50 | 1 |
| wd:Q3572639 | Yosemite Wilderness | United States | Nature reserve | 7.58 | 4.5 / 9.4 | 0.80 | 1 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 5.95 | 6.0 / 1.1 | 0.30 | 0 |
| wd:Q8011223 | Tolmin | Slovenia | City | 5.56 | 2.5 / 7.4 | 0.80 | 0 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.20 | 4.2 / 9.0 | 0.80 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.0 / 3.2 | 0.80 | 1 |
| wd:Q10589778 | Mount Elgons national park | Kenya | National park | 8.23 | 3.5 / 8.2 | 0.50 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.03 | 3.0 / 7.8 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 6.83 | 2.1 / 6.8 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.15 | 2.2 / 6.9 | 0.80 | 0 |
| wd:Q203476 | Srivijayapuram | India | City | 5.32 | 2.4 / 7.1 | 0.80 | 1 |

Needs review: 4019 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.73 | 3.7 / 1.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.61 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.59 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.48 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.45 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q10456315 | Coelacanth National Park | Comoros | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q110895677 | Shisiwani National Park | Comoros | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 3.43 | 3.4 / 1.1 | 0.10 | 0 |
| wd:Q1765390 | Pacaás Novos National Park | Brazil | National park | 3.43 | 3.4 / 1.1 | 0.10 | 1 |
| wd:Q2468888 | Altyaghach National Park | Azerbaijan | National park | 3.34 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q291233 | Churchill River | Canada | Waterfall | 3.34 | 3.3 / 1.1 | 0.10 | 0 |
| wd:Q7335842 | Riscos de Momostenango | Guatemala | National park | 3.34 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q5034952 | Cape Mount Nature Conservation Unit | Liberia | National park | 3.27 | 3.3 / 1.1 | 0.10 | 1 |
| wd:Q3334423 | Semenawi Bahri National Park | Eritrea | National park | 3.25 | 3.2 / 1.1 | 0.10 | 1 |
| wd:Q61128002 | Phia Oac – Phia Den National Park | Vietnam | National park | 3.23 | 3.2 / 1.1 | 0.10 | 1 |
| wd:Q17484639 | Jadipai waterfall | Bangladesh | Waterfall | 3.20 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 3.18 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q5563340 | Gio National Forest | Liberia | Nature reserve | 3.16 | 3.2 / 1.1 | 0.10 | 0 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 3.14 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 3.14 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q100605687 | Oranjestad Reef Islands | Aruba | Marine protected area | 3.14 | 4.3 / 2.0 | 0.20 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 3.09 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.09 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q884758 | Upper Bavarian Forest Nature Park | Germany | State or regional park | 3.09 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q23673129 | Chutes de Lancrenon | Central African Republic | Waterfall | 3.07 | 3.1 / 1.1 | 0.10 | 0 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.07 | 3.1 / 1.1 | 0.10 | 1 |
| wd:Q21539804 | Kay Rala Xanana Gusmão National Park | Timor-Leste | National park | 3.05 | 3.0 / 1.1 | 0.10 | 1 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 3.00 | 3.0 / 1.1 | 0.10 | 0 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.00 | 3.0 / 1.1 | 0.10 | 1 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.85 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.72 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.66 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.57 | 9.6 / - | 0.50 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.55 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.54 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.43 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 8.8 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.1 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 9.0 / 9.7 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.36 | 9.4 / - | 0.50 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.35 | 9.2 / 9.5 | 1.00 | 0 |
| wd:Q76122 | Salar de Uyuni | Bolivia | Landmark | 9.30 | 9.3 / - | 0.50 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q714828 | Fushimi Inari-taisha | Japan | Sacred place | 9.15 | 8.8 / 9.5 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 9.0 / 9.2 | 1.00 | 0 |
| wd:Q116170766 | Madrid city | Spain | City | 9.08 | 7.9 / 9.8 | 0.80 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q16466024 | Annapurna I | Nepal | Mountain | 9.01 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q183562 | Umayyad Mosque | Syria | Sacred place | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q390275 | Bran Castle | Romania | Castle | 8.98 | 8.5 / 9.5 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 8.6 / 9.3 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q5523621 | Garner State Park | United States | State or regional park | 4.96 | 3.2 / 6.0 | 0.80 | 1 |
| wd:Q4068420 | Araguaia National Park | Brazil | National park | 4.96 | 3.6 / 6.3 | 0.60 | 1 |
| wd:Q1894197 | Mount Barney National Park | Australia | National park | 4.95 | 3.9 / 6.0 | 0.60 | 1 |
| wd:Q6025863 | Karatepe-Aslantaş National Park | Turkey | National park | 4.95 | 3.6 / 6.3 | 0.60 | 1 |
| wd:Q1810964 | Walpole-Nornalup National Park | Australia | National park | 4.95 | 4.4 / 5.5 | 1.00 | 1 |
| wd:Q1979112 | Blue Mosque | Armenia | Sacred place | 4.95 | 4.3 / 5.6 | 1.00 | 1 |
| wd:Q461190 | Padre Island National Seashore | United States | National park | 4.95 | 4.3 / 5.6 | 1.00 | 1 |
| wd:Q787298 | Deux Balés National Park | Burkina Faso | National park | 4.95 | 3.4 / 6.5 | 0.60 | 1 |
| wd:Q192680 | New York Times Building | United States | Landmark | 4.95 | 4.2 / 6.3 | 0.80 | 1 |
| wd:Q546221 | Trump International Hotel and Tower | United States | Landmark | 4.95 | 4.2 / 6.3 | 0.80 | 1 |
| wd:Q620407 | Wigry National Park | Poland | National park | 4.94 | 4.0 / 5.9 | 0.60 | 1 |
| wd:Q1517567 | Taka Bone Rate National Park | Indonesia | National park | 4.94 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q1702815 | Weerribben-Wieden National Park | Kingdom of the Netherlands | National park | 4.94 | 3.3 / 6.5 | 0.60 | 1 |
| wd:Q6799898 | Sierra del Lacandón | Guatemala | National park | 4.94 | 3.7 / 6.2 | 0.60 | 1 |
| wd:Q1121835 | Wouda pumping station | Kingdom of the Netherlands | Historic site | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q1134731 | Mount Gede-Pangrango National Park | Indonesia | National park | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q181737 | Baluran National Park | Indonesia | National park | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q3123431 | Shivapuri Nagarjun National Park | Nepal | National park | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q391162 | Walibi Holland | Kingdom of the Netherlands | Entertainment park | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q963098 | Way Kambas National Park | Indonesia | National park | 4.94 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q1651467 | Carrasco National Park | Bolivia | National park | 4.94 | 3.2 / 6.6 | 0.60 | 1 |
| wd:Q1024971 | Cabrillo National Monument | United States | Landmark | 4.94 | 4.1 / 6.3 | 0.80 | 1 |
| wd:Q1105434 | Coconino National Forest | United States | Nature reserve | 4.94 | 4.1 / 6.3 | 0.80 | 1 |
| wd:Q1671852 | Inyo National Forest | United States | Nature reserve | 4.94 | 4.1 / 6.3 | 0.80 | 1 |
| wd:Q829102 | Kenai National Wildlife Refuge | United States | Nature reserve | 4.94 | 4.1 / 6.3 | 0.80 | 1 |
| wd:Q134282525 | Pico La Bayamesa National Park | Cuba | National park | 4.94 | 2.2 / 4.9 | 0.30 | 1 |
| wd:Q117623 | Takht-i-Bahi | Pakistan | Historic site | 4.93 | 4.0 / 6.5 | 0.80 | 1 |
| wd:Q2142443 | Svínafellsjökull | Iceland | Landmark | 4.93 | 4.9 / - | 0.50 | 1 |
| wd:Q28223075 | Chebera Churchura National Park | Ethiopia | National park | 4.93 | 3.3 / 4.9 | 0.30 | 1 |
| wd:Q387292 | Mosul Museum | Iraq | Museum | 4.93 | 3.3 / 6.5 | 0.60 | 1 |

