# Design brief: art round 3 (big places and new generic combinations)

For the design agent. Follow `docs/art-style.md` exactly: painterly travel postcard, 16:9, 1672 x 941 PNG, no text, no borders, no logos, no official emblems, no UNESCO emblem, no real photographs. Masters go to `Art/places/` and `Art/generic/`; the app bundles HEIC copies via `Scripts/optimize_art.py`. Round 2 (`docs/design-brief-generic-art-2.md`: bridge, castle, ruins, tower, temple, cathedral, mosque, gate, lighthouse, 53 images) is still open and stays valid; this brief adds to it.

## Why

The catalog now holds about 13,700 places and the app has 13 interest groups. Named art exists for 75 places (64 US parks, a few landmarks, 4 Canadian parks). The most famous places in the world still show generic pictures, and the new interest groups (beaches, ski resorts, sacred places, airports, entertainment parks, zoos and gardens, iconic cities and capitals) have no matching generic scenes.

## Rules for both parts

- Original interpretation, never a copy of a specific copyrighted illustration, poster or photograph. No park or authority logos, no flags, no signage, no readable text.
- Named ("big place") pictures may show the recognisable landmark itself (it is a real, public monument), but drawn as our own painterly scene, composed freely, not traced from a photo. Avoid modern copyrighted artwork or lit-up facades that are protected (for example light shows). Where unsure, keep the silhouette and change viewpoint.
- Generic pictures must NOT be recognisable as a real place.
- Religious places: architecture only, no symbols, no people at prayer, nothing that could offend.
- Named files: `Art/places/wd_Q<id>.png` (id from the table). Generic files: `Art/generic/<category>_<climate>_<NN>.png`, registered in `Art/generic/generic.json`. Climates: polar, boreal, temperate, subtropical, tropical (by absolute latitude).

## Part 1. Big places (named pictures, one each)

Priority A (the 40 most visited or most famous; do first):

| Place | Catalog id | Country |
|---|---|---|
| Eiffel Tower | wd:Q243 | FR |
| Big Ben | wd:Q41225 | GB |
| Tower Bridge | wd:Q83125 | GB |
| Colosseum | wd:Q10285 | IT |
| Leaning Tower of Pisa | wd:Q39054 | IT |
| St. Peter's Basilica | wd:Q12512 | VA |
| Sagrada Família | wd:Q48435 | ES |
| Alhambra | wd:Q47476 | ES |
| Parthenon / Acropolis of Athens | wd:Q10288 | GR |
| Brandenburg Gate | wd:Q82425 | DE |
| Neuschwanstein Castle | wd:Q4152 | DE |
| Notre-Dame de Paris | wd:Q2981 | FR |
| Arc de Triomphe | wd:Q64436 | FR |
| St. Basil's Cathedral | wd:Q129846 | RU |
| Taj Mahal | wd:Q9141 | IN |
| Great Pyramid of Giza | wd:Q37200 | EG |
| The Great Sphinx | wd:Q130958 | EG |
| Petra | wd:Q5788 | JO |
| Burj Khalifa | wd:Q12495 | AE |
| Sydney Opera House | wd:Q45178 | AU |
| Uluru | wd:Q33910 | AU |
| Great Barrier Reef | wd:Q7343 | AU |
| Christ the Redeemer | wd:Q79961 | BR |
| Machu Picchu (Historic Sanctuary) | wd:Q3331815 | PE |
| Iguazu Falls | wd:Q36332 | AR |
| Victoria Falls | wd:Q43278 | ZM |
| Angkor Wat | wd:Q43473 | KH |
| Forbidden City | wd:Q80290 | CN |
| Temple of Heaven | wd:Q125445 | CN |
| Terracotta Army | wd:Q47672 | CN |
| Potala Palace | wd:Q71229 | CN |
| Himeji Castle | wd:Q188754 | JP |
| Mount Fuji | wd:Q39231 | JP |
| Kinkaku-ji | wd:Q270983 | JP |
| Borobudur | wd:Q42798 | ID |
| Ha Long Bay | wd:Q190128 | VN |
| Mount Everest | wd:Q513 | CN |
| Matterhorn | wd:Q1374 | CH |
| Niagara Falls | wd:Q34221 | CA |
| CN Tower | wd:Q134883 | CA |

Priority B (next 40):

| Place | Catalog id | Country |
|---|---|---|
| Palace of Versailles | wd:Q2946 | FR |
| Mont-Saint-Michel and its Bay | wd:Q17117964 | FR |
| Mont Blanc | wd:Q583 | FR |
| Buckingham Palace | wd:Q42182 | GB |
| Westminster Abbey | wd:Q5933 | GB |
| Windsor Castle | wd:Q42646 | GB |
| Giant's Causeway | wd:Q106187 | GB |
| Edinburgh Castle | wd:Q212065 | GB |
| Trevi Fountain | wd:Q185382 | IT |
| Pantheon | wd:Q99309 | IT |
| Pompeii | wd:Q43332 | IT |
| Milan Cathedral | wd:Q18068 | IT |
| Mount Vesuvius | wd:Q524 | IT |
| Mount Etna | wd:Q16990 | IT |
| Cologne Cathedral | wd:Q4176 | DE |
| Prague Castle | wd:Q193369 | CZ |
| Charles Bridge | wd:Q204871 | CZ |
| Stari Most | wd:Q188528 | BA |
| Kremlin | wd:Q133274 | RU |
| Sultan Ahmed Mosque | wd:Q80541 | TR |
| Ephesus | wd:Q47611 | TR |
| Dome of the Rock | wd:Q172077 | PS |
| Al-Masjid Al-Haram | wd:Q428858 | SA |
| Abu Simbel | wd:Q134140 | EG |
| Mogao Caves | wd:Q43286 | CN |
| Summer Palace | wd:Q4132 | CN |
| Leshan Giant Buddha | wd:Q205131 | CN |
| Harmandir Sahib | wd:Q180422 | IN |
| Shwedagon Pagoda | wd:Q464535 | MM |
| Grand Palace | wd:Q873769 | TH |
| Gyeongbokgung | wd:Q482485 | KR |
| Petronas Towers | wd:Q83063 | MY |
| Taipei 101 | wd:Q83101 | TW |
| Tokyo Skytree | wd:Q57965 | JP |
| Table Mountain | wd:Q213360 | ZA |
| Kilimanjaro | wd:Q7296 | TZ |
| Galapagos Islands | wd:Q38095 | EC |
| Sugarloaf Mountain | wd:Q210722 | BR |
| Tikal | wd:Q181172 | GT |
| Space Needle | wd:Q5317 | US |

Priority C (cities, one skyline each, as "iconic city" art; see also generic cities below): Paris wd:Q90, London wd:Q84, New York City wd:Q60, Tokyo wd:Q1490, Rome wd:Q220, Dubai wd:Q612, Singapore wd:Q334, Hong Kong wd:Q8646, Sydney wd:Q3130, Rio de Janeiro wd:Q8678, Istanbul wd:Q406, Venice wd:Q641, Barcelona wd:Q1492, San Francisco wd:Q62, Moscow wd:Q649, Prague wd:Q1085, Kyoto wd:Q34600, Cairo wd:Q85. Stylised skyline or a characteristic district, not a photo copy.

Not in the catalog yet (do not draw; the catalog agent may add them): Great Wall of China, Hagia Sophia, Mount Rushmore, Hoover Dam, Alcatraz, Santorini, Chichen Itza, Teotihuacan, Atacama, Salar de Uyuni, Moai, Marrakesh, Edinburgh city.

Note for the developer: a handful of these already exist as named art for the same place under another id (Brooklyn Bridge, Golden Gate, Statue of Liberty, Empire State, White House, Hollywood Sign are done); check `Art/places/` before generating.

## Part 2. New generic combinations

Same grammar as round 2: category keys chosen by catalog subtype, falling back to the biome picture when no file exists. Counts are estimates until the catalog agent finishes the new interests (targets in brackets); variants are per climate.

| Category | Interest / subtypes | Expected places | Climates and variants | Files | Scene notes |
|---|---|---|---|---|---|
| `beach` | beaches, subtype beach | ~50 tops (many more later) | tropical 4, subtropical 3, temperate 3, boreal 1 | 11 | Sandy bay with surf, palms in the tropics, dunes and cliffs in the temperate. Not a specific bay. |
| `ski` | ski resorts, subtype ski_resort | ~50 | temperate 3, boreal 3, subtropical 1 (high alps), polar 1 | 8 | Snowy slopes, chairlift line or cabins, pines, a village far below. No ski-brand signs. |
| `sacred` | sacred places, subtype sacred_site | ~60 | subtropical 3, temperate 3, tropical 2, boreal 1 | 9 | Neutral sacred scenes: mountain shrine path, courtyard with a dome, stone steps and gate, cloister. No symbols, no text, no figures in worship. |
| `airport` | airports, subtype airport | ~60 | temperate 3, subtropical 2, tropical 2, boreal 2 | 9 | Runway at dusk, terminal glass wall, control tower, a plane taking off over the sea or city. No airline liveries or logos. |
| `themepark` | entertainment parks, subtype theme_park | ~40 | temperate 3, subtropical 2, tropical 1 | 6 | Roller-coaster rails, ferris wheel, carousel, lights. No characters, castles or logos that resemble real parks. |
| `zoo` | zoos and gardens, subtype zoo | ~50 total with gardens | temperate 3, subtropical 2, tropical 2 | 7 | Savanna enclosure with giraffes, flamingo lake, aviary dome. Animals drawn generically. |
| `garden` | zoos and gardens, subtype garden | | temperate 3, subtropical 2, tropical 1 | 6 | Botanical glasshouse, formal garden with pond, bamboo or blossom path. |
| `capital` | capitals, subtype capital (206 places) | 206 | temperate 4, boreal 2, subtropical 3, tropical 3 | 12 | Government quarter, boulevard, river embankment, parliament-like building (generic, not a real one), flags forbidden. |
| `metropolis` | iconic cities, subtype city (about 180) | ~180 | temperate 4, subtropical 3, tropical 3, boreal 1 | 11 | Dense skyline, harbour and towers, old-town roofs plus towers, night city lights. Distinct from existing `city` (quiet neutral streets) and `skyscraper`. |
| `divesite` | dive sites (interest, about 40 tops) | ~40 | tropical 3, subtropical 2, temperate 1 | 6 | Underwater: reef wall, shipwreck silhouette, blue hole seen from above. |
| `cavern` | caves (36 tagged, 167 in catalog) | 167 | temperate 2, subtropical 2, tropical 1 | 5 | Variants beyond the existing 7 `cave` pictures: limestone halls with stalactites and light shafts, ice cave, rock-cut cave temple (neutral). |
| `peak` | mountains (122 tagged, subtype mountain) | ~236 | polar 1, boreal 3, temperate 3, subtropical 2, tropical 2 | 11 | Single iconic summit, pyramid peak, snowfield, volcano cone; larger than the generic `mountain` landscape. |
| `statepark` | state/regional parks (5,991 places) | thousands | temperate 3, boreal 2, subtropical 2 | 7 | Picnic lake with a trailhead, campground under trees, covered bridge generic. The most used category with the weakest art, mostly `forest` and `lake` now. |

Total: about 108 new images in this table, plus round 2's 53. Suggested order after Part 1 priority A: `metropolis`, `capital`, `beach`, `ski`, `sacred`, `airport`, then the rest.

Notes on `statepark`: owner approved (2026-12-14). The developer maps the subtypes `state_park`, `provincial_park` and `regional_park` to it, tests first, once the files land.

## Integration (not the design agent's job)

The developer maps subtype to category in Core (tests first), as for `skyscraper`. `docs/art-style.md` and `Art/generic/generic.json` get the new rows after the files land; the catalog agent must confirm the subtype names (`beach`, `ski_resort`, `sacred_site`, `airport`, `theme_park`, `zoo`, `garden`, `dive_site`) before categories are wired. Until a file exists the app keeps showing the biome picture.

## Fix request: no aurora outside the polar band

Found 2026-12-14: Sloboda National Park (50.1 N, Ukraine) showed a picture with the northern lights. The boreal band is moving from 50..66 to 55..66 degrees (owner decision, in Core), but boreal pictures still reach 55-66 N (Moscow, Saint Petersburg, Scandinavia, Canada) and an aurora is rare and misleading there. Please audit every file with climate `boreal` in `Art/generic/generic.json` (forest, mountain, coast, lake, historic, monument, skyscraper and any new category) and:

- remove the aurora from all boreal and warmer pictures (regenerate those images with a normal sky: dusk, mist, low sun, overcast), keeping the same file names so the registry does not change;
- keep aurora only in `polar` pictures, and only in a few of them.

Report the list of regenerated files. The masters stay in `Art/generic/`; the bundled copies are made by `Scripts/optimize_art.py`.

### Art audit result (2026-12-14)

All 322 generic registry images were visually audited (52 boreal, 117 temperate, 73 subtropical, 71 tropical, 9 polar). Only `forest_boreal_08.png` and `forest_boreal_09.png` contained aurora outside the polar band; both were regenerated with ordinary skies, with the same names and dimensions. Two polar-only variants were revised to feature restrained aurora: `forest_polar_02.png` and `glacier_polar_03.png`. The generic registry is unchanged by these four revisions.

### Completion (2026-12-14)

All 206 planned entries are complete and verified: 40 Priority A (one reused existing master), 40 Priority B, 18 Priority C, and 108 generic variants. See `Art/art-round-3-plan.json` for file-level status and SHA-256. The four aurora revisions are recorded above and in `Art/generic-plan.json`. Round 2 remains separate.
