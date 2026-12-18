# Design brief: generic art for landmark types (round 2)

For the design agent. Follow `docs/art-style.md` ("Generic painterly postcard collection") exactly: 16:9 painterly postcard, 1672 x 941 PNG, no text, no borders, no logos, no official emblems, nothing that copies a real, recognisable landmark or a copyrighted illustration. Files `Art/generic/<category>_<climate>_<NN>.png`, registered in `Art/generic/generic.json`. Climates: polar, boreal, temperate, subtropical, tropical (by absolute latitude: <23 tropical, <35 subtropical, <55 temperate, 55 to 66 inclusive boreal, else polar). A missing climate falls back to the nearest one that exists, so only the bands listed below are needed.

## Why

Today about 2,100 landmarks share the generic biomes `monument` and `historic`, so a bridge, a castle and a mosque all get a random monument or ruin. We already did this for skyscrapers (art-only category `skyscraper`, chosen by the catalog subtype, falls back to the biome picture when no file exists). Same idea for the types below. Counts are places in the catalog today.

## Requested categories (new art-only keys, each chosen by catalog subtype)

| Category (file prefix) | Catalog subtype | Places | Climates and variants | Files | Notes |
|---|---|---|---|---|---|
| `bridge` | bridge | 137 | temperate 3, subtropical 2, boreal 2, tropical 2 | 9 | Mix of suspension, arch and stone bridges over river, bay or gorge. Generic, not Golden Gate, Brooklyn or Tower Bridge. |
| `castle` | castle | 100 | temperate 3, boreal 2, subtropical 2 | 7 | Hill castle, fortress by water, walled keep. No identifiable real castle. |
| `ruins` | archaeological_site | 181 | subtropical 3, temperate 2, tropical 2, boreal 1 | 8 | Stone ruins: columns, terraces, walls in landscape. Avoid copying Machu Picchu, Parthenon, Petra or Angkor. |
| `tower` | tower | 48 | temperate 2, subtropical 2, boreal 1 | 5 | Free-standing towers: belfry, watchtower, TV or lookout tower. Not skyscrapers. |
| `temple` | temple | 42 | subtropical 2, temperate 2, tropical 2 | 6 | Neutral temple architecture (pagoda, stepped shrine, gate courtyard), no religious symbols or signs. |
| `cathedral` | cathedral, basilica | 7 | temperate 3, boreal 1 | 4 | Gothic or domed church seen from the town. No crosses as the focal point. |
| `mosque` | mosque | 19 | subtropical 2, temperate 1 | 3 | Dome and minaret against sky, courtyard. No calligraphy. |
| `gate` | gate | 19 | temperate 2, subtropical 1 | 3 | City gate, arch, gatehouse in a wall. |
| `lighthouse` | lighthouse | 1 now, about 100-200 after the owner-approved catalog rebuild | temperate 3, boreal 2, subtropical 2, tropical 1 | 8 | Lighthouse on a rocky headland, harbour mole or sandy cape; sea, surf, sky. Generic, not a real lighthouse. Owner loves lighthouses: make them lovely. |

Total: 53 new images. Out of scope for now: waterfall (13, still uses `canyon`).

## Optional second wave (low priority)

- `monument` biome is used by 1,121 places and has only 15 pictures: 8 more (obelisk, statue on a plinth, memorial arch, standing stones), spread over temperate, subtropical, boreal.
- `forest` is used by 7,352 places and has 48 pictures (about 150 places per picture): extra variants in the thinnest climate groups of `Art/generic/generic.json` (check the current counts per group first).

## Integration (not the design agent's job)

After the files land, the developer maps subtype to category in Core (tests first), like `skyscraper`: bridge to `bridge`, castle to `castle`, archaeological_site to `ruins`, tower to `tower`, temple to `temple`, cathedral and basilica to `cathedral`, mosque to `mosque`, gate to `gate`, lighthouse to `lighthouse`; no file in the category means the biome picture is used as before. `docs/art-style.md` and `generic.json` get the new rows; `Scripts/optimize_art.py` makes the bundled HEIC copies.
