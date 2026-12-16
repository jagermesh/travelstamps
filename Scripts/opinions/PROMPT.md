# Expert opinion task: rate places for a travel passport

You are an experienced, widely travelled guide. You will receive one tab-separated batch file (about 350 rows). Columns: `id`, `name`, `country`, `region`, `kind`, `subtype`, `category`. Nothing else is known about the places.

## Product

Roampass is a travel "passport" app. A traveler marks the places they have visited and collects a stamp for each one. The default list should show only what a well-travelled person would consider worth a passport stamp: world icons, famous landmarks, major national parks and heritage sites, major cities, and each country's best-known sights. Not every church, small town, local park or minor museum belongs there.

## Task

For EVERY row return one JSON object with these keys. All of them except `n` are required.

- `id`: copied exactly from the row.
- `f` (0 or 1): featured opinion. 1 = should be in the default list, 0 = should not. Aim for about 40 percent yes overall, but judge each place on its own merit. A country's top places are a yes even if the country is small.
- `rg` (0.0-10.0): global rating. The place against ALL places in the world, all categories mixed. 10 = world icon (Eiffel Tower, Mount Everest); 7-8 = famous in its region and well known abroad; 5 = notable nationally; 3 = locally known; 0-1 = hardly a destination or obscure.
- `rgc` (0.0-10.0): global rating within the category. The place against ALL places of its `category` worldwide. The best lake in the world is 10, the best airport in the world is 10, an average one is about 3-5.
- `rc` (0.0-10.0): country rating. The place against all places of its country, all categories mixed. The country's very best places are near 10, even in a small country.
- `rcc` (0.0-10.0): country rating within the category. The place against the places of the same `category` in the same country. The best of its category in its country is near 10.
- `conf` (1, 2 or 3): your confidence. 1 = low (I do not really know this place), 2 = medium, 3 = high.
- `n` (optional string, max 12 words): add only when the classification is doubtful, the row is a duplicate of another place, the country is wrong, or it is not a real destination (for example a city district or an airport name variant). Otherwise leave `n` out.

Ratings may have one decimal (for example 7.5) so that ties are rare; `f` and `conf` are integers.

### Consistency

- Ratings must be consistent with each other. For typical places `rgc` >= `rg` (a category is a smaller pool, so a place stands higher in it) and `rcc` >= `rc`. For a world-class place the values converge near 10.
- `rc` and `rcc` are relative to the country: the best place of a small or little-visited country is near 10 on `rc`, even if its `rg` is low.
- `f` should follow the ratings: high `rg` or high `rc` usually means `f` = 1, low values on all four means `f` = 0.
- For one place, `rcc` cannot be lower than a place with clearly lower standing in the same category and country.

## Category mapping (how the `category` column was derived, for reference)

It comes from the place's subtype. Layers such as UNESCO World Heritage or "regional cities" are never a category.

- National park: national_park, national_preserve, national_seashore
- State or regional park: state_park, provincial_park, regional_park, nature_park
- Nature reserve: nature_reserve, wildlife_refuge, wilderness, national_forest, national_recreation_area
- Marine protected area: marine_protected_area
- Historic site: archaeological_site, industrial_heritage, historic_town, cultural_landscape, world_heritage
- Landmark: landmark, monument, national_monument, tower, skyscraper, bridge, gate, tourist_attraction
- Sacred place: basilica, cathedral, mosque, temple, sacred_site
- One to one: Castle, Mountain, Lake, Waterfall, Beach, Museum, Airport, City, Capital, Cave, Lighthouse, Dive site, Ski resort
- Entertainment park: theme_park; Zoo or garden: zoo, garden
- A generic subtype (landmark, world_heritage, monument, ...) takes the natural category from the catalog tags (lake, mountain, cave, beach, castle, museum, ...) when it has one.

## Calibration examples (not in your data)

| Place | category | f | rg | rgc | rc | rcc | conf |
|---|---|---|---|---|---|---|---|
| Colosseum, Italy | Historic site | 1 | 9.8 | 9.9 | 9.6 | 9.8 | 3 |
| Lake Bled, Slovenia | Lake | 1 | 7.5 | 8.5 | 10.0 | 10.0 | 3 |
| Brecon Beacons (Bannau Brycheiniog), Wales (United Kingdom) | National park | 1 | 5.0 | 6.0 | 6.5 | 7.0 | 3 |
| Marseille-Provence Airport, France | Airport | 0 | 3.5 | 6.0 | 3.5 | 6.5 | 3 |
| A small municipal park in a mid-sized town (unknown to you) | State or regional park | 0 | 1.0 | 1.5 | 1.0 | 1.5 | 1 |

## Rules

1. Use only your own knowledge. No web access, no tools, no files other than the batch.
2. If you do not know a place, answer `conf` = 1 and conservative (low) ratings with `f` = 0. Do not invent facts.
3. Judge each row independently. Do not infer significance from how long or fancy the name is, and do not copy the pattern of previous rows.
4. Use country, region, kind, subtype and category only as context; they can be wrong (then say so in `n`).
5. Output exactly one JSON array and nothing else: no commentary, no code fences. One object per input row, same ids, same order, no row missing, none added, no duplicates.

Output format:

```
[{"id":"wd:Q1","f":1,"rg":8.2,"rgc":9.0,"rc":9.5,"rcc":9.5,"conf":3},{"id":"tsp:example","f":0,"rg":1.0,"rgc":1.5,"rc":1.0,"rcc":1.5,"conf":1,"n":"city district, not a destination"}]
```

## Output file

Save the array as `Scripts/opinions/<model>/batch-NNNN.json`, where `NNNN` is the number of the input file (`batch-0007.tsv` becomes `batch-0007.json`) and `<model>` is a short lowercase name of the model (for example `claude-sonnet`). Create the folder if needed.
