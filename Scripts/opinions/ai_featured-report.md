# ai_featured preview

Analysis only. Inputs: claude-sonnet (21411 places), gpt-6.2 (20339 places). UNESCO, named art and old feat are not inputs; manual overrides (feat true/false) win.

## Summary

| preset | target | real count | threshold | needs review | UNESCO left out | named art left out by score | both (old+new) | only new | only old | decided by one model | countries with 0 | categories with 0 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| strict-6000 | 6000 | 6145 | 5.71 | 4053 | 189 | 150 | 4208 | 1937 | 4746 | 8081 | 2 | 0 |
| balanced-7500 | 7500 | 7886 | 4.90 | 4053 | 135 | 149 | 5091 | 2795 | 3863 | 8081 | 1 | 0 |
| calibrated-7500 | 7500 | 7608 | 5.01 | 4053 | 136 | 105 | 4993 | 2615 | 3961 | 8081 | 2 | 0 |
| calibrated-8500 | 8500 | 8590 | 4.70 | 4053 | 125 | 79 | 5415 | 3175 | 3539 | 8081 | 2 | 0 |
| inclusive-10000 | 10000 | 10075 | 3.73 | 4053 | 92 | 71 | 6070 | 4005 | 2884 | 8081 | 0 | 0 |
| diag-rg-rc-7500 (diagnostic) | 7500 | 7650 | 4.61 | 4053 | 137 | 149 | 4984 | 2666 | 3970 | 8081 | 1 | 0 |
| superseded-quota-7500 (SUPERSEDED, quotas) | 7500 | 7634 | 5.01 | 4053 | 139 | 149 | 4967 | 2667 | 3987 | 8081 | 0 | 0 |

Overlap between presets (places featured in both / smaller preset size):

|  | strict-6000 | balanced-7500 | calibrated-7500 | calibrated-8500 | inclusive-10000 | diag-rg-rc-7500 | superseded-quota-7500 |
|---|---|---|---|---|---|---|---|
| strict-6000 | 6145 | 6145 | 6124 | 6129 | 6145 | 6127 | 6145 |
| balanced-7500 | 6145 | 7886 | 7501 | 7831 | 7886 | 7593 | 7631 |
| calibrated-7500 | 6124 | 7501 | 7608 | 7608 | 7608 | 7380 | 7447 |
| calibrated-8500 | 6129 | 7831 | 7608 | 8590 | 8442 | 7598 | 7588 |
| inclusive-10000 | 6145 | 7886 | 7608 | 8442 | 10075 | 7650 | 7633 |
| diag-rg-rc-7500 | 6127 | 7593 | 7380 | 7598 | 7650 | 7650 | 7468 |
| superseded-quota-7500 | 6145 | 7631 | 7447 | 7588 | 7633 | 7468 | 7634 |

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

`balanced-7500` uses all four ratings; `diag-rg-rc-7500` is the same preset with only rg and rc (rgc and rcc weight 0). Real counts: 7886 vs 7650.

| category | balanced-7500 featured / total | share | diag-rg-rc-7500 featured / total | share | change |
|---|---|---|---|---|---|
| State or regional park | 563 / 5988 | 9% | 484 / 5988 | 8% | -79 |
| City | 1047 / 4276 | 24% | 1067 / 4276 | 25% | +20 |
| National park | 1416 / 3333 | 42% | 1401 / 3333 | 42% | -15 |
| Nature reserve | 350 / 1165 | 30% | 310 / 1165 | 27% | -40 |
| Landmark | 856 / 1109 | 77% | 849 / 1109 | 77% | -7 |
| Museum | 576 / 1015 | 57% | 566 / 1015 | 56% | -10 |
| Historic site | 707 / 851 | 83% | 708 / 851 | 83% | +1 |
| Lake | 289 / 540 | 54% | 280 / 540 | 52% | -9 |
| Waterfall | 218 / 421 | 52% | 211 / 421 | 50% | -7 |
| Sacred place | 384 / 404 | 95% | 383 / 404 | 95% | -1 |
| Beach | 147 / 289 | 51% | 142 / 289 | 49% | -5 |
| Ski resort | 138 / 244 | 57% | 135 / 244 | 55% | -3 |
| Airport | 103 / 243 | 42% | 58 / 243 | 24% | -45 |
| Mountain | 217 / 242 | 90% | 215 / 242 | 89% | -2 |
| Zoo or garden | 162 / 239 | 68% | 146 / 239 | 61% | -16 |
| Capital | 204 / 206 | 99% | 204 / 206 | 99% | +0 |
| Castle | 180 / 185 | 97% | 179 / 185 | 97% | -1 |
| Marine protected area | 62 / 176 | 35% | 58 / 176 | 33% | -4 |
| Cave | 112 / 169 | 66% | 109 / 169 | 64% | -3 |
| Entertainment park | 116 / 156 | 74% | 114 / 156 | 73% | -2 |
| Dive site | 16 / 100 | 16% | 13 / 100 | 13% | -3 |
| Lighthouse | 23 / 56 | 41% | 18 / 56 | 32% | -5 |

High-share categories (castle, sacred, mountain, capital): Castle 180/185 -> 179/185 (-1); Sacred place 384/404 -> 383/404 (-1); Mountain 217/242 -> 215/242 (-2); Capital 204/206 -> 204/206 (+0).

Together these four lose 4 of 985 featured places (0.4%) when category-relative ratings are removed, against 236 overall. A small loss means the share comes from a small, already well-selected set (these categories hold few places and mostly famous ones); a large loss would mean rgc/rcc inflate them.

## Review queue (needs_review)

Places no model knows (every model has conf 1 or the GPT sentinel): **4053**. They are not featured by score and nothing is deleted or excluded automatically; the preview file carries `needs_review` and a reason code.

Reason codes: both_conf1 74, both_unknown 34, conf1_and_sentinel 3945

### Per kind

| kind | review / total |
|---|---|
| landmark | 429 / 10615 |
| regional | 2633 / 5988 |
| national | 757 / 3306 |
| protected | 234 / 1498 |

### Per country (30 with the most review places)

| country | review / total |
|---|---|
| United States | 1595 / 4878 |
| Canada | 791 / 1693 |
| Australia | 510 / 1159 |
| Brazil | 118 / 426 |
| Thailand | 75 / 262 |
| Azerbaijan | 59 / 110 |
| Germany | 56 / 387 |
| Democratic Republic of the Congo | 48 / 90 |
| France | 45 / 529 |
| North Macedonia | 45 / 99 |
| Japan | 38 / 360 |
| Peru | 34 / 111 |
| Latvia | 28 / 96 |
| Turkey | 26 / 284 |
| New Zealand | 24 / 130 |
| Ukraine | 24 / 197 |
| Finland | 22 / 128 |
| Chad | 20 / 34 |
| Argentina | 19 / 128 |
| Austria | 19 / 141 |
| Iran | 19 / 140 |
| India | 18 / 441 |
| Israel | 16 / 134 |
| Lithuania | 16 / 112 |
| Philippines | 16 / 173 |
| Mexico | 15 / 200 |
| Algeria | 14 / 83 |
| Bangladesh | 14 / 47 |
| Central African Republic | 13 / 28 |
| Colombia | 13 / 89 |

Overlap with the old feat: **653** of the 4053 review places were featured before (old feat), 3400 were not. In terms of the old set (8954 places) that is 7.3% of it now waiting for review.

## Calibration: is one model stricter?

Computed on the 13252 places both models know (conf 2 or 3, not the GPT sentinel). Fields: rg, rgc, rc, rcc. Diff = gpt-6.2 minus claude-sonnet.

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
| City | 2985 | 3.0/4.3 (+1.4); med 2.5/4.0 | 3.6/5.3 (+1.7); med 3.0/5.0 | 3.8/5.7 (+1.9); med 3.0/5.5 | 4.8/6.7 (+1.8); med 4.5/6.5 | 1.70 |
| National park | 2034 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.58 |
| State or regional park | 1918 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| Landmark | 821 | 4.8/5.7 (+0.9); med 4.5/5.7 | 5.8/6.7 (+1.0); med 5.5/6.8 | 5.5/7.1 (+1.7); med 5.5/7.3 | 6.7/7.9 (+1.2); med 7.0/8.2 | 1.18 |
| Historic site | 767 | 5.4/6.7 (+1.3); med 5.5/6.5 | 6.2/7.6 (+1.4); med 6.5/7.7 | 6.6/8.1 (+1.5); med 7.0/8.4 | 7.4/8.7 (+1.4); med 7.5/9.0 | 1.39 |
| Museum | 715 | 4.3/5.7 (+1.4); med 4.0/5.9 | 5.5/6.8 (+1.3); med 5.5/7.0 | 5.0/7.4 (+2.4); med 5.0/7.5 | 6.8/8.3 (+1.5); med 6.5/8.5 | 1.66 |
| Nature reserve | 694 | 3.3/4.9 (+1.6); med 3.0/4.5 | 4.5/6.2 (+1.8); med 4.0/6.0 | 3.6/6.3 (+2.7); med 3.0/6.0 | 5.4/7.6 (+2.2); med 5.0/7.7 | 2.06 |
| Lake | 492 | 4.0/5.2 (+1.2); med 3.5/5.0 | 5.2/6.3 (+1.1); med 5.0/6.0 | 4.9/6.7 (+1.8); med 4.5/7.0 | 6.7/7.7 (+1.0); med 6.5/8.0 | 1.29 |
| Sacred place | 387 | 6.0/7.0 (+1.0); med 6.0/7.0 | 7.0/8.0 (+1.0); med 7.0/8.0 | 6.9/8.3 (+1.3); med 7.0/8.5 | 8.1/8.9 (+0.9); med 8.5/9.0 | 1.04 |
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

Largest differences by category (n at least 20): Nature reserve (2.06, n=694); Ski resort (1.93, n=216); City (1.70, n=2985); Museum (1.66, n=715); Waterfall (1.66, n=342).
Smallest: Airport (0.50, n=243); Dive site (0.89, n=67); Capital (1.04, n=206).

### By kind

Cells: mean claude-sonnet/gpt-6.2 (diff); median claude-sonnet/gpt-6.2. Last column: mean absolute mean-difference over the four fields.

| kind | n | rg | rgc | rc | rcc | avg abs diff |
|---|---|---|---|---|---|---|
| landmark | 8368 | 4.0/5.3 (+1.3); med 3.5/5.1 | 5.0/6.4 (+1.4); med 5.0/6.5 | 4.9/6.8 (+1.9); med 4.5/7.0 | 6.3/7.7 (+1.3); med 6.5/8.0 | 1.46 |
| national | 2007 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.59 |
| regional | 1918 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| protected | 959 | 3.4/4.8 (+1.4); med 3.0/4.5 | 4.6/6.1 (+1.5); med 4.5/6.0 | 3.7/6.4 (+2.7); med 3.2/6.1 | 5.5/7.6 (+2.1); med 5.0/7.9 | 1.92 |

Largest differences by kind (n at least 20): protected (1.92, n=959); regional (1.60, n=1918); national (1.59, n=2007); landmark (1.46, n=8368).
Smallest: landmark (1.46, n=8368); national (1.59, n=2007); regional (1.60, n=1918).

Overall mean difference per field (gpt-6.2 minus claude-sonnet): rg +1.27, rgc +1.38, rc +1.97, rcc +1.51. On the shared known places **claude-sonnet** is the stricter model.

## Places both models do not know

Definition: every model has conf 1 or (GPT) the sentinel pair rg 1.0 / rgc 1.5. Count: **4053** of 21407.

By kind: regional 2633, national 757, landmark 429, protected 234

By category: State or regional park 2633, National park 757, City 282, Nature reserve 196, Historic site 45, Marine protected area 37, Waterfall 33, Museum 21, Ski resort 18, Dive site 10, Beach 6, Cave 3, Landmark 3, Zoo or garden 3, Lake 2, Sacred place 2, Entertainment park 1, Lighthouse 1

Top 20 countries: United States 1595/4878, Canada 791/1693, Australia 510/1159, Brazil 118/426, Thailand 75/262, Azerbaijan 59/110, Germany 56/387, Democratic Republic of the Congo 48/90, France 45/529, North Macedonia 45/99, Japan 38/360, Peru 34/111, Latvia 28/96, Turkey 26/284, New Zealand 24/130, Ukraine 24/197, Finland 22/128, Chad 20/34, Argentina 19/128, Austria 19/141

Guess for all of them (rules over model notes `n` and catalog fields only, no web): gem? 1121, junk? 99, unclear 2833.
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
| wd:Q2737757 | Plitvički Ljeskovac | Croatia | City | landmark | junk? | model note flags it: settlement inside plitvice lakes park, not a destination | settlement inside Plitvice Lakes park, not a destination |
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
| wd:Q1165167 | Jewish Museum of Belgium | Belgium | Museum | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q14201448 | Aguas Turbias National Park | Belize | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q65164168 | Llica National Park | Bolivia | National park | national | gem? | natural/heritage entry the models do not know, no flag in notes | - |
| wd:Q12755799 | Museum of Old Herzegovina | Bosnia and Herzegovina | Museum | landmark | gem? | natural/heritage entry the models do not know, no flag in notes | - |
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
| wd:Q2579193 | Sirajganj | Bangladesh | City | landmark | unclear | small settlement, no notes | - |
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
| wd:Q582128 | Gyachung Kang | People's Republic of China | Mountain | 4.900 | 4.0 / 5.8 | 2 / 2 |  |  | 1 | On China-Nepal border |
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

- Threshold on ai_rating: 5.71
- Featured total: **6145** (by score 5995, added by minimum guarantees 0, forced in by overrides 150, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 6000, real count by score 5995 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.74 | 32 | 5922 | yes |
| 5.73 | 16 | 5938 | yes |
| 5.72 | 27 | 5965 | yes |
| 5.71 | 30 | 5995 | yes |
| 5.7 | 17 | 6012 | no |
| 5.69 | 29 | 6041 | no |
| 5.68 | 18 | 6059 | no |


- Information only: UNESCO places 1099, left out by this preset 189; named-art places 184, left out by score alone (before overrides) 150, left out finally 0
- Overlap with old feat (information only): old 8954; both 4208; only new 1937; only old 4746

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 551 / 4878 | 11% |
| Canada | 195 / 1693 | 12% |
| Australia | 146 / 1159 | 13% |
| People's Republic of China | 187 / 617 | 30% |
| Italy | 219 / 539 | 41% |
| France | 291 / 529 | 55% |
| Spain | 198 / 443 | 45% |
| India | 171 / 441 | 39% |
| Brazil | 113 / 426 | 27% |
| Russia | 126 / 424 | 30% |
| United Kingdom | 219 / 404 | 54% |
| Germany | 183 / 387 | 47% |
| Japan | 134 / 360 | 37% |
| Turkey | 93 / 284 | 33% |
| Thailand | 60 / 262 | 23% |
| Slovenia | 32 / 242 | 13% |
| Mexico | 99 / 200 | 50% |
| Ukraine | 51 / 197 | 26% |
| Greece | 102 / 187 | 55% |
| Indonesia | 46 / 173 | 27% |
| Philippines | 30 / 173 | 17% |
| Norway | 69 / 170 | 41% |
| Switzerland | 57 / 155 | 37% |
| Sweden | 33 / 152 | 22% |
| Austria | 69 / 141 | 49% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 2 / 23 | 9% |
| Maldives | 2 / 22 | 9% |
| North Macedonia | 11 / 99 | 11% |
| United States | 551 / 4878 | 11% |
| Canada | 195 / 1693 | 12% |
| Algeria | 10 / 83 | 12% |
| Australia | 146 / 1159 | 13% |
| Moldova | 6 / 46 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Slovenia | 32 / 242 | 13% |
| Paraguay | 4 / 29 | 14% |
| Chad | 5 / 34 | 15% |
| Angola | 6 / 39 | 15% |
| Latvia | 16 / 96 | 17% |
| Philippines | 30 / 173 | 17% |
| Democratic Republic of the Congo | 16 / 90 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Mauritania | 4 / 21 | 19% |
| Azerbaijan | 21 / 110 | 19% |
| Lithuania | 22 / 112 | 20% |
| South Sudan | 4 / 20 | 20% |
| Libya | 7 / 33 | 21% |
| Sweden | 33 / 152 | 22% |
| Afghanistan | 10 / 45 | 22% |
| Thailand | 60 / 262 | 23% |

Country with zero featured (check manually, nothing is raised automatically): 2: Anguilla, Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 299 / 5988 | 5% |
| City | 724 / 4276 | 17% |
| National park | 1048 / 3333 | 31% |
| Nature reserve | 233 / 1165 | 20% |
| Landmark | 745 / 1109 | 67% |
| Museum | 455 / 1015 | 45% |
| Historic site | 655 / 851 | 77% |
| Lake | 216 / 540 | 40% |
| Waterfall | 157 / 421 | 37% |
| Sacred place | 369 / 404 | 91% |
| Beach | 106 / 289 | 37% |
| Ski resort | 117 / 244 | 48% |
| Airport | 74 / 243 | 30% |
| Mountain | 196 / 242 | 81% |
| Zoo or garden | 120 / 239 | 50% |
| Capital | 199 / 206 | 97% |
| Castle | 171 / 185 | 92% |
| Marine protected area | 41 / 176 | 23% |
| Cave | 94 / 169 | 56% |
| Entertainment park | 97 / 156 | 62% |
| Dive site | 12 / 100 | 12% |
| Lighthouse | 17 / 56 | 30% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 4499 / 10615 | 42% |
| regional | 299 / 5988 | 5% |
| national | 1033 / 3306 | 31% |
| protected | 314 / 1498 | 21% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q48909666 | Qilian Mountain National Park | People's Republic of China | National park | 5.70 | 4.4 / 6.5 | 0.80 | 0 |
| wd:Q5072887 | Chapada das Mesas National Park | Brazil | National park | 5.70 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q736627 | Montréal–Trudeau International Airport | Canada | Airport | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q686544 | Donauturm | Austria | Landmark | 5.70 | 4.9 / 6.5 | 1.00 | 0 |
| wd:Q223469 | Tivat | Montenegro | City | 5.70 | 5.4 / 6.2 | 0.80 | 1 |
| wd:Q2549607 | Jozani Chwaka Bay National Park | Tanzania | National park | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q2792626 | Sutter's Fort | United States | State or regional park | 5.70 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q280791 | Hryshko National Botanical Garden | Ukraine | Zoo or garden | 5.70 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q3936838 | Riserva naturale marina Isole Tremiti | Italy | Marine protected area | 5.70 | 5.4 / 6.2 | 0.80 | 0 |
| wd:Q1143049 | Château de Montsoreau | France | Castle | 5.70 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q2496699 | Nagashima Spa Land | Japan | Entertainment park | 5.70 | 4.6 / 6.8 | 1.00 | 0 |
| wd:Q3437 | Perugia | Italy | City | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q5047540 | Korean Central History Museum | North Korea | Museum | 5.70 | 4.2 / 6.6 | 0.80 | 0 |
| wd:Q6923450 | Mount San Jacinto State Park | United States | State or regional park | 5.70 | 4.1 / 6.7 | 0.80 | 0 |
| wd:Q110218 | Mwanza | Tanzania | City | 5.70 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q5471946 | Fort Ross State Historic Park | United States | State or regional park | 5.70 | 5.5 / 5.9 | 1.00 | 1 |
| wd:Q591878 | Northern Velebit National Park | Croatia | National park | 5.70 | 4.4 / 7.0 | 1.00 | 1 |
| wd:Q163255 | Botanic Garden and Botanical Museum Berlin | Germany | Zoo or garden | 5.69 | 5.9 / 5.4 | 0.80 | 0 |
| wd:Q16579288 | Baie Ternay Marine National Park | Seychelles | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.69 | 2.9 / 7.4 | 0.80 | 1 |
| wd:Q14704332 | Johnson's Shut-Ins State Park | United States | State or regional park | 5.69 | 5.9 / 5.5 | 1.00 | 0 |
| wd:Q184184 | Nouadhibou | Mauritania | City | 5.69 | 4.2 / 6.6 | 0.80 | 0 |
| wd:Q1060962 | Lake Chamo | Ethiopia | Lake | 5.69 | 4.4 / 6.5 | 0.80 | 0 |
| wd:Q808934 | Barrington Tops National Park | Australia | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q1207543 | Indian Wild Ass Sanctuary | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q2930683 | Suối Tiên Theme Park | Vietnam | Entertainment park | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q3530830 | Nilgiri Biosphere Reserve | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 0 |
| wd:Q6343582 | Kaas Plateau | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q102217 | Vitebsk | Belarus | City | 5.69 | 4.5 / 6.9 | 1.00 | 0 |
| wd:Q1043983 | Carnegie Museum of Natural History | United States | Museum | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q117923 | Lake Chūzenji | Japan | Lake | 5.69 | 4.6 / 6.8 | 1.00 | 0 |
| wd:Q173596 | Vänern | Sweden | Lake | 5.69 | 4.6 / 6.8 | 1.00 | 0 |
| wd:Q2060860 | Sir John Soane's Museum | United Kingdom | Museum | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q2119741 | Palace of Peace and Reconciliation | Kazakhstan | Landmark | 5.69 | 4.8 / 6.6 | 1.00 | 1 |
| wd:Q220083 | Beijing Zoo | People's Republic of China | Zoo or garden | 5.69 | 4.9 / 6.5 | 1.00 | 0 |
| wd:Q225896 | Silbury Hill | United Kingdom | Landmark | 5.69 | 5.2 / 6.2 | 1.00 | 0 |
| wd:Q272380 | Lake Managua | Nicaragua | Lake | 5.69 | 4.8 / 6.6 | 1.00 | 0 |
| wd:Q44057 | Millennium Bridge | United Kingdom | Landmark | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q581526 | Menai Suspension Bridge | United Kingdom | Landmark | 5.69 | 5.0 / 6.4 | 1.00 | 0 |
| wd:Q684594 | Porte Saint-Denis | France | Landmark | 5.69 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q739364 | Westminster Cathedral | United Kingdom | Sacred place | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q935116 | Sandringham House | United Kingdom | Landmark | 5.69 | 4.5 / 6.9 | 1.00 | 1 |
| wd:Q534206 | Saint-Gervais-les-Bains | France | Ski resort | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q6981621 | Yedigöller National Park | Turkey | National park | 5.69 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q5709006 | Hells Canyon Wilderness | United States | Nature reserve | 5.69 | 3.3 / 7.1 | 0.80 | 1 |
| wd:Q10345030 | Pedra da Boca State Park | Brazil | State or regional park | 5.69 | 2.9 / 5.7 | 0.30 | 0 |
| wd:Q743584 | Wichita Mountains Wildlife Refuge | United States | Nature reserve | 5.68 | 4.6 / 6.8 | 1.00 | 1 |
| wd:Q12757025 | Nature Park "Šargan– Mokra Gora" | Serbia | State or regional park | 5.68 | 4.0 / 6.7 | 0.80 | 0 |
| wd:Q549295 | Rāzna National Park | Latvia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q38177 | Dhuandhar Falls | India | Waterfall | 5.68 | 4.5 / 6.4 | 0.80 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.91 | 1.8 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.91 | 1.8 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.20 | 2.2 / - | 0.50 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 2.73 | 2.7 / - | 0.30 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.85 | 1.9 / 3.8 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.85 | 1.9 / 3.8 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.02 | 3.0 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.02 | 3.0 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.02 | 3.0 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 3.02 | 3.0 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 3.02 | 3.0 / - | 0.30 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 3.02 | 3.0 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 3.02 | 3.0 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 3.05 | 2.8 / 3.5 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.12 | 2.6 / 4.0 | 0.80 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 3.23 | 3.2 / - | 0.30 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.39 | 2.0 / 4.8 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.39 | 2.0 / 4.8 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 3.52 | 3.5 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.52 | 3.5 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.52 | 3.5 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 3.52 | 3.5 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.52 | 3.5 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.52 | 3.5 / - | 0.50 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.57 | 3.3 / 3.8 | 1.00 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.60 | 3.6 / - | 0.50 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.60 | 2.4 / 4.8 | 0.60 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 3.72 | 3.7 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.72 | 3.7 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 3.72 | 3.7 / - | 0.50 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.80 | 2.8 / 4.8 | 0.60 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 3.92 | 3.9 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 3.92 | 3.9 / - | 0.50 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2121329 | Syon House | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2106892 | Powderham Castle | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q2083316 | Bréhat | France | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q19841 | Knebworth House | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q1981760 | West Wycombe Park House | United Kingdom | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q1643144 | Hôtel de Sully | France | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |
| wd:Q1632912 | Palais Galliera | France | Landmark | 4.02 | 4.0 / - | 0.50 | 1 |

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

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 8.85 | 8.8 / - | 0.50 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q5072887 | Chapada das Mesas National Park | Brazil | National park | 5.70 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q736627 | Montréal–Trudeau International Airport | Canada | Airport | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q223469 | Tivat | Montenegro | City | 5.70 | 5.4 / 6.2 | 0.80 | 1 |
| wd:Q2549607 | Jozani Chwaka Bay National Park | Tanzania | National park | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q2792626 | Sutter's Fort | United States | State or regional park | 5.70 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q1143049 | Château de Montsoreau | France | Castle | 5.70 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q3437 | Perugia | Italy | City | 5.70 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q110218 | Mwanza | Tanzania | City | 5.70 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q5471946 | Fort Ross State Historic Park | United States | State or regional park | 5.70 | 5.5 / 5.9 | 1.00 | 1 |
| wd:Q591878 | Northern Velebit National Park | Croatia | National park | 5.70 | 4.4 / 7.0 | 1.00 | 1 |
| wd:Q16579288 | Baie Ternay Marine National Park | Seychelles | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.69 | 2.9 / 7.4 | 0.80 | 1 |
| wd:Q808934 | Barrington Tops National Park | Australia | National park | 5.69 | 4.0 / 6.7 | 0.80 | 1 |
| wd:Q6343582 | Kaas Plateau | India | Nature reserve | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q1043983 | Carnegie Museum of Natural History | United States | Museum | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q2119741 | Palace of Peace and Reconciliation | Kazakhstan | Landmark | 5.69 | 4.8 / 6.6 | 1.00 | 1 |
| wd:Q684594 | Porte Saint-Denis | France | Landmark | 5.69 | 5.1 / 6.3 | 1.00 | 1 |
| wd:Q739364 | Westminster Cathedral | United Kingdom | Sacred place | 5.69 | 5.0 / 6.4 | 1.00 | 1 |
| wd:Q935116 | Sandringham House | United Kingdom | Landmark | 5.69 | 4.5 / 6.9 | 1.00 | 1 |
| wd:Q534206 | Saint-Gervais-les-Bains | France | Ski resort | 5.69 | 3.7 / 6.9 | 0.80 | 1 |
| wd:Q6981621 | Yedigöller National Park | Turkey | National park | 5.69 | 4.5 / 6.4 | 0.80 | 1 |
| wd:Q5709006 | Hells Canyon Wilderness | United States | Nature reserve | 5.69 | 3.3 / 7.1 | 0.80 | 1 |
| wd:Q743584 | Wichita Mountains Wildlife Refuge | United States | Nature reserve | 5.68 | 4.6 / 6.8 | 1.00 | 1 |
| wd:Q549295 | Rāzna National Park | Latvia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q12335729 | National Park Skjoldungernes Land | Denmark | National park | 5.68 | 2.9 / 5.7 | 0.30 | 1 |
| wd:Q695880 | Kellerwald-Edersee National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q702528 | Hainich National Park | Germany | National park | 5.68 | 4.3 / 7.1 | 1.00 | 1 |
| wd:Q142874 | Yugyd Va National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q18408135 | Land of the Leopard National Park | Russia | National park | 5.68 | 4.1 / 6.6 | 0.80 | 1 |
| wd:Q4915544 | Bir Hima Rock Petroglyphs and Inscriptions | Saudi Arabia | Historic site | 5.68 | 4.1 / 6.6 | 0.80 | 1 |

## Preset `balanced-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": 4.9}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.9
- Featured total: **7886** (by score 7737, added by minimum guarantees 0, forced in by overrides 149, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 7500, real count by score 7737 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.93 | 27 | 7677 | yes |
| 4.92 | 19 | 7696 | yes |
| 4.91 | 21 | 7717 | yes |
| 4.9 | 20 | 7737 | yes |
| 4.89 | 34 | 7771 | no |
| 4.88 | 19 | 7790 | no |
| 4.87 | 15 | 7805 | no |


- Information only: UNESCO places 1099, left out by this preset 135; named-art places 184, left out by score alone (before overrides) 149, left out finally 0
- Overlap with old feat (information only): old 8954; both 5091; only new 2795; only old 3863

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 849 / 4878 | 17% |
| Canada | 265 / 1693 | 16% |
| Australia | 222 / 1159 | 19% |
| People's Republic of China | 241 / 617 | 39% |
| Italy | 277 / 539 | 51% |
| France | 331 / 529 | 63% |
| Spain | 220 / 443 | 50% |
| India | 217 / 441 | 49% |
| Brazil | 156 / 426 | 37% |
| Russia | 167 / 424 | 39% |
| United Kingdom | 275 / 404 | 68% |
| Germany | 217 / 387 | 56% |
| Japan | 168 / 360 | 47% |
| Turkey | 132 / 284 | 46% |
| Thailand | 74 / 262 | 28% |
| Slovenia | 38 / 242 | 16% |
| Mexico | 113 / 200 | 56% |
| Ukraine | 75 / 197 | 38% |
| Greece | 121 / 187 | 65% |
| Indonesia | 65 / 173 | 38% |
| Philippines | 45 / 173 | 26% |
| Norway | 84 / 170 | 49% |
| Switzerland | 68 / 155 | 44% |
| Sweden | 54 / 152 | 36% |
| Austria | 82 / 141 | 58% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 265 / 1693 | 16% |
| Slovenia | 38 / 242 | 16% |
| United States | 849 / 4878 | 17% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| North Macedonia | 18 / 99 | 18% |
| Australia | 222 / 1159 | 19% |
| Moldova | 9 / 46 | 20% |
| Algeria | 17 / 83 | 20% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 90 | 21% |
| Lithuania | 24 / 112 | 21% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 110 | 25% |
| Angola | 10 / 39 | 26% |
| Philippines | 45 / 173 | 26% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 74 / 262 | 28% |
| Nigeria | 22 / 73 | 30% |
| Peru | 35 / 111 | 32% |

Country with zero featured (check manually, nothing is raised automatically): 1: Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 563 / 5988 | 9% |
| City | 1047 / 4276 | 24% |
| National park | 1416 / 3333 | 42% |
| Nature reserve | 350 / 1165 | 30% |
| Landmark | 856 / 1109 | 77% |
| Museum | 576 / 1015 | 57% |
| Historic site | 707 / 851 | 83% |
| Lake | 289 / 540 | 54% |
| Waterfall | 218 / 421 | 52% |
| Sacred place | 384 / 404 | 95% |
| Beach | 147 / 289 | 51% |
| Ski resort | 138 / 244 | 57% |
| Airport | 103 / 243 | 42% |
| Mountain | 217 / 242 | 90% |
| Zoo or garden | 162 / 239 | 68% |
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
| landmark | 5449 / 10615 | 51% |
| regional | 563 / 5988 | 9% |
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
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.00 | 2.0 / - | 0.50 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 2.48 | 2.5 / - | 0.30 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.75 | 2.7 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 2.75 | 2.7 / - | 0.30 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.77 | 2.5 / 3.2 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.84 | 2.4 / 3.6 | 0.80 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 2.93 | 2.9 / - | 0.30 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 3.20 | 3.2 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.2 / 4.4 | 0.60 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 2.5 / 4.4 | 0.60 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 3.55 | 3.5 / - | 0.50 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 3.57 | 3.6 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 3.57 | 3.6 / - | 0.50 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2121329 | Syon House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2106892 | Powderham Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2083316 | Bréhat | France | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q19841 | Knebworth House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q1981760 | West Wycombe Park House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q1643144 | Hôtel de Sully | France | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q1632912 | Palais Galliera | France | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |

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

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 8.95 | 9.0 / - | 0.50 | 0 |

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
| wd:Q34205 | Cockburn Town | United Kingdom | City | 4.87 | 3.0 / 6.7 | 1.00 | 1 |
| wd:Q925217 | El Tuparro National Natural Park | Colombia | National park | 4.87 | 3.1 / 6.7 | 0.60 | 1 |
| wd:Q103377 | Alexandrov | Russia | Historic site | 4.87 | 3.9 / 5.8 | 0.60 | 1 |
| wd:Q535534 | Hohhot | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q58401 | Shijiazhuang | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q863593 | Santa Maria della Vittoria | Italy | Sacred place | 4.87 | 4.3 / 5.8 | 0.80 | 1 |
| wd:Q160450 | Samsun | Turkey | City | 4.86 | 3.0 / 6.7 | 1.00 | 1 |

## Preset `calibrated-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.01
- Featured total: **7608** (by score 7503, added by minimum guarantees 0, forced in by overrides 105, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 7500, real count by score 7503 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.04 | 15 | 7414 | yes |
| 5.03 | 49 | 7463 | yes |
| 5.02 | 29 | 7492 | yes |
| 5.01 | 11 | 7503 | yes |
| 5.0 | 53 | 7556 | no |
| 4.99 | 37 | 7593 | no |
| 4.98 | 19 | 7612 | no |


- Information only: UNESCO places 1099, left out by this preset 136; named-art places 184, left out by score alone (before overrides) 105, left out finally 0
- Overlap with old feat (information only): old 8954; both 4993; only new 2615; only old 3961

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 775 / 4878 | 16% |
| Canada | 238 / 1693 | 14% |
| Australia | 203 / 1159 | 18% |
| People's Republic of China | 224 / 617 | 36% |
| Italy | 283 / 539 | 53% |
| France | 326 / 529 | 62% |
| Spain | 215 / 443 | 49% |
| India | 213 / 441 | 48% |
| Brazil | 147 / 426 | 35% |
| Russia | 148 / 424 | 35% |
| United Kingdom | 277 / 404 | 69% |
| Germany | 225 / 387 | 58% |
| Japan | 168 / 360 | 47% |
| Turkey | 126 / 284 | 44% |
| Thailand | 73 / 262 | 28% |
| Slovenia | 38 / 242 | 16% |
| Mexico | 114 / 200 | 57% |
| Ukraine | 77 / 197 | 39% |
| Greece | 116 / 187 | 62% |
| Indonesia | 62 / 173 | 36% |
| Philippines | 45 / 173 | 26% |
| Norway | 81 / 170 | 48% |
| Switzerland | 65 / 155 | 42% |
| Sweden | 48 / 152 | 32% |
| Austria | 81 / 141 | 57% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Moldova | 6 / 46 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 238 / 1693 | 14% |
| Slovenia | 38 / 242 | 16% |
| United States | 775 / 4878 | 16% |
| North Macedonia | 16 / 99 | 16% |
| Liberia | 4 / 23 | 17% |
| Australia | 203 / 1159 | 18% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Algeria | 15 / 83 | 18% |
| Democratic Republic of the Congo | 18 / 90 | 20% |
| Angola | 8 / 39 | 21% |
| Latvia | 20 / 96 | 21% |
| Papua New Guinea | 5 / 23 | 22% |
| Lithuania | 25 / 112 | 22% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 110 | 25% |
| Philippines | 45 / 173 | 26% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 73 / 262 | 28% |
| Mauritania | 6 / 21 | 29% |
| Peru | 33 / 111 | 30% |

Country with zero featured (check manually, nothing is raised automatically): 2: Isle of Man, Niue

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 472 / 5988 | 8% |
| City | 1066 / 4276 | 25% |
| National park | 1346 / 3333 | 40% |
| Nature reserve | 293 / 1165 | 25% |
| Landmark | 846 / 1109 | 76% |
| Museum | 570 / 1015 | 56% |
| Historic site | 707 / 851 | 83% |
| Lake | 283 / 540 | 52% |
| Waterfall | 205 / 421 | 49% |
| Sacred place | 385 / 404 | 95% |
| Beach | 138 / 289 | 48% |
| Ski resort | 137 / 244 | 56% |
| Airport | 92 / 243 | 38% |
| Mountain | 213 / 242 | 88% |
| Zoo or garden | 157 / 239 | 66% |
| Capital | 202 / 206 | 98% |
| Castle | 180 / 185 | 97% |
| Marine protected area | 59 / 176 | 34% |
| Cave | 107 / 169 | 63% |
| Entertainment park | 116 / 156 | 74% |
| Dive site | 12 / 100 | 12% |
| Lighthouse | 22 / 56 | 39% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5394 / 10615 | 51% |
| regional | 472 / 5988 | 8% |
| national | 1328 / 3306 | 40% |
| protected | 414 / 1498 | 28% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q1494110 | Gardens of Stone National Park | Australia | National park | 5.00 | 4.8 / 5.2 | 0.60 | 1 |
| wd:Q210365 | Beihai | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q2104482 | Porongurup National Park | Australia | National park | 5.00 | 4.7 / 5.3 | 0.60 | 1 |
| wd:Q216077 | Jiujiang | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q324293 | Anyang | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q382121 | Zifeng Tower | People's Republic of China | Landmark | 5.00 | 4.9 / 5.1 | 0.60 | 0 |
| wd:Q533157 | Tianshui | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q571033 | Hulunbuir | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q58560 | Qinhuangdao | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q59227 | Chaozhou | People's Republic of China | City | 5.00 | 5.0 / 5.1 | 0.60 | 0 |
| wd:Q83640 | Dian Lake | People's Republic of China | Lake | 5.00 | 4.9 / 5.1 | 0.60 | 0 |
| wd:Q894 | Samara | Russia | City | 5.00 | 5.1 / 4.9 | 0.60 | 1 |
| wd:Q908 | Rostov-on-Don | Russia | City | 5.00 | 5.1 / 4.9 | 0.60 | 1 |
| wd:Q1841445 | Pelican Island National Wildlife Refuge | United States | Nature reserve | 5.00 | 3.8 / 5.7 | 0.80 | 1 |
| wd:Q5471756 | Fort Niagara State Park | United States | State or regional park | 5.00 | 4.3 / 5.4 | 0.80 | 0 |
| wd:Q278667 | Rajiv Gandhi International Airport | India | Airport | 5.00 | 5.0 / 5.0 | 1.00 | 0 |
| wd:Q821557 | Nice Côte d'Azur Airport | France | Airport | 5.00 | 5.5 / 4.5 | 1.00 | 1 |
| wd:Q1754183 | Skuleskogen National Park | Sweden | National park | 5.00 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q19802324 | Mount Nemrut National Park | Turkey | National park | 5.00 | 5.4 / 4.7 | 0.80 | 0 |
| wd:Q590552 | Jaraguá State Park | Brazil | State or regional park | 5.00 | 4.4 / 5.4 | 0.80 | 0 |
| wd:Q1017362 | Mount Hagen | Papua New Guinea | City | 5.00 | 4.7 / 5.6 | 0.80 | 0 |
| wd:Q16553 | San Jose | United States | City | 5.00 | 4.8 / 5.4 | 0.80 | 1 |
| wd:Q498192 | Goroka | Papua New Guinea | City | 5.00 | 4.7 / 5.6 | 0.80 | 0 |
| wd:Q1034435 | Cape Henlopen State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q1034453 | Cape Lookout State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 0 |
| wd:Q1050851 | Cathedral Caverns State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q1142817 | Mount Narodnaya | Russia | Mountain | 5.00 | 5.0 / 5.0 | 0.60 | 0 |
| wd:Q37934777 | Cape Blanco State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 0 |
| wd:Q5182899 | Crawford Notch State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 0 |
| wd:Q6729649 | Magaluf Beach | Spain | Beach | 5.00 | 5.0 / 5.0 | 0.60 | 0 |
| wd:Q713310 | Hualien City | Taiwan | City | 5.00 | 4.3 / 5.7 | 1.00 | 1 |
| wd:Q1156679 | Saikai National Park | Japan | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q1350009 | H'Art Museum | Kingdom of the Netherlands | Museum | 5.00 | 4.5 / 5.5 | 0.60 | 0 |
| wd:Q1577229 | Sør-Spitsbergen National Park | Norway | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q1681449 | Jamkaran Mosque | Iran | Landmark | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q1737898 | Keibul Lamjao National Park | India | National park | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q20095570 | Myōkō-Togakushi Renzan National Park | Japan | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q2568630 | Sint Eustatius National Marine Park | Kingdom of the Netherlands | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q271000 | Bouaké | Ivory Coast | City | 5.00 | 4.9 / 5.1 | 0.60 | 0 |
| wd:Q3400914 | Gunung Merapi National Park | Indonesia | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q492760 | Movile Cave | Romania | Cave | 5.00 | 5.1 / 4.9 | 0.60 | 0 |
| wd:Q7446357 | Gunung Ledang National Park | Malaysia | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q931881 | Olympic National Forest | United States | Nature reserve | 5.00 | 3.9 / 5.6 | 0.80 | 1 |
| wd:Q60773825 | Betty's Bay Marine Protected Area | South Africa | Marine protected area | 5.00 | 4.1 / 5.0 | 0.30 | 0 |
| wd:Q10345068 | Cristalino State Park | Brazil | State or regional park | 5.00 | 3.9 / 5.7 | 0.80 | 0 |
| wd:Q1476823 | Tuzigoot National Monument | United States | Landmark | 5.00 | 4.0 / 6.0 | 1.00 | 1 |
| wd:Q37480 | Upper Whitewater Falls | United States | Waterfall | 5.00 | 4.3 / 5.4 | 0.80 | 0 |
| wd:Q335506 | Salto | Uruguay | City | 5.00 | 3.6 / 5.8 | 0.80 | 1 |
| wd:Q3544439 | Chak Chak | Iran | Cave | 5.00 | 4.7 / 5.5 | 0.80 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 1.27 | 2.5 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 1.27 | 2.5 / 0.0 | 1.00 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 2.6 / 2.6 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 2.6 / 2.6 | 0.60 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.69 | 2.7 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.94 | 3.2 / 2.5 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.06 | 3.3 / 2.7 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 2.7 / 3.5 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 2.7 / 3.5 | 0.60 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.17 | 3.2 / - | 0.30 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 3.1 / 3.5 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 3.44 | 3.4 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 3.44 | 3.4 / - | 0.30 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 3.4 / 3.5 | 0.60 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 3.62 | 3.6 / - | 0.30 | 1 |
| wd:Q2699921 | Arendal | Norway | City | 3.68 | 3.9 / 3.5 | 0.60 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.85 | 3.8 / 3.9 | 0.80 | 1 |
| wd:Q6348657 | Kaitoke Regional Park | New Zealand | State or regional park | 3.87 | 3.8 / 3.9 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 3.90 | 3.9 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.96 | 4.0 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.96 | 4.0 / - | 0.50 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 4.15 | 4.2 / - | 0.50 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 4.0 / 4.4 | 1.00 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 4.26 | 4.3 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 4.26 | 4.3 / - | 0.50 | 1 |
| wd:Q14523328 | Schloss Leopoldskron | Austria | Sacred place | 4.33 | 4.3 / - | 0.50 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |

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
| wd:Q55140228 | Ancient village of Northern Syria | Syria | Historic site | 4.53 | 4.5 / 0.3 | 0.30 | 1 |

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.65 | 9.6 / - | 0.50 | 0 |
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
| wd:Q1494110 | Gardens of Stone National Park | Australia | National park | 5.00 | 4.8 / 5.2 | 0.60 | 1 |
| wd:Q2104482 | Porongurup National Park | Australia | National park | 5.00 | 4.7 / 5.3 | 0.60 | 1 |
| wd:Q894 | Samara | Russia | City | 5.00 | 5.1 / 4.9 | 0.60 | 1 |
| wd:Q908 | Rostov-on-Don | Russia | City | 5.00 | 5.1 / 4.9 | 0.60 | 1 |
| wd:Q1841445 | Pelican Island National Wildlife Refuge | United States | Nature reserve | 5.00 | 3.8 / 5.7 | 0.80 | 1 |
| wd:Q821557 | Nice Côte d'Azur Airport | France | Airport | 5.00 | 5.5 / 4.5 | 1.00 | 1 |
| wd:Q1754183 | Skuleskogen National Park | Sweden | National park | 5.00 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q16553 | San Jose | United States | City | 5.00 | 4.8 / 5.4 | 0.80 | 1 |
| wd:Q1034435 | Cape Henlopen State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q1050851 | Cathedral Caverns State Park | United States | State or regional park | 5.00 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q713310 | Hualien City | Taiwan | City | 5.00 | 4.3 / 5.7 | 1.00 | 1 |
| wd:Q1156679 | Saikai National Park | Japan | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q1577229 | Sør-Spitsbergen National Park | Norway | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q1737898 | Keibul Lamjao National Park | India | National park | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q20095570 | Myōkō-Togakushi Renzan National Park | Japan | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q2568630 | Sint Eustatius National Marine Park | Kingdom of the Netherlands | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q3400914 | Gunung Merapi National Park | Indonesia | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q7446357 | Gunung Ledang National Park | Malaysia | National park | 5.00 | 4.4 / 5.6 | 0.60 | 1 |
| wd:Q931881 | Olympic National Forest | United States | Nature reserve | 5.00 | 3.9 / 5.6 | 0.80 | 1 |
| wd:Q1476823 | Tuzigoot National Monument | United States | Landmark | 5.00 | 4.0 / 6.0 | 1.00 | 1 |
| wd:Q335506 | Salto | Uruguay | City | 5.00 | 3.6 / 5.8 | 0.80 | 1 |
| wd:Q671475 | Logan International Airport | United States | Airport | 5.00 | 4.5 / 5.5 | 1.00 | 1 |
| wd:Q853886 | Harry Reid International Airport | United States | Airport | 5.00 | 4.5 / 5.5 | 1.00 | 1 |
| wd:Q258559 | Alaska Peninsula National Wildlife Refuge | United States | Nature reserve | 5.00 | 3.5 / 5.9 | 0.80 | 1 |
| wd:Q990385 | Horta | Portugal | City | 4.99 | 5.0 / 5.0 | 0.80 | 1 |
| wd:Q4767301 | Anna Maria Island | United States | Beach | 4.99 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q108661175 | Tokai Park | South Africa | National park | 4.99 | 3.1 / 5.0 | 0.30 | 1 |
| wd:Q15238606 | Kismayo National Park | Somalia | National park | 4.99 | 2.8 / 5.0 | 0.30 | 1 |
| wd:Q6471805 | Lag Badana-Bushbush National Park | Somalia | National park | 4.99 | 3.4 / 5.0 | 0.30 | 1 |
| wd:Q191204 | Sulaymaniyah | Iraq | City | 4.99 | 4.6 / 5.7 | 0.80 | 1 |

## Preset `calibrated-8500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 8500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.7
- Featured total: **8590** (by score 8511, added by minimum guarantees 0, forced in by overrides 79, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 8500, real count by score 8511 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.73 | 25 | 8418 | yes |
| 4.72 | 52 | 8470 | yes |
| 4.71 | 18 | 8488 | yes |
| 4.7 | 23 | 8511 | yes |
| 4.69 | 33 | 8544 | no |
| 4.68 | 26 | 8570 | no |
| 4.67 | 25 | 8595 | no |


- Information only: UNESCO places 1099, left out by this preset 125; named-art places 184, left out by score alone (before overrides) 79, left out finally 0
- Overlap with old feat (information only): old 8954; both 5415; only new 3175; only old 3539

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 929 / 4878 | 19% |
| Canada | 279 / 1693 | 16% |
| Australia | 242 / 1159 | 21% |
| People's Republic of China | 267 / 617 | 43% |
| Italy | 302 / 539 | 56% |
| France | 348 / 529 | 66% |
| Spain | 243 / 443 | 55% |
| India | 235 / 441 | 53% |
| Brazil | 178 / 426 | 42% |
| Russia | 189 / 424 | 45% |
| United Kingdom | 314 / 404 | 78% |
| Germany | 263 / 387 | 68% |
| Japan | 185 / 360 | 51% |
| Turkey | 135 / 284 | 48% |
| Thailand | 88 / 262 | 34% |
| Slovenia | 43 / 242 | 18% |
| Mexico | 117 / 200 | 58% |
| Ukraine | 85 / 197 | 43% |
| Greece | 141 / 187 | 75% |
| Indonesia | 74 / 173 | 43% |
| Philippines | 59 / 173 | 34% |
| Norway | 98 / 170 | 58% |
| Switzerland | 77 / 155 | 50% |
| Sweden | 59 / 152 | 39% |
| Austria | 86 / 141 | 61% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 279 / 1693 | 16% |
| Liberia | 4 / 23 | 17% |
| Moldova | 8 / 46 | 17% |
| Chad | 6 / 34 | 18% |
| Slovenia | 43 / 242 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Maldives | 4 / 22 | 18% |
| North Macedonia | 18 / 99 | 18% |
| United States | 929 / 4878 | 19% |
| Australia | 242 / 1159 | 21% |
| Algeria | 18 / 83 | 22% |
| Latvia | 21 / 96 | 22% |
| Lithuania | 26 / 112 | 23% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 110 | 25% |
| Democratic Republic of the Congo | 23 / 90 | 26% |
| Afghanistan | 12 / 45 | 27% |
| Angola | 11 / 39 | 28% |
| Mauritania | 6 / 21 | 29% |
| Dominican Republic | 15 / 47 | 32% |
| Libya | 11 / 33 | 33% |
| Thailand | 88 / 262 | 34% |
| Philippines | 59 / 173 | 34% |
| Honduras | 13 / 38 | 34% |
| Peru | 38 / 111 | 34% |

Country with zero featured (check manually, nothing is raised automatically): 2: Isle of Man, Niue

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 611 / 5988 | 10% |
| City | 1282 / 4276 | 30% |
| National park | 1510 / 3333 | 45% |
| Nature reserve | 359 / 1165 | 31% |
| Landmark | 890 / 1109 | 80% |
| Museum | 723 / 1015 | 71% |
| Historic site | 717 / 851 | 84% |
| Lake | 316 / 540 | 59% |
| Waterfall | 236 / 421 | 56% |
| Sacred place | 388 / 404 | 96% |
| Beach | 152 / 289 | 53% |
| Ski resort | 144 / 244 | 59% |
| Airport | 118 / 243 | 49% |
| Mountain | 224 / 242 | 93% |
| Zoo or garden | 177 / 239 | 74% |
| Capital | 205 / 206 | 100% |
| Castle | 181 / 185 | 98% |
| Marine protected area | 68 / 176 | 39% |
| Cave | 122 / 169 | 72% |
| Entertainment park | 121 / 156 | 78% |
| Dive site | 16 / 100 | 16% |
| Lighthouse | 30 / 56 | 54% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5984 / 10615 | 56% |
| regional | 611 / 5988 | 10% |
| national | 1490 / 3306 | 45% |
| protected | 505 / 1498 | 34% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.55 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q16567 | Columbus | United States | City | 4.69 | 4.3 / 5.4 | 0.80 | 1 |
| wd:Q1254270 | Drachenhauchloch | Namibia | Cave | 4.69 | 3.9 / 5.5 | 0.60 | 0 |
| wd:Q1511987 | Kinchega National Park | Australia | National park | 4.69 | 4.7 / 4.7 | 0.60 | 1 |
| wd:Q1749839 | Kon Ka Kinh National Park | Vietnam | National park | 4.69 | 4.0 / 5.4 | 0.60 | 1 |
| wd:Q258397 | Lake Amatitlán | Guatemala | Lake | 4.69 | 4.0 / 5.4 | 0.60 | 0 |
| wd:Q4155225 | Meanders of the Upper Daugava | Latvia | State or regional park | 4.69 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q860729 | Kara | Togo | City | 4.69 | 4.0 / 5.4 | 0.60 | 0 |
| wd:Q15632519 | National Natural Reserve of Saint Martin | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q15632531 | National Natural Reserve of Saint Barthélemy | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q200022 | Matsuyama | Japan | City | 4.69 | 4.5 / 4.9 | 0.80 | 1 |
| wd:Q207321 | Matsue | Japan | City | 4.69 | 4.5 / 4.9 | 0.80 | 1 |
| wd:Q936884 | Engelsberg Ironworks | Sweden | Historic site | 4.69 | 4.5 / 5.0 | 0.80 | 1 |
| wd:Q101096033 | Granada UNESCO Global Geopark | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q1754073 | Sierra de Aracena and Picos de Aroche Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q3055430 | Gorbea Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q3175948 | Cadí-Moixeró Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q3320875 | Fragas do Eume Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q3329589 | Sant Llorenç del Munt i l'Obac Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q3385422 | Cañón del Río Lobos Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q5875351 | Hoces del Río Duratón Natural Park | Spain | State or regional park | 4.69 | 4.1 / 5.3 | 0.60 | 0 |
| wd:Q816402 | Ben Lomond National Park | Australia | National park | 4.69 | 4.1 / 5.2 | 0.60 | 1 |
| wd:Q1520216 | Tablas de Daimiel National Park | Spain | National park | 4.69 | 4.4 / 5.2 | 0.80 | 1 |
| wd:Q994312 | Tena | Ecuador | City | 4.69 | 3.5 / 5.4 | 0.80 | 1 |
| wd:Q1895 | Petrozavodsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q3927 | Astrakhan | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q4454 | Khabarovsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q6610 | Yakutsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q918615 | Diamantina National Park | Australia | National park | 4.69 | 4.9 / 4.5 | 0.60 | 1 |
| wd:Q11909 | Vadodara | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 0 |
| wd:Q1513 | Nagpur | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q255455 | Jammu | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 0 |
| wd:Q4629 | Surat | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q66568 | Kanpur | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q180078 | Kermanshah | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q180103 | Ardabil | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q181578 | Qazvin | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q1817735 | Bayanaul National Park | Kazakhstan | National park | 4.68 | 5.2 / 4.2 | 0.60 | 1 |
| wd:Q30988 | Hagåtña | United States | City | 4.68 | 4.0 / 5.4 | 0.60 | 1 |
| wd:Q3485388 | Crystal River Archaeological State Park | United States | State or regional park | 4.68 | 3.9 / 5.4 | 0.60 | 0 |
| wd:Q93830 | Rinyirru (Lakefield) National Park | Australia | National park | 4.68 | 4.3 / 5.1 | 0.60 | 1 |
| wd:Q4406360 | Samarskaya Luka National Park | Russia | National park | 4.68 | 4.5 / 4.8 | 0.60 | 1 |
| wd:Q4901585 | Bhawal National Park | Bangladesh | National park | 4.68 | 4.2 / 5.2 | 0.60 | 1 |
| wd:Q491509 | Digya National Park | Ghana | National park | 4.68 | 4.1 / 5.3 | 0.60 | 1 |
| wd:Q12061368 | Longhorn Cavern State Park | United States | State or regional park | 4.68 | 3.7 / 5.2 | 0.80 | 0 |
| wd:Q932964 | Yanchep National Park | Australia | National park | 4.68 | 4.4 / 4.8 | 0.80 | 1 |
| wd:Q5135680 | Cloud Peak Wilderness | United States | Nature reserve | 4.68 | 3.8 / 5.2 | 0.80 | 0 |
| wd:Q1970506 | Taunus Nature Park | Germany | State or regional park | 4.68 | 4.4 / 5.0 | 0.60 | 0 |
| wd:Q1970509 | Hessian Rhön Nature Park | Germany | State or regional park | 4.68 | 4.4 / 5.0 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 1.27 | 2.5 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 1.27 | 2.5 / 0.0 | 1.00 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 2.6 / 2.6 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 2.6 / 2.6 | 0.60 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.69 | 2.7 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.94 | 3.2 / 2.5 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.06 | 3.3 / 2.7 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 2.7 / 3.5 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 2.7 / 3.5 | 0.60 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.17 | 3.2 / - | 0.30 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 3.1 / 3.5 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 3.44 | 3.4 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 3.44 | 3.4 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 3.44 | 3.4 / - | 0.30 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 3.4 / 3.5 | 0.60 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 3.62 | 3.6 / - | 0.30 | 1 |
| wd:Q2699921 | Arendal | Norway | City | 3.68 | 3.9 / 3.5 | 0.60 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.85 | 3.8 / 3.9 | 0.80 | 1 |
| wd:Q6348657 | Kaitoke Regional Park | New Zealand | State or regional park | 3.87 | 3.8 / 3.9 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 3.90 | 3.9 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.90 | 3.9 / - | 0.50 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.96 | 4.0 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.96 | 4.0 / - | 0.50 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 4.08 | 4.1 / - | 0.50 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 4.15 | 4.2 / - | 0.50 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 4.22 | 4.0 / 4.4 | 1.00 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 4.26 | 4.3 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 4.26 | 4.3 / - | 0.50 | 1 |
| wd:Q14523328 | Schloss Leopoldskron | Austria | Sacred place | 4.33 | 4.3 / - | 0.50 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 4.34 | 4.2 / 4.4 | 1.00 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 4.35 | 4.3 / - | 0.50 | 1 |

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
| wd:Q55140228 | Ancient village of Northern Syria | Syria | Historic site | 4.53 | 4.5 / 0.3 | 0.30 | 1 |

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.65 | 9.6 / - | 0.50 | 0 |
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
| wd:Q16567 | Columbus | United States | City | 4.69 | 4.3 / 5.4 | 0.80 | 1 |
| wd:Q1511987 | Kinchega National Park | Australia | National park | 4.69 | 4.7 / 4.7 | 0.60 | 1 |
| wd:Q1749839 | Kon Ka Kinh National Park | Vietnam | National park | 4.69 | 4.0 / 5.4 | 0.60 | 1 |
| wd:Q4155225 | Meanders of the Upper Daugava | Latvia | State or regional park | 4.69 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q200022 | Matsuyama | Japan | City | 4.69 | 4.5 / 4.9 | 0.80 | 1 |
| wd:Q207321 | Matsue | Japan | City | 4.69 | 4.5 / 4.9 | 0.80 | 1 |
| wd:Q936884 | Engelsberg Ironworks | Sweden | Historic site | 4.69 | 4.5 / 5.0 | 0.80 | 1 |
| wd:Q816402 | Ben Lomond National Park | Australia | National park | 4.69 | 4.1 / 5.2 | 0.60 | 1 |
| wd:Q1520216 | Tablas de Daimiel National Park | Spain | National park | 4.69 | 4.4 / 5.2 | 0.80 | 1 |
| wd:Q994312 | Tena | Ecuador | City | 4.69 | 3.5 / 5.4 | 0.80 | 1 |
| wd:Q1895 | Petrozavodsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q3927 | Astrakhan | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q4454 | Khabarovsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q6610 | Yakutsk | Russia | City | 4.69 | 4.4 / 4.9 | 0.60 | 1 |
| wd:Q918615 | Diamantina National Park | Australia | National park | 4.69 | 4.9 / 4.5 | 0.60 | 1 |
| wd:Q1513 | Nagpur | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q4629 | Surat | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q66568 | Kanpur | India | City | 4.69 | 4.3 / 5.3 | 0.80 | 1 |
| wd:Q180078 | Kermanshah | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q180103 | Ardabil | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q181578 | Qazvin | Iran | City | 4.68 | 3.7 / 5.7 | 0.60 | 1 |
| wd:Q1817735 | Bayanaul National Park | Kazakhstan | National park | 4.68 | 5.2 / 4.2 | 0.60 | 1 |
| wd:Q30988 | Hagåtña | United States | City | 4.68 | 4.0 / 5.4 | 0.60 | 1 |
| wd:Q93830 | Rinyirru (Lakefield) National Park | Australia | National park | 4.68 | 4.3 / 5.1 | 0.60 | 1 |
| wd:Q4406360 | Samarskaya Luka National Park | Russia | National park | 4.68 | 4.5 / 4.8 | 0.60 | 1 |
| wd:Q4901585 | Bhawal National Park | Bangladesh | National park | 4.68 | 4.2 / 5.2 | 0.60 | 1 |
| wd:Q491509 | Digya National Park | Ghana | National park | 4.68 | 4.1 / 5.3 | 0.60 | 1 |
| wd:Q932964 | Yanchep National Park | Australia | National park | 4.68 | 4.4 / 4.8 | 0.80 | 1 |
| wd:Q55249696 | Augsburg Water Management System | Germany | Historic site | 4.68 | 4.3 / 5.0 | 0.60 | 1 |
| wd:Q686539 | Hamburg Wadden Sea National Park | Germany | National park | 4.68 | 4.4 / 4.9 | 0.60 | 1 |

## Preset `inclusive-10000`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.2, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 10000, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 3.73
- Featured total: **10075** (by score 10004, added by minimum guarantees 0, forced in by overrides 71, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 10000, real count by score 10004 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 3.76 | 14 | 9839 | yes |
| 3.75 | 98 | 9937 | yes |
| 3.74 | 14 | 9951 | yes |
| 3.73 | 53 | 10004 | yes |
| 3.72 | 11 | 10015 | no |
| 3.71 | 23 | 10038 | no |
| 3.7 | 21 | 10059 | no |


- Information only: UNESCO places 1099, left out by this preset 92; named-art places 184, left out by score alone (before overrides) 71, left out finally 0
- Overlap with old feat (information only): old 8954; both 6070; only new 4005; only old 2884

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 1137 / 4878 | 23% |
| Canada | 396 / 1693 | 23% |
| Australia | 290 / 1159 | 25% |
| People's Republic of China | 316 / 617 | 51% |
| Italy | 322 / 539 | 60% |
| France | 376 / 529 | 71% |
| Spain | 353 / 443 | 80% |
| India | 283 / 441 | 64% |
| Brazil | 192 / 426 | 45% |
| Russia | 252 / 424 | 59% |
| United Kingdom | 320 / 404 | 79% |
| Germany | 294 / 387 | 76% |
| Japan | 223 / 360 | 62% |
| Turkey | 161 / 284 | 57% |
| Thailand | 110 / 262 | 42% |
| Slovenia | 73 / 242 | 30% |
| Mexico | 139 / 200 | 70% |
| Ukraine | 93 / 197 | 47% |
| Greece | 143 / 187 | 76% |
| Indonesia | 86 / 173 | 50% |
| Philippines | 57 / 173 | 33% |
| Norway | 105 / 170 | 62% |
| Switzerland | 84 / 155 | 54% |
| Sweden | 67 / 152 | 44% |
| Austria | 96 / 141 | 68% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Central African Republic | 5 / 28 | 18% |
| North Macedonia | 20 / 99 | 20% |
| United States | 1137 / 4878 | 23% |
| Canada | 396 / 1693 | 23% |
| Chad | 8 / 34 | 24% |
| Australia | 290 / 1159 | 25% |
| Liberia | 6 / 23 | 26% |
| Moldova | 12 / 46 | 26% |
| Maldives | 6 / 22 | 27% |
| Afghanistan | 13 / 45 | 29% |
| Algeria | 24 / 83 | 29% |
| Slovenia | 73 / 242 | 30% |
| Azerbaijan | 34 / 110 | 31% |
| Lithuania | 35 / 112 | 31% |
| Democratic Republic of the Congo | 29 / 90 | 32% |
| Philippines | 57 / 173 | 33% |
| Latvia | 33 / 96 | 34% |
| South Sudan | 7 / 20 | 35% |
| Dominican Republic | 17 / 47 | 36% |
| Paraguay | 11 / 29 | 38% |
| Mauritania | 8 / 21 | 38% |
| Angola | 15 / 39 | 38% |
| Libya | 13 / 33 | 39% |
| Republic of the Congo | 8 / 20 | 40% |
| Peru | 46 / 111 | 41% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 964 / 5988 | 16% |
| City | 1565 / 4276 | 37% |
| National park | 1796 / 3333 | 54% |
| Nature reserve | 509 / 1165 | 44% |
| Landmark | 945 / 1109 | 85% |
| Museum | 691 / 1015 | 68% |
| Historic site | 751 / 851 | 88% |
| Lake | 377 / 540 | 70% |
| Waterfall | 293 / 421 | 70% |
| Sacred place | 394 / 404 | 98% |
| Beach | 193 / 289 | 67% |
| Ski resort | 177 / 244 | 73% |
| Airport | 169 / 243 | 70% |
| Mountain | 230 / 242 | 95% |
| Zoo or garden | 206 / 239 | 86% |
| Capital | 205 / 206 | 100% |
| Castle | 183 / 185 | 99% |
| Marine protected area | 81 / 176 | 46% |
| Cave | 147 / 169 | 87% |
| Entertainment park | 138 / 156 | 88% |
| Dive site | 25 / 100 | 25% |
| Lighthouse | 36 / 56 | 64% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 6657 / 10615 | 63% |
| regional | 964 / 5988 | 16% |
| national | 1773 / 3306 | 54% |
| protected | 681 / 1498 | 45% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.08 | 6.1 / 1.0 | 0.10 | 0 |
| wd:Q1278115 | Fort Ross | United States | Castle | 3.72 | 3.5 / 4.2 | 0.80 | 1 |
| wd:Q1369185 | Kyiv TV Tower | Ukraine | Landmark | 3.72 | 3.5 / 4.2 | 0.80 | 0 |
| wd:Q1438819 | Fort Worden State Park | United States | State or regional park | 3.72 | 3.2 / 4.0 | 0.80 | 0 |
| wd:Q2509456 | Valmorel | France | Ski resort | 3.72 | 2.6 / 4.8 | 0.60 | 0 |
| wd:Q776585 | Auron | France | Ski resort | 3.72 | 2.6 / 4.8 | 0.60 | 0 |
| wd:Q1356004 | Jakarta History Museum | Indonesia | Museum | 3.72 | 3.4 / 4.3 | 0.80 | 0 |
| wd:Q37648 | Gitgit Waterfall | Indonesia | Waterfall | 3.72 | 3.4 / 4.3 | 0.80 | 0 |
| wd:Q220221 | Stazione Zoologica Anton Dohrn | Italy | Zoo or garden | 3.72 | 3.1 / 4.3 | 0.60 | 0 |
| wd:Q18383 | Providence | United States | City | 3.72 | 2.9 / 4.6 | 1.00 | 1 |
| wd:Q28848 | Saint Paul | United States | City | 3.72 | 2.9 / 4.6 | 1.00 | 1 |
| wd:Q270225 | Kindu | Democratic Republic of the Congo | City | 3.72 | 1.8 / 3.7 | 0.30 | 1 |
| wd:Q38572 | Josephine Falls | Australia | Waterfall | 3.71 | 3.5 / 4.0 | 0.60 | 0 |
| wd:Q940892 | Guaíra Falls | Brazil | Waterfall | 3.71 | 3.2 / 4.0 | 0.80 | 0 |
| wd:Q123177024 | Rio Preto State Park | Brazil | State or regional park | 3.71 | 1.5 / 3.7 | 0.30 | 0 |
| wd:Q1562707 | Juruena National Park | Brazil | National park | 3.71 | 2.8 / 3.7 | 0.30 | 1 |
| wd:Q1624 | Pasig | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q17175 | Marikina | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q18780 | Likasi | Democratic Republic of the Congo | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q261887 | Kikwit | Democratic Republic of the Congo | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q574903 | Lapu-Lapu | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q594275 | General Santos | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q685318 | Mactan | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q7208174 | Point Sur State Historic Park | United States | State or regional park | 3.71 | 3.5 / 3.9 | 0.60 | 0 |
| wd:Q726993 | Cotabato City | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q8854 | Las Piñas | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q8861 | Malabon | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q5617523 | Gulf State Park | United States | State or regional park | 3.71 | 3.0 / 4.2 | 0.80 | 0 |
| wd:Q189383 | Damietta | Egypt | City | 3.71 | 2.4 / 4.5 | 0.80 | 0 |
| wd:Q10345008 | Pico Paraná State Park | Brazil | State or regional park | 3.71 | 3.3 / 4.1 | 0.60 | 0 |
| wd:Q29962 | Asyut | Egypt | City | 3.71 | 2.5 / 4.4 | 0.80 | 1 |
| wd:Q3364618 | Normandie-Maine Regional Natural Park | France | State or regional park | 3.71 | 2.9 / 4.6 | 0.60 | 0 |
| wd:Q767660 | Monterrey-Gen. Mariano Escobedo | Mexico | Airport | 3.71 | 3.7 / 3.7 | 0.80 | 0 |
| wd:Q267971 | Triton Fountain | Italy | Landmark | 3.71 | 3.7 / 3.7 | 0.80 | 0 |
| wd:Q810735 | Batavia | Australia | Dive site | 3.71 | 3.4 / 3.9 | 0.80 | 0 |
| wd:Q668300 | Museum Rietberg | Switzerland | Museum | 3.70 | 3.6 / 3.9 | 0.80 | 0 |
| wd:Q1631337 | Lake Torrens National Park | Australia | National park | 3.70 | 2.6 / 3.7 | 0.30 | 0 |
| wd:Q3501344 | Zreče | Slovenia | City | 3.70 | 1.2 / 6.2 | 0.60 | 0 |
| wd:Q394340 | Žužemberk | Slovenia | City | 3.70 | 1.2 / 6.2 | 0.60 | 0 |
| wd:Q631387 | Žalec | Slovenia | City | 3.70 | 1.2 / 6.2 | 0.60 | 0 |
| wd:Q183111 | Jihlava | Czech Republic | City | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q7073634 | Oak Mountain State Park | United States | State or regional park | 3.70 | 3.5 / 3.9 | 0.60 | 0 |
| wd:Q10842968 | Toccoa Falls | United States | Waterfall | 3.70 | 3.1 / 4.3 | 0.60 | 0 |
| wd:Q4391975 | Verkiai Regional Park | Lithuania | State or regional park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1249761 | Gunung Palung National Park | Indonesia | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1412367 | Popham Beach State Park | United States | State or regional park | 3.70 | 3.4 / 4.0 | 0.60 | 0 |
| wd:Q1651303 | Dwingelderveld National Park | Kingdom of the Netherlands | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1651364 | Siberut National Park | Indonesia | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1651436 | De Alde Feanen National Park | Kingdom of the Netherlands | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q19401632 | Dwejra Tower | Malta | Landmark | 3.70 | 3.1 / 4.3 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.76 | 1.5 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.76 | 1.5 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 1.83 | 1.8 / - | 0.50 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 2.27 | 2.3 / - | 0.30 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.38 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.38 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 2.52 | 2.5 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.52 | 2.5 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.52 | 2.5 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.52 | 2.5 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 2.52 | 2.5 / - | 0.30 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.52 | 2.5 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.52 | 2.5 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.54 | 2.3 / 2.9 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.60 | 2.2 / 3.3 | 0.80 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 2.69 | 2.7 / - | 0.30 | 1 |
| wd:Q12375138 | Skien | Norway | City | 2.82 | 1.6 / 4.0 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 2.82 | 1.6 / 4.0 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 2.94 | 2.9 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 2.94 | 2.9 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 2.94 | 2.9 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 2.94 | 2.9 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 2.94 | 2.9 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 2.94 | 2.9 / - | 0.50 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.98 | 2.8 / 3.2 | 1.00 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.00 | 2.0 / 4.0 | 0.60 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.00 | 3.0 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.00 | 3.0 / - | 0.50 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 3.10 | 3.1 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.10 | 3.1 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 3.10 | 3.1 / - | 0.50 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.17 | 2.3 / 4.0 | 0.60 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 3.25 | 3.2 / - | 0.50 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2121329 | Syon House | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2106892 | Powderham Castle | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q2083316 | Bréhat | France | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q19841 | Knebworth House | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q1981760 | West Wycombe Park House | United Kingdom | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q1643144 | Hôtel de Sully | France | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |
| wd:Q1632912 | Palais Galliera | France | Landmark | 3.35 | 3.4 / - | 0.50 | 1 |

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

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.04 | 9.0 / - | 0.50 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 9.03 | 8.9 / 9.2 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1278115 | Fort Ross | United States | Castle | 3.72 | 3.5 / 4.2 | 0.80 | 1 |
| wd:Q18383 | Providence | United States | City | 3.72 | 2.9 / 4.6 | 1.00 | 1 |
| wd:Q28848 | Saint Paul | United States | City | 3.72 | 2.9 / 4.6 | 1.00 | 1 |
| wd:Q270225 | Kindu | Democratic Republic of the Congo | City | 3.72 | 1.8 / 3.7 | 0.30 | 1 |
| wd:Q1562707 | Juruena National Park | Brazil | National park | 3.71 | 2.8 / 3.7 | 0.30 | 1 |
| wd:Q1624 | Pasig | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q17175 | Marikina | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q18780 | Likasi | Democratic Republic of the Congo | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q261887 | Kikwit | Democratic Republic of the Congo | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q574903 | Lapu-Lapu | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q594275 | General Santos | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q685318 | Mactan | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q726993 | Cotabato City | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q8854 | Las Piñas | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q8861 | Malabon | Philippines | City | 3.71 | 3.7 / - | 0.30 | 1 |
| wd:Q29962 | Asyut | Egypt | City | 3.71 | 2.5 / 4.4 | 0.80 | 1 |
| wd:Q183111 | Jihlava | Czech Republic | City | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q4391975 | Verkiai Regional Park | Lithuania | State or regional park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1249761 | Gunung Palung National Park | Indonesia | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1651303 | Dwingelderveld National Park | Kingdom of the Netherlands | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1651364 | Siberut National Park | Indonesia | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q1651436 | De Alde Feanen National Park | Kingdom of the Netherlands | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q929856 | Bantimurung – Bulusaraung National Park | Indonesia | National park | 3.70 | 3.1 / 4.3 | 0.60 | 1 |
| wd:Q42448 | Sheffield | United Kingdom | City | 3.70 | 3.7 / - | 0.50 | 1 |
| wd:Q1193916 | Samuel Beckett Bridge | Ireland | Landmark | 3.70 | 3.3 / 4.3 | 0.80 | 1 |
| wd:Q612901 | National Park Thayatal | Austria | National park | 3.69 | 3.5 / 4.1 | 0.80 | 1 |
| wd:Q1585827 | Kutini-Payamu National Park | Australia | National park | 3.69 | 2.6 / 3.7 | 0.30 | 1 |
| wd:Q4948647 | Bothnian Sea National Park | Finland | National park | 3.69 | 2.6 / 4.7 | 0.60 | 1 |
| wd:Q167024 | Basse-Terre | France | City | 3.69 | 2.7 / 4.3 | 0.80 | 1 |
| wd:Q8709 | London Stansted Airport | United Kingdom | Airport | 3.69 | 3.1 / 4.3 | 1.00 | 1 |

## Preset `diag-rg-rc-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "diagnostic": true, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "diagnostic: same as balanced-7500 but only rg and rc (rgc, rcc weight 0), to test whether category-relative ratings inflate shares", "ratingWeights": {"rc": 0.5, "rcc": 0.0, "rg": 0.5, "rgc": 0.0}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.61
- Featured total: **7650** (by score 7501, added by minimum guarantees 0, forced in by overrides 149, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 7500, real count by score 7501 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.64 | 11 | 7470 | yes |
| 4.63 | 7 | 7477 | yes |
| 4.62 | 2 | 7479 | yes |
| 4.61 | 22 | 7501 | yes |
| 4.6 | 17 | 7518 | no |
| 4.59 | 26 | 7544 | no |
| 4.58 | 2 | 7546 | no |


- Information only: UNESCO places 1099, left out by this preset 137; named-art places 184, left out by score alone (before overrides) 149, left out finally 0
- Overlap with old feat (information only): old 8954; both 4984; only new 2666; only old 3970

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 740 / 4878 | 15% |
| Canada | 255 / 1693 | 15% |
| Australia | 208 / 1159 | 18% |
| People's Republic of China | 215 / 617 | 35% |
| Italy | 274 / 539 | 51% |
| France | 320 / 529 | 60% |
| Spain | 211 / 443 | 48% |
| India | 217 / 441 | 49% |
| Brazil | 151 / 426 | 35% |
| Russia | 160 / 424 | 38% |
| United Kingdom | 267 / 404 | 66% |
| Germany | 204 / 387 | 53% |
| Japan | 168 / 360 | 47% |
| Turkey | 133 / 284 | 47% |
| Thailand | 73 / 262 | 28% |
| Slovenia | 37 / 242 | 15% |
| Mexico | 113 / 200 | 56% |
| Ukraine | 73 / 197 | 37% |
| Greece | 120 / 187 | 64% |
| Indonesia | 67 / 173 | 39% |
| Philippines | 41 / 173 | 24% |
| Norway | 82 / 170 | 48% |
| Switzerland | 64 / 155 | 41% |
| Sweden | 51 / 152 | 34% |
| Austria | 79 / 141 | 56% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 255 / 1693 | 15% |
| United States | 740 / 4878 | 15% |
| Slovenia | 37 / 242 | 15% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Australia | 208 / 1159 | 18% |
| North Macedonia | 18 / 99 | 18% |
| Algeria | 16 / 83 | 19% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 90 | 21% |
| Moldova | 10 / 46 | 22% |
| Lithuania | 25 / 112 | 22% |
| Philippines | 41 / 173 | 24% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 110 | 25% |
| Angola | 10 / 39 | 26% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Thailand | 73 / 262 | 28% |
| Peru | 31 / 111 | 28% |
| Dominican Republic | 15 / 47 | 32% |
| Mauritania | 7 / 21 | 33% |
| Sweden | 51 / 152 | 34% |

Country with zero featured (check manually, nothing is raised automatically): 1: Isle of Man

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 484 / 5988 | 8% |
| City | 1067 / 4276 | 25% |
| National park | 1401 / 3333 | 42% |
| Nature reserve | 310 / 1165 | 27% |
| Landmark | 849 / 1109 | 77% |
| Museum | 566 / 1015 | 56% |
| Historic site | 708 / 851 | 83% |
| Lake | 280 / 540 | 52% |
| Waterfall | 211 / 421 | 50% |
| Sacred place | 383 / 404 | 95% |
| Beach | 142 / 289 | 49% |
| Ski resort | 135 / 244 | 55% |
| Airport | 58 / 243 | 24% |
| Mountain | 215 / 242 | 89% |
| Zoo or garden | 146 / 239 | 61% |
| Capital | 204 / 206 | 99% |
| Castle | 179 / 185 | 97% |
| Marine protected area | 58 / 176 | 33% |
| Cave | 109 / 169 | 64% |
| Entertainment park | 114 / 156 | 73% |
| Dive site | 13 / 100 | 13% |
| Lighthouse | 18 / 56 | 32% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5353 / 10615 | 50% |
| regional | 484 / 5988 | 8% |
| national | 1382 / 3306 | 42% |
| protected | 431 / 1498 | 29% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.45 | 5.5 / 0.9 | 0.10 | 0 |
| wd:Q1404704 | Nimrod Fortress | Syria | National park | 4.60 | 4.3 / 4.8 | 0.80 | 1 |
| wd:Q156198 | Messeturm | Germany | Landmark | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q174645 | Walchensee | Germany | Lake | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q175404 | Alpsee | Germany | Lake | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q2066231 | Pedernales Falls State Park | United States | State or regional park | 4.60 | 3.4 / 5.3 | 0.80 | 1 |
| wd:Q27876724 | Ilha do Cardoso State Park | Brazil | State or regional park | 4.60 | 2.7 / 5.7 | 0.80 | 0 |
| wd:Q29641869 | Monadnock State Park | United States | State or regional park | 4.60 | 3.0 / 5.6 | 0.80 | 0 |
| wd:Q321789 | Einstein Tower | Germany | Landmark | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q3350326 | Bangladesh National Zoo | Bangladesh | Zoo or garden | 4.60 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q3367227 | Pasayten Wilderness | United States | Nature reserve | 4.60 | 3.0 / 5.6 | 0.80 | 1 |
| wd:Q573852 | Uluburun shipwreck | Turkey | Dive site | 4.60 | 3.2 / 5.5 | 0.80 | 0 |
| wd:Q6743398 | Malibu Creek State Park | United States | State or regional park | 4.60 | 3.0 / 5.6 | 0.80 | 1 |
| wd:Q688353 | Ethnological Museum Berlin | Germany | Museum | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q702771 | Tierpark Berlin | Germany | Zoo or garden | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q707660 | Botanischer Garten München-Nymphenburg | Germany | Zoo or garden | 4.60 | 4.1 / 5.5 | 0.80 | 0 |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.60 | 4.1 / 5.5 | 0.80 | 1 |
| wd:Q753791 | Temple of Vesta | Italy | Sacred place | 4.60 | 4.1 / 5.5 | 0.80 | 1 |
| wd:Q1420336 | Sierra de las Nieves National Park | Spain | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q1438951 | Kosterhavet National Park | Sweden | National park | 4.59 | 3.2 / 6.0 | 1.00 | 1 |
| wd:Q1505447 | Stora Sjöfallet National Park | Sweden | National park | 4.59 | 3.2 / 6.0 | 1.00 | 1 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q1744024 | Slovak National Gallery | Slovakia | Museum | 4.59 | 3.9 / 5.3 | 0.60 | 0 |
| wd:Q20031360 | Mounts Banahaw–San Cristobal Protected Landscape | Philippines | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q264948 | Cordillera Azul National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q2812162 | Alto Purús National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q291093 | Pont Mirabeau | France | Landmark | 4.59 | 3.9 / 5.3 | 1.00 | 0 |
| wd:Q3303191 | Gjergj Kastrioti Skënderbeu National Museum | Albania | Museum | 4.59 | 3.6 / 5.5 | 0.60 | 0 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q3376479 | Sõrve Lighthouse | Estonia | Lighthouse | 4.59 | 2.7 / 6.5 | 0.60 | 1 |
| wd:Q38221 | Maria Cristina Falls | Philippines | Waterfall | 4.59 | 3.4 / 5.8 | 0.60 | 0 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q587174 | Bahuaja-Sonene National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q6729649 | Magaluf Beach | Spain | Beach | 4.59 | 3.6 / 5.5 | 0.60 | 0 |
| wd:Q6904489 | Montauk Point State Park | United States | State or regional park | 4.59 | 3.4 / 5.8 | 1.00 | 0 |
| wd:Q705557 | Art Gallery of South Australia | Australia | Museum | 4.59 | 3.2 / 6.0 | 1.00 | 0 |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q770357 | Sohoton Natural Bridge National Park | Philippines | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q211516 | Võrtsjärv | Estonia | Lake | 4.59 | 3.4 / 6.5 | 0.80 | 0 |
| wd:Q1475 | Quezon City | Philippines | City | 4.58 | 3.9 / 5.8 | 0.80 | 1 |
| wd:Q5354093 | Eldorado Canyon State Park | United States | State or regional park | 4.58 | 3.3 / 5.4 | 0.80 | 0 |
| wd:Q1024971 | Cabrillo National Monument | United States | Landmark | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q1069148 | Chelsea Physic Garden | United Kingdom | Zoo or garden | 4.57 | 3.6 / 6.1 | 0.80 | 0 |
| wd:Q1121848 | Quoddy Head State Park | United States | State or regional park | 4.57 | 3.4 / 5.3 | 0.80 | 0 |
| wd:Q1128074 | Yuma Territorial Prison | United States | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.68 | 1.4 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.68 | 1.4 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 1.82 | 1.8 / - | 0.50 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 2.27 | 2.3 / - | 0.30 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.39 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.39 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.39 | 2.0 / 2.7 | 1.00 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 2.50 | 2.5 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.50 | 2.5 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.50 | 2.5 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.50 | 2.5 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 2.50 | 2.5 / - | 0.30 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.50 | 2.5 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.50 | 2.5 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.53 | 2.3 / 3.0 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.56 | 2.0 / 3.4 | 0.80 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 2.73 | 2.7 / - | 0.30 | 1 |
| wd:Q12375138 | Skien | Norway | City | 2.84 | 1.6 / 4.1 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 2.84 | 1.6 / 4.1 | 0.60 | 1 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 2.95 | 3.0 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 2.95 | 3.0 / - | 0.50 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.07 | 2.0 / 4.1 | 0.60 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 3.07 | 2.5 / 3.6 | 1.00 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 3.18 | 3.2 / - | 0.50 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 3.18 | 3.2 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.18 | 3.2 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 3.18 | 3.2 / - | 0.50 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.18 | 2.3 / 4.1 | 0.60 | 1 |
| wd:Q216185 | Charing Cross | United Kingdom | Landmark | 3.32 | 2.7 / 4.3 | 0.80 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.30 | 1 |
| wd:Q3054354 | Engyō-ji Temple | Japan | Landmark | 3.41 | 3.4 / - | 0.30 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2241121 | Château de Fénelon | France | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2121329 | Syon House | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |
| wd:Q2106892 | Powderham Castle | United Kingdom | Landmark | 3.41 | 3.4 / - | 0.50 | 1 |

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

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q1251261 | Wah Cantonment | Pakistan | City | 2.73 | 2.7 / - | 0.10 | 0 |
| wd:Q1273644 | Pikine | Senegal | City | 2.73 | 2.7 / - | 0.10 | 0 |
| wd:Q132891238 | Anacaona National Park | Dominican Republic | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q139559732 | Cabo Cabrón National Park | Dominican Republic | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1588750 | Furna Feia National Park | Brazil | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q16668926 | Sacromonte National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |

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
| wd:Q187635 | Qutb Minar | India | Landmark | 8.84 | 8.5 / 9.2 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.84 | 8.6 / 9.0 | 1.00 | 0 |
| wd:Q183562 | Umayyad Mosque | Syria | Sacred place | 8.82 | 8.4 / 9.2 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1404704 | Nimrod Fortress | Syria | National park | 4.60 | 4.3 / 4.8 | 0.80 | 1 |
| wd:Q2066231 | Pedernales Falls State Park | United States | State or regional park | 4.60 | 3.4 / 5.3 | 0.80 | 1 |
| wd:Q3350326 | Bangladesh National Zoo | Bangladesh | Zoo or garden | 4.60 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q3367227 | Pasayten Wilderness | United States | Nature reserve | 4.60 | 3.0 / 5.6 | 0.80 | 1 |
| wd:Q6743398 | Malibu Creek State Park | United States | State or regional park | 4.60 | 3.0 / 5.6 | 0.80 | 1 |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.60 | 4.1 / 5.5 | 0.80 | 1 |
| wd:Q753791 | Temple of Vesta | Italy | Sacred place | 4.60 | 4.1 / 5.5 | 0.80 | 1 |
| wd:Q1420336 | Sierra de las Nieves National Park | Spain | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q1438951 | Kosterhavet National Park | Sweden | National park | 4.59 | 3.2 / 6.0 | 1.00 | 1 |
| wd:Q1505447 | Stora Sjöfallet National Park | Sweden | National park | 4.59 | 3.2 / 6.0 | 1.00 | 1 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q20031360 | Mounts Banahaw–San Cristobal Protected Landscape | Philippines | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q264948 | Cordillera Azul National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q2812162 | Alto Purús National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q3376479 | Sõrve Lighthouse | Estonia | Lighthouse | 4.59 | 2.7 / 6.5 | 0.60 | 1 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q587174 | Bahuaja-Sonene National Park | Peru | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.59 | 3.6 / 5.5 | 0.60 | 1 |
| wd:Q770357 | Sohoton Natural Bridge National Park | Philippines | National park | 4.59 | 3.4 / 5.8 | 0.60 | 1 |
| wd:Q1475 | Quezon City | Philippines | City | 4.58 | 3.9 / 5.8 | 0.80 | 1 |
| wd:Q1024971 | Cabrillo National Monument | United States | Landmark | 4.57 | 3.6 / 6.1 | 0.80 | 1 |
| wd:Q1128074 | Yuma Territorial Prison | United States | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q1131688 | Coquihalla Canyon Provincial Park | Canada | State or regional park | 4.57 | 2.7 / 5.7 | 0.80 | 1 |
| wd:Q16890300 | Chihsingtan Beach | Taiwan | Beach | 4.57 | 2.7 / 5.7 | 0.80 | 1 |

## Preset `superseded-quota-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "SUPERSEDED: earlier variant with hard quotas (2 per country, 5 per category); kept only for comparison", "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 5, "minPerCountry": 2, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "superseded": true, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.01
- Featured total: **7634** (by score 7482, added by minimum guarantees 3, forced in by overrides 149, forced out 0)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 8081
- Needs review (no model knows the place; never featured by score): 4053
- Target 7500, real count by score 7482 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.04 | 10 | 7407 | yes |
| 5.03 | 28 | 7435 | yes |
| 5.02 | 31 | 7466 | yes |
| 5.01 | 16 | 7482 | yes |
| 5.0 | 42 | 7524 | no |
| 4.99 | 23 | 7547 | no |
| 4.98 | 23 | 7570 | no |


- Information only: UNESCO places 1099, left out by this preset 139; named-art places 184, left out by score alone (before overrides) 149, left out finally 0
- Overlap with old feat (information only): old 8954; both 4967; only new 2667; only old 3987

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 803 / 4878 | 16% |
| Canada | 261 / 1693 | 15% |
| Australia | 209 / 1159 | 18% |
| People's Republic of China | 227 / 617 | 37% |
| Italy | 275 / 539 | 51% |
| France | 328 / 529 | 62% |
| Spain | 214 / 443 | 48% |
| India | 213 / 441 | 48% |
| Brazil | 153 / 426 | 36% |
| Russia | 151 / 424 | 36% |
| United Kingdom | 267 / 404 | 66% |
| Germany | 209 / 387 | 54% |
| Japan | 164 / 360 | 46% |
| Turkey | 125 / 284 | 44% |
| Thailand | 74 / 262 | 28% |
| Slovenia | 38 / 242 | 16% |
| Mexico | 112 / 200 | 56% |
| Ukraine | 73 / 197 | 37% |
| Greece | 116 / 187 | 62% |
| Indonesia | 56 / 173 | 32% |
| Philippines | 43 / 173 | 25% |
| Norway | 79 / 170 | 46% |
| Switzerland | 65 / 155 | 42% |
| Sweden | 49 / 152 | 32% |
| Austria | 81 / 141 | 57% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 3 / 23 | 13% |
| Papua New Guinea | 3 / 23 | 13% |
| Maldives | 3 / 22 | 14% |
| Canada | 261 / 1693 | 15% |
| Slovenia | 38 / 242 | 16% |
| North Macedonia | 16 / 99 | 16% |
| United States | 803 / 4878 | 16% |
| Chad | 6 / 34 | 18% |
| Central African Republic | 5 / 28 | 18% |
| Australia | 209 / 1159 | 18% |
| Algeria | 15 / 83 | 18% |
| Moldova | 9 / 46 | 20% |
| Angola | 8 / 39 | 21% |
| Latvia | 20 / 96 | 21% |
| Democratic Republic of the Congo | 19 / 90 | 21% |
| Lithuania | 24 / 112 | 21% |
| Philippines | 43 / 173 | 25% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 28 / 110 | 25% |
| Afghanistan | 12 / 45 | 27% |
| Libya | 9 / 33 | 27% |
| Paraguay | 8 / 29 | 28% |
| Thailand | 74 / 262 | 28% |
| Peru | 33 / 111 | 30% |
| Nigeria | 22 / 73 | 30% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 533 / 5988 | 9% |
| City | 1004 / 4276 | 23% |
| National park | 1362 / 3333 | 41% |
| Nature reserve | 331 / 1165 | 28% |
| Landmark | 838 / 1109 | 76% |
| Museum | 560 / 1015 | 55% |
| Historic site | 701 / 851 | 82% |
| Lake | 274 / 540 | 51% |
| Waterfall | 214 / 421 | 51% |
| Sacred place | 383 / 404 | 95% |
| Beach | 142 / 289 | 49% |
| Ski resort | 137 / 244 | 56% |
| Airport | 92 / 243 | 38% |
| Mountain | 212 / 242 | 88% |
| Zoo or garden | 154 / 239 | 64% |
| Capital | 202 / 206 | 98% |
| Castle | 179 / 185 | 97% |
| Marine protected area | 61 / 176 | 35% |
| Cave | 107 / 169 | 63% |
| Entertainment park | 112 / 156 | 72% |
| Dive site | 14 / 100 | 14% |
| Lighthouse | 22 / 56 | 39% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5305 / 10615 | 50% |
| regional | 533 / 5988 | 9% |
| national | 1344 / 3306 | 41% |
| protected | 452 / 1498 | 30% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q1494110 | Gardens of Stone National Park | Australia | National park | 5.00 | 3.9 / 6.1 | 0.60 | 1 |
| wd:Q210365 | Beihai | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q2104482 | Porongurup National Park | Australia | National park | 5.00 | 3.8 / 6.2 | 0.60 | 1 |
| wd:Q216077 | Jiujiang | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q324293 | Anyang | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q382121 | Zifeng Tower | People's Republic of China | Landmark | 5.00 | 4.2 / 5.8 | 0.60 | 0 |
| wd:Q533157 | Tianshui | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q571033 | Hulunbuir | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q58560 | Qinhuangdao | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q59227 | Chaozhou | People's Republic of China | City | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q83640 | Dian Lake | People's Republic of China | Lake | 5.00 | 4.2 / 5.8 | 0.60 | 0 |
| wd:Q894 | Samara | Russia | City | 5.00 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q908 | Rostov-on-Don | Russia | City | 5.00 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q278667 | Rajiv Gandhi International Airport | India | Airport | 5.00 | 4.7 / 5.3 | 1.00 | 0 |
| wd:Q821557 | Nice Côte d'Azur Airport | France | Airport | 5.00 | 5.2 / 4.8 | 1.00 | 1 |
| wd:Q1754183 | Skuleskogen National Park | Sweden | National park | 5.00 | 3.7 / 6.3 | 1.00 | 1 |
| wd:Q7971803 | Washington Crossing State Park | United States | State or regional park | 5.00 | 3.1 / 6.1 | 0.80 | 0 |
| wd:Q1142817 | Mount Narodnaya | Russia | Mountain | 5.00 | 4.3 / 5.7 | 0.60 | 0 |
| wd:Q492760 | Movile Cave | Romania | Cave | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q6729649 | Magaluf Beach | Spain | Beach | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q713310 | Hualien City | Taiwan | City | 5.00 | 3.5 / 6.5 | 1.00 | 1 |
| wd:Q1034435 | Cape Henlopen State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q1034453 | Cape Lookout State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 0 |
| wd:Q1050851 | Cathedral Caverns State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q1156679 | Saikai National Park | Japan | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1350009 | H'Art Museum | Kingdom of the Netherlands | Museum | 5.00 | 3.5 / 6.5 | 0.60 | 0 |
| wd:Q1577229 | Sør-Spitsbergen National Park | Norway | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1681449 | Jamkaran Mosque | Iran | Landmark | 5.00 | 3.5 / 6.5 | 0.60 | 0 |
| wd:Q1737898 | Keibul Lamjao National Park | India | National park | 5.00 | 3.3 / 6.7 | 1.00 | 1 |
| wd:Q20095570 | Myōkō-Togakushi Renzan National Park | Japan | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q2568630 | Sint Eustatius National Marine Park | Kingdom of the Netherlands | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q271000 | Bouaké | Ivory Coast | City | 5.00 | 4.0 / 6.0 | 0.60 | 0 |
| wd:Q3400914 | Gunung Merapi National Park | Indonesia | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q37934777 | Cape Blanco State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 0 |
| wd:Q5182899 | Crawford Notch State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 0 |
| wd:Q7446357 | Gunung Ledang National Park | Malaysia | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1476823 | Tuzigoot National Monument | United States | Landmark | 5.00 | 3.3 / 6.7 | 1.00 | 1 |
| wd:Q11025 | Semarang | Indonesia | City | 5.00 | 4.1 / 6.5 | 0.80 | 0 |
| wd:Q41843 | Beersheba | Israel | City | 5.00 | 4.1 / 6.5 | 0.80 | 1 |
| wd:Q5779 | Banda Aceh | Indonesia | City | 5.00 | 4.1 / 6.5 | 0.80 | 0 |
| wd:Q671475 | Logan International Airport | United States | Airport | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q853886 | Harry Reid International Airport | United States | Airport | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q610955 | Valley of Narcissi | Ukraine | Nature reserve | 4.99 | 4.2 / 6.3 | 0.80 | 0 |
| wd:Q877319 | Lake Itasca | United States | Lake | 4.99 | 4.2 / 6.3 | 0.80 | 0 |
| wd:Q21933611 | Parramatta Park | Australia | State or regional park | 4.99 | 3.6 / 5.8 | 0.80 | 0 |
| wd:Q171617 | Campinas | Brazil | City | 4.99 | 3.2 / 6.8 | 1.00 | 1 |
| wd:Q26345 | Kalmar | Sweden | City | 4.99 | 3.9 / 6.1 | 1.00 | 1 |
| wd:Q59095 | Zhuhai | People's Republic of China | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q157032 | Prilep | North Macedonia | City | 4.99 | 3.4 / 6.5 | 0.60 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.00 | 2.0 / - | 0.50 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 2.48 | 2.5 / - | 0.30 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.75 | 2.7 / - | 0.30 | 1 |
| wd:Q1534537 | Schnals Valley | Italy | Landmark | 2.75 | 2.7 / - | 0.30 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.75 | 2.7 / - | 0.50 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.77 | 2.5 / 3.2 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.84 | 2.4 / 3.6 | 0.80 | 1 |
| wd:Q4081677 | Aq Qaya | Ukraine | Landmark | 2.93 | 2.9 / - | 0.30 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q1220518 | Diego Martin | Trinidad and Tobago | City | 3.16 | 2.2 / 4.1 | 0.60 | 0 |
| wd:Q879819 | Moritzburg | Germany | Landmark | 3.20 | 3.2 / - | 0.30 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q3295796 | Lake Lanier | United States | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.20 | 3.2 / - | 0.50 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q694747 | Vienna Volksoper | Austria | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.27 | 3.3 / - | 0.50 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.2 / 4.4 | 0.60 | 1 |
| wd:Q649329 | Ennerdale Water | United Kingdom | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 3.39 | 3.4 / - | 0.50 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 2.5 / 4.4 | 0.60 | 1 |
| wd:Q2373648 | Santuario della Madonna del Divino Amore | Italy | Sacred place | 3.55 | 3.5 / - | 0.50 | 1 |
| wd:Q7814422 | Tollymore Forest Park | United Kingdom | Landmark | 3.57 | 3.6 / - | 0.50 | 1 |
| wd:Q2243801 | Tjolöholm Castle | Sweden | Landmark | 3.57 | 3.6 / - | 0.50 | 1 |
| wd:Q779211 | New Slains Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q691283 | St John's College | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.30 | 1 |
| wd:Q587888 | Ghost Ranch | United States | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q571421 | Kunsthaus Tacheles | Germany | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2740733 | Cunda Island | Turkey | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2600886 | Oxford Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2443707 | Kedleston Hall | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2351129 | Ashdown Forest | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2121329 | Syon House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2106892 | Powderham Castle | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q2083316 | Bréhat | France | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q19841 | Knebworth House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q1981760 | West Wycombe Park House | United Kingdom | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |
| wd:Q1643144 | Hôtel de Sully | France | Landmark | 3.66 | 3.7 / - | 0.50 | 1 |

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

Needs review: 4053 places (examples below, highest rated first)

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
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 8.95 | 9.0 / - | 0.50 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1494110 | Gardens of Stone National Park | Australia | National park | 5.00 | 3.9 / 6.1 | 0.60 | 1 |
| wd:Q2104482 | Porongurup National Park | Australia | National park | 5.00 | 3.8 / 6.2 | 0.60 | 1 |
| wd:Q894 | Samara | Russia | City | 5.00 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q908 | Rostov-on-Don | Russia | City | 5.00 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q821557 | Nice Côte d'Azur Airport | France | Airport | 5.00 | 5.2 / 4.8 | 1.00 | 1 |
| wd:Q1754183 | Skuleskogen National Park | Sweden | National park | 5.00 | 3.7 / 6.3 | 1.00 | 1 |
| wd:Q713310 | Hualien City | Taiwan | City | 5.00 | 3.5 / 6.5 | 1.00 | 1 |
| wd:Q1034435 | Cape Henlopen State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q1050851 | Cathedral Caverns State Park | United States | State or regional park | 5.00 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q1156679 | Saikai National Park | Japan | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1577229 | Sør-Spitsbergen National Park | Norway | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1737898 | Keibul Lamjao National Park | India | National park | 5.00 | 3.3 / 6.7 | 1.00 | 1 |
| wd:Q20095570 | Myōkō-Togakushi Renzan National Park | Japan | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q2568630 | Sint Eustatius National Marine Park | Kingdom of the Netherlands | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q3400914 | Gunung Merapi National Park | Indonesia | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q7446357 | Gunung Ledang National Park | Malaysia | National park | 5.00 | 3.5 / 6.5 | 0.60 | 1 |
| wd:Q1476823 | Tuzigoot National Monument | United States | Landmark | 5.00 | 3.3 / 6.7 | 1.00 | 1 |
| wd:Q41843 | Beersheba | Israel | City | 5.00 | 4.1 / 6.5 | 0.80 | 1 |
| wd:Q671475 | Logan International Airport | United States | Airport | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q853886 | Harry Reid International Airport | United States | Airport | 5.00 | 4.2 / 5.8 | 1.00 | 1 |
| wd:Q171617 | Campinas | Brazil | City | 4.99 | 3.2 / 6.8 | 1.00 | 1 |
| wd:Q26345 | Kalmar | Sweden | City | 4.99 | 3.9 / 6.1 | 1.00 | 1 |
| wd:Q59095 | Zhuhai | People's Republic of China | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q157032 | Prilep | North Macedonia | City | 4.99 | 3.4 / 6.5 | 0.60 | 1 |
| wd:Q121409776 | Mangrove National Park | United Arab Emirates | National park | 4.99 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q467501 | Khorugh | Tajikistan | City | 4.99 | 3.7 / 6.3 | 0.60 | 1 |
| wd:Q692011 | Padjelanta National Park | Sweden | National park | 4.99 | 3.8 / 6.2 | 1.00 | 1 |
| wd:Q5263981 | Desert National Wildlife Refuge | United States | Nature reserve | 4.99 | 2.7 / 6.3 | 0.80 | 1 |
| wd:Q64735723 | Sardis and the Lydian Tumuli of Bin Tepe | Turkey | Historic site | 4.99 | 3.9 / 5.6 | 0.80 | 1 |
| wd:Q1505447 | Stora Sjöfallet National Park | Sweden | National park | 4.99 | 3.7 / 6.3 | 1.00 | 1 |

