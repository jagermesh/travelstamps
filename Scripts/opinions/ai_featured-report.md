# ai_featured preview

Analysis only. Inputs: claude-sonnet (22658 places), gpt-6.2 (22658 places). UNESCO, named art and old feat are not inputs; manual overrides (feat true/false) win.

## Summary

| preset | target | real count | threshold | needs review | UNESCO left out | named art left out by score | both (old+new) | only new | only old | decided by one model | countries with 0 | categories with 0 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| strict-6000 | 6000 | 6563 | 5.98 | 4044 | 311 | 167 | 4561 | 2002 | 5148 | 7155 | 1 | 0 |
| balanced-7500 | 7500 | 9304 | 4.90 | 4044 | 173 | 116 | 5960 | 3344 | 3749 | 7155 | 0 | 0 |
| calibrated-7500 | 7500 | 8010 | 5.34 | 4044 | 216 | 136 | 5324 | 2686 | 4385 | 7155 | 1 | 0 |
| calibrated-8500 | 8500 | 8963 | 5.00 | 4044 | 179 | 117 | 5818 | 3145 | 3891 | 7155 | 0 | 0 |
| inclusive-10000 | 10000 | 10236 | 4.34 | 4044 | 152 | 92 | 6354 | 3882 | 3355 | 7155 | 0 | 0 |
| diag-rg-rc-7500 (diagnostic) | 7500 | 8011 | 5.11 | 4044 | 206 | 134 | 5366 | 2645 | 4343 | 7155 | 0 | 0 |
| superseded-quota-7500 (SUPERSEDED, quotas) | 7500 | 8015 | 5.43 | 4044 | 213 | 137 | 5325 | 2690 | 4384 | 7155 | 0 | 0 |

Overlap between presets (places featured in both / smaller preset size):

|  | strict-6000 | balanced-7500 | calibrated-7500 | calibrated-8500 | inclusive-10000 | diag-rg-rc-7500 | superseded-quota-7500 |
|---|---|---|---|---|---|---|---|
| strict-6000 | 6563 | 6563 | 6545 | 6546 | 6563 | 6547 | 6563 |
| balanced-7500 | 6563 | 9304 | 8009 | 8925 | 9304 | 8011 | 8013 |
| calibrated-7500 | 6545 | 8009 | 8010 | 8010 | 8009 | 7772 | 7806 |
| calibrated-8500 | 6546 | 8925 | 8010 | 8963 | 8960 | 7947 | 7949 |
| inclusive-10000 | 6563 | 9304 | 8009 | 8960 | 10236 | 8011 | 8014 |
| diag-rg-rc-7500 | 6547 | 8011 | 7772 | 7947 | 8011 | 8011 | 7874 |
| superseded-quota-7500 | 6563 | 8013 | 7806 | 7949 | 8014 | 7874 | 8015 |

### Zero featured, to check manually (nothing is raised automatically)

- `strict-6000`: countries 1: Anguilla; categories 0
- `balanced-7500`: countries 0; categories 0
- `calibrated-7500`: countries 1: Anguilla; categories 0
- `calibrated-8500`: countries 0; categories 0
- `inclusive-10000`: countries 0; categories 0
- `diag-rg-rc-7500`: countries 0; categories 0
- `superseded-quota-7500`: countries 0; categories 0

- `diag-rg-rc-7500`: diagnostic: same as balanced-7500 but only rg and rc (rgc, rcc weight 0), to test whether category-relative ratings inflate shares
- `superseded-quota-7500`: SUPERSEDED: earlier variant with hard quotas (2 per country, 5 per category); kept only for comparison

## Check: are the high shares inflated by category-relative ratings?

`balanced-7500` uses all four ratings; `diag-rg-rc-7500` is the same preset with only rg and rc (rgc and rcc weight 0). Real counts: 9304 vs 8011.

| category | balanced-7500 featured / total | share | diag-rg-rc-7500 featured / total | share | change |
|---|---|---|---|---|---|
| State or regional park | 641 / 5994 | 11% | 442 / 5994 | 7% | -199 |
| City | 1379 / 4764 | 29% | 1168 / 4764 | 25% | -211 |
| National park | 1537 / 3333 | 46% | 1323 / 3333 | 40% | -214 |
| Landmark | 1128 / 1396 | 81% | 1058 / 1396 | 76% | -70 |
| Nature reserve | 391 / 1187 | 33% | 309 / 1187 | 26% | -82 |
| Museum | 675 / 1038 | 65% | 552 / 1038 | 53% | -123 |
| Historic site | 840 / 983 | 85% | 816 / 983 | 83% | -24 |
| Lake | 312 / 549 | 57% | 253 / 549 | 46% | -59 |
| Sacred place | 437 / 469 | 93% | 424 / 469 | 90% | -13 |
| Waterfall | 240 / 423 | 57% | 196 / 423 | 46% | -44 |
| Beach | 208 / 332 | 63% | 168 / 332 | 51% | -40 |
| Ski resort | 192 / 285 | 67% | 165 / 285 | 58% | -27 |
| Mountain | 249 / 273 | 91% | 226 / 273 | 83% | -23 |
| Airport | 103 / 243 | 42% | 43 / 243 | 18% | -60 |
| Zoo or garden | 176 / 243 | 72% | 139 / 243 | 57% | -37 |
| Castle | 230 / 238 | 97% | 223 / 238 | 94% | -7 |
| Capital | 204 / 206 | 99% | 202 / 206 | 98% | -2 |
| Cave | 123 / 178 | 69% | 107 / 178 | 60% | -16 |
| Marine protected area | 66 / 176 | 38% | 53 / 176 | 30% | -13 |
| Entertainment park | 120 / 158 | 76% | 104 / 158 | 66% | -16 |
| Dive site | 24 / 108 | 22% | 16 / 108 | 15% | -8 |
| Lighthouse | 29 / 58 | 50% | 24 / 58 | 41% | -5 |

High-share categories (castle, sacred, mountain, capital): Castle 230/238 -> 223/238 (-7); Sacred place 437/469 -> 424/469 (-13); Mountain 249/273 -> 226/273 (-23); Capital 204/206 -> 202/206 (-2).

Together these four lose 45 of 1120 featured places (4.0%) when category-relative ratings are removed, against 1293 overall. A small loss means the share comes from a small, already well-selected set (these categories hold few places and mostly famous ones); a large loss would mean rgc/rcc inflate them.

## Review queue (needs_review)

Places no model knows (every model has conf 1 or the GPT sentinel): **4045**. They are not featured by score and nothing is deleted or excluded automatically; the preview file carries `needs_review` and a reason code.

Reason codes: both_conf1 98, conf1_and_sentinel 3947

### Per kind

| kind | review / total |
|---|---|
| landmark | 422 / 11814 |
| regional | 2633 / 5994 |
| national | 756 / 3306 |
| protected | 234 / 1520 |

### Per country (30 with the most review places)

| country | review / total |
|---|---|
| United States | 1594 / 4957 |
| Canada | 791 / 1708 |
| Australia | 510 / 1168 |
| Brazil | 118 / 491 |
| Thailand | 75 / 265 |
| Azerbaijan | 59 / 112 |
| Germany | 58 / 419 |
| Democratic Republic of the Congo | 48 / 94 |
| France | 44 / 550 |
| North Macedonia | 44 / 104 |
| Japan | 38 / 399 |
| Peru | 34 / 121 |
| Latvia | 28 / 101 |
| Turkey | 26 / 300 |
| New Zealand | 24 / 136 |
| Finland | 21 / 135 |
| Ukraine | 21 / 222 |
| Chad | 20 / 36 |
| Austria | 19 / 150 |
| Iran | 19 / 158 |
| Argentina | 18 / 152 |
| India | 17 / 491 |
| Israel | 16 / 138 |
| Lithuania | 16 / 114 |
| Philippines | 16 / 191 |
| Mexico | 15 / 216 |
| Algeria | 14 / 84 |
| Bangladesh | 14 / 57 |
| Central African Republic | 13 / 28 |
| Colombia | 13 / 99 |

Overlap with the old feat: **632** of the 4045 review places were featured before (old feat), 3413 were not. In terms of the old set (9709 places) that is 6.5% of it now waiting for review.

## Calibration: is one model stricter?

Computed on the 15381 places both models know (conf 2 or 3, not the GPT sentinel). Fields: rg, rgc, rc, rcc. Diff = gpt-6.2 minus claude-sonnet.

### Overall distribution

| field | model | mean | p10 | p25 | median | p75 | p90 |
|---|---|---|---|---|---|---|---|
| rg | claude-sonnet | 3.91 | 2.0 | 2.5 | 3.5 | 5.0 | 6.5 |
| rg | gpt-6.2 | 5.10 | 2.9 | 3.8 | 5.0 | 6.3 | 7.6 |
| rgc | claude-sonnet | 4.92 | 3.0 | 3.5 | 4.5 | 6.0 | 7.5 |
| rgc | gpt-6.2 | 6.23 | 4.0 | 5.0 | 6.0 | 7.5 | 8.7 |
| rc | claude-sonnet | 4.62 | 2.0 | 3.0 | 4.0 | 6.0 | 8.0 |
| rc | gpt-6.2 | 6.52 | 3.7 | 5.0 | 6.8 | 8.0 | 9.0 |
| rcc | claude-sonnet | 6.02 | 3.5 | 4.5 | 6.0 | 7.5 | 9.0 |
| rcc | gpt-6.2 | 7.51 | 5.0 | 6.0 | 8.0 | 9.0 | 9.6 |

### By category

Cells: mean claude-sonnet/gpt-6.2 (diff); median claude-sonnet/gpt-6.2. Last column: mean absolute mean-difference over the four fields.

| category | n | rg | rgc | rc | rcc | avg abs diff |
|---|---|---|---|---|---|---|
| City | 3865 | 3.2/4.3 (+1.1); med 3.0/4.0 | 3.9/5.2 (+1.4); med 3.5/5.0 | 3.9/5.6 (+1.7); med 3.5/5.2 | 4.9/6.5 (+1.6); med 4.5/6.4 | 1.45 |
| National park | 2038 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.58 |
| State or regional park | 1924 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| Landmark | 1358 | 5.0/6.0 (+1.0); med 5.0/6.0 | 5.9/6.9 (+1.0); med 6.0/7.0 | 5.8/7.4 (+1.6); med 6.0/7.5 | 6.8/8.1 (+1.3); med 7.0/8.5 | 1.22 |
| Museum | 1004 | 4.0/5.4 (+1.3); med 3.5/5.3 | 5.3/6.6 (+1.3); med 5.0/6.5 | 4.6/6.9 (+2.3); med 4.5/7.0 | 6.5/7.9 (+1.4); med 6.0/8.1 | 1.58 |
| Historic site | 875 | 5.4/6.6 (+1.3); med 5.5/6.5 | 6.3/7.7 (+1.4); med 6.5/7.7 | 6.6/8.1 (+1.5); med 6.5/8.4 | 7.4/8.8 (+1.4); med 7.5/9.0 | 1.38 |
| Nature reserve | 716 | 3.3/4.9 (+1.6); med 3.0/4.5 | 4.5/6.3 (+1.8); med 4.2/6.0 | 3.7/6.4 (+2.7); med 3.0/6.0 | 5.4/7.6 (+2.2); med 5.0/7.9 | 2.06 |
| Lake | 502 | 4.0/5.2 (+1.2); med 3.5/5.0 | 5.2/6.3 (+1.1); med 5.0/6.0 | 5.0/6.8 (+1.8); med 4.5/7.0 | 6.7/7.7 (+1.0); med 6.5/8.0 | 1.30 |
| Sacred place | 460 | 5.8/6.8 (+1.0); med 6.0/6.9 | 6.8/7.8 (+1.0); med 7.0/8.0 | 6.8/8.2 (+1.4); med 7.0/8.4 | 7.8/8.8 (+1.0); med 8.0/9.0 | 1.08 |
| Waterfall | 344 | 3.7/5.2 (+1.5); med 3.5/5.0 | 5.1/6.5 (+1.3); med 5.0/6.2 | 4.6/7.0 (+2.4); med 4.0/7.0 | 6.8/8.1 (+1.3); med 6.5/8.0 | 1.65 |
| Beach | 286 | 4.0/5.2 (+1.2); med 4.0/5.0 | 5.2/6.3 (+1.2); med 5.0/6.3 | 4.6/6.7 (+2.1); med 4.5/7.0 | 6.3/7.7 (+1.5); med 6.0/8.0 | 1.47 |
| Mountain | 272 | 5.3/6.4 (+1.2); med 5.0/6.5 | 6.4/7.5 (+1.1); med 6.5/7.8 | 6.4/8.0 (+1.6); med 6.5/8.4 | 7.9/8.8 (+0.9); med 8.0/9.0 | 1.21 |
| Ski resort | 257 | 3.9/5.6 (+1.7); med 3.5/5.5 | 5.2/6.9 (+1.7); med 5.0/6.9 | 4.4/6.9 (+2.5); med 4.5/7.1 | 6.4/8.2 (+1.8); med 6.0/8.5 | 1.93 |
| Airport | 243 | 3.6/3.9 (+0.3); med 3.5/4.0 | 5.9/6.2 (+0.2); med 6.0/6.0 | 3.5/4.8 (+1.4); med 3.5/5.0 | 7.1/7.2 (+0.1); med 7.0/7.0 | 0.50 |
| Zoo or garden | 239 | 4.2/5.5 (+1.2); med 4.0/5.2 | 5.7/6.7 (+1.0); med 5.8/6.5 | 4.8/7.0 (+2.2); med 4.5/7.1 | 7.2/8.2 (+0.9); med 7.0/8.5 | 1.34 |
| Castle | 237 | 5.5/6.6 (+1.1); med 5.5/6.5 | 6.5/7.7 (+1.1); med 6.5/7.6 | 6.8/8.3 (+1.5); med 6.5/8.5 | 7.9/9.0 (+1.1); med 8.0/9.0 | 1.23 |
| Capital | 206 | 5.5/7.1 (+1.5); med 5.5/7.0 | 5.8/7.9 (+2.1); med 5.5/8.0 | 8.8/9.2 (+0.5); med 9.0/9.2 | 9.6/9.7 (+0.1); med 10.0/10.0 | 1.04 |
| Cave | 162 | 4.1/5.6 (+1.5); med 4.0/5.7 | 5.5/6.8 (+1.3); med 5.5/7.0 | 4.9/7.3 (+2.4); med 4.5/7.5 | 7.1/8.3 (+1.2); med 7.0/8.5 | 1.61 |
| Entertainment park | 155 | 4.5/5.9 (+1.4); med 4.5/6.0 | 5.6/7.2 (+1.5); med 5.5/7.1 | 4.9/7.1 (+2.2); med 4.8/7.3 | 6.8/8.2 (+1.4); med 7.0/8.8 | 1.65 |
| Marine protected area | 114 | 3.5/4.9 (+1.3); med 3.0/4.5 | 5.0/6.1 (+1.1); med 5.0/5.8 | 3.9/6.5 (+2.6); med 3.2/6.6 | 6.2/7.6 (+1.4); med 5.5/8.0 | 1.62 |
| Dive site | 75 | 2.8/3.5 (+0.8); med 2.5/3.5 | 4.2/4.5 (+0.3); med 4.0/4.5 | 3.1/4.9 (+1.8); med 2.3/5.0 | 4.8/5.8 (+1.0); med 5.0/6.0 | 0.97 |
| Lighthouse | 49 | 3.5/4.8 (+1.3); med 3.5/4.7 | 5.2/6.2 (+0.9); med 5.0/6.0 | 4.1/6.5 (+2.4); med 4.0/6.4 | 6.8/7.9 (+1.1); med 6.5/8.0 | 1.43 |

Largest differences by category (n at least 20): Nature reserve (2.06, n=716); Ski resort (1.93, n=257); Waterfall (1.65, n=344); Entertainment park (1.65, n=155); Marine protected area (1.62, n=114).
Smallest: Airport (0.50, n=243); Dive site (0.97, n=75); Capital (1.04, n=206).

### By kind

Cells: mean claude-sonnet/gpt-6.2 (diff); median claude-sonnet/gpt-6.2. Last column: mean absolute mean-difference over the four fields.

| kind | n | rg | rgc | rc | rcc | avg abs diff |
|---|---|---|---|---|---|---|
| landmark | 10465 | 4.1/5.3 (+1.2); med 4.0/5.1 | 5.1/6.3 (+1.3); med 5.0/6.4 | 4.9/6.7 (+1.8); med 4.5/7.0 | 6.3/7.6 (+1.3); med 6.0/8.0 | 1.38 |
| national | 2011 | 4.0/5.3 (+1.3); med 3.5/5.0 | 5.1/6.4 (+1.4); med 5.0/6.3 | 5.0/7.1 (+2.1); med 4.5/7.0 | 6.4/7.9 (+1.6); med 6.0/8.1 | 1.59 |
| regional | 1924 | 2.9/4.0 (+1.1); med 2.5/3.7 | 4.1/5.5 (+1.4); med 4.0/5.3 | 3.0/5.0 (+2.0); med 2.8/5.0 | 4.6/6.5 (+1.9); med 4.5/6.3 | 1.60 |
| protected | 981 | 3.4/4.9 (+1.4); med 3.0/4.5 | 4.6/6.2 (+1.5); med 4.5/6.0 | 3.7/6.4 (+2.7); med 3.2/6.1 | 5.5/7.6 (+2.1); med 5.2/8.0 | 1.92 |

Largest differences by kind (n at least 20): protected (1.92, n=981); regional (1.60, n=1924); national (1.59, n=2011); landmark (1.38, n=10465).
Smallest: landmark (1.38, n=10465); national (1.59, n=2011); regional (1.60, n=1924).

Overall mean difference per field (gpt-6.2 minus claude-sonnet): rg +1.19, rgc +1.30, rc +1.90, rcc +1.49. On the shared known places **claude-sonnet** is the stricter model.

## Places both models do not know

Definition: every model has conf 1 or (GPT) the sentinel pair rg 1.0 / rgc 1.5. Count: **4045** of 22634.

By kind: regional 2633, national 756, landmark 422, protected 234

By category: State or regional park 2633, National park 756, City 275, Nature reserve 196, Historic site 55, Marine protected area 37, Waterfall 33, Ski resort 18, Dive site 10, Museum 9, Beach 6, Landmark 5, Cave 3, Zoo or garden 3, Lake 2, Sacred place 2, Entertainment park 1, Lighthouse 1

Top 20 countries: United States 1594/4957, Canada 791/1708, Australia 510/1168, Brazil 118/491, Thailand 75/265, Azerbaijan 59/112, Germany 58/419, Democratic Republic of the Congo 48/94, France 44/550, North Macedonia 44/104, Japan 38/399, Peru 34/121, Latvia 28/101, Turkey 26/300, New Zealand 24/136, Finland 21/135, Ukraine 21/222, Chad 20/36, Austria 19/150, Iran 19/158

Guess for all of them (rules over model notes `n` and catalog fields only, no web): gem? 1121, junk? 97, unclear 2827.
Rules: `junk?` if a note mentions duplicate, district, variant, wrong country, not a destination (or similar), if the name is an administrative unit, or it is an airport; `gem?` if it is a natural or heritage category with no such flag; `unclear` for small settlements and local parks.

### 60 examples (20 per guess group)

| id | name | country | category | kind | guess | why | notes n |
|---|---|---|---|---|---|---|---|
| wd:Q115273895 | Mavinga National Park | Angola | National park | national | junk? | model note flags it: possible duplicate of longa-mavinga | Possible duplicate of Longa-Mavinga |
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
| wd:Q777971 | Dande | Angola | City | landmark | junk? | model note flags it: municipality, not a destination | Municipality, not a destination |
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
| wd:Q15122 | Weisshorn | Switzerland | Mountain | 4.898 | 4.7 / 5.1 | 3 / 3 |  |  | 0 | - |
| wd:Q1475 | Quezon City | Philippines | City | 4.903 | 4.2 / 6.0 | 3 / 2 |  |  | 1 | - |
| wd:Q1431801 | Fort Ricasoli | Malta | Landmark | 4.898 | 3.4 / 6.4 | 3 / 3 |  | forced | 1 | - |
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

### 40 just below the threshold (highest rated that are not featured by score)

| id | name | country | category | ai_rating | scores claude-sonnet/gpt-6.2 | conf | review | override | old feat | notes n |
|---|---|---|---|---|---|---|---|---|---|---|
| wd:Q10345055 | Itaúnas State Park | Brazil | State or regional park | 4.891 | 3.5 / 6.3 | 2 / 2 |  | forced | 1 | - |
| wd:Q10395 | Cirebon | Indonesia | City | 4.887 | 3.5 / 5.7 | 2 / 3 |  |  | 0 | - |
| wd:Q1050185 | Les Escaldes | Andorra | City | 4.889 | 4.4 / 5.8 | 3 / 2 |  |  | 0 | - |
| wd:Q10923 | Winterberg | Germany | Ski resort | 4.892 | 4.3 / 5.9 | 3 / 2 |  |  | 1 | - |
| wd:Q12061368 | Longhorn Cavern State Park | United States | State or regional park | 4.888 | 2.9 / 6.1 | 2 / 3 |  | forced | 1 | - |
| wd:Q12808845 | Lake Beyşehir National Park | Turkey | National park | 4.886 | 3.6 / 5.6 | 2 / 3 |  |  | 0 | Overlaps Lake Beyşehir |
| wd:Q1355749 | Gorham's Cave | United Kingdom | Cave | 4.886 | 3.6 / 5.6 | 2 / 3 |  |  | 0 | Gibraltar; duplicates Gorham's Cave complex / Overlaps Gorham's Cave complex |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q15253271 | Metropolitan Natural Park | Panama | State or regional park | 4.892 | 4.0 / 6.5 | 3 / 2 |  | forced | 1 | - |
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.893 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q160884 | Keetmanshoop | Namibia | City | 4.886 | 3.2 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q170693 | Keflavík | Iceland | City | 4.886 | 3.6 / 6.2 | 2 / 2 |  |  | 1 | - |
| wd:Q17413589 | Mudeungsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  | forced | 1 | - |
| wd:Q1744024 | Slovak National Gallery | Slovakia | Museum | 4.889 | 4.2 / 5.6 | 2 / 2 |  |  | 0 | - |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.887 | 2.4 / 6.4 | 2 / 3 |  |  | 1 | - |
| wd:Q21283530 | Chelmos-Vouraikos National Park | Greece | National park | 4.886 | 3.6 / 6.2 | 2 / 2 |  | forced | 1 | - |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q28465241 | Laje de Santos Marine State Park | Brazil | State or regional park | 4.891 | 3.7 / 6.1 | 2 / 2 |  | forced | 1 | - |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.886 | 3.2 / 6.5 | 2 / 2 |  |  | 1 | - |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q3364596 | Serras de Aire e Candeeiros Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  | forced | 1 | - |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q3646784 | Cerro Cora National Park | Paraguay | National park | 4.886 | 3.3 / 6.5 | 2 / 2 |  | forced | 1 | - |
| wd:Q3672499 | Tribune Bay Provincial Park | Canada | State or regional park | 4.891 | 4.0 / 5.8 | 2 / 2 |  | forced | 1 | - |
| wd:Q38437 | Vettisfossen | Norway | Waterfall | 4.886 | 3.6 / 6.2 | 2 / 2 |  | forced | 1 | - |
| wd:Q387818 | Świętokrzyski National Park | Poland | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  | forced | 1 | - |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  |  | 1 | - |
| wd:Q5842992 | International Douro Natural Park | Portugal | State or regional park | 4.886 | 3.9 / 5.9 | 2 / 2 |  | forced | 1 | - |
| wd:Q586673 | Madang | Papua New Guinea | City | 4.892 | 4.0 / 6.5 | 3 / 2 |  |  | 0 | - |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.886 | 3.5 / 6.3 | 2 / 2 |  |  | 1 | - |
| wd:Q706301 | Wolchulsan National Park | South Korea | National park | 4.886 | 3.9 / 5.9 | 2 / 2 |  | forced | 1 | - |
| wd:Q708477 | Western Pomerania Lagoon Area National Park | Germany | National park | 4.893 | 4.3 / 5.8 | 3 / 2 |  | forced | 1 | - |
| wd:Q776956 | Lake Pamvotida | Greece | Lake | 4.886 | 3.6 / 6.2 | 2 / 2 |  | forced | 1 | - |
| wd:Q903403 | Studio Museum in Harlem | United States | Museum | 4.886 | 3.7 / 6.1 | 3 / 3 |  |  | 0 | - |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.878 | 1.8 / 6.7 | 2 / 3 |  |  | 0 | - |
| wd:Q1021638 | Port Mathurin | Mauritius | City | 4.875 | 3.2 / 6.5 | 2 / 2 |  |  | 0 | - |
| wd:Q1165291 | Tomaree National Park | Australia | National park | 4.884 | 3.8 / 6.0 | 2 / 2 |  | forced | 1 | - |

## Preset `strict-6000`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.0, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 6000, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.98
- Featured total: **6563** (by score 6008, added by minimum guarantees 0, forced in by overrides 562, forced out 7)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 6000, real count by score 6008 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 6.01 | 20 | 5908 | yes |
| 6.0 | 37 | 5945 | yes |
| 5.99 | 35 | 5980 | yes |
| 5.98 | 28 | 6008 | yes |
| 5.97 | 33 | 6041 | no |
| 5.96 | 29 | 6070 | no |
| 5.95 | 26 | 6096 | no |


- Information only: UNESCO places 1205, left out by this preset 311; named-art places 213, left out by score alone (before overrides) 167, left out finally 0
- Overlap with old feat (information only): old 9709; both 4561; only new 2002; only old 5148

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 593 / 4957 | 12% |
| Canada | 188 / 1708 | 11% |
| Australia | 140 / 1168 | 12% |
| People's Republic of China | 176 / 630 | 28% |
| Italy | 232 / 565 | 41% |
| France | 293 / 550 | 53% |
| Brazil | 116 / 491 | 24% |
| India | 179 / 491 | 36% |
| Spain | 189 / 462 | 41% |
| Russia | 147 / 454 | 32% |
| United Kingdom | 228 / 438 | 52% |
| Germany | 203 / 419 | 48% |
| Japan | 139 / 399 | 35% |
| Turkey | 97 / 300 | 32% |
| Thailand | 51 / 265 | 19% |
| Slovenia | 34 / 250 | 14% |
| Ukraine | 76 / 222 | 34% |
| Mexico | 113 / 216 | 52% |
| Greece | 105 / 195 | 54% |
| Indonesia | 50 / 191 | 26% |
| Philippines | 33 / 191 | 17% |
| Switzerland | 62 / 176 | 35% |
| Norway | 73 / 174 | 42% |
| Iran | 64 / 158 | 41% |
| Poland | 58 / 157 | 37% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Moldova | 5 / 48 | 10% |
| Canada | 188 / 1708 | 11% |
| North Macedonia | 12 / 104 | 12% |
| United States | 593 / 4957 | 12% |
| Australia | 140 / 1168 | 12% |
| Liberia | 3 / 23 | 13% |
| Slovenia | 34 / 250 | 14% |
| Algeria | 12 / 84 | 14% |
| Central African Republic | 4 / 28 | 14% |
| Maldives | 4 / 25 | 16% |
| Azerbaijan | 19 / 112 | 17% |
| Philippines | 33 / 191 | 17% |
| Angola | 7 / 40 | 18% |
| Democratic Republic of the Congo | 17 / 94 | 18% |
| Thailand | 51 / 265 | 19% |
| Chad | 7 / 36 | 19% |
| Latvia | 20 / 101 | 20% |
| Republic of the Congo | 4 / 20 | 20% |
| South Sudan | 4 / 20 | 20% |
| Lithuania | 24 / 114 | 21% |
| Afghanistan | 10 / 47 | 21% |
| Paraguay | 7 / 32 | 22% |
| Nigeria | 18 / 79 | 23% |
| Libya | 8 / 35 | 23% |
| Sweden | 36 / 156 | 23% |

Country with zero featured (check manually, nothing is raised automatically): 1: Anguilla

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 318 / 5994 | 5% |
| City | 840 / 4764 | 18% |
| National park | 1016 / 3333 | 30% |
| Landmark | 934 / 1396 | 67% |
| Nature reserve | 236 / 1187 | 20% |
| Museum | 420 / 1038 | 40% |
| Historic site | 724 / 983 | 74% |
| Lake | 211 / 549 | 38% |
| Sacred place | 401 / 469 | 86% |
| Waterfall | 151 / 423 | 36% |
| Beach | 134 / 332 | 40% |
| Ski resort | 136 / 285 | 48% |
| Mountain | 203 / 273 | 74% |
| Airport | 55 / 243 | 23% |
| Zoo or garden | 124 / 243 | 51% |
| Castle | 207 / 238 | 87% |
| Capital | 196 / 206 | 95% |
| Cave | 96 / 178 | 54% |
| Marine protected area | 39 / 176 | 22% |
| Entertainment park | 86 / 158 | 54% |
| Dive site | 16 / 108 | 15% |
| Lighthouse | 20 / 58 | 34% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 4925 / 11814 | 42% |
| regional | 318 / 5994 | 5% |
| national | 1004 / 3306 | 30% |
| protected | 316 / 1520 | 21% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 8.09 | 6.8 / 9.3 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 7.57 | 7.3 / 7.7 | 0.80 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.95 | 6.2 / 7.7 | 1.00 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.89 | 6.2 / 7.6 | 1.00 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.86 | 4.5 / 8.3 | 0.80 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 6.69 | 5.7 / 7.7 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 6.66 | 5.6 / 7.7 | 1.00 | 0 |
| wd:Q107635 | Mount Paektu | People's Republic of China | Mountain | 5.97 | 5.4 / 6.5 | 1.00 | 1 |
| wd:Q12110695 | Courtauld Gallery | United Kingdom | Museum | 5.97 | 5.0 / 6.9 | 1.00 | 0 |
| wd:Q1481393 | Wooroonooran National Park | Australia | National park | 5.97 | 6.0 / 5.9 | 1.00 | 1 |
| wd:Q158119 | Ramallah | Palestine | Capital | 5.97 | 5.9 / 6.1 | 0.80 | 1 |
| wd:Q1740711 | Khunjerab National Park | Pakistan | National park | 5.97 | 5.9 / 6.1 | 0.80 | 1 |
| wd:Q1787284 | Siesta Key | United States | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q24189757 | Wharariki Beach | New Zealand | Beach | 5.97 | 5.2 / 6.8 | 1.00 | 1 |
| wd:Q2745160 | Brighton Pier | United Kingdom | Entertainment park | 5.97 | 5.0 / 6.9 | 1.00 | 0 |
| wd:Q630579 | Muztagh Ata | People's Republic of China | Mountain | 5.97 | 5.5 / 6.5 | 1.00 | 0 |
| wd:Q7259890 | Punalu'u Beach | United States | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q945061 | Ilhabela | Brazil | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q1945612 | Ore Mountain Mining Region | Czech Republic | Historic site | 5.97 | 4.5 / 6.9 | 0.80 | 1 |
| wd:Q4811849 | Ancient Capitals of Asuka and Fujiwara | Japan | Historic site | 5.97 | 4.6 / 6.8 | 0.80 | 1 |
| wd:Q6106585 | J.N. "Ding" Darling National Wildlife Refuge | United States | Nature reserve | 5.97 | 4.6 / 7.3 | 1.00 | 1 |
| wd:Q48353 | Rio-Antirrio bridge | Greece | Landmark | 5.97 | 6.1 / 5.8 | 0.80 | 0 |
| wd:Q492185 | River Gambia National Park | The Gambia | National park | 5.97 | 4.4 / 6.9 | 0.80 | 1 |
| wd:Q18575 | Tucson | United States | City | 5.97 | 4.8 / 7.1 | 1.00 | 1 |
| wd:Q701689 | Green Island | Taiwan | Landmark | 5.97 | 5.2 / 6.7 | 1.00 | 1 |
| wd:Q1025393 | Neiafu | Tonga | City | 5.97 | 4.9 / 6.6 | 0.80 | 0 |
| wd:Q876557 | Luganville | Vanuatu | City | 5.97 | 4.9 / 6.6 | 0.80 | 0 |
| wd:Q1140634 | Alcalá Gate | Spain | Landmark | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q1968721 | Cabrera National Park | Spain | National park | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q248801 | Zürs | Austria | Ski resort | 5.97 | 4.9 / 7.1 | 1.00 | 0 |
| wd:Q2733427 | Roman walls of Lugo | Spain | Landmark | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q3364073 | McArthur–Burney Falls Memorial State Park | United States | State or regional park | 5.97 | 5.2 / 6.8 | 1.00 | 0 |
| wd:Q40811 | Sokhumi | Georgia | City | 5.97 | 4.9 / 7.0 | 1.00 | 1 |
| wd:Q486449 | National Folk Museum of Korea | South Korea | Museum | 5.97 | 4.9 / 7.1 | 1.00 | 0 |
| wd:Q798610 | Et'hem Bey Mosque | Albania | Landmark | 5.97 | 6.0 / 5.9 | 1.00 | 1 |
| wd:Q93358 | Oradea | Romania | City | 5.97 | 5.2 / 6.7 | 1.00 | 1 |
| wd:Q2468415 | Jakar | Bhutan | City | 5.97 | 4.4 / 6.9 | 0.80 | 0 |
| wd:Q268631 | Lake Nokoué | Benin | Lake | 5.97 | 4.8 / 6.6 | 0.80 | 0 |
| wd:Q81621 | Fort-de-France | France | City | 5.97 | 4.8 / 6.7 | 0.80 | 1 |
| wd:Q1156823 | New Museum | United States | Museum | 5.96 | 5.5 / 6.4 | 1.00 | 0 |
| wd:Q55399 | Schokoladenmuseum Köln | Germany | Museum | 5.96 | 5.9 / 6.1 | 1.00 | 0 |
| wd:Q977732 | Musée d'Art et d'Histoire du Judaïsme | France | Museum | 5.96 | 5.0 / 6.9 | 1.00 | 0 |
| wd:Q1789966 | Kronplatz | Italy | Ski resort | 5.96 | 5.1 / 6.8 | 1.00 | 0 |
| wd:Q2904503 | Birka and Hovgården | Sweden | Historic site | 5.96 | 5.8 / 6.1 | 1.00 | 1 |
| wd:Q40516 | Bormio | Italy | Ski resort | 5.96 | 5.1 / 6.8 | 1.00 | 1 |
| wd:Q486202 | Råbjerg Mile | Denmark | Landmark | 5.96 | 5.4 / 6.5 | 1.00 | 0 |
| wd:Q685038 | Kunsthaus Zürich | Switzerland | Museum | 5.96 | 5.4 / 6.5 | 1.00 | 0 |
| wd:Q1326977 | Kokino | North Macedonia | Historic site | 5.96 | 5.3 / 6.6 | 1.00 | 1 |
| wd:Q37481 | Ramboda Falls | Sri Lanka | Waterfall | 5.96 | 3.5 / 7.4 | 0.80 | 0 |
| wd:Q6602806 | Coral World Underwater Observatory | Israel | Entertainment park | 5.96 | 3.9 / 7.2 | 0.80 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.91 | 1.8 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.91 | 1.8 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.69 | 2.2 / 3.5 | 0.80 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.85 | 1.9 / 3.8 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.85 | 1.9 / 3.8 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 3.02 | 3.0 / 3.0 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 3.05 | 2.8 / 3.5 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 3.10 | 3.0 / 3.2 | 0.80 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 3.12 | 3.0 / 3.2 | 0.60 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.12 | 2.6 / 4.0 | 0.80 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.22 | 3.0 / 3.5 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 3.30 | 2.6 / 4.5 | 0.80 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.30 | 3.3 / 1.2 | 0.10 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 3.38 | 2.7 / 4.5 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.39 | 2.0 / 4.8 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.39 | 2.0 / 4.8 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 3.41 | 2.5 / 4.4 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 3.41 | 2.7 / 4.1 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 3.42 | 2.8 / 4.5 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.44 | 3.0 / 4.1 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.50 | 2.9 / 4.5 | 0.80 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.51 | 3.6 / 3.4 | 0.80 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 3.55 | 2.6 / 4.5 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.55 | 3.0 / 4.4 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.56 | 2.7 / 5.0 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.56 | 2.7 / 5.0 | 0.80 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.57 | 3.3 / 3.8 | 1.00 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.58 | 3.5 / 3.7 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.60 | 2.4 / 4.8 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.61 | 2.8 / 5.0 | 0.80 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.62 | 2.7 / 4.5 | 0.60 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.63 | 2.8 / 4.5 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.67 | 3.0 / 4.4 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.67 | 3.5 / 3.8 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.69 | 2.9 / 5.0 | 0.80 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.73 | 3.5 / 4.1 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.80 | 2.8 / 4.8 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.80 | 3.5 / 4.1 | 0.60 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.82 | 3.5 / 4.3 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.83 | 3.2 / 4.5 | 0.60 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.84 | 3.7 / 4.0 | 0.80 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.85 | 3.2 / 4.5 | 0.60 | 1 |
| wd:Q390945 | Agate Fossil Beds National Monument | United States | Landmark | 3.86 | 3.5 / 4.5 | 0.80 | 1 |
| wd:Q157055 | Cherkasy | Ukraine | City | 3.86 | 3.2 / 5.0 | 0.80 | 1 |
| wd:Q157134 | Makiivka | Ukraine | City | 3.86 | 4.1 / 3.5 | 0.80 | 1 |
| wd:Q5096201 | Chickasaw National Recreation Area | United States | Nature reserve | 3.87 | 3.2 / 5.0 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.89 | 3.0 / 4.8 | 0.60 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.90 | 3.5 / 4.5 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.90 | 3.3 / 4.5 | 0.60 | 1 |
| wd:Q2241121 | Château de Fénelon | France | Landmark | 3.90 | 4.1 / 3.6 | 0.80 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.24 | 6.5 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.53 | 7.5 / 1.2 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.45 | 2.7 / 8.4 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 7.87 | 2.3 / 7.9 | 0.50 | 1 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.55 | 6.5 / 1.2 | 0.30 | 0 |
| wd:Q26087 | Tromsø | Norway | City | 7.41 | 4.1 / 9.4 | 0.80 | 0 |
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
| wd:Q2527695 | Vipava | Slovenia | City | 5.38 | 2.5 / 7.1 | 0.80 | 1 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 6.47 | 3.6 / 8.2 | 0.80 | 0 |
| wd:Q97625652 | Puente romano | Spain | Landmark | 7.06 | 2.5 / 7.1 | 0.50 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.46 | 3.2 / 7.8 | 1.00 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.78 | 3.2 / 7.8 | 0.30 | 1 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.72 | 4.6 / 0.0 | 0.80 | 0 |
| wd:Q4966630 | Bridger National Forest | United States | Nature reserve | 6.20 | 1.6 / 6.2 | 0.50 | 1 |
| wd:Q695774 | Georgetown | United Kingdom | City | 6.40 | 1.8 / 6.4 | 0.50 | 0 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.77 | 5.8 / 1.2 | 0.30 | 0 |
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
| wd:Q8011223 | Tolmin | Slovenia | City | 5.49 | 2.8 / 7.1 | 0.80 | 1 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 5.71 | 1.4 / 5.7 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 5.71 | 1.4 / 5.7 | 0.30 | 1 |

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.30 | 5.3 / 1.2 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.10 | 4.1 / 1.2 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.97 | 4.0 / 1.2 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.95 | 4.0 / 1.2 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.82 | 3.8 / 1.2 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.80 | 3.8 / 1.2 | 0.10 | 1 |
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
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 3.30 | 3.3 / 1.2 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.84 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.71 | 9.7 / 9.7 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.70 | 9.6 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.62 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.59 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.58 | 9.3 / 9.9 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.57 | 9.1 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.57 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.51 | 9.5 / 9.5 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.51 | 9.3 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.50 | 9.2 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.38 | 9.2 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.36 | 8.7 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.32 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.31 | 8.9 / 9.7 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.29 | 9.1 / 9.4 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.22 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.20 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.15 | 9.0 / 9.3 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.10 | 8.8 / 9.4 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.08 | 8.8 / 9.3 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.05 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 8.96 | 8.8 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 8.93 | 8.4 / 9.4 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.88 | 8.6 / 9.2 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.87 | 8.5 / 9.3 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.84 | 8.4 / 9.3 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.84 | 8.6 / 9.0 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 8.84 | 8.5 / 9.2 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.82 | 8.6 / 9.1 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q107635 | Mount Paektu | People's Republic of China | Mountain | 5.97 | 5.4 / 6.5 | 1.00 | 1 |
| wd:Q1481393 | Wooroonooran National Park | Australia | National park | 5.97 | 6.0 / 5.9 | 1.00 | 1 |
| wd:Q158119 | Ramallah | Palestine | Capital | 5.97 | 5.9 / 6.1 | 0.80 | 1 |
| wd:Q1740711 | Khunjerab National Park | Pakistan | National park | 5.97 | 5.9 / 6.1 | 0.80 | 1 |
| wd:Q1787284 | Siesta Key | United States | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q24189757 | Wharariki Beach | New Zealand | Beach | 5.97 | 5.2 / 6.8 | 1.00 | 1 |
| wd:Q7259890 | Punalu'u Beach | United States | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q945061 | Ilhabela | Brazil | Beach | 5.97 | 5.0 / 6.9 | 1.00 | 1 |
| wd:Q1945612 | Ore Mountain Mining Region | Czech Republic | Historic site | 5.97 | 4.5 / 6.9 | 0.80 | 1 |
| wd:Q4811849 | Ancient Capitals of Asuka and Fujiwara | Japan | Historic site | 5.97 | 4.6 / 6.8 | 0.80 | 1 |
| wd:Q6106585 | J.N. "Ding" Darling National Wildlife Refuge | United States | Nature reserve | 5.97 | 4.6 / 7.3 | 1.00 | 1 |
| wd:Q492185 | River Gambia National Park | The Gambia | National park | 5.97 | 4.4 / 6.9 | 0.80 | 1 |
| wd:Q18575 | Tucson | United States | City | 5.97 | 4.8 / 7.1 | 1.00 | 1 |
| wd:Q701689 | Green Island | Taiwan | Landmark | 5.97 | 5.2 / 6.7 | 1.00 | 1 |
| wd:Q1140634 | Alcalá Gate | Spain | Landmark | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q1968721 | Cabrera National Park | Spain | National park | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q2733427 | Roman walls of Lugo | Spain | Landmark | 5.97 | 4.9 / 7.1 | 1.00 | 1 |
| wd:Q40811 | Sokhumi | Georgia | City | 5.97 | 4.9 / 7.0 | 1.00 | 1 |
| wd:Q798610 | Et'hem Bey Mosque | Albania | Landmark | 5.97 | 6.0 / 5.9 | 1.00 | 1 |
| wd:Q93358 | Oradea | Romania | City | 5.97 | 5.2 / 6.7 | 1.00 | 1 |
| wd:Q81621 | Fort-de-France | France | City | 5.97 | 4.8 / 6.7 | 0.80 | 1 |
| wd:Q2904503 | Birka and Hovgården | Sweden | Historic site | 5.96 | 5.8 / 6.1 | 1.00 | 1 |
| wd:Q40516 | Bormio | Italy | Ski resort | 5.96 | 5.1 / 6.8 | 1.00 | 1 |
| wd:Q1326977 | Kokino | North Macedonia | Historic site | 5.96 | 5.3 / 6.6 | 1.00 | 1 |
| wd:Q170688 | Santa Cruz de la Sierra | Bolivia | City | 5.96 | 4.0 / 7.9 | 1.00 | 1 |
| wd:Q266071 | Krasnaya Polyana | Russia | Ski resort | 5.96 | 4.9 / 6.6 | 0.80 | 1 |
| wd:Q133315 | Limerick | Ireland | City | 5.96 | 5.1 / 6.8 | 1.00 | 1 |
| wd:Q1709 | Schwerin | Germany | City | 5.96 | 4.8 / 7.1 | 1.00 | 1 |
| wd:Q1720 | Mainz | Germany | City | 5.96 | 4.8 / 7.1 | 1.00 | 1 |
| wd:Q2448665 | Landscape of the Pico Island Vineyard Culture | Portugal | Historic site | 5.96 | 5.2 / 6.7 | 1.00 | 1 |

## Preset `balanced-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": 4.9}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.9
- Featured total: **9304** (by score 8818, added by minimum guarantees 0, forced in by overrides 499, forced out 13)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 7500, real count by score 8818 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.93 | 23 | 8755 | yes |
| 4.92 | 21 | 8776 | yes |
| 4.91 | 21 | 8797 | yes |
| 4.9 | 21 | 8818 | yes |
| 4.89 | 37 | 8855 | no |
| 4.88 | 23 | 8878 | no |
| 4.87 | 20 | 8898 | no |


- Information only: UNESCO places 1205, left out by this preset 173; named-art places 213, left out by score alone (before overrides) 116, left out finally 0
- Overlap with old feat (information only): old 9709; both 5960; only new 3344; only old 3749

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 989 / 4957 | 20% |
| Canada | 287 / 1708 | 17% |
| Australia | 236 / 1168 | 20% |
| People's Republic of China | 258 / 630 | 41% |
| Italy | 314 / 565 | 56% |
| France | 360 / 550 | 65% |
| Brazil | 179 / 491 | 36% |
| India | 253 / 491 | 52% |
| Spain | 247 / 462 | 53% |
| Russia | 215 / 454 | 47% |
| United Kingdom | 317 / 438 | 72% |
| Germany | 258 / 419 | 62% |
| Japan | 196 / 399 | 49% |
| Turkey | 149 / 300 | 50% |
| Thailand | 81 / 265 | 31% |
| Slovenia | 48 / 250 | 19% |
| Ukraine | 122 / 222 | 55% |
| Mexico | 132 / 216 | 61% |
| Greece | 140 / 195 | 72% |
| Indonesia | 79 / 191 | 41% |
| Philippines | 59 / 191 | 31% |
| Switzerland | 88 / 176 | 50% |
| Norway | 98 / 174 | 56% |
| Iran | 79 / 158 | 50% |
| Poland | 78 / 157 | 50% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 287 / 1708 | 17% |
| Liberia | 4 / 23 | 17% |
| Slovenia | 48 / 250 | 19% |
| United States | 989 / 4957 | 20% |
| Australia | 236 / 1168 | 20% |
| Central African Republic | 6 / 28 | 21% |
| North Macedonia | 24 / 104 | 23% |
| Maldives | 6 / 25 | 24% |
| Democratic Republic of the Congo | 23 / 94 | 24% |
| Algeria | 21 / 84 | 25% |
| Chad | 9 / 36 | 25% |
| Moldova | 12 / 48 | 25% |
| South Sudan | 5 / 20 | 25% |
| Lithuania | 31 / 114 | 27% |
| Azerbaijan | 31 / 112 | 28% |
| Latvia | 28 / 101 | 28% |
| Papua New Guinea | 8 / 28 | 29% |
| Afghanistan | 14 / 47 | 30% |
| Thailand | 81 / 265 | 31% |
| Philippines | 59 / 191 | 31% |
| Libya | 11 / 35 | 31% |
| Angola | 13 / 40 | 32% |
| Republic of the Congo | 7 / 20 | 35% |
| Brazil | 179 / 491 | 36% |
| Venezuela | 32 / 87 | 37% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 641 / 5994 | 11% |
| City | 1379 / 4764 | 29% |
| National park | 1537 / 3333 | 46% |
| Landmark | 1128 / 1396 | 81% |
| Nature reserve | 391 / 1187 | 33% |
| Museum | 675 / 1038 | 65% |
| Historic site | 840 / 983 | 85% |
| Lake | 312 / 549 | 57% |
| Sacred place | 437 / 469 | 93% |
| Waterfall | 240 / 423 | 57% |
| Beach | 208 / 332 | 63% |
| Ski resort | 192 / 285 | 67% |
| Mountain | 249 / 273 | 91% |
| Airport | 103 / 243 | 42% |
| Zoo or garden | 176 / 243 | 72% |
| Castle | 230 / 238 | 97% |
| Capital | 204 / 206 | 99% |
| Cave | 123 / 178 | 69% |
| Marine protected area | 66 / 176 | 38% |
| Entertainment park | 120 / 158 | 76% |
| Dive site | 24 / 108 | 22% |
| Lighthouse | 29 / 58 | 50% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 6613 / 11814 | 56% |
| regional | 641 / 5994 | 11% |
| national | 1517 / 3306 | 46% |
| protected | 533 / 1520 | 35% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 7.36 | 6.2 / 8.5 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 7.22 | 7.6 / 7.0 | 0.80 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.80 | 4.1 / 8.4 | 0.80 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.72 | 5.6 / 7.8 | 1.00 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.32 | 5.6 / 7.0 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 6.08 | 5.2 / 7.0 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 6.06 | 5.1 / 7.0 | 1.00 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.92 | 3.6 / 7.3 | 0.80 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.83 | 3.3 / 7.3 | 0.80 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.77 | 4.1 / 7.5 | 1.00 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.64 | 3.9 / 7.4 | 1.00 | 0 |
| wd:Q510876 | Venus of Lespugue | France | Landmark | 5.32 | 3.4 / 6.5 | 0.80 | 0 |
| wd:Q492760 | Movile Cave | Romania | Cave | 5.00 | 4.1 / 5.9 | 0.60 | 0 |
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q10923 | Winterberg | Germany | Ski resort | 4.89 | 4.3 / 5.9 | 0.80 | 1 |
| wd:Q586673 | Madang | Papua New Guinea | City | 4.89 | 4.0 / 6.5 | 0.80 | 0 |
| wd:Q1050185 | Les Escaldes | Andorra | City | 4.89 | 4.4 / 5.8 | 0.80 | 0 |
| wd:Q1744024 | Slovak National Gallery | Slovakia | Museum | 4.89 | 4.2 / 5.6 | 0.60 | 0 |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.89 | 2.4 / 6.4 | 0.80 | 1 |
| wd:Q10395 | Cirebon | Indonesia | City | 4.89 | 3.5 / 5.7 | 0.80 | 0 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q160884 | Keetmanshoop | Namibia | City | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.89 | 3.5 / 6.3 | 0.60 | 1 |
| wd:Q12808845 | Lake Beyşehir National Park | Turkey | National park | 4.89 | 3.6 / 5.6 | 0.80 | 0 |
| wd:Q1355749 | Gorham's Cave | United Kingdom | Cave | 4.89 | 3.6 / 5.6 | 0.80 | 0 |
| wd:Q170693 | Keflavík | Iceland | City | 4.89 | 3.6 / 6.2 | 0.60 | 1 |
| wd:Q903403 | Studio Museum in Harlem | United States | Museum | 4.89 | 3.7 / 6.1 | 1.00 | 0 |
| wd:Q5146971 | Collegiate Peaks Wilderness | United States | Nature reserve | 4.88 | 2.7 / 6.2 | 0.80 | 1 |
| wd:Q206161 | Mount Herzl | Israel | Mountain | 4.88 | 3.9 / 6.5 | 0.80 | 0 |
| wd:Q1708121 | Gokak Falls | India | Waterfall | 4.88 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q3694612 | Hundru Falls | India | Waterfall | 4.88 | 3.5 / 6.3 | 0.60 | 0 |
| wd:Q735025 | Cabo Frio | Brazil | City | 4.88 | 3.6 / 6.2 | 1.00 | 1 |
| wd:Q271733 | Moshi | Tanzania | City | 4.88 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q659450 | Santarém | Brazil | City | 4.88 | 3.3 / 5.8 | 0.80 | 1 |
| wd:Q520675 | Erlebnispark Tripsdrill | Germany | Entertainment park | 4.88 | 4.3 / 5.8 | 0.80 | 0 |
| wd:Q1001924 | Buffalo Bill State Park | United States | State or regional park | 4.88 | 1.8 / 6.7 | 0.80 | 0 |
| wd:Q911885 | Taba Heights | Egypt | Beach | 4.88 | 3.3 / 5.8 | 0.80 | 0 |
| wd:Q2598142 | The Mariners' Museum | United States | Museum | 4.88 | 3.7 / 6.1 | 1.00 | 0 |
| wd:Q3410394 | Pu'uka'oku Falls | United States | Waterfall | 4.88 | 3.0 / 4.9 | 0.30 | 0 |
| wd:Q1021638 | Port Mathurin | Mauritius | City | 4.88 | 3.2 / 6.5 | 0.60 | 0 |
| wd:Q1761007 | Songkhla Lake | Thailand | Lake | 4.88 | 3.5 / 6.3 | 0.60 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.44 | 2.0 / 3.2 | 0.80 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.74 | 2.7 / 2.7 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.77 | 2.5 / 3.2 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.82 | 2.7 / 2.9 | 0.80 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.84 | 2.7 / 2.9 | 0.60 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.84 | 2.4 / 3.6 | 0.80 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.93 | 2.7 / 3.2 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 3.00 | 2.3 / 4.1 | 0.80 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.00 | 3.0 / 1.1 | 0.10 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 3.07 | 2.5 / 4.1 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 3.10 | 2.2 / 4.0 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 3.10 | 2.5 / 3.7 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 3.11 | 2.5 / 4.1 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.13 | 2.7 / 3.8 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.18 | 2.6 / 4.1 | 0.80 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.19 | 3.3 / 3.1 | 0.80 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 3.23 | 2.4 / 4.1 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.23 | 2.7 / 4.0 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.24 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.24 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.26 | 3.2 / 3.3 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.2 / 4.4 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.28 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.29 | 2.5 / 4.1 | 0.60 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.30 | 2.5 / 4.1 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.33 | 2.7 / 4.0 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.34 | 3.2 / 3.5 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.35 | 2.6 / 4.5 | 0.80 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.39 | 3.2 / 3.7 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 2.5 / 4.4 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.46 | 3.2 / 3.8 | 0.60 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.47 | 3.2 / 3.9 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.48 | 2.9 / 4.1 | 0.60 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.49 | 3.4 / 3.7 | 0.80 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.50 | 2.9 / 4.1 | 0.60 | 1 |
| wd:Q390945 | Agate Fossil Beds National Monument | United States | Landmark | 3.51 | 3.2 / 4.1 | 0.80 | 1 |
| wd:Q157134 | Makiivka | Ukraine | City | 3.51 | 3.7 / 3.2 | 0.80 | 1 |
| wd:Q157055 | Cherkasy | Ukraine | City | 3.51 | 2.9 / 4.5 | 0.80 | 1 |
| wd:Q5096201 | Chickasaw National Recreation Area | United States | Nature reserve | 3.52 | 2.9 / 4.5 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.53 | 2.7 / 4.4 | 0.60 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.54 | 3.2 / 4.1 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.55 | 3.0 / 4.1 | 0.60 | 1 |
| wd:Q2241121 | Château de Fénelon | France | Landmark | 3.55 | 3.7 / 3.2 | 0.80 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.40 | 6.8 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.75 | 7.8 / 1.1 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.59 | 2.4 / 8.6 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.06 | 2.0 / 8.1 | 0.50 | 1 |
| wd:Q26087 | Tromsø | Norway | City | 7.31 | 3.7 / 9.5 | 0.80 | 0 |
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
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.92 | 1.7 / 6.9 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.4 / 7.6 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.46 | 2.2 / 7.4 | 0.80 | 1 |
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
| wd:Q8011223 | Tolmin | Slovenia | City | 5.56 | 2.5 / 7.4 | 0.80 | 1 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.20 | 4.2 / 9.0 | 0.80 | 1 |
| wd:Q3867341 | Fortified city of Bergamo | Italy | Historic site | 7.57 | 2.8 / 7.6 | 0.50 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.0 / 3.2 | 0.80 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.03 | 3.0 / 7.8 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 6.83 | 2.1 / 6.8 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.15 | 2.2 / 6.9 | 0.80 | 0 |
| wd:Q2946555 | Wassu Stone Circles | The Gambia | Historic site | 7.50 | 2.8 / 7.5 | 0.50 | 1 |
| wd:Q12907852 | Fortifications of Kotor | Montenegro | Historic site | 6.81 | 3.9 / 8.6 | 0.80 | 1 |

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.73 | 3.7 / 1.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.61 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.59 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.48 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.45 | 3.5 / 1.1 | 0.10 | 1 |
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
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 3.00 | 3.0 / 1.1 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.85 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.72 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.66 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.62 | 9.4 / 9.9 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.55 | 9.6 / 9.5 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.55 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.54 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.43 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 8.8 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.1 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 9.0 / 9.7 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.35 | 9.2 / 9.5 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.23 | 9.1 / 9.3 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.17 | 9.0 / 9.4 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 9.0 / 9.2 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 8.6 / 9.3 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.95 | 8.5 / 9.4 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.94 | 8.8 / 9.1 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 8.94 | 8.6 / 9.2 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.93 | 8.7 / 9.1 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1573530 | Nightcap National Park | Australia | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q10923 | Winterberg | Germany | Ski resort | 4.89 | 4.3 / 5.9 | 0.80 | 1 |
| wd:Q1885009 | Don Edwards San Francisco Bay National Wildlife Refuge | United States | Nature reserve | 4.89 | 2.4 / 6.4 | 0.80 | 1 |
| wd:Q15206232 | Byeonsan-bando National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q160884 | Keetmanshoop | Namibia | City | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q27306451 | Taebaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3364517 | Haut Atlas Oriental National Park | Morocco | National park | 4.89 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q3364588 | Montesinho Natural Park | Portugal | State or regional park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q3375188 | Chiaksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q488639 | Taeanhaean National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q494689 | Juwangsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q5624093 | Gyeryongsan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q579632 | Sobaeksan National Park | South Korea | National park | 4.89 | 3.9 / 5.9 | 0.60 | 1 |
| wd:Q6127271 | Jamaica Bay Wildlife Refuge | United States | Nature reserve | 4.89 | 3.5 / 6.3 | 0.60 | 1 |
| wd:Q170693 | Keflavík | Iceland | City | 4.89 | 3.6 / 6.2 | 0.60 | 1 |
| wd:Q5146971 | Collegiate Peaks Wilderness | United States | Nature reserve | 4.88 | 2.7 / 6.2 | 0.80 | 1 |
| wd:Q735025 | Cabo Frio | Brazil | City | 4.88 | 3.6 / 6.2 | 1.00 | 1 |
| wd:Q271733 | Moshi | Tanzania | City | 4.88 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q659450 | Santarém | Brazil | City | 4.88 | 3.3 / 5.8 | 0.80 | 1 |
| wd:Q2805 | Krefeld | Germany | City | 4.87 | 5.5 / 3.8 | 0.80 | 1 |
| wd:Q34205 | Cockburn Town | United Kingdom | City | 4.87 | 3.0 / 6.7 | 1.00 | 1 |
| wd:Q103377 | Alexandrov | Russia | City | 4.87 | 3.9 / 5.8 | 0.60 | 1 |
| wd:Q535534 | Hohhot | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q58401 | Shijiazhuang | People's Republic of China | City | 4.87 | 3.8 / 5.9 | 0.60 | 1 |
| wd:Q318660 | Santa Maria in Aracoeli | Italy | Sacred place | 4.87 | 4.3 / 5.8 | 0.80 | 1 |
| wd:Q863593 | Santa Maria della Vittoria | Italy | Sacred place | 4.87 | 4.3 / 5.8 | 0.80 | 1 |
| wd:Q160450 | Samsun | Turkey | City | 4.86 | 3.0 / 6.7 | 1.00 | 1 |
| wd:Q174916 | Tartus | Syria | City | 4.86 | 3.5 / 6.3 | 1.00 | 1 |
| wd:Q206484 | Abeokuta | Nigeria | City | 4.86 | 3.2 / 6.5 | 0.60 | 1 |
| wd:Q208318 | Kaduna | Nigeria | City | 4.86 | 3.2 / 6.5 | 0.60 | 1 |

## Preset `calibrated-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.34
- Featured total: **8010** (by score 7500, added by minimum guarantees 0, forced in by overrides 521, forced out 11)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 7500, real count by score 7500 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.37 | 44 | 7418 | yes |
| 5.36 | 26 | 7444 | yes |
| 5.35 | 32 | 7476 | yes |
| 5.34 | 24 | 7500 | yes |
| 5.33 | 20 | 7520 | no |
| 5.32 | 36 | 7556 | no |
| 5.31 | 20 | 7576 | no |


- Information only: UNESCO places 1205, left out by this preset 216; named-art places 213, left out by score alone (before overrides) 136, left out finally 0
- Overlap with old feat (information only): old 9709; both 5324; only new 2686; only old 4385

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 764 / 4957 | 15% |
| Canada | 243 / 1708 | 14% |
| Australia | 190 / 1168 | 16% |
| People's Republic of China | 215 / 630 | 34% |
| Italy | 278 / 565 | 49% |
| France | 325 / 550 | 59% |
| Brazil | 151 / 491 | 31% |
| India | 215 / 491 | 44% |
| Spain | 225 / 462 | 49% |
| Russia | 183 / 454 | 40% |
| United Kingdom | 284 / 438 | 65% |
| Germany | 231 / 419 | 55% |
| Japan | 169 / 399 | 42% |
| Turkey | 131 / 300 | 44% |
| Thailand | 72 / 265 | 27% |
| Slovenia | 44 / 250 | 18% |
| Ukraine | 103 / 222 | 46% |
| Mexico | 125 / 216 | 58% |
| Greece | 116 / 195 | 59% |
| Indonesia | 65 / 191 | 34% |
| Philippines | 49 / 191 | 26% |
| Switzerland | 75 / 176 | 43% |
| Norway | 84 / 174 | 48% |
| Iran | 71 / 158 | 45% |
| Poland | 72 / 157 | 46% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 243 / 1708 | 14% |
| United States | 764 / 4957 | 15% |
| Algeria | 13 / 84 | 15% |
| Australia | 190 / 1168 | 16% |
| North Macedonia | 17 / 104 | 16% |
| Moldova | 8 / 48 | 17% |
| Liberia | 4 / 23 | 17% |
| Slovenia | 44 / 250 | 18% |
| Angola | 8 / 40 | 20% |
| Maldives | 5 / 25 | 20% |
| Democratic Republic of the Congo | 20 / 94 | 21% |
| Central African Republic | 6 / 28 | 21% |
| Chad | 8 / 36 | 22% |
| Azerbaijan | 27 / 112 | 24% |
| Latvia | 25 / 101 | 25% |
| South Sudan | 5 / 20 | 25% |
| Lithuania | 29 / 114 | 25% |
| Afghanistan | 12 / 47 | 26% |
| Philippines | 49 / 191 | 26% |
| Thailand | 72 / 265 | 27% |
| Libya | 10 / 35 | 29% |
| Papua New Guinea | 8 / 28 | 29% |
| Republic of the Congo | 6 / 20 | 30% |
| Brazil | 151 / 491 | 31% |
| Sweden | 48 / 156 | 31% |

Country with zero featured (check manually, nothing is raised automatically): 1: Anguilla

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 445 / 5994 | 7% |
| City | 1109 / 4764 | 23% |
| National park | 1285 / 3333 | 39% |
| Landmark | 1061 / 1396 | 76% |
| Nature reserve | 294 / 1187 | 25% |
| Museum | 575 / 1038 | 55% |
| Historic site | 810 / 983 | 82% |
| Lake | 260 / 549 | 47% |
| Sacred place | 425 / 469 | 91% |
| Waterfall | 201 / 423 | 48% |
| Beach | 177 / 332 | 53% |
| Ski resort | 176 / 285 | 62% |
| Mountain | 234 / 273 | 86% |
| Airport | 68 / 243 | 28% |
| Zoo or garden | 152 / 243 | 63% |
| Castle | 223 / 238 | 94% |
| Capital | 202 / 206 | 98% |
| Cave | 110 / 178 | 62% |
| Marine protected area | 51 / 176 | 29% |
| Entertainment park | 110 / 158 | 70% |
| Dive site | 17 / 108 | 16% |
| Lighthouse | 25 / 58 | 43% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5887 / 11814 | 50% |
| regional | 445 / 5994 | 7% |
| national | 1267 / 3306 | 38% |
| protected | 411 / 1520 | 27% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 7.36 | 6.9 / 7.8 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 6.98 | 8.5 / 6.0 | 0.80 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.72 | 6.3 / 7.1 | 1.00 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.58 | 5.0 / 7.5 | 0.80 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.32 | 6.3 / 6.3 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 6.08 | 5.8 / 6.3 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 6.06 | 5.8 / 6.3 | 1.00 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.77 | 4.8 / 6.8 | 1.00 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.75 | 4.3 / 6.6 | 0.80 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.64 | 4.6 / 6.7 | 1.00 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.56 | 4.4 / 6.2 | 0.80 | 0 |
| wd:Q122184 | Lake Nipigon | Canada | Lake | 5.33 | 4.8 / 5.6 | 0.80 | 0 |
| wd:Q1034237 | Cape Hillsborough National Park | Australia | National park | 5.33 | 4.6 / 5.8 | 0.80 | 1 |
| wd:Q203299 | Faiyum | Egypt | City | 5.33 | 4.0 / 6.1 | 0.80 | 0 |
| wd:Q478675 | Riobamba | Ecuador | City | 5.33 | 4.1 / 6.1 | 0.80 | 1 |
| wd:Q1471951 | Mardalsfossen | Norway | Waterfall | 5.33 | 4.1 / 6.1 | 0.80 | 0 |
| wd:Q3457474 | Réserve naturelle géologique de Haute-Provence | France | State or regional park | 5.33 | 4.4 / 5.9 | 0.80 | 0 |
| wd:Q37403 | Njupeskär | Sweden | Waterfall | 5.33 | 4.9 / 5.8 | 1.00 | 0 |
| wd:Q172343 | Rafah | Palestine | City | 5.33 | 3.5 / 7.2 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.33 | 3.5 / 7.2 | 1.00 | 1 |
| wd:Q210559 | Oslo Airport | Norway | Airport | 5.33 | 5.6 / 5.0 | 1.00 | 0 |
| wd:Q1319073 | Alpenzoo Innsbruck | Austria | Zoo or garden | 5.33 | 4.8 / 5.8 | 1.00 | 0 |
| wd:Q6482433 | Lampi Island Marine National Park | Myanmar | National park | 5.33 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q65508609 | The Colonial Transisthmian Route of Panamá | Panama | Historic site | 5.33 | 5.0 / 5.7 | 0.60 | 1 |
| wd:Q6924442 | Mount Victoria National Park | Myanmar | National park | 5.33 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q746631 | Pysanka Museum | Ukraine | Museum | 5.33 | 4.9 / 5.8 | 1.00 | 0 |
| wd:Q1626931 | Hong Kong Museum of History | People's Republic of China | Museum | 5.33 | 4.4 / 5.9 | 0.80 | 0 |
| wd:Q908216 | Hong Kong Museum of Art | People's Republic of China | Museum | 5.33 | 4.4 / 5.9 | 0.80 | 0 |
| wd:Q11990991 | Rusenski Lom Nature Park | Bulgaria | State or regional park | 5.33 | 4.8 / 5.9 | 0.60 | 0 |
| wd:Q7562170 | Sonoma Coast State Park | United States | State or regional park | 5.33 | 5.1 / 5.5 | 0.80 | 0 |
| wd:Q1964845 | Podilski Tovtry National Park | Ukraine | National park | 5.33 | 4.5 / 5.8 | 0.80 | 1 |
| wd:Q583518 | Georgian Bay Islands National Park | Canada | National park | 5.32 | 4.8 / 5.8 | 1.00 | 1 |
| wd:Q628327 | Lake Rakshastal | People's Republic of China | Lake | 5.32 | 4.1 / 6.1 | 0.80 | 0 |
| wd:Q4918506 | Bisti/De-Na-Zin Wilderness | United States | Nature reserve | 5.32 | 4.4 / 5.9 | 0.80 | 1 |
| wd:Q192235 | Ciudad del Este | Paraguay | City | 5.32 | 5.1 / 5.7 | 0.80 | 1 |
| wd:Q1140663 | Croajingolong National Park | Australia | National park | 5.32 | 5.2 / 5.5 | 0.60 | 1 |
| wd:Q170247 | Jinan | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q1733 | Magdeburg | Germany | City | 5.32 | 4.1 / 6.6 | 1.00 | 1 |
| wd:Q34412 | Foshan | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q42780 | Ningbo | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q2060910 | Fuvahmulah | Maldives | City | 5.32 | 3.9 / 6.2 | 0.80 | 0 |
| wd:Q2566990 | White River National Forest | United States | Nature reserve | 5.32 | 5.4 / 5.2 | 0.80 | 1 |
| wd:Q2593069 | Wood-Tikchik State Park | United States | State or regional park | 5.32 | 4.6 / 5.8 | 0.80 | 1 |
| wd:Q64044 | Bellinzona | Switzerland | City | 5.32 | 5.1 / 5.5 | 1.00 | 1 |
| wd:Q64338743 | Carrizo Plain National Monument | United States | Landmark | 5.32 | 4.6 / 6.0 | 1.00 | 1 |
| wd:Q319740 | Kawagoe | Japan | City | 5.32 | 4.2 / 6.0 | 0.80 | 1 |
| wd:Q25304 | Pichilemu | Chile | Beach | 5.32 | 4.7 / 5.9 | 1.00 | 1 |
| wd:Q14206230 | Belum Temenggor Forest Reserve | Malaysia | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q1516724 | Marsabit National Park | Kenya | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 1.21 | 2.4 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 1.21 | 2.4 / 0.0 | 1.00 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 2.5 / 2.7 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 2.5 / 2.7 | 0.60 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.62 | 2.7 / 2.5 | 0.80 | 1 |
| wd:Q127315453 | Pituamkek National Park Reserve | Canada | National park | 2.69 | 3.8 / 2.7 | 0.30 | 1 |
| wd:Q6477619 | Lake Sakakawea State Park | United States | State or regional park | 2.78 | 2.3 / 2.8 | 0.30 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.84 | 3.4 / 2.2 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.91 | 3.4 / 2.0 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.94 | 3.2 / 2.5 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.99 | 3.4 / 2.3 | 0.80 | 1 |
| wd:Q4494644 | Hazar State Nature Reserve | Turkmenistan | Nature reserve | 3.01 | 3.7 / 3.0 | 0.30 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.03 | 3.1 / 2.9 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 2.6 / 3.6 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 2.6 / 3.6 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 3.10 | 3.3 / 2.9 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 3.10 | 3.1 / 3.1 | 0.60 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.10 | 3.4 / 2.5 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 3.19 | 3.1 / 3.3 | 0.80 | 1 |
| wd:Q3364428 | Santos Luzardo National Park | Venezuela | National park | 3.19 | 3.7 / 3.2 | 0.30 | 1 |
| wd:Q1320876 | Da Nhay Beach | Vietnam | Beach | 3.21 | 2.8 / 3.2 | 0.30 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 3.23 | 3.2 / 3.3 | 0.60 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 3.26 | 3.2 / 3.3 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.9 / 3.6 | 0.60 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.29 | 3.2 / 3.4 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 3.30 | 3.3 / 3.3 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.30 | 3.4 / 3.1 | 0.80 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.30 | 3.4 / 3.2 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.33 | 3.5 / 3.1 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.34 | 4.0 / 2.7 | 0.60 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.36 | 4.0 / 2.4 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.37 | 3.4 / 3.3 | 0.80 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.40 | 3.4 / 3.3 | 0.80 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.43 | 3.9 / 2.7 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.43 | 3.2 / 3.8 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.43 | 3.2 / 3.8 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 3.3 / 3.6 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.46 | 3.9 / 3.0 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.47 | 3.3 / 3.8 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.48 | 3.6 / 3.4 | 0.60 | 1 |
| wd:Q123035226 | Scheldt Valley National Park | Belgium | National park | 3.48 | 2.8 / 3.5 | 0.30 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.50 | 3.8 / 3.2 | 0.60 | 1 |
| wd:Q3506816 | Jericho Beach | Canada | Beach | 3.53 | 3.8 / 3.3 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.53 | 3.5 / 3.5 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.54 | 3.4 / 3.8 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.55 | 3.9 / 3.2 | 0.60 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.56 | 3.9 / 3.0 | 0.80 | 1 |
| wd:Q3695333 | Lulusar-Dudipatsar National Park | Pakistan | National park | 3.58 | 4.5 / 2.7 | 0.60 | 1 |
| wd:Q862271 | Vuntut National Park | Canada | National park | 3.62 | 4.2 / 3.1 | 0.60 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 8.63 | 8.6 / 0.2 | 0.50 | 0 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.89 | 7.8 / 0.0 | 1.00 | 0 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.71 | 6.7 / 0.3 | 0.30 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.40 | 8.8 / 2.5 | 0.80 | 1 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.94 | 5.9 / 0.4 | 0.30 | 0 |
| wd:Q328623 | Nunos porsche Museum | Germany | Museum | 5.48 | 5.5 / 0.1 | 0.50 | 0 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.88 | 5.0 / 0.0 | 0.80 | 0 |
| wd:Q1867900 | Lofa-Mano National Park | Liberia | National park | 5.17 | 5.2 / 0.2 | 0.30 | 1 |
| wd:Q193439 | Dubai International Airport | United Arab Emirates | Airport | 6.86 | 9.3 / 4.4 | 1.00 | 1 |
| wd:Q668180 | Muhanga | Rwanda | City | 6.45 | 6.4 / 1.7 | 0.30 | 0 |
| wd:Q37505 | Yellala Falls | Democratic Republic of the Congo | Waterfall | 4.79 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q700216 | Staatliche Museen zu Berlin | Germany | Museum | 4.77 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 7.83 | 3.2 / 7.8 | 0.50 | 1 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q1427206 | Aketajawe-Lolobata National Park | Indonesia | National park | 4.81 | 4.8 / 0.2 | 0.30 | 1 |
| wd:Q120730 | Kyoto Prefecture | Japan | Historic site | 5.12 | 5.1 / 0.5 | 0.30 | 0 |
| wd:Q41286 | Derna waterfalls | Libya | Waterfall | 4.70 | 4.7 / 0.1 | 0.30 | 0 |
| wd:Q2047301 | Zagatala State Reserve | Azerbaijan | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q4390628 | Roztochya Biosphere Reserve | Ukraine | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q3622012 | Area marina protetta Penisola del Sinis - Isola Mal di Ventre | Italy | Marine protected area | 4.76 | 4.8 / 0.2 | 0.50 | 0 |
| wd:Q179833 | Sumgait | Azerbaijan | City | 5.34 | 7.0 / 2.5 | 0.80 | 1 |
| wd:Q498583 | Kiipsaare Lighthouse | Estonia | Lighthouse | 4.74 | 4.7 / 0.2 | 0.50 | 1 |
| wd:Q10998128 | Moricsala Nature Reserve | Latvia | Nature reserve | 4.54 | 4.5 / 0.0 | 0.30 | 1 |
| wd:Q5018617 | Calaveras Big Tree National Forest | United States | Nature reserve | 4.51 | 4.5 / 0.0 | 0.30 | 0 |
| wd:Q15632519 | National Natural Reserve of Saint Martin | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q15632531 | National Natural Reserve of Saint Barthélemy | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q1230882 | Charioteer of Delphi | Greece | Landmark | 4.87 | 4.9 / 0.4 | 0.30 | 0 |
| wd:Q487912 | Ripon Falls | Uganda | Waterfall | 1.66 | 4.4 / 0.0 | 0.80 | 0 |
| wd:Q4356937 | Kaldoaivi Wilderness Area | Finland | Nature reserve | 4.42 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q22542581 | Lake of the Woods Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 0 |
| wd:Q29000417 | Clearwater Lake Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 1 |
| wd:Q3100269 | Kneiss | Tunisia | Nature reserve | 4.40 | 4.4 / 0.0 | 0.30 | 1 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q134392411 | Disneyland Abu Dhabi | United Arab Emirates | Entertainment park | 1.62 | 4.3 / 0.0 | 0.80 | 0 |
| wd:Q14228860 | Parque Nacional La Güira | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q5028518 | Campos Gerais National Park | Brazil | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q966464 | Crystal Peak National Park | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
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

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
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
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 4.06 | 4.1 / 0.2 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 4.04 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 4.03 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 4.00 | 4.0 / 0.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.99 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.97 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.97 | 4.0 / 0.6 | 0.10 | 1 |
| wd:Q2060096 | Ilisu State Reserve | Azerbaijan | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2650842 | Hammastunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2784242 | Pöyrisjärvi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q4356944 | Vätsärin erämaa-alue | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q6305899 | Muotkatunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.9 / 9.3 | 1.00 | 0 |
| wd:Q7473516 | Tokyo | Japan | City | 9.62 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.60 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.59 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.52 | 10.0 / 9.0 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.43 | 10.0 / 8.9 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 9.8 / 9.0 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.42 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.40 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.39 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.8 / 8.9 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.32 | 10.0 / 8.6 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.6 / 8.9 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.8 / 8.8 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.26 | 10.0 / 8.5 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.23 | 9.8 / 8.7 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 9.9 / 8.5 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.17 | 9.6 / 8.7 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 10.0 / 8.3 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 9.6 / 8.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 9.2 / 8.8 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 9.4 / 8.6 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 9.6 / 8.3 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.95 | 9.2 / 8.7 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 8.94 | 9.6 / 8.3 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.94 | 9.5 / 8.4 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.93 | 9.5 / 8.4 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1034237 | Cape Hillsborough National Park | Australia | National park | 5.33 | 4.6 / 5.8 | 0.80 | 1 |
| wd:Q478675 | Riobamba | Ecuador | City | 5.33 | 4.1 / 6.1 | 0.80 | 1 |
| wd:Q172343 | Rafah | Palestine | City | 5.33 | 3.5 / 7.2 | 1.00 | 1 |
| wd:Q309348 | Khan Yunis | Palestine | City | 5.33 | 3.5 / 7.2 | 1.00 | 1 |
| wd:Q6482433 | Lampi Island Marine National Park | Myanmar | National park | 5.33 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q65508609 | The Colonial Transisthmian Route of Panamá | Panama | Historic site | 5.33 | 5.0 / 5.7 | 0.60 | 1 |
| wd:Q6924442 | Mount Victoria National Park | Myanmar | National park | 5.33 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q1964845 | Podilski Tovtry National Park | Ukraine | National park | 5.33 | 4.5 / 5.8 | 0.80 | 1 |
| wd:Q583518 | Georgian Bay Islands National Park | Canada | National park | 5.32 | 4.8 / 5.8 | 1.00 | 1 |
| wd:Q4918506 | Bisti/De-Na-Zin Wilderness | United States | Nature reserve | 5.32 | 4.4 / 5.9 | 0.80 | 1 |
| wd:Q192235 | Ciudad del Este | Paraguay | City | 5.32 | 5.1 / 5.7 | 0.80 | 1 |
| wd:Q1140663 | Croajingolong National Park | Australia | National park | 5.32 | 5.2 / 5.5 | 0.60 | 1 |
| wd:Q170247 | Jinan | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q1733 | Magdeburg | Germany | City | 5.32 | 4.1 / 6.6 | 1.00 | 1 |
| wd:Q34412 | Foshan | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q42780 | Ningbo | People's Republic of China | City | 5.32 | 5.5 / 5.2 | 0.60 | 1 |
| wd:Q2566990 | White River National Forest | United States | Nature reserve | 5.32 | 5.4 / 5.2 | 0.80 | 1 |
| wd:Q2593069 | Wood-Tikchik State Park | United States | State or regional park | 5.32 | 4.6 / 5.8 | 0.80 | 1 |
| wd:Q64044 | Bellinzona | Switzerland | City | 5.32 | 5.1 / 5.5 | 1.00 | 1 |
| wd:Q64338743 | Carrizo Plain National Monument | United States | Landmark | 5.32 | 4.6 / 6.0 | 1.00 | 1 |
| wd:Q319740 | Kawagoe | Japan | City | 5.32 | 4.2 / 6.0 | 0.80 | 1 |
| wd:Q25304 | Pichilemu | Chile | Beach | 5.32 | 4.7 / 5.9 | 1.00 | 1 |
| wd:Q14206230 | Belum Temenggor Forest Reserve | Malaysia | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q1516724 | Marsabit National Park | Kenya | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q29295943 | Susa I | Iran | Historic site | 5.32 | 5.8 / 4.9 | 0.60 | 1 |
| wd:Q3663554 | Endau-Rompin National Park | Malaysia | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q680322 | Qalhat | Oman | Historic site | 5.32 | 4.0 / 6.6 | 0.60 | 1 |
| wd:Q762107 | Shaba National Reserve | Kenya | National park | 5.32 | 5.0 / 5.6 | 0.60 | 1 |
| wd:Q246121 | Kéran National Park | Togo | National park | 5.32 | 4.5 / 5.8 | 0.80 | 1 |
| wd:Q146351 | Liberec | Czech Republic | City | 5.32 | 4.6 / 5.7 | 0.80 | 1 |

## Preset `calibrated-8500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "offset"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 8500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.0
- Featured total: **8963** (by score 8490, added by minimum guarantees 0, forced in by overrides 486, forced out 13)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 8500, real count by score 8490 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.03 | 36 | 8381 | yes |
| 5.02 | 35 | 8416 | yes |
| 5.01 | 17 | 8433 | yes |
| 5.0 | 57 | 8490 | yes |
| 4.99 | 38 | 8528 | no |
| 4.98 | 24 | 8552 | no |
| 4.97 | 37 | 8589 | no |


- Information only: UNESCO places 1205, left out by this preset 179; named-art places 213, left out by score alone (before overrides) 117, left out finally 0
- Overlap with old feat (information only): old 9709; both 5818; only new 3145; only old 3891

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 903 / 4957 | 18% |
| Canada | 259 / 1708 | 15% |
| Australia | 218 / 1168 | 19% |
| People's Republic of China | 249 / 630 | 40% |
| Italy | 317 / 565 | 56% |
| France | 354 / 550 | 64% |
| Brazil | 172 / 491 | 35% |
| India | 239 / 491 | 49% |
| Spain | 239 / 462 | 52% |
| Russia | 198 / 454 | 44% |
| United Kingdom | 313 / 438 | 71% |
| Germany | 257 / 419 | 61% |
| Japan | 195 / 399 | 49% |
| Turkey | 143 / 300 | 48% |
| Thailand | 80 / 265 | 30% |
| Slovenia | 47 / 250 | 19% |
| Ukraine | 119 / 222 | 54% |
| Mexico | 132 / 216 | 61% |
| Greece | 135 / 195 | 69% |
| Indonesia | 76 / 191 | 40% |
| Philippines | 57 / 191 | 30% |
| Switzerland | 81 / 176 | 46% |
| Norway | 96 / 174 | 55% |
| Iran | 80 / 158 | 51% |
| Poland | 75 / 157 | 48% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 259 / 1708 | 15% |
| United States | 903 / 4957 | 18% |
| Australia | 218 / 1168 | 19% |
| Moldova | 9 / 48 | 19% |
| Slovenia | 47 / 250 | 19% |
| North Macedonia | 21 / 104 | 20% |
| Algeria | 18 / 84 | 21% |
| Central African Republic | 6 / 28 | 21% |
| Liberia | 5 / 23 | 22% |
| Democratic Republic of the Congo | 22 / 94 | 23% |
| Maldives | 6 / 25 | 24% |
| Chad | 9 / 36 | 25% |
| South Sudan | 5 / 20 | 25% |
| Lithuania | 31 / 114 | 27% |
| Angola | 11 / 40 | 28% |
| Azerbaijan | 31 / 112 | 28% |
| Latvia | 28 / 101 | 28% |
| Afghanistan | 14 / 47 | 30% |
| Philippines | 57 / 191 | 30% |
| Thailand | 80 / 265 | 30% |
| Libya | 11 / 35 | 31% |
| Venezuela | 30 / 87 | 34% |
| Republic of the Congo | 7 / 20 | 35% |
| Brazil | 172 / 491 | 35% |
| Papua New Guinea | 10 / 28 | 36% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 556 / 5994 | 9% |
| City | 1331 / 4764 | 28% |
| National park | 1476 / 3333 | 44% |
| Landmark | 1119 / 1396 | 80% |
| Nature reserve | 336 / 1187 | 28% |
| Museum | 656 / 1038 | 63% |
| Historic site | 838 / 983 | 85% |
| Lake | 307 / 549 | 56% |
| Sacred place | 436 / 469 | 93% |
| Waterfall | 227 / 423 | 54% |
| Beach | 198 / 332 | 60% |
| Ski resort | 192 / 285 | 67% |
| Mountain | 245 / 273 | 90% |
| Airport | 96 / 243 | 40% |
| Zoo or garden | 170 / 243 | 70% |
| Castle | 230 / 238 | 97% |
| Capital | 202 / 206 | 98% |
| Cave | 119 / 178 | 67% |
| Marine protected area | 62 / 176 | 35% |
| Entertainment park | 119 / 158 | 75% |
| Dive site | 20 / 108 | 19% |
| Lighthouse | 28 / 58 | 48% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 6478 / 11814 | 55% |
| regional | 556 / 5994 | 9% |
| national | 1457 / 3306 | 44% |
| protected | 472 / 1520 | 31% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 7.36 | 6.9 / 7.8 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 6.98 | 8.5 / 6.0 | 0.80 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.72 | 6.3 / 7.1 | 1.00 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.58 | 5.0 / 7.5 | 0.80 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.32 | 6.3 / 6.3 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 6.08 | 5.8 / 6.3 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 6.06 | 5.8 / 6.3 | 1.00 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.77 | 4.8 / 6.8 | 1.00 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.75 | 4.3 / 6.6 | 0.80 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.64 | 4.6 / 6.7 | 1.00 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.56 | 4.4 / 6.2 | 0.80 | 0 |
| wd:Q510876 | Venus of Lespugue | France | Landmark | 5.15 | 4.1 / 5.8 | 0.80 | 0 |
| wd:Q492760 | Movile Cave | Romania | Cave | 5.00 | 5.1 / 4.9 | 0.60 | 0 |
| wd:Q258559 | Alaska Peninsula National Wildlife Refuge | United States | Nature reserve | 4.99 | 3.5 / 5.9 | 0.80 | 1 |
| wd:Q5402647 | Eternal Flame Falls | United States | Waterfall | 4.99 | 4.8 / 5.1 | 0.80 | 0 |
| wd:Q3544439 | Chak Chak | Iran | Cave | 4.99 | 4.7 / 5.5 | 0.80 | 0 |
| wd:Q139743356 | The Nut State Reserve | Australia | State or regional park | 4.99 | 4.4 / 5.3 | 0.80 | 0 |
| wd:Q1865041 | Lithuanian National Museum of Art | Lithuania | Museum | 4.99 | 4.0 / 5.6 | 0.80 | 0 |
| wd:Q204271 | San Luis Potosí | Mexico | City | 4.99 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q108661175 | Tokai Park | South Africa | National park | 4.99 | 3.1 / 5.0 | 0.30 | 1 |
| wd:Q15238606 | Kismayo National Park | Somalia | National park | 4.99 | 2.8 / 5.0 | 0.30 | 1 |
| wd:Q6471805 | Lag Badana-Bushbush National Park | Somalia | National park | 4.99 | 3.4 / 5.0 | 0.30 | 1 |
| wd:Q1607765 | LaM (Lille Métropole musée d'art moderne, d'art contemporain et d'art brut) | France | Museum | 4.99 | 4.8 / 5.1 | 1.00 | 0 |
| wd:Q466027 | Yanbu | Saudi Arabia | City | 4.99 | 4.7 / 5.3 | 1.00 | 1 |
| wd:Q163798 | Thrissur | India | City | 4.99 | 4.5 / 5.3 | 0.80 | 0 |
| wd:Q4900541 | Bhadra Wildlife Sanctuary | India | Nature reserve | 4.99 | 3.9 / 5.6 | 0.80 | 0 |
| wd:Q171617 | Campinas | Brazil | City | 4.99 | 3.9 / 6.1 | 1.00 | 1 |
| wd:Q26345 | Kalmar | Sweden | City | 4.99 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q59095 | Zhuhai | People's Republic of China | City | 4.99 | 4.9 / 5.1 | 0.60 | 1 |
| wd:Q911155 | King Fahd International Airport | Saudi Arabia | Airport | 4.99 | 4.7 / 5.4 | 0.80 | 0 |
| wd:Q1062421 | Karain Cave | Turkey | Cave | 4.99 | 4.7 / 5.3 | 0.60 | 0 |
| wd:Q157032 | Prilep | North Macedonia | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q15847 | Manado | Indonesia | City | 4.99 | 4.2 / 5.8 | 0.60 | 0 |
| wd:Q538753 | Bandiagara | Mali | City | 4.99 | 4.2 / 5.8 | 0.60 | 0 |
| wd:Q8131 | Palembang | Indonesia | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q121409776 | Mangrove National Park | United Arab Emirates | National park | 4.99 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q467501 | Khorugh | Tajikistan | City | 4.99 | 4.5 / 5.5 | 0.60 | 1 |
| wd:Q54872003 | Qiddiya | Saudi Arabia | Entertainment park | 4.99 | 5.2 / 4.7 | 0.60 | 0 |
| wd:Q692011 | Padjelanta National Park | Sweden | National park | 4.99 | 4.7 / 5.3 | 1.00 | 1 |
| wd:Q746975 | Lake Chilwa | Malawi | Lake | 4.99 | 4.2 / 5.8 | 0.60 | 0 |
| wd:Q1334148 | Lake Eğirdir | Turkey | Lake | 4.99 | 4.5 / 5.5 | 0.60 | 0 |
| wd:Q1788831 | Athens War Museum | Greece | Museum | 4.99 | 4.8 / 5.2 | 0.60 | 0 |
| wd:Q2574469 | Kerameikos Archaeological Museum | Greece | Museum | 4.99 | 4.8 / 5.2 | 0.60 | 0 |
| wd:Q746545 | Isola 2000 | France | Ski resort | 4.99 | 4.0 / 5.6 | 0.80 | 0 |
| wd:Q1754806 | Mount Ontake | Japan | Mountain | 4.99 | 4.7 / 5.4 | 0.80 | 0 |
| wd:Q242730 | Mount Asama | Japan | Mountain | 4.99 | 4.7 / 5.4 | 0.80 | 0 |
| wd:Q1505447 | Stora Sjöfallet National Park | Sweden | National park | 4.99 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q5088818 | Cheaha State Park | United States | State or regional park | 4.99 | 3.5 / 5.9 | 0.80 | 0 |
| wd:Q1485794 | Ruhrgebiet Geopark | Germany | State or regional park | 4.99 | 3.5 / 5.0 | 0.30 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 1.21 | 2.4 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 1.21 | 2.4 / 0.0 | 1.00 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 2.5 / 2.7 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 2.5 / 2.7 | 0.60 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.62 | 2.7 / 2.5 | 0.80 | 1 |
| wd:Q127315453 | Pituamkek National Park Reserve | Canada | National park | 2.69 | 3.8 / 2.7 | 0.30 | 1 |
| wd:Q6477619 | Lake Sakakawea State Park | United States | State or regional park | 2.78 | 2.3 / 2.8 | 0.30 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.84 | 3.4 / 2.2 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.91 | 3.4 / 2.0 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.94 | 3.2 / 2.5 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.99 | 3.4 / 2.3 | 0.80 | 1 |
| wd:Q4494644 | Hazar State Nature Reserve | Turkmenistan | Nature reserve | 3.01 | 3.7 / 3.0 | 0.30 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 3.03 | 3.1 / 2.9 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 2.6 / 3.6 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 2.6 / 3.6 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 3.10 | 3.3 / 2.9 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 3.10 | 3.1 / 3.1 | 0.60 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 3.10 | 3.4 / 2.5 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 3.19 | 3.1 / 3.3 | 0.80 | 1 |
| wd:Q3364428 | Santos Luzardo National Park | Venezuela | National park | 3.19 | 3.7 / 3.2 | 0.30 | 1 |
| wd:Q1320876 | Da Nhay Beach | Vietnam | Beach | 3.21 | 2.8 / 3.2 | 0.30 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 3.23 | 3.2 / 3.3 | 0.60 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.3 / 3.2 | 1.00 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 3.26 | 3.2 / 3.3 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.9 / 3.6 | 0.60 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.29 | 3.2 / 3.4 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 3.30 | 3.3 / 3.3 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.30 | 3.4 / 3.1 | 0.80 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.30 | 3.4 / 3.2 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.33 | 3.5 / 3.1 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.34 | 4.0 / 2.7 | 0.60 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.36 | 4.0 / 2.4 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.37 | 3.4 / 3.3 | 0.80 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.40 | 3.4 / 3.3 | 0.80 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.43 | 3.9 / 2.7 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.43 | 3.2 / 3.8 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.43 | 3.2 / 3.8 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 3.3 / 3.6 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.46 | 3.9 / 3.0 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.47 | 3.3 / 3.8 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.48 | 3.6 / 3.4 | 0.60 | 1 |
| wd:Q123035226 | Scheldt Valley National Park | Belgium | National park | 3.48 | 2.8 / 3.5 | 0.30 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.50 | 3.8 / 3.2 | 0.60 | 1 |
| wd:Q3506816 | Jericho Beach | Canada | Beach | 3.53 | 3.8 / 3.3 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.53 | 3.5 / 3.5 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.54 | 3.4 / 3.8 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.55 | 3.9 / 3.2 | 0.60 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.56 | 3.9 / 3.0 | 0.80 | 1 |
| wd:Q3695333 | Lulusar-Dudipatsar National Park | Pakistan | National park | 3.58 | 4.5 / 2.7 | 0.60 | 1 |
| wd:Q862271 | Vuntut National Park | Canada | National park | 3.62 | 4.2 / 3.1 | 0.60 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 8.63 | 8.6 / 0.2 | 0.50 | 0 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.89 | 7.8 / 0.0 | 1.00 | 0 |
| wd:Q1185115 | City of Cape Town | South Africa | City | 6.71 | 6.7 / 0.3 | 0.30 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.40 | 8.8 / 2.5 | 0.80 | 1 |
| wd:Q41553 | Colossus of Rhodes | Greece | Landmark | 5.94 | 5.9 / 0.4 | 0.30 | 0 |
| wd:Q328623 | Nunos porsche Museum | Germany | Museum | 5.48 | 5.5 / 0.1 | 0.50 | 0 |
| wd:Q1267646 | Dusit Zoo | Thailand | Zoo or garden | 1.88 | 5.0 / 0.0 | 0.80 | 0 |
| wd:Q1867900 | Lofa-Mano National Park | Liberia | National park | 5.17 | 5.2 / 0.2 | 0.30 | 1 |
| wd:Q193439 | Dubai International Airport | United Arab Emirates | Airport | 6.86 | 9.3 / 4.4 | 1.00 | 1 |
| wd:Q668180 | Muhanga | Rwanda | City | 6.45 | 6.4 / 1.7 | 0.30 | 0 |
| wd:Q37505 | Yellala Falls | Democratic Republic of the Congo | Waterfall | 4.79 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q700216 | Staatliche Museen zu Berlin | Germany | Museum | 4.77 | 4.8 / 0.1 | 0.30 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 7.83 | 3.2 / 7.8 | 0.50 | 1 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 4.73 | 4.7 / 0.1 | 0.10 | 0 |
| wd:Q1427206 | Aketajawe-Lolobata National Park | Indonesia | National park | 4.81 | 4.8 / 0.2 | 0.30 | 1 |
| wd:Q120730 | Kyoto Prefecture | Japan | Historic site | 5.12 | 5.1 / 0.5 | 0.30 | 0 |
| wd:Q41286 | Derna waterfalls | Libya | Waterfall | 4.70 | 4.7 / 0.1 | 0.30 | 0 |
| wd:Q2047301 | Zagatala State Reserve | Azerbaijan | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q4390628 | Roztochya Biosphere Reserve | Ukraine | Nature reserve | 4.60 | 4.6 / 0.0 | 0.30 | 0 |
| wd:Q3622012 | Area marina protetta Penisola del Sinis - Isola Mal di Ventre | Italy | Marine protected area | 4.76 | 4.8 / 0.2 | 0.50 | 0 |
| wd:Q179833 | Sumgait | Azerbaijan | City | 5.34 | 7.0 / 2.5 | 0.80 | 1 |
| wd:Q498583 | Kiipsaare Lighthouse | Estonia | Lighthouse | 4.74 | 4.7 / 0.2 | 0.50 | 1 |
| wd:Q10998128 | Moricsala Nature Reserve | Latvia | Nature reserve | 4.54 | 4.5 / 0.0 | 0.30 | 1 |
| wd:Q5018617 | Calaveras Big Tree National Forest | United States | Nature reserve | 4.51 | 4.5 / 0.0 | 0.30 | 0 |
| wd:Q15632519 | National Natural Reserve of Saint Martin | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q15632531 | National Natural Reserve of Saint Barthélemy | France | Marine protected area | 4.69 | 4.7 / 0.2 | 0.30 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 4.59 | 4.6 / 0.1 | 0.10 | 0 |
| wd:Q1230882 | Charioteer of Delphi | Greece | Landmark | 4.87 | 4.9 / 0.4 | 0.30 | 0 |
| wd:Q487912 | Ripon Falls | Uganda | Waterfall | 1.66 | 4.4 / 0.0 | 0.80 | 0 |
| wd:Q4356937 | Kaldoaivi Wilderness Area | Finland | Nature reserve | 4.42 | 4.4 / 0.0 | 0.30 | 0 |
| wd:Q22542581 | Lake of the Woods Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 0 |
| wd:Q29000417 | Clearwater Lake Provincial Park | Canada | State or regional park | 4.36 | 6.6 / 2.2 | 0.60 | 1 |
| wd:Q3100269 | Kneiss | Tunisia | Nature reserve | 4.40 | 4.4 / 0.0 | 0.30 | 1 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 4.48 | 4.5 / 0.1 | 0.10 | 0 |
| wd:Q138514428 | Yikpa Falls | Togo | Waterfall | 4.43 | 4.4 / 0.1 | 0.10 | 0 |
| wd:Q134392411 | Disneyland Abu Dhabi | United Arab Emirates | Entertainment park | 1.62 | 4.3 / 0.0 | 0.80 | 0 |
| wd:Q14228860 | Parque Nacional La Güira | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q5028518 | Campos Gerais National Park | Brazil | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
| wd:Q966464 | Crystal Peak National Park | Cuba | National park | 4.52 | 4.5 / 0.2 | 0.30 | 1 |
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

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.56 | 6.6 / 0.3 | 0.10 | 0 |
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
| wd:Q6426671 | Kokkino Nero | Greece | Beach | 4.06 | 4.1 / 0.2 | 0.10 | 0 |
| wd:Q126726903 | Yaghnob National Nature Park | Tajikistan | National park | 4.04 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1241905 | Taklong and Tandog Group of Islands Natural Park | Philippines | Marine protected area | 4.03 | 4.0 / 0.2 | 0.10 | 0 |
| wd:Q37987 | Tinkisso Falls | Guinea | Waterfall | 4.00 | 4.0 / 0.1 | 0.10 | 0 |
| wd:Q5839590 | Ilhas dos Currais Marine National Park | Brazil | National park | 3.99 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q3364476 | Senghar-Jabess National Park | Tunisia | National park | 3.97 | 4.0 / 0.2 | 0.10 | 1 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.97 | 4.0 / 0.6 | 0.10 | 1 |
| wd:Q2060096 | Ilisu State Reserve | Azerbaijan | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2650842 | Hammastunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q2784242 | Pöyrisjärvi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q4356944 | Vätsärin erämaa-alue | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |
| wd:Q6305899 | Muotkatunturi Wilderness Area | Finland | Nature reserve | 3.97 | 4.0 / 0.0 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.9 / 9.3 | 1.00 | 0 |
| wd:Q7473516 | Tokyo | Japan | City | 9.62 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.60 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.59 | 10.0 / 9.2 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.52 | 10.0 / 9.0 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.43 | 10.0 / 8.9 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 9.8 / 9.0 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.42 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.41 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.40 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.39 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.8 / 8.9 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 10.0 / 8.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.32 | 10.0 / 8.6 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.6 / 8.9 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.8 / 8.8 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.26 | 10.0 / 8.5 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.23 | 9.8 / 8.7 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 9.9 / 8.5 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.17 | 9.6 / 8.7 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 10.0 / 8.3 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 9.6 / 8.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 9.2 / 8.8 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 9.4 / 8.6 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 9.6 / 8.3 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.95 | 9.2 / 8.7 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 8.94 | 9.6 / 8.3 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.94 | 9.5 / 8.4 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.93 | 9.5 / 8.4 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q258559 | Alaska Peninsula National Wildlife Refuge | United States | Nature reserve | 4.99 | 3.5 / 5.9 | 0.80 | 1 |
| wd:Q204271 | San Luis Potosí | Mexico | City | 4.99 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q108661175 | Tokai Park | South Africa | National park | 4.99 | 3.1 / 5.0 | 0.30 | 1 |
| wd:Q15238606 | Kismayo National Park | Somalia | National park | 4.99 | 2.8 / 5.0 | 0.30 | 1 |
| wd:Q6471805 | Lag Badana-Bushbush National Park | Somalia | National park | 4.99 | 3.4 / 5.0 | 0.30 | 1 |
| wd:Q466027 | Yanbu | Saudi Arabia | City | 4.99 | 4.7 / 5.3 | 1.00 | 1 |
| wd:Q171617 | Campinas | Brazil | City | 4.99 | 3.9 / 6.1 | 1.00 | 1 |
| wd:Q26345 | Kalmar | Sweden | City | 4.99 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q59095 | Zhuhai | People's Republic of China | City | 4.99 | 4.9 / 5.1 | 0.60 | 1 |
| wd:Q157032 | Prilep | North Macedonia | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q8131 | Palembang | Indonesia | City | 4.99 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q121409776 | Mangrove National Park | United Arab Emirates | National park | 4.99 | 4.6 / 5.4 | 0.60 | 1 |
| wd:Q467501 | Khorugh | Tajikistan | City | 4.99 | 4.5 / 5.5 | 0.60 | 1 |
| wd:Q692011 | Padjelanta National Park | Sweden | National park | 4.99 | 4.7 / 5.3 | 1.00 | 1 |
| wd:Q1505447 | Stora Sjöfallet National Park | Sweden | National park | 4.99 | 4.6 / 5.4 | 1.00 | 1 |
| wd:Q20031360 | Mounts Banahaw–San Cristobal Protected Landscape | Philippines | National park | 4.98 | 4.9 / 5.1 | 0.60 | 1 |
| wd:Q2661377 | Syöte National Park | Finland | National park | 4.98 | 4.2 / 5.7 | 0.60 | 1 |
| wd:Q2812162 | Alto Purús National Park | Peru | National park | 4.98 | 4.9 / 5.1 | 0.60 | 1 |
| wd:Q690035 | Kadesh | Syria | Historic site | 4.98 | 3.8 / 5.7 | 0.80 | 1 |
| wd:Q771612 | Aulavik National Park | Canada | National park | 4.98 | 4.6 / 5.3 | 0.60 | 1 |
| wd:Q7376354 | Ruby Mountains Wilderness | United States | Nature reserve | 4.98 | 4.3 / 5.4 | 0.80 | 1 |
| wd:Q583184 | Antsirabe | Madagascar | City | 4.98 | 4.2 / 5.8 | 0.60 | 1 |
| wd:Q66616 | Indore | India | City | 4.98 | 4.7 / 5.4 | 0.80 | 1 |
| wd:Q6399178 | Khakaborazi National Park | Myanmar | National park | 4.98 | 4.3 / 5.6 | 0.60 | 1 |
| wd:Q116341 | Korçë | Albania | City | 4.98 | 5.2 / 4.7 | 1.00 | 1 |
| wd:Q2469996 | Domogled-Valea Cernei National Park | Romania | National park | 4.98 | 4.9 / 5.0 | 0.60 | 1 |
| wd:Q24953272 | Dadia-Lefkimi-Soufli Forest National Park | Greece | National park | 4.98 | 4.7 / 5.3 | 0.60 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 3.1 / 6.8 | 1.00 | 1 |
| wd:Q466835 | Washington Dulles International Airport | United States | Airport | 4.97 | 4.4 / 5.5 | 1.00 | 1 |
| wd:Q828918 | El Palmar National Park | Argentina | National park | 4.97 | 5.0 / 4.9 | 0.60 | 1 |

## Preset `inclusive-10000`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.2, "needsReview": {"enabled": true}, "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 10000, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 4.34
- Featured total: **10236** (by score 9973, added by minimum guarantees 0, forced in by overrides 276, forced out 13)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 10000, real count by score 9973 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 4.37 | 9 | 9935 | yes |
| 4.36 | 3 | 9938 | yes |
| 4.35 | 17 | 9955 | yes |
| 4.34 | 18 | 9973 | yes |
| 4.33 | 78 | 10051 | no |
| 4.32 | 18 | 10069 | no |
| 4.31 | 18 | 10087 | no |


- Information only: UNESCO places 1205, left out by this preset 152; named-art places 213, left out by score alone (before overrides) 92, left out finally 0
- Overlap with old feat (information only): old 9709; both 6354; only new 3882; only old 3355

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 1079 / 4957 | 22% |
| Canada | 351 / 1708 | 21% |
| Australia | 282 / 1168 | 24% |
| People's Republic of China | 312 / 630 | 50% |
| Italy | 331 / 565 | 59% |
| France | 370 / 550 | 67% |
| Brazil | 185 / 491 | 38% |
| India | 280 / 491 | 57% |
| Spain | 337 / 462 | 73% |
| Russia | 259 / 454 | 57% |
| United Kingdom | 337 / 438 | 77% |
| Germany | 309 / 419 | 74% |
| Japan | 204 / 399 | 51% |
| Turkey | 155 / 300 | 52% |
| Thailand | 102 / 265 | 38% |
| Slovenia | 58 / 250 | 23% |
| Ukraine | 128 / 222 | 58% |
| Mexico | 137 / 216 | 63% |
| Greece | 155 / 195 | 79% |
| Indonesia | 82 / 191 | 43% |
| Philippines | 64 / 191 | 34% |
| Switzerland | 93 / 176 | 53% |
| Norway | 110 / 174 | 63% |
| Iran | 88 / 158 | 56% |
| Poland | 113 / 157 | 72% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Liberia | 4 / 23 | 17% |
| Canada | 351 / 1708 | 21% |
| Central African Republic | 6 / 28 | 21% |
| United States | 1079 / 4957 | 22% |
| Slovenia | 58 / 250 | 23% |
| North Macedonia | 25 / 104 | 24% |
| Australia | 282 / 1168 | 24% |
| Democratic Republic of the Congo | 23 / 94 | 24% |
| Chad | 9 / 36 | 25% |
| South Sudan | 5 / 20 | 25% |
| Azerbaijan | 31 / 112 | 28% |
| Algeria | 24 / 84 | 29% |
| Lithuania | 33 / 114 | 29% |
| Moldova | 14 / 48 | 29% |
| Latvia | 30 / 101 | 30% |
| Afghanistan | 15 / 47 | 32% |
| Maldives | 8 / 25 | 32% |
| Philippines | 64 / 191 | 34% |
| Libya | 12 / 35 | 34% |
| Republic of the Congo | 7 / 20 | 35% |
| Angola | 15 / 40 | 38% |
| Brazil | 185 / 491 | 38% |
| Thailand | 102 / 265 | 38% |
| Venezuela | 34 / 87 | 39% |
| Dominican Republic | 20 / 50 | 40% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 801 / 5994 | 13% |
| City | 1633 / 4764 | 34% |
| National park | 1668 / 3333 | 50% |
| Landmark | 1179 / 1396 | 84% |
| Nature reserve | 451 / 1187 | 38% |
| Museum | 746 / 1038 | 72% |
| Historic site | 859 / 983 | 87% |
| Lake | 337 / 549 | 61% |
| Sacred place | 445 / 469 | 95% |
| Waterfall | 272 / 423 | 64% |
| Beach | 231 / 332 | 70% |
| Ski resort | 202 / 285 | 71% |
| Mountain | 254 / 273 | 93% |
| Airport | 115 / 243 | 47% |
| Zoo or garden | 194 / 243 | 80% |
| Castle | 233 / 238 | 98% |
| Capital | 205 / 206 | 100% |
| Cave | 145 / 178 | 81% |
| Marine protected area | 72 / 176 | 41% |
| Entertainment park | 129 / 158 | 82% |
| Dive site | 30 / 108 | 28% |
| Lighthouse | 35 / 58 | 60% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 7173 / 11814 | 61% |
| regional | 801 / 5994 | 13% |
| national | 1646 / 3306 | 50% |
| protected | 616 / 1520 | 41% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q131626 | Smithsonian Institution | United States | Museum | 6.93 | 7.8 / 6.4 | 0.80 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.76 | 3.8 / 8.6 | 0.80 | 0 |
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 6.75 | 5.7 / 7.8 | 1.00 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.58 | 5.1 / 8.0 | 1.00 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.08 | 6.1 / 1.0 | 0.10 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.95 | 3.3 / 7.5 | 0.80 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.87 | 3.1 / 7.5 | 0.80 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 5.79 | 5.2 / 6.4 | 1.00 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.71 | 3.7 / 7.7 | 1.00 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.59 | 3.6 / 7.6 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 5.57 | 4.7 / 6.4 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 5.55 | 4.7 / 6.4 | 1.00 | 0 |
| wd:Q492760 | Movile Cave | Romania | Cave | 5.00 | 3.8 / 6.2 | 0.60 | 0 |
| wd:Q510876 | Venus of Lespugue | France | Landmark | 4.88 | 3.1 / 5.9 | 0.80 | 0 |
| wd:Q1006457 | Ustaoset | Norway | Ski resort | 4.33 | 1.6 / 4.3 | 0.30 | 0 |
| wd:Q1017113 | Shimokita Hanto Quasi-National Park | Japan | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1071023 | Tsugaru Quasi-National Park | Japan | State or regional park | 4.33 | 1.9 / 4.3 | 0.30 | 0 |
| wd:Q1071028 | Tanzawa-Ōyama Quasi-National Park | Japan | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1071139 | Nichinan Kaigan Quasi-National Park | Japan | State or regional park | 4.33 | 1.9 / 4.3 | 0.30 | 0 |
| wd:Q1072511 | Chōkai Quasi-National Park | Japan | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1072585 | Oga Quasi-National Park | Japan | State or regional park | 4.33 | 2.8 / 4.3 | 0.30 | 0 |
| wd:Q1072765 | Iki-Tsushima Quasi-National Park | Japan | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1072799 | Muroto-Anan Kaigan Quasi-National Park | Japan | State or regional park | 4.33 | 1.9 / 4.3 | 0.30 | 0 |
| wd:Q1072878 | Tsurugisan Quasi-National Park | Japan | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1073135 | Minami Bōsō Quasi-National Park | Japan | State or regional park | 4.33 | 1.9 / 4.3 | 0.30 | 0 |
| wd:Q108531545 | Wairarapa Moana Wetlands | New Zealand | State or regional park | 4.33 | 2.1 / 4.3 | 0.30 | 0 |
| wd:Q108907996 | Omo forest reserve | Nigeria | National park | 4.33 | 1.2 / 4.3 | 0.30 | 1 |
| wd:Q11291936 | Oshinkoshin Falls | Japan | Waterfall | 4.33 | 1.6 / 4.3 | 0.30 | 0 |
| wd:Q1218874 | Novohrad – Nograd Geopark | Hungary | State or regional park | 4.33 | 2.6 / 4.3 | 0.30 | 0 |
| wd:Q131155425 | Ramon Colors National Park | Israel | National park | 4.33 | 2.5 / 4.3 | 0.30 | 1 |
| wd:Q1313342 | Sierra Mazateca | Mexico | Nature reserve | 4.33 | 2.7 / 4.3 | 0.30 | 0 |
| wd:Q1517688 | Jotapata | Israel | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q16468662 | Panemunė Regional Park | Lithuania | State or regional park | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q1740891 | San Lorenzo Marine Archipelago National Park | Mexico | National park | 4.33 | 3.1 / 4.3 | 0.30 | 1 |
| wd:Q2045427 | Villingili | Maldives | City | 4.33 | 1.5 / 4.3 | 0.30 | 0 |
| wd:Q25389801 | National parc of Dakhla | Morocco | National park | 4.33 | 2.3 / 4.3 | 0.30 | 1 |
| wd:Q2731411 | Staro Nagoričane | North Macedonia | City | 4.33 | 1.6 / 4.3 | 0.30 | 0 |
| wd:Q2909861 | Nitzana | Israel | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q29167128 | Salaca River Valley Nature Park | Latvia | State or regional park | 4.33 | 2.1 / 4.3 | 0.30 | 0 |
| wd:Q3274500 | Cañón del Río Blanco National Park | Mexico | National park | 4.33 | 2.7 / 4.3 | 0.30 | 0 |
| wd:Q3276112 | Abashiri Quasi National Park | Japan | State or regional park | 4.33 | 2.0 / 4.3 | 0.30 | 0 |
| wd:Q328072 | Köpet Dag | Iran | Nature reserve | 4.33 | 1.6 / 4.3 | 0.30 | 1 |
| wd:Q3895654 | Parco naturale del Monte San Giorgio | Italy | State or regional park | 4.33 | 2.0 / 4.3 | 0.30 | 0 |
| wd:Q4086076 | Besh-Aral State Nature Reserve | Kyrgyzstan | Nature reserve | 4.33 | 3.0 / 4.3 | 0.30 | 0 |
| wd:Q4181072 | Zhongar-Alatau National Park | Kazakhstan | National park | 4.33 | 3.2 / 4.3 | 0.30 | 1 |
| wd:Q4214317 | Karatal-Japyryk State Nature Reserve | Kyrgyzstan | Nature reserve | 4.33 | 2.3 / 4.3 | 0.30 | 0 |
| wd:Q4313531 | Naryn Nature Reserve | Kyrgyzstan | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q431889 | Muroto | Japan | State or regional park | 4.33 | 2.6 / 4.3 | 0.30 | 0 |
| wd:Q4841344 | Bafing National Park | Mali | National park | 4.33 | 2.6 / 4.3 | 0.30 | 1 |
| wd:Q48744025 | Mount Apoi Geopark | Japan | State or regional park | 4.33 | 1.9 / 4.3 | 0.30 | 0 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.76 | 1.5 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.76 | 1.5 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.24 | 1.8 / 2.9 | 0.80 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.38 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.38 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.51 | 2.5 / 2.5 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.54 | 2.3 / 2.9 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.58 | 2.5 / 2.7 | 0.80 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.60 | 2.5 / 2.7 | 0.60 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.60 | 2.2 / 3.3 | 0.80 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.68 | 2.5 / 3.0 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 2.75 | 2.1 / 3.8 | 0.80 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 2.75 | 2.8 / 1.0 | 0.10 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 2.81 | 2.3 / 3.8 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 2.82 | 1.6 / 4.0 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 2.82 | 1.6 / 4.0 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 2.84 | 2.3 / 3.4 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 2.84 | 2.0 / 3.6 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 2.85 | 2.3 / 3.8 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.87 | 2.5 / 3.4 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 2.92 | 2.4 / 3.8 | 0.80 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 2.93 | 3.0 / 2.8 | 0.80 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 2.96 | 2.2 / 3.8 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 2.96 | 2.5 / 3.7 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 2.97 | 2.3 / 4.2 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 2.97 | 2.3 / 4.2 | 0.80 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.98 | 2.8 / 3.2 | 1.00 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 2.98 | 2.9 / 3.1 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.00 | 2.0 / 4.0 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.01 | 2.3 / 4.2 | 0.80 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.02 | 2.3 / 3.8 | 0.60 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.03 | 2.3 / 3.7 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.06 | 2.5 / 3.6 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.06 | 2.9 / 3.2 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.07 | 2.4 / 4.2 | 0.80 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.10 | 2.9 / 3.4 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.17 | 2.3 / 4.0 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.17 | 2.9 / 3.4 | 0.60 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.18 | 2.9 / 3.6 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.19 | 2.6 / 3.8 | 0.60 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.20 | 3.1 / 3.3 | 0.80 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.21 | 2.7 / 3.8 | 0.60 | 1 |
| wd:Q390945 | Agate Fossil Beds National Monument | United States | Landmark | 3.22 | 2.9 / 3.8 | 0.80 | 1 |
| wd:Q157134 | Makiivka | Ukraine | City | 3.22 | 3.4 / 2.9 | 0.80 | 1 |
| wd:Q157055 | Cherkasy | Ukraine | City | 3.22 | 2.6 / 4.2 | 0.80 | 1 |
| wd:Q5096201 | Chickasaw National Recreation Area | United States | Nature reserve | 3.23 | 2.7 / 4.2 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.24 | 2.5 / 4.0 | 0.60 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.25 | 2.9 / 3.8 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.25 | 2.8 / 3.8 | 0.60 | 1 |
| wd:Q2241121 | Château de Fénelon | France | Landmark | 3.25 | 3.4 / 3.0 | 0.80 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.53 | 7.1 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.94 | 7.9 / 1.0 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.71 | 2.2 / 8.7 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.22 | 1.9 / 8.2 | 0.50 | 1 |
| wd:Q26087 | Tromsø | Norway | City | 7.22 | 3.4 / 9.5 | 0.80 | 0 |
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
| wd:Q2527695 | Vipava | Slovenia | City | 5.52 | 2.1 / 7.6 | 0.80 | 1 |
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
| wd:Q8011223 | Tolmin | Slovenia | City | 5.62 | 2.3 / 7.6 | 0.80 | 1 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.43 | 1.2 / 6.4 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.43 | 1.2 / 6.4 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.12 | 3.8 / 9.1 | 0.80 | 1 |
| wd:Q3867341 | Fortified city of Bergamo | Italy | Historic site | 7.78 | 2.5 / 7.8 | 0.50 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.62 | 1.0 / 6.2 | 0.60 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.2 / 3.0 | 0.80 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.04 | 2.8 / 8.0 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 7.10 | 1.9 / 7.1 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.24 | 2.0 / 7.2 | 0.80 | 0 |
| wd:Q2946555 | Wassu Stone Circles | The Gambia | Historic site | 7.71 | 2.5 / 7.7 | 0.50 | 1 |
| wd:Q12907852 | Fortifications of Kotor | Montenegro | Historic site | 6.76 | 3.5 / 8.7 | 0.80 | 1 |
| wd:Q203476 | Srivijayapuram | India | City | 5.39 | 2.2 / 7.3 | 0.80 | 1 |

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 6.08 | 6.1 / 1.0 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.42 | 3.4 / 1.0 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.31 | 3.3 / 1.0 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.29 | 3.3 / 1.0 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.19 | 3.2 / 1.0 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.17 | 3.2 / 1.0 | 0.10 | 1 |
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
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 2.75 | 2.8 / 1.0 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.87 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.76 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.75 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.69 | 9.6 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.66 | 9.3 / 10.0 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.65 | 9.4 / 9.9 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.65 | 9.3 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.64 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.59 | 9.6 / 9.6 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.59 | 9.4 / 9.8 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.58 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.48 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.47 | 8.9 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.43 | 9.2 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.42 | 9.1 / 9.8 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.40 | 9.3 / 9.5 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.35 | 9.1 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.33 | 9.1 / 9.6 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.29 | 9.2 / 9.4 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.25 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.24 | 9.0 / 9.4 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.21 | 9.1 / 9.3 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.14 | 9.0 / 9.3 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.10 | 8.7 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 9.07 | 8.8 / 9.3 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 9.06 | 8.7 / 9.4 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 9.04 | 8.7 / 9.4 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 9.03 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 9.03 | 8.7 / 9.3 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 9.02 | 8.8 / 9.2 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q108907996 | Omo forest reserve | Nigeria | National park | 4.33 | 1.2 / 4.3 | 0.30 | 1 |
| wd:Q131155425 | Ramon Colors National Park | Israel | National park | 4.33 | 2.5 / 4.3 | 0.30 | 1 |
| wd:Q1517688 | Jotapata | Israel | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q1740891 | San Lorenzo Marine Archipelago National Park | Mexico | National park | 4.33 | 3.1 / 4.3 | 0.30 | 1 |
| wd:Q25389801 | National parc of Dakhla | Morocco | National park | 4.33 | 2.3 / 4.3 | 0.30 | 1 |
| wd:Q2909861 | Nitzana | Israel | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q328072 | Köpet Dag | Iran | Nature reserve | 4.33 | 1.6 / 4.3 | 0.30 | 1 |
| wd:Q4181072 | Zhongar-Alatau National Park | Kazakhstan | National park | 4.33 | 3.2 / 4.3 | 0.30 | 1 |
| wd:Q4313531 | Naryn Nature Reserve | Kyrgyzstan | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q4841344 | Bafing National Park | Mali | National park | 4.33 | 2.6 / 4.3 | 0.30 | 1 |
| wd:Q5954394 | Nayband National Marine Park | Iran | National park | 4.33 | 1.6 / 4.3 | 0.30 | 1 |
| wd:Q64686794 | Penascosa | Portugal | Historic site | 4.33 | 2.0 / 4.3 | 0.30 | 1 |
| wd:Q65040357 | Nosy Ve-Androka National Park | Madagascar | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q678046 | Montecristo Trifinio National Park | Honduras | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q6904514 | Montaña Santa Bárbara National Park | Honduras | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q7148751 | Patuca National Park | Honduras | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q7230907 | Port Royal National Park | Honduras | National park | 4.33 | 2.4 / 4.3 | 0.30 | 1 |
| wd:Q7603440 | Besh-Tash State Nature Park | Kyrgyzstan | National park | 4.33 | 3.1 / 4.3 | 0.30 | 1 |
| wd:Q7683409 | Tanjung Datu National Park | Malaysia | National park | 4.33 | 2.9 / 4.3 | 0.30 | 1 |
| wd:Q89626391 | Tarvagatai Nuruu National Park | Mongolia | National park | 4.33 | 3.2 / 4.3 | 0.30 | 1 |
| wd:Q91289948 | Khan-Khokhi Khyargas Mountain National Park | Mongolia | National park | 4.33 | 2.8 / 4.3 | 0.30 | 1 |
| wd:Q95000721 | Ikh Bogd Uul National Park | Mongolia | National park | 4.33 | 3.2 / 4.3 | 0.30 | 1 |
| wd:Q95936402 | Munkhkhairkhan National Park | Mongolia | National park | 4.33 | 3.2 / 4.3 | 0.30 | 1 |
| wd:Q1018 | Nova Gorica | Slovenia | City | 4.33 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q1021 | Kranj | Slovenia | City | 4.33 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q14945 | Merseburg | Germany | City | 4.33 | 2.5 / 6.2 | 0.60 | 1 |
| wd:Q17626186 | El Impenetrable National Park | Argentina | National park | 4.33 | 2.9 / 5.8 | 0.60 | 1 |
| wd:Q1160343 | Calgary International Airport | Canada | Airport | 4.33 | 3.8 / 4.9 | 1.00 | 1 |
| wd:Q221914 | Moçâmedes | Angola | City | 4.33 | 2.8 / 5.8 | 0.60 | 1 |
| wd:Q311717 | Al Khor | Qatar | City | 4.32 | 2.4 / 6.2 | 0.60 | 1 |

## Preset `diag-rg-rc-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "diagnostic": true, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "diagnostic: same as balanced-7500 but only rg and rc (rgc, rcc weight 0), to test whether category-relative ratings inflate shares", "ratingWeights": {"rc": 0.5, "rcc": 0.0, "rg": 0.5, "rgc": 0.0}, "selection": {"minPerCategory": 0, "minPerCountry": 0, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.11
- Featured total: **8011** (by score 7505, added by minimum guarantees 0, forced in by overrides 517, forced out 11)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 7500, real count by score 7505 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.14 | 37 | 7400 | yes |
| 5.13 | 1 | 7401 | yes |
| 5.12 | 1 | 7402 | yes |
| 5.11 | 103 | 7505 | yes |
| 5.1 | 4 | 7509 | no |
| 5.09 | 33 | 7542 | no |
| 5.08 | 3 | 7545 | no |


- Information only: UNESCO places 1205, left out by this preset 206; named-art places 213, left out by score alone (before overrides) 134, left out finally 0
- Overlap with old feat (information only): old 9709; both 5366; only new 2645; only old 4343

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 754 / 4957 | 15% |
| Canada | 241 / 1708 | 14% |
| Australia | 189 / 1168 | 16% |
| People's Republic of China | 210 / 630 | 33% |
| Italy | 261 / 565 | 46% |
| France | 316 / 550 | 57% |
| Brazil | 146 / 491 | 30% |
| India | 220 / 491 | 45% |
| Spain | 230 / 462 | 50% |
| Russia | 187 / 454 | 41% |
| United Kingdom | 275 / 438 | 63% |
| Germany | 226 / 419 | 54% |
| Japan | 168 / 399 | 42% |
| Turkey | 135 / 300 | 45% |
| Thailand | 74 / 265 | 28% |
| Slovenia | 45 / 250 | 18% |
| Ukraine | 95 / 222 | 43% |
| Mexico | 126 / 216 | 58% |
| Greece | 118 / 195 | 61% |
| Indonesia | 61 / 191 | 32% |
| Philippines | 50 / 191 | 26% |
| Switzerland | 74 / 176 | 42% |
| Norway | 85 / 174 | 49% |
| Iran | 70 / 158 | 44% |
| Poland | 71 / 157 | 45% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 241 / 1708 | 14% |
| United States | 754 / 4957 | 15% |
| Australia | 189 / 1168 | 16% |
| Liberia | 4 / 23 | 17% |
| Slovenia | 45 / 250 | 18% |
| Moldova | 9 / 48 | 19% |
| Algeria | 16 / 84 | 19% |
| North Macedonia | 20 / 104 | 19% |
| Central African Republic | 6 / 28 | 21% |
| Chad | 8 / 36 | 22% |
| Angola | 9 / 40 | 22% |
| Democratic Republic of the Congo | 22 / 94 | 23% |
| Maldives | 6 / 25 | 24% |
| Lithuania | 28 / 114 | 25% |
| South Sudan | 5 / 20 | 25% |
| Latvia | 26 / 101 | 26% |
| Philippines | 50 / 191 | 26% |
| Azerbaijan | 30 / 112 | 27% |
| Thailand | 74 / 265 | 28% |
| Libya | 10 / 35 | 29% |
| Papua New Guinea | 8 / 28 | 29% |
| Sweden | 46 / 156 | 29% |
| Brazil | 146 / 491 | 30% |
| Afghanistan | 14 / 47 | 30% |
| Republic of the Congo | 6 / 20 | 30% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 442 / 5994 | 7% |
| City | 1168 / 4764 | 25% |
| National park | 1323 / 3333 | 40% |
| Landmark | 1058 / 1396 | 76% |
| Nature reserve | 309 / 1187 | 26% |
| Museum | 552 / 1038 | 53% |
| Historic site | 816 / 983 | 83% |
| Lake | 253 / 549 | 46% |
| Sacred place | 424 / 469 | 90% |
| Waterfall | 196 / 423 | 46% |
| Beach | 168 / 332 | 51% |
| Ski resort | 165 / 285 | 58% |
| Mountain | 226 / 273 | 83% |
| Airport | 43 / 243 | 18% |
| Zoo or garden | 139 / 243 | 57% |
| Castle | 223 / 238 | 94% |
| Capital | 202 / 206 | 98% |
| Cave | 107 / 178 | 60% |
| Marine protected area | 53 / 176 | 30% |
| Entertainment park | 104 / 158 | 66% |
| Dive site | 16 / 108 | 15% |
| Lighthouse | 24 / 58 | 41% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5837 / 11814 | 49% |
| regional | 442 / 5994 | 7% |
| national | 1305 / 3306 | 39% |
| protected | 427 / 1520 | 28% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 7.18 | 6.0 / 8.3 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 6.99 | 7.3 / 6.8 | 0.80 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.59 | 3.9 / 8.2 | 0.80 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.43 | 5.2 / 7.6 | 1.00 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.02 | 5.2 / 6.8 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 5.91 | 5.0 / 6.8 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 5.80 | 4.8 / 6.8 | 1.00 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.68 | 3.4 / 7.0 | 0.80 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.59 | 4.1 / 7.1 | 1.00 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.57 | 3.9 / 7.3 | 1.00 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.51 | 3.0 / 7.0 | 0.80 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.45 | 5.5 / 0.9 | 0.10 | 0 |
| wd:Q3364092 | Ricketts Glen State Park | United States | State or regional park | 5.10 | 3.5 / 6.1 | 0.80 | 1 |
| wd:Q2900289 | Radal Siete Tazas National Park | Chile | National park | 5.10 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q3636023 | Vijayapura | India | City | 5.10 | 3.2 / 6.2 | 0.80 | 0 |
| wd:Q927933 | Tarapoto | Peru | City | 5.10 | 3.6 / 6.0 | 0.80 | 1 |
| wd:Q1496499 | Gawler Ranges National Park | Australia | National park | 5.09 | 4.8 / 5.4 | 0.60 | 1 |
| wd:Q11585 | Tulcea | Romania | City | 5.09 | 3.4 / 6.8 | 1.00 | 1 |
| wd:Q223914 | Lobito | Angola | City | 5.09 | 3.7 / 6.5 | 0.60 | 1 |
| wd:Q3344648 | Setúbal | Portugal | City | 5.09 | 3.4 / 6.8 | 1.00 | 0 |
| wd:Q168376 | Vitória | Brazil | City | 5.09 | 3.2 / 7.0 | 1.00 | 1 |
| wd:Q1970525 | Lastovo Islands Nature Park | Croatia | State or regional park | 5.09 | 3.6 / 6.5 | 0.60 | 0 |
| wd:Q242066 | Toronto Pearson International Airport | Canada | Airport | 5.09 | 4.5 / 5.6 | 1.00 | 1 |
| wd:Q26430 | Tilburg | Kingdom of the Netherlands | City | 5.09 | 5.5 / 4.6 | 1.00 | 1 |
| wd:Q2814 | Halle (Saale) | Germany | City | 5.09 | 5.5 / 4.7 | 1.00 | 1 |
| wd:Q559340 | Livingstone Falls | Republic of the Congo | Waterfall | 5.09 | 4.5 / 5.6 | 0.60 | 0 |
| wd:Q968463 | Cahal Pech | Belize | Historic site | 5.09 | 4.1 / 6.1 | 1.00 | 0 |
| wd:Q122184 | Lake Nipigon | Canada | Lake | 5.09 | 3.6 / 6.0 | 0.80 | 0 |
| wd:Q1995542 | Marc Chagall Museum | Belarus | Museum | 5.09 | 2.5 / 6.6 | 0.80 | 0 |
| wd:Q25563103 | Warangal | India | City | 5.09 | 3.4 / 6.1 | 0.80 | 0 |
| wd:Q646398 | Kongur Tagh | People's Republic of China | Mountain | 5.09 | 3.0 / 6.4 | 0.80 | 0 |
| wd:Q978443 | Tell Brak | Syria | Landmark | 5.09 | 2.7 / 6.5 | 0.80 | 1 |
| wd:Q10298267 | Campos do Jordão State Park | Brazil | State or regional park | 5.09 | 3.2 / 6.2 | 0.80 | 0 |
| wd:Q1034237 | Cape Hillsborough National Park | Australia | National park | 5.09 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q1076004 | Mausoleum of Ruhollah Khomeini | Iran | Landmark | 5.09 | 4.3 / 6.4 | 0.80 | 0 |
| wd:Q1113311 | Peshawar | Pakistan | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q134494 | Győr | Hungary | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q185453 | Multan | Pakistan | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q211563 | Beira | Mozambique | City | 5.09 | 4.3 / 6.4 | 0.80 | 0 |
| wd:Q214178 | Nablus | Palestine | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q228811 | Lankaran | Azerbaijan | City | 5.09 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q391146 | Laja Falls | Chile | Waterfall | 5.09 | 3.2 / 6.2 | 0.80 | 0 |
| wd:Q4271763 | Gamla nature reserve | Israel | Nature reserve | 5.09 | 4.3 / 6.4 | 0.80 | 0 |
| wd:Q498895 | Kolašin | Montenegro | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q526440 | Great Bitter Lake | Egypt | Lake | 5.09 | 3.2 / 6.2 | 0.80 | 0 |
| wd:Q926100 | Brokopondo Reservoir | Suriname | Lake | 5.09 | 4.3 / 6.4 | 0.80 | 0 |
| wd:Q178531 | Vidin | Bulgaria | City | 5.08 | 3.1 / 6.3 | 0.80 | 1 |
| wd:Q2717874 | Siega Verde | Spain | Historic site | 5.08 | 3.5 / 6.0 | 0.80 | 1 |
| wd:Q5191339 | Crystal River National Wildlife Refuge | United States | Nature reserve | 5.08 | 2.4 / 6.7 | 0.80 | 0 |
| wd:Q302975 | Palmanova Fortress | Italy | Historic site | 5.07 | 3.0 / 6.3 | 0.80 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.68 | 1.4 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.68 | 1.4 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.28 | 1.8 / 3.0 | 0.80 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.39 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.39 | 1.6 / 3.2 | 0.60 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 2.39 | 2.0 / 2.7 | 1.00 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.53 | 2.3 / 3.0 | 0.80 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.53 | 2.5 / 2.6 | 0.80 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.56 | 2.0 / 3.4 | 0.80 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 2.59 | 1.8 / 3.4 | 0.60 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.62 | 2.5 / 2.8 | 0.80 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 2.64 | 2.2 / 3.1 | 0.60 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.64 | 2.5 / 2.8 | 0.60 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.72 | 2.5 / 3.1 | 0.80 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 2.73 | 2.0 / 3.4 | 0.60 | 1 |
| wd:Q37066 | Bismarck | United States | City | 2.73 | 2.0 / 3.9 | 0.80 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 2.80 | 2.3 / 3.3 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 2.82 | 2.7 / 2.9 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 2.84 | 2.5 / 3.2 | 0.60 | 1 |
| wd:Q12375138 | Skien | Norway | City | 2.84 | 1.6 / 4.1 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 2.84 | 1.6 / 4.1 | 0.60 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 2.87 | 2.3 / 3.9 | 0.80 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 2.87 | 2.3 / 3.9 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 2.93 | 2.5 / 3.6 | 0.80 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 2.94 | 3.0 / 2.9 | 0.80 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 2.95 | 2.0 / 3.9 | 0.60 | 1 |
| wd:Q6391713 | Kent Falls State Park | United States | State or regional park | 3.00 | 3.0 / 3.0 | 0.60 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.01 | 2.5 / 3.9 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.02 | 2.3 / 3.8 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.03 | 2.5 / 3.9 | 0.80 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.04 | 3.0 / 3.2 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.04 | 2.3 / 4.3 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.04 | 2.3 / 4.3 | 0.80 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.04 | 2.3 / 4.3 | 0.80 | 1 |
| wd:Q6477619 | Lake Sakakawea State Park | United States | State or regional park | 3.05 | 1.2 / 3.0 | 0.30 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.07 | 2.0 / 4.1 | 0.60 | 1 |
| wd:Q676576 | Ronald Reagan Washington National Airport | United States | Airport | 3.07 | 2.5 / 3.6 | 1.00 | 1 |
| wd:Q862271 | Vuntut National Park | Canada | National park | 3.09 | 2.7 / 3.5 | 0.60 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.11 | 2.3 / 4.0 | 0.60 | 1 |
| wd:Q127315453 | Pituamkek National Park Reserve | Canada | National park | 3.14 | 2.3 / 3.1 | 0.30 | 1 |
| wd:Q390945 | Agate Fossil Beds National Monument | United States | Landmark | 3.15 | 2.7 / 3.9 | 0.80 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.18 | 3.0 / 3.5 | 0.80 | 1 |
| wd:Q5096201 | Chickasaw National Recreation Area | United States | Nature reserve | 3.18 | 2.5 / 4.3 | 0.80 | 1 |
| wd:Q3506816 | Jericho Beach | Canada | Beach | 3.18 | 2.3 / 3.7 | 0.80 | 1 |
| wd:Q157055 | Cherkasy | Ukraine | City | 3.18 | 2.5 / 4.3 | 0.80 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.18 | 2.5 / 4.3 | 0.80 | 1 |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q512128 | Philadelphia International Airport | United States | Airport | 3.18 | 2.7 / 3.6 | 1.00 | 1 |
| wd:Q29478675 | Sleeping Giant State Park | United States | State or regional park | 3.18 | 2.7 / 3.6 | 0.60 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.64 | 2.3 / 8.6 | 0.50 | 1 |
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.07 | 6.1 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.05 | 7.0 / 0.9 | 0.50 | 0 |
| wd:Q26087 | Tromsø | Norway | City | 7.33 | 3.6 / 9.5 | 0.80 | 0 |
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
| wd:Q2527695 | Vipava | Slovenia | City | 5.28 | 2.0 / 7.2 | 0.80 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.30 | 2.7 / 7.9 | 1.00 | 1 |
| wd:Q155159 | SMS Cöln | United Kingdom | Dive site | 4.50 | 2.0 / 7.0 | 1.00 | 0 |
| wd:Q5566124 | Glacier Bay Wilderness | United States | Nature reserve | 5.91 | 2.7 / 7.8 | 0.80 | 0 |
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.64 | 1.6 / 6.6 | 0.50 | 1 |
| wd:Q12907852 | Fortifications of Kotor | Montenegro | Historic site | 6.70 | 3.5 / 8.6 | 0.80 | 1 |
| wd:Q2946555 | Wassu Stone Circles | The Gambia | Historic site | 7.50 | 2.5 / 7.5 | 0.50 | 1 |
| wd:Q1361777 | Nordaust-Svalbard Nature Reserve | Norway | Nature reserve | 5.85 | 2.7 / 7.7 | 0.80 | 0 |
| wd:Q498153 | Edinburgh of the Seven Seas | Saint Helena, Ascension and Tristan da Cunha | City | 4.55 | 2.0 / 7.0 | 1.00 | 1 |
| wd:Q5940996 | Urmia Lake National Park | Iran | National park | 5.85 | 2.7 / 7.7 | 0.80 | 1 |
| wd:Q65561204 | Amazonia Theaters | Brazil | Landmark | 7.73 | 2.7 / 7.7 | 0.30 | 1 |
| wd:Q66030932 | Persian Caravanserai | Iran | Landmark | 7.27 | 2.3 / 7.3 | 0.50 | 1 |
| wd:Q698414 | SMS Kaiser | United Kingdom | Dive site | 4.09 | 1.6 / 6.6 | 1.00 | 0 |
| wd:Q3079045 | Forêt domaniale de Verdun | France | Nature reserve | 4.69 | 1.6 / 6.5 | 0.80 | 0 |
| wd:Q191687 | Heliopolis | Egypt | Historic site | 5.57 | 2.5 / 7.4 | 0.80 | 1 |
| wd:Q6377696 | Katmai Wilderness | United States | Nature reserve | 5.77 | 2.7 / 7.6 | 0.80 | 0 |
| wd:Q6106351 | Reserva natural integral del Pijaral | Spain | State or regional park | 5.77 | 0.9 / 5.8 | 0.30 | 0 |
| wd:Q28153633 | Mission Dolores State Historic Site | United States | State or regional park | 5.95 | 1.1 / 6.0 | 0.50 | 0 |
| wd:Q3867341 | Fortified city of Bergamo | Italy | Historic site | 7.27 | 2.5 / 7.3 | 0.50 | 1 |
| wd:Q2603814 | World Heritage Rock Art Centre - Alta Museum | Norway | Museum | 6.39 | 3.4 / 8.2 | 0.80 | 0 |
| wd:Q728230 | Geilo | Norway | Ski resort | 6.39 | 3.4 / 8.2 | 0.80 | 0 |
| wd:Q1072760 | Zaō Quasi-National Park | Japan | State or regional park | 7.27 | 2.5 / 7.3 | 0.50 | 0 |
| wd:Q154002 | Melekeok | Palau | City | 3.98 | 1.6 / 6.4 | 0.60 | 0 |
| wd:Q179431 | Road Town | United Kingdom | City | 4.66 | 2.3 / 7.0 | 1.00 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.30 | 0.9 / 5.7 | 0.60 | 0 |
| wd:Q2642108 | Bonaire National Marine Park | Kingdom of the Netherlands | National park | 7.30 | 4.3 / 9.1 | 0.80 | 1 |

Needs review: 4044 places (examples below, highest rated first)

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
| wd:Q139559732 | Cabo Cabrón National Park | Dominican Republic | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1439531 | Schlei Nature Park | Germany | State or regional park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q1588750 | Furna Feia National Park | Brazil | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q16668926 | Sacromonte National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q17265421 | Campos Amazônicos National Park | Brazil | National park | 2.73 | 2.7 / 0.9 | 0.10 | 1 |
| wd:Q1764926 | Fuentes Brotantes de Tlalpan National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |
| wd:Q1842923 | Los Mármoles National Park | Mexico | National park | 2.73 | 2.7 / 0.9 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.84 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.70 | 9.7 / 9.7 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.59 | 9.3 / 9.9 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.55 | 9.1 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.52 | 9.3 / 9.7 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.52 | 9.5 / 9.5 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.43 | 9.1 / 9.8 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.43 | 9.2 / 9.6 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.32 | 9.2 / 9.4 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.32 | 9.1 / 9.5 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.32 | 8.6 / 10.0 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.30 | 9.1 / 9.5 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.27 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.25 | 8.9 / 9.6 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.20 | 9.1 / 9.3 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.14 | 8.9 / 9.4 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.09 | 8.8 / 9.4 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.05 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.00 | 8.8 / 9.2 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 8.98 | 8.4 / 9.5 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 8.98 | 8.4 / 9.5 | 1.00 | 0 |
| wd:Q1932730 | Sossusvlei | Namibia | Landmark | 8.86 | 8.6 / 9.1 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.86 | 8.4 / 9.3 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.86 | 8.6 / 9.1 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.84 | 8.5 / 9.2 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.84 | 8.6 / 9.0 | 1.00 | 0 |
| wd:Q1655349 | Oia | Greece | Historic site | 8.80 | 8.2 / 9.4 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q3364092 | Ricketts Glen State Park | United States | State or regional park | 5.10 | 3.5 / 6.1 | 0.80 | 1 |
| wd:Q2900289 | Radal Siete Tazas National Park | Chile | National park | 5.10 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q927933 | Tarapoto | Peru | City | 5.10 | 3.6 / 6.0 | 0.80 | 1 |
| wd:Q1496499 | Gawler Ranges National Park | Australia | National park | 5.09 | 4.8 / 5.4 | 0.60 | 1 |
| wd:Q11585 | Tulcea | Romania | City | 5.09 | 3.4 / 6.8 | 1.00 | 1 |
| wd:Q223914 | Lobito | Angola | City | 5.09 | 3.7 / 6.5 | 0.60 | 1 |
| wd:Q168376 | Vitória | Brazil | City | 5.09 | 3.2 / 7.0 | 1.00 | 1 |
| wd:Q242066 | Toronto Pearson International Airport | Canada | Airport | 5.09 | 4.5 / 5.6 | 1.00 | 1 |
| wd:Q26430 | Tilburg | Kingdom of the Netherlands | City | 5.09 | 5.5 / 4.6 | 1.00 | 1 |
| wd:Q2814 | Halle (Saale) | Germany | City | 5.09 | 5.5 / 4.7 | 1.00 | 1 |
| wd:Q978443 | Tell Brak | Syria | Landmark | 5.09 | 2.7 / 6.5 | 0.80 | 1 |
| wd:Q1034237 | Cape Hillsborough National Park | Australia | National park | 5.09 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q1113311 | Peshawar | Pakistan | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q134494 | Győr | Hungary | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q185453 | Multan | Pakistan | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q214178 | Nablus | Palestine | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q228811 | Lankaran | Azerbaijan | City | 5.09 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q498895 | Kolašin | Montenegro | City | 5.09 | 4.3 / 6.4 | 0.80 | 1 |
| wd:Q178531 | Vidin | Bulgaria | City | 5.08 | 3.1 / 6.3 | 0.80 | 1 |
| wd:Q2717874 | Siega Verde | Spain | Historic site | 5.08 | 3.5 / 6.0 | 0.80 | 1 |
| wd:Q302975 | Palmanova Fortress | Italy | Historic site | 5.07 | 3.0 / 6.3 | 0.80 | 1 |
| wd:Q2944459 | National Park of Upper Niger | Guinea | National park | 5.07 | 4.2 / 5.9 | 0.60 | 1 |
| wd:Q6063008 | Los Quetzales National Park | Costa Rica | National park | 5.07 | 3.6 / 6.5 | 0.60 | 1 |
| wd:Q912579 | Korab | Albania | Mountain | 5.07 | 3.6 / 6.5 | 1.00 | 1 |
| wd:Q170513 | Taganrog | Russia | City | 5.07 | 5.5 / 4.6 | 1.00 | 1 |
| wd:Q20808678 | Kazungula Bridge | Botswana | Landmark | 5.07 | 3.4 / 6.7 | 1.00 | 1 |
| wd:Q3077592 | Bojnice Zoo | Slovakia | Zoo or garden | 5.07 | 3.4 / 6.7 | 1.00 | 1 |
| wd:Q7581438 | Spruce Woods Provincial Park | Canada | State or regional park | 5.07 | 4.8 / 5.4 | 0.60 | 1 |
| wd:Q1339472 | RMS Empress of Ireland | Canada | Dive site | 5.06 | 3.2 / 6.2 | 0.80 | 1 |
| wd:Q1375645 | Koh Kong | Cambodia | City | 5.06 | 2.7 / 6.5 | 0.80 | 1 |

## Preset `superseded-quota-7500`

Config: `{"applyOverrides": true, "calibration": {"minCategoryN": 30, "mode": "none"}, "confWeights": {"1": 0.2, "2": 0.6, "3": 1.0}, "fWeight": 0.1, "needsReview": {"enabled": true}, "note": "SUPERSEDED: earlier variant with hard quotas (2 per country, 5 per category); kept only for comparison", "ratingWeights": {"rc": 0.25, "rcc": 0.15, "rg": 0.35, "rgc": 0.25}, "selection": {"minPerCategory": 5, "minPerCountry": 2, "targetCount": 7500, "threshold": null}, "sentinel": {"mode": "exclude", "models": ["gpt-6.2"], "rg": 1.0, "rgc": 1.5}, "superseded": true, "unknown": {"maxConf": 1, "zeroWeightIfOtherKnows": true}}`

- Threshold on ai_rating: 5.43
- Featured total: **8015** (by score 7499, added by minimum guarantees 6, forced in by overrides 521, forced out 11)
- Decided by one model only (the other model does not know the place, so it has weight 0 and no penalty): 7155
- Needs review (no model knows the place; never featured by score): 4044
- Target 7500, real count by score 7499 (tie groups are taken whole). Tie groups at the cut-off (score rounded to 2 decimals; included = in the set):

| score | group size | cumulative count | included |
|---|---|---|---|
| 5.46 | 19 | 7424 | yes |
| 5.45 | 28 | 7452 | yes |
| 5.44 | 23 | 7475 | yes |
| 5.43 | 24 | 7499 | yes |
| 5.42 | 21 | 7520 | no |
| 5.41 | 23 | 7543 | no |
| 5.4 | 32 | 7575 | no |


- Information only: UNESCO places 1205, left out by this preset 213; named-art places 213, left out by score alone (before overrides) 137, left out finally 0
- Overlap with old feat (information only): old 9709; both 5325; only new 2690; only old 4384

### Featured per country: 25 largest countries by total places

| country | featured / total | share |
|---|---|---|
| United States | 778 / 4957 | 16% |
| Canada | 258 / 1708 | 15% |
| Australia | 195 / 1168 | 17% |
| People's Republic of China | 223 / 630 | 35% |
| Italy | 264 / 565 | 47% |
| France | 330 / 550 | 60% |
| Brazil | 150 / 491 | 31% |
| India | 216 / 491 | 44% |
| Spain | 231 / 462 | 50% |
| Russia | 187 / 454 | 41% |
| United Kingdom | 269 / 438 | 61% |
| Germany | 228 / 419 | 54% |
| Japan | 165 / 399 | 41% |
| Turkey | 125 / 300 | 42% |
| Thailand | 74 / 265 | 28% |
| Slovenia | 45 / 250 | 18% |
| Ukraine | 99 / 222 | 45% |
| Mexico | 125 / 216 | 58% |
| Greece | 117 / 195 | 60% |
| Indonesia | 61 / 191 | 32% |
| Philippines | 50 / 191 | 26% |
| Switzerland | 75 / 176 | 43% |
| Norway | 86 / 174 | 49% |
| Iran | 69 / 158 | 44% |
| Poland | 70 / 157 | 45% |

### Featured per country: bottom 25 by share (countries with at least 20 places)

| country | featured / total | share |
|---|---|---|
| Canada | 258 / 1708 | 15% |
| United States | 778 / 4957 | 16% |
| Algeria | 14 / 84 | 17% |
| Australia | 195 / 1168 | 17% |
| Liberia | 4 / 23 | 17% |
| Slovenia | 45 / 250 | 18% |
| North Macedonia | 19 / 104 | 18% |
| Moldova | 9 / 48 | 19% |
| Central African Republic | 6 / 28 | 21% |
| Chad | 8 / 36 | 22% |
| Angola | 9 / 40 | 22% |
| Democratic Republic of the Congo | 22 / 94 | 23% |
| Lithuania | 27 / 114 | 24% |
| Maldives | 6 / 25 | 24% |
| Latvia | 25 / 101 | 25% |
| South Sudan | 5 / 20 | 25% |
| Libya | 9 / 35 | 26% |
| Azerbaijan | 29 / 112 | 26% |
| Philippines | 50 / 191 | 26% |
| Afghanistan | 13 / 47 | 28% |
| Thailand | 74 / 265 | 28% |
| Sweden | 44 / 156 | 28% |
| Papua New Guinea | 8 / 28 | 29% |
| Haiti | 6 / 20 | 30% |
| Brazil | 150 / 491 | 31% |

Country with zero featured (check manually, nothing is raised automatically): 0

### Featured per category

| category | featured / total | share |
|---|---|---|
| State or regional park | 478 / 5994 | 8% |
| City | 1104 / 4764 | 23% |
| National park | 1308 / 3333 | 39% |
| Landmark | 1043 / 1396 | 75% |
| Nature reserve | 316 / 1187 | 27% |
| Museum | 560 / 1038 | 54% |
| Historic site | 807 / 983 | 82% |
| Lake | 255 / 549 | 46% |
| Sacred place | 425 / 469 | 91% |
| Waterfall | 204 / 423 | 48% |
| Beach | 173 / 332 | 52% |
| Ski resort | 169 / 285 | 59% |
| Mountain | 228 / 273 | 84% |
| Airport | 62 / 243 | 26% |
| Zoo or garden | 143 / 243 | 59% |
| Castle | 222 / 238 | 93% |
| Capital | 202 / 206 | 98% |
| Cave | 109 / 178 | 61% |
| Marine protected area | 56 / 176 | 32% |
| Entertainment park | 109 / 158 | 69% |
| Dive site | 18 / 108 | 17% |
| Lighthouse | 24 / 58 | 41% |

Category with zero featured (check manually, nothing is raised automatically): 0

### Featured per kind

| kind | featured / total | share |
|---|---|---|
| landmark | 5814 / 11814 | 49% |
| regional | 478 / 5994 | 8% |
| national | 1290 / 3306 | 39% |
| protected | 433 / 1520 | 28% |

Kind with zero featured (check manually, nothing is raised automatically): 0

### 50 highest-rated excluded places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q216402 | Winged Victory of Samothrace | France | Landmark | 7.36 | 6.2 / 8.5 | 1.00 | 0 |
| wd:Q131626 | Smithsonian Institution | United States | Museum | 7.22 | 7.6 / 7.0 | 0.80 | 0 |
| wd:Q1142729 | Bulgarian Coastline of the Black Sea | Bulgaria | Beach | 6.80 | 4.1 / 8.4 | 0.80 | 0 |
| wd:Q131397 | Venus of Willendorf | Austria | Landmark | 6.72 | 5.6 / 7.8 | 1.00 | 0 |
| wd:Q619135 | Apollo Belvedere | Vatican City | Landmark | 6.32 | 5.6 / 7.0 | 1.00 | 0 |
| wd:Q145093 | Apostolic Palace | Vatican City | Landmark | 6.08 | 5.2 / 7.0 | 1.00 | 0 |
| wd:Q667124 | Augustus of Prima Porta | Vatican City | Landmark | 6.06 | 5.1 / 7.0 | 1.00 | 0 |
| wd:Q1570082 | Pyramid of Userkaf | Egypt | Landmark | 5.92 | 3.6 / 7.3 | 0.80 | 0 |
| wd:Q188624 | Pyeongchang County | South Korea | Ski resort | 5.83 | 3.3 / 7.3 | 0.80 | 0 |
| wd:Q1348082 | KV5 | Egypt | Landmark | 5.77 | 4.1 / 7.5 | 1.00 | 0 |
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q567833 | Madonna of Bruges | Belgium | Landmark | 5.64 | 3.9 / 7.4 | 1.00 | 0 |
| wd:Q769416 | Australian Museum | Australia | Museum | 5.42 | 4.0 / 6.9 | 1.00 | 0 |
| wd:Q11585 | Tulcea | Romania | City | 5.42 | 3.8 / 7.0 | 1.00 | 1 |
| wd:Q83065 | Leicester | United Kingdom | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q356665 | La Mongie | France | Ski resort | 5.42 | 3.2 / 6.8 | 0.80 | 0 |
| wd:Q249995 | Chiayi City | Taiwan | City | 5.42 | 4.3 / 6.5 | 1.00 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.42 | 2.9 / 8.0 | 1.00 | 1 |
| wd:Q15674 | Kagoshima | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1685981 | Jeanette Kawas National Park | Honduras | National park | 5.42 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q199889 | Kumamoto | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q2904503 | Birka and Hovgården | Sweden | Historic site | 5.42 | 5.3 / 5.6 | 1.00 | 1 |
| wd:Q37389 | High Force | United Kingdom | Waterfall | 5.42 | 4.1 / 6.7 | 1.00 | 0 |
| wd:Q46747 | Sendai | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1456525 | Timpanogos Cave National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1476014 | Lava Beds National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1936970 | Natural Bridges National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q264753 | Petroglyph National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q690242 | Museum of Contemporary Art Australia | Australia | Museum | 5.42 | 4.0 / 6.9 | 1.00 | 0 |
| wd:Q1429234 | Křivoklátsko Protected Landscape Area | Czech Republic | Nature reserve | 5.42 | 4.1 / 6.7 | 0.60 | 0 |
| wd:Q178725 | Niterói | Brazil | City | 5.42 | 4.1 / 6.2 | 0.80 | 1 |
| wd:Q913060 | Gubałówka | Poland | Mountain | 5.42 | 4.3 / 6.5 | 1.00 | 0 |
| wd:Q26906 | Ciudad Bolívar | Venezuela | City | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q486329 | Fergana | Uzbekistan | City | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q6473006 | Laguna de La Restinga National Park | Venezuela | National park | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q8352506 | Ogbunike Caves | Nigeria | Cave | 5.41 | 4.2 / 6.6 | 1.00 | 0 |
| wd:Q2814 | Halle (Saale) | Germany | City | 5.41 | 5.9 / 4.9 | 1.00 | 1 |
| wd:Q16895556 | Museum of Prehistoric Thera | Greece | Museum | 5.41 | 3.9 / 6.9 | 1.00 | 0 |
| wd:Q137203 | Sandakan | Malaysia | City | 5.41 | 3.3 / 6.7 | 0.80 | 1 |
| wd:Q1261509 | Druskininkai | Lithuania | City | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q130019294 | Maputo National Park | Mozambique | National park | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q182092 | Tobruk | Libya | City | 5.41 | 4.3 / 6.5 | 0.60 | 0 |
| wd:Q1887395 | Malindi Marine National Park | Kenya | National park | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q28963407 | Ferrari Land | Spain | Entertainment park | 5.41 | 3.2 / 7.7 | 1.00 | 0 |
| wd:Q631981 | Ubajara National Park | Brazil | National park | 5.41 | 4.6 / 6.2 | 0.60 | 1 |
| wd:Q141549 | Day Forest National Park | Djibouti | National park | 5.41 | 4.1 / 6.7 | 0.60 | 1 |
| wd:Q157024 | Tetovo | North Macedonia | City | 5.41 | 2.9 / 6.9 | 0.80 | 1 |
| wd:Q170532 | Amasya | Turkey | City | 5.41 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q34888863 | Lake Abant National Park | Turkey | National park | 5.41 | 4.1 / 6.7 | 1.00 | 0 |
| wd:Q546 | Trieste | Italy | City | 5.41 | 4.1 / 6.7 | 1.00 | 1 |

### 50 lowest-rated included places

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q60527 | Episkopi Cantonment | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q1635867 | Rothera Research Station | United Kingdom | City | 0.83 | 1.7 / 0.0 | 1.00 | 1 |
| wd:Q810177 | Basiluzzo | Italy | Landmark | 2.44 | 2.0 / 3.2 | 0.80 | 1 |
| wd:Q7606901 | Steinkjer | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q257014 | Olonkinbyen | Norway | City | 2.59 | 1.7 / 3.5 | 0.60 | 1 |
| wd:Q1143701 | Cumberland Lodge | United Kingdom | Landmark | 2.74 | 2.7 / 2.7 | 0.80 | 1 |
| wd:Q1130666 | Lambeth Bridge | United Kingdom | Landmark | 2.77 | 2.5 / 3.2 | 0.80 | 1 |
| wd:Q1323635 | Petit-Pont-Cardinal-Lustiger | France | Landmark | 2.82 | 2.7 / 2.9 | 0.80 | 1 |
| wd:Q1643105 | Hôtel de Beauvais | France | Landmark | 2.84 | 2.7 / 2.9 | 0.60 | 1 |
| wd:Q68155 | Schwyz | Switzerland | City | 2.84 | 2.4 / 3.6 | 0.80 | 1 |
| wd:Q486587 | Findlater Castle | United Kingdom | Landmark | 2.93 | 2.7 / 3.2 | 0.80 | 1 |
| wd:Q37066 | Bismarck | United States | City | 3.00 | 2.3 / 4.1 | 0.80 | 1 |
| wd:Q135274656 | Prehistoric Sites of the Khorramabad Valley | Iran | Historic site | 3.00 | 3.0 / 1.1 | 0.10 | 1 |
| wd:Q33581 | Sloviansk | Ukraine | City | 3.07 | 2.5 / 4.1 | 0.80 | 1 |
| wd:Q12375138 | Skien | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q108025 | Sarpsborg | Norway | City | 3.08 | 1.8 / 4.4 | 0.60 | 1 |
| wd:Q7809589 | Tishomingo State Park | United States | State or regional park | 3.10 | 2.2 / 4.0 | 0.60 | 1 |
| wd:Q1865712 | Little Missouri State Park | United States | State or regional park | 3.10 | 2.5 / 3.7 | 0.60 | 1 |
| wd:Q158292 | Kropyvnytskyi | Ukraine | City | 3.11 | 2.5 / 4.1 | 0.80 | 1 |
| wd:Q4918900 | Mentmore Towers | United Kingdom | Landmark | 3.13 | 2.7 / 3.8 | 0.80 | 1 |
| wd:Q156717 | Khmelnytskyi | Ukraine | City | 3.18 | 2.6 / 4.1 | 0.80 | 1 |
| wd:Q628375 | Château de Puivert | France | Landmark | 3.19 | 3.3 / 3.1 | 0.80 | 1 |
| wd:Q4878263 | Beavertail State Park | United States | State or regional park | 3.23 | 2.4 / 4.1 | 0.60 | 1 |
| wd:Q8030602 | Wolvesey Castle | United Kingdom | Landmark | 3.23 | 2.7 / 4.0 | 0.80 | 1 |
| wd:Q33613 | Kramatorsk | Ukraine | City | 3.24 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q33349 | Melitopol | Ukraine | City | 3.24 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q1100795 | Cleveland Hopkins International Airport | United States | Airport | 3.25 | 3.0 / 3.5 | 1.00 | 1 |
| wd:Q513655 | Pont de la Tournelle | France | Landmark | 3.26 | 3.2 / 3.3 | 0.80 | 1 |
| wd:Q7908355 | Vadsø | Norway | City | 3.27 | 2.2 / 4.4 | 0.60 | 1 |
| wd:Q156752 | Sumy | Ukraine | City | 3.28 | 2.5 / 4.5 | 0.80 | 1 |
| wd:Q671263 | Inch Abbey | United Kingdom | Landmark | 3.29 | 2.5 / 4.1 | 0.60 | 1 |
| wd:Q85781637 | Little Jerusalem Badlands State Park | United States | State or regional park | 3.30 | 2.5 / 4.1 | 0.60 | 1 |
| wd:Q3090348 | Hammonasset Beach State Park | United States | State or regional park | 3.33 | 2.7 / 4.0 | 0.60 | 1 |
| wd:Q6512663 | Ledges State Park | United States | State or regional park | 3.34 | 3.2 / 3.5 | 0.60 | 1 |
| wd:Q156739 | Rivne | Ukraine | City | 3.35 | 2.6 / 4.5 | 0.80 | 1 |
| wd:Q1327827 | Pont au Change | France | Landmark | 3.39 | 3.2 / 3.7 | 0.80 | 1 |
| wd:Q3738335 | Hamar | Norway | City | 3.45 | 2.5 / 4.4 | 0.60 | 1 |
| wd:Q19852428 | Tusi Sites | People's Republic of China | Historic site | 3.46 | 3.2 / 3.8 | 0.60 | 1 |
| wd:Q7969192 | Old Wardour Castle | United Kingdom | Landmark | 3.47 | 3.2 / 3.9 | 0.80 | 1 |
| wd:Q29641897 | Medgar and Myrlie Evers Home National Monument | United States | Landmark | 3.48 | 2.9 / 4.1 | 0.60 | 1 |
| wd:Q2164413 | Veltrusy Mansion | Czech Republic | Landmark | 3.49 | 3.4 / 3.7 | 0.80 | 1 |
| wd:Q14209011 | Five Blues Lake National Park | Belize | National park | 3.50 | 2.9 / 4.1 | 0.60 | 1 |
| wd:Q390945 | Agate Fossil Beds National Monument | United States | Landmark | 3.51 | 3.2 / 4.1 | 0.80 | 1 |
| wd:Q157134 | Makiivka | Ukraine | City | 3.51 | 3.7 / 3.2 | 0.80 | 1 |
| wd:Q157055 | Cherkasy | Ukraine | City | 3.51 | 2.9 / 4.5 | 0.80 | 1 |
| wd:Q5096201 | Chickasaw National Recreation Area | United States | Nature reserve | 3.52 | 2.9 / 4.5 | 0.80 | 1 |
| wd:Q5599913 | Great Salt Plains State Park | United States | State or regional park | 3.53 | 2.7 / 4.4 | 0.60 | 1 |
| wd:Q2628510 | Badminton House | United Kingdom | Landmark | 3.54 | 3.2 / 4.1 | 0.80 | 1 |
| wd:Q19931239 | İğneada Swamp National Park | Turkey | National park | 3.55 | 3.0 / 4.1 | 0.60 | 1 |
| wd:Q2241121 | Château de Fénelon | France | Landmark | 3.55 | 3.7 / 3.2 | 0.80 | 1 |

### 50 places where the models differ most (claude-sonnet vs gpt-6.2 score)

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q4345340 | Pripyat amusement park | Ukraine | Entertainment park | 3.40 | 6.8 / 0.0 | 1.00 | 0 |
| wd:Q7457330 | Seven Mile Beach | United Kingdom | Beach | 7.75 | 7.8 / 1.1 | 0.50 | 0 |
| wd:Q130482220 | Sukur Kingdom | Nigeria | Historic site | 8.59 | 2.4 / 8.6 | 0.50 | 1 |
| wd:Q4930319 | Preah Monivong National Park | Cambodia | National park | 8.06 | 2.0 / 8.1 | 0.50 | 1 |
| wd:Q26087 | Tromsø | Norway | City | 7.31 | 3.7 / 9.5 | 0.80 | 0 |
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
| wd:Q122730525 | Astronomical Observatories of Kazan Federal University | Russia | Landmark | 6.92 | 1.7 / 6.9 | 0.50 | 1 |
| wd:Q44564 | Charleston | United States | City | 4.98 | 2.4 / 7.6 | 1.00 | 1 |
| wd:Q2527695 | Vipava | Slovenia | City | 5.46 | 2.2 / 7.4 | 0.80 | 1 |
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
| wd:Q8011223 | Tolmin | Slovenia | City | 5.56 | 2.5 / 7.4 | 0.80 | 1 |
| wd:Q24943916 | Chundikkulam National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q5902508 | Horagolla National Park | Sri Lanka | National park | 6.10 | 1.3 / 6.1 | 0.30 | 1 |
| wd:Q3643852 | Plano Piloto | Brazil | Historic site | 7.20 | 4.2 / 9.0 | 0.80 | 1 |
| wd:Q3867341 | Fortified city of Bergamo | Italy | Historic site | 7.57 | 2.8 / 7.6 | 0.50 | 1 |
| wd:Q2367062 | Škocjan | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q3897892 | Luče | Slovenia | City | 3.49 | 1.1 / 5.9 | 0.60 | 0 |
| wd:Q42622 | Suzhou | People's Republic of China | City | 6.21 | 8.0 / 3.2 | 0.80 | 1 |
| wd:Q10344995 | Gruta da Lagoa Azul State Park | Brazil | State or regional park | 6.03 | 3.0 / 7.8 | 0.80 | 0 |
| wd:Q10344991 | Encontro das Águas State Park | Brazil | State or regional park | 6.83 | 2.1 / 6.8 | 0.50 | 0 |
| wd:Q5646870 | Hanalei National Wildlife Refuge | United States | Nature reserve | 5.15 | 2.2 / 6.9 | 0.80 | 0 |
| wd:Q2946555 | Wassu Stone Circles | The Gambia | Historic site | 7.50 | 2.8 / 7.5 | 0.50 | 1 |
| wd:Q12907852 | Fortifications of Kotor | Montenegro | Historic site | 6.81 | 3.9 / 8.6 | 0.80 | 1 |

Needs review: 4044 places (examples below, highest rated first)

### Needs review, 30 examples

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q29760169 | Fundy Provincial Park | Canada | State or regional park | 5.73 | 5.7 / 1.1 | 0.10 | 0 |
| wd:Q37787 | Milmilgee Falls | Australia | Waterfall | 3.73 | 3.7 / 1.1 | 0.10 | 0 |
| wd:Q949612 | Paleorrota | Brazil | State or regional park | 3.61 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q2714832 | Qorlortorsuaq | Greenland | Waterfall | 3.59 | 3.6 / 1.1 | 0.10 | 0 |
| wd:Q37330 | Kitsiputous | Finland | Waterfall | 3.48 | 3.5 / 1.1 | 0.10 | 0 |
| wd:Q1564835 | HMS Hostile | Tunisia | Dive site | 3.45 | 3.5 / 1.1 | 0.10 | 1 |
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
| wd:Q141133181 | Fethiye-Kaş Marine National Park | Turkey | National park | 3.00 | 3.0 / 1.1 | 0.10 | 0 |

### 30 only-new (featured now, not in old feat), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q7473516 | Tokyo | Japan | City | 9.85 | 9.7 / 10.0 | 1.00 | 0 |
| wd:Q132783 | Hermitage Museum | Russia | Museum | 9.73 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q2943 | Sistine Chapel | Vatican City | Sacred place | 9.72 | 9.7 / 9.8 | 1.00 | 0 |
| wd:Q182955 | Vatican Museums | Vatican City | Museum | 9.66 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q1259626 | Al Khazneh | Jordan | Landmark | 9.62 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q83425 | Saint Peter's Square | Vatican City | Landmark | 9.62 | 9.4 / 9.9 | 1.00 | 0 |
| wd:Q190804 | Rijksmuseum | Kingdom of the Netherlands | Museum | 9.61 | 9.2 / 10.0 | 1.00 | 0 |
| wd:Q160112 | Museo del Prado | Spain | Museum | 9.61 | 9.5 / 9.8 | 1.00 | 0 |
| wd:Q20883 | Mount Saint-Michel | France | Landmark | 9.55 | 9.6 / 9.5 | 1.00 | 0 |
| wd:Q23402 | Musée d'Orsay | France | Museum | 9.55 | 9.4 / 9.7 | 1.00 | 0 |
| wd:Q1373778 | Horseshoe Falls | Canada | Waterfall | 9.54 | 9.3 / 9.8 | 1.00 | 0 |
| wd:Q201219 | Egyptian Museum | Egypt | Museum | 9.43 | 9.3 / 9.6 | 1.00 | 0 |
| wd:Q224124 | Van Gogh Museum | Kingdom of the Netherlands | Museum | 9.42 | 8.8 / 10.0 | 1.00 | 0 |
| wd:Q1367398 | Lake Louise | Canada | Lake | 9.38 | 9.1 / 9.7 | 1.00 | 0 |
| wd:Q2583681 | Grand Egyptian Museum | Egypt | Museum | 9.37 | 9.0 / 9.7 | 1.00 | 0 |
| wd:Q819729 | Auschwitz-Birkenau State Museum | Poland | Museum | 9.35 | 9.2 / 9.5 | 1.00 | 0 |
| wd:Q2209873 | Paro Taktsang | Bhutan | Sacred place | 9.29 | 9.0 / 9.6 | 1.00 | 0 |
| wd:Q1072342 | Moraine Lake | Canada | Lake | 9.27 | 9.0 / 9.5 | 1.00 | 0 |
| wd:Q367943 | Perito Moreno Glacier | Argentina | Landmark | 9.23 | 9.1 / 9.3 | 1.00 | 0 |
| wd:Q524249 | National Museum of Anthropology | Mexico | Museum | 9.18 | 8.9 / 9.5 | 1.00 | 0 |
| wd:Q258348 | Jemaa el-Fnaa | Morocco | Landmark | 9.17 | 9.0 / 9.4 | 1.00 | 0 |
| wd:Q188740 | Museum of Modern Art | United States | Museum | 9.14 | 9.0 / 9.2 | 1.00 | 0 |
| wd:Q209217 | Great Zimbabwe | Zimbabwe | Historic site | 9.06 | 8.9 / 9.2 | 1.00 | 0 |
| wd:Q683632 | Great Mosque of Djenné | Mali | Sacred place | 9.02 | 8.6 / 9.5 | 1.00 | 0 |
| wd:Q187635 | Qutb Minar | India | Landmark | 8.98 | 8.7 / 9.2 | 1.00 | 0 |
| wd:Q1320475 | American Falls | United States | Waterfall | 8.97 | 8.6 / 9.3 | 1.00 | 0 |
| wd:Q665676 | Jungfraujoch | Switzerland | Landmark | 8.95 | 8.5 / 9.4 | 1.00 | 0 |
| wd:Q273276 | Lake Atitlán | Guatemala | Lake | 8.94 | 8.8 / 9.1 | 1.00 | 0 |
| wd:Q309388 | Natural History Museum | United Kingdom | Museum | 8.94 | 8.6 / 9.2 | 1.00 | 0 |
| wd:Q679590 | Mount Bromo | Indonesia | Mountain | 8.93 | 8.7 / 9.1 | 1.00 | 0 |

### 30 only-old (old feat, not featured now), highest rated

| id | name | country | category | ai_rating | model scores (claude-sonnet/gpt-6.2) | ai_conf | old feat |
|---|---|---|---|---|---|---|---|
| wd:Q11585 | Tulcea | Romania | City | 5.42 | 3.8 / 7.0 | 1.00 | 1 |
| wd:Q83065 | Leicester | United Kingdom | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q249995 | Chiayi City | Taiwan | City | 5.42 | 4.3 / 6.5 | 1.00 | 1 |
| wd:Q374748 | Jenin | Palestine | City | 5.42 | 2.9 / 8.0 | 1.00 | 1 |
| wd:Q15674 | Kagoshima | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1685981 | Jeanette Kawas National Park | Honduras | National park | 5.42 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q199889 | Kumamoto | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q2904503 | Birka and Hovgården | Sweden | Historic site | 5.42 | 5.3 / 5.6 | 1.00 | 1 |
| wd:Q46747 | Sendai | Japan | City | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1456525 | Timpanogos Cave National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1476014 | Lava Beds National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q1936970 | Natural Bridges National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q264753 | Petroglyph National Monument | United States | Landmark | 5.42 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q178725 | Niterói | Brazil | City | 5.42 | 4.1 / 6.2 | 0.80 | 1 |
| wd:Q26906 | Ciudad Bolívar | Venezuela | City | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q486329 | Fergana | Uzbekistan | City | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q6473006 | Laguna de La Restinga National Park | Venezuela | National park | 5.41 | 3.2 / 6.7 | 0.80 | 1 |
| wd:Q2814 | Halle (Saale) | Germany | City | 5.41 | 5.9 / 4.9 | 1.00 | 1 |
| wd:Q137203 | Sandakan | Malaysia | City | 5.41 | 3.3 / 6.7 | 0.80 | 1 |
| wd:Q1261509 | Druskininkai | Lithuania | City | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q130019294 | Maputo National Park | Mozambique | National park | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q1887395 | Malindi Marine National Park | Kenya | National park | 5.41 | 4.3 / 6.5 | 0.60 | 1 |
| wd:Q631981 | Ubajara National Park | Brazil | National park | 5.41 | 4.6 / 6.2 | 0.60 | 1 |
| wd:Q141549 | Day Forest National Park | Djibouti | National park | 5.41 | 4.1 / 6.7 | 0.60 | 1 |
| wd:Q157024 | Tetovo | North Macedonia | City | 5.41 | 2.9 / 6.9 | 0.80 | 1 |
| wd:Q170532 | Amasya | Turkey | City | 5.41 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q546 | Trieste | Italy | City | 5.41 | 4.1 / 6.7 | 1.00 | 1 |
| wd:Q2018138 | Olana State Historic Site | United States | State or regional park | 5.41 | 4.0 / 6.3 | 0.80 | 1 |
| wd:Q626031 | Esna | Egypt | Historic site | 5.40 | 3.5 / 7.3 | 1.00 | 1 |
| wd:Q2043976 | Catimbau National Park | Brazil | National park | 5.40 | 4.6 / 6.2 | 0.60 | 1 |

