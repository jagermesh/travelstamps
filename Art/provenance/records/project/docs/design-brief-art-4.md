# Design brief: art round 4 (generic round 2 and capitals/major cities), ordered by importance

For the design agent. Same rules as `docs/art-style.md` and `docs/design-brief-art-3.md`: painterly travel postcard, 16:9, 1672 x 941 PNG, no text, no borders, no logos, no official emblems, no UNESCO emblem, no real photographs, nothing copied from an existing illustration. The daily generation limit is tight, so work strictly top to bottom, stop whenever the limit is reached, and report what is done. Every batch is useful on its own. After each batch run `Scripts/optimize_art.py` (or tell me the bundle copies are missing) and update the registries.

Still open from the previous brief (do these first if not done): remove the aurora from boreal and warmer pictures (section "Fix request" at the end of `design-brief-art-3.md`), and fix the app-icon description in `docs/art-style.md` (the icon is now the blue passport book with a check mark).

## Part A. Generic round 2 (landmark types), in this order

Details per category (scenes, climates and notes) are in `docs/design-brief-generic-art-2.md`; the counts below are the images per category. Files `Art/generic/<category>_<climate>_<NN>.png`, registered in `Art/generic/generic.json`.

| Batch | Category | Images | Climates (images) | Why this order |
|---|---|---|---|---|
| A1 | `lighthouse` | 8 | temperate 3, boreal 2, subtropical 2, tropical 1 | owner loves lighthouses; about 54 places |
| A2 | `castle` | 7 | temperate 3, boreal 2, subtropical 2 | about 213 places |
| A3 | `bridge` | 9 | temperate 3, subtropical 2, boreal 2, tropical 2 | about 137 places |
| A4 | `ruins` | 8 | subtropical 3, temperate 2, tropical 2, boreal 1 | about 181 places |
| A5 | `temple` | 6 | subtropical 2, temperate 2, tropical 2 | |
| A6 | `tower` | 5 | temperate 2, subtropical 2, boreal 1 | |
| A7 | `cathedral` | 4 | temperate 3, boreal 1 | |
| A8 | `mosque` | 3 | subtropical 2, temperate 1 | |
| A9 | `gate` | 3 | temperate 2, subtropical 1 | |

Note on bands: boreal now means 55 to 66 degrees north or south (Scandinavia, Moscow, Saint Petersburg, northern Canada); most of western and central Europe, Ukraine and the northern US are temperate. Boreal pictures: no aurora.

Total 53 images. Mapping to the app is done by the developer after the files land (tests first), as for the round 3 categories. Do not draw real recognisable landmarks here.

## Part B. Named pictures for capitals and major cities (one skyline or characteristic district each)

Already done (Priority C in brief 3): Paris, London, New York City, Tokyo, Rome, Dubai, Singapore, Hong Kong, Sydney, Rio de Janeiro, Istanbul, Venice, Barcelona, San Francisco, Moscow, Prague, Kyoto, Cairo. The `capital` and `metropolis` generic categories (23 images) cover everything else for now, so these named pictures are a bonus: do them only after Part A batches A1 to A4, or interleave them if you prefer. Files `Art/places/wd_Q<id>.png` (id from the table). A stylised skyline, river front or old-town view that says "this city", no readable signs, no flags, no government emblems.

### B1 (first 25)

| # | City | Catalog id | Country |
|---|---|---|---|
| 1 | Berlin | wd:Q64 | DE |
| 2 | Beijing | wd:Q956 | CN |
| 3 | Madrid | wd:Q2807 | ES |
| 4 | Washington, D.C. | wd:Q61 | US |
| 5 | Vienna | wd:Q1741 | AT |
| 6 | Los Angeles | wd:Q65 | US |
| 7 | Chicago | wd:Q1297 | US |
| 8 | Buenos Aires | wd:Q1486 | AR |
| 9 | Saint Petersburg | wd:Q656 | RU |
| 10 | Lisbon | wd:Q597 | PT |
| 11 | Bangkok | wd:Q1861 | TH |
| 12 | Mexico City | wd:Q1489 | MX |
| 13 | Budapest | wd:Q1781 | HU |
| 14 | Seoul | wd:Q8684 | KR |
| 15 | São Paulo | wd:Q174 | BR |
| 16 | Shanghai | wd:Q8686 | CN |
| 17 | Amsterdam | wd:Q727 | NL |
| 18 | Athens | wd:Q1524 | GR |
| 19 | Warsaw | wd:Q270 | PL |
| 20 | Jerusalem | wd:Q1218 | IL |
| 21 | Mumbai | wd:Q1156 | IN |
| 22 | Toronto | wd:Q172 | CA |
| 23 | Cape Town | wd:Q5465 | ZA |
| 24 | Stockholm | wd:Q1754 | SE |
| 25 | Copenhagen | wd:Q1748 | DK |

### B2 (next 25)

| # | City | Catalog id | Country |
|---|---|---|---|
| 26 | Kyiv | wd:Q1899 | UA |
| 27 | Brussels | wd:Q239 | BE |
| 28 | Oslo | wd:Q585 | NO |
| 29 | Helsinki | wd:Q1757 | FI |
| 30 | Dublin | wd:Q1761 | IE |
| 31 | Kuala Lumpur | wd:Q1865 | MY |
| 32 | New Delhi | wd:Q987 | IN |
| 33 | Ottawa | wd:Q1930 | CA |
| 34 | Canberra | wd:Q3114 | AU |
| 35 | Melbourne | wd:Q3141 | AU |
| 36 | Boston | wd:Q100 | US |
| 37 | Philadelphia | wd:Q1345 | US |
| 38 | Miami | wd:Q8652 | US |
| 39 | Munich | wd:Q1726 | DE |
| 40 | Milan | wd:Q490 | IT |
| 41 | Florence | wd:Q2044 | IT |
| 42 | Lima | wd:Q2868 | PE |
| 43 | Santiago | wd:Q2887 | CL |
| 44 | Bogotá | wd:Q2841 | CO |
| 45 | Nairobi | wd:Q3870 | KE |
| 46 | Taipei | wd:Q1867 | TW |
| 47 | Hanoi | wd:Q1858 | VN |
| 48 | Havana | wd:Q1563 | CU |
| 49 | Reykjavík | wd:Q1764 | IS |
| 50 | Tallinn | wd:Q1770 | EE |

Stop after B2 for now. The remaining capitals (about 200) use the generic `capital` and `metropolis` pictures.

## Production tracking

File-level order, prompts, status and SHA-256 are tracked in `Art/art-round-4-plan.json`. Resume at the first pending entry. The round 3 aurora audit is complete; the current icon asset is a cream location pin with a navy check, and its description in art-style.md already matches.

### B3 (owner additions, 2026-12-14)

After B2: Zurich (wd:Q72, CH), Kharkiv (wd:Q42308, UA). The owner requested both explicitly. The cities are not yet present in the bundled catalog; create the named art under the verified IDs, catalog integration remains separate.

### Completion (2026-12-14)

All 105 planned PNG masters (53 generic, 50 B1/B2 cities, 2 owner additions) are complete; verified dimensions, hashes and registry entries. The generation limit was not reached. The three castle corrections are recorded in the plan. Zurich and Kharkiv still require catalog integration.

Bundle check: 99 of 105 round-4 HEIC copies are current. Pending: Hanoi, Havana, Reykjavík, Tallinn, Zurich, Kharkiv. The optimizer was attempted after every batch; macOS sips failed with Error 13 in the sandbox. PNG masters remain complete.
