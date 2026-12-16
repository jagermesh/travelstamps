# Explore ranking, category and named artwork audit

Historical: describes the old feat algorithm; the app now uses ai_featured.

**Status: refreshed after featured pass, 2026-12-14.** The catalog agent was rebuilding the catalog concurrently. The absence of `feat: false` in the initial snapshot was an expected intermediate build state, not a defect. The CSV and coverage numbers have now been refreshed against the featured-marked snapshot. This report does not change Core, catalog IDs, data, or classification.

## Executive finding

`pop` is the number of Wikidata sitelinks, not tourist importance, visitor volume, popularity within a region, or illustration priority. Consequently, category lists inherit Wikipedia/Wikidata coverage biases. Airport interest membership is selected using passenger traffic (P3872), but Explore sorts by `pop` again, not passenger traffic. It is possible for a less important airport to appear before a major hub. This is a ranking semantics issue, not an artwork problem.

## How selection actually works

1. **Catalog inclusion**: `Scripts/build_catalog.py` runs class/subclass-based Wikidata jobs with minimum sitelinks and caps, plus explicit overrides, country high points, city rules and other curated sets. It writes `pop` from `_sl` (`wikibase:sitelinks`, see line 837 in the audited version).
2. **Interest eligibility**: `Scripts/interest_sets.py` has different inclusion and tagging thresholds. Airports enter the catalog at 9.9 million passengers and receive the airports interest at 41.2 million; beaches, sacred places, entertainment parks and zoos/gardens mostly use global sitelink thresholds; ski resorts use a curated set; diving uses roughly the top 40. Thus a place may exist in the catalog but be absent from its intuitive interest chip.
3. **Featured**: `Scripts/featured_lib.py::score/annotate` uses `log2(1 + pop)` + heritage/park/type bonuses, area (non-landmarks), pre-1900 inception and availability of a summary. It chooses top 35% **across the whole country**, not per category, pins World Heritage, includes national places for small countries (<120 places), guarantees at least 40 when the country has >=40, and limits ordinary featured entries to 1,200 (World Heritage exceptions can exceed it). Initial country is the first country code; a second pass covers countries appearing in additional codes. `Scripts/apply_featured.py` excludes regional-cities-only entries from the base score competition and separately handles newly added museum-only records. It writes `feat: false` only for excluded places; missing key means true. At the audit snapshot the catalog was mid-rebuild, so all 19,474 active entries were formally featured. Do not diagnose a missing-featured bug from this snapshot.
4. **Scope/category membership**: `Roampass/Core/Place.swift` (`baseGroup`, `hasBaseGroup`, `groups`, `isShown`) and `CatalogLookup.swift::bucket` use `kind` and `subtype` for base categories, plus enabled interest tags. National→National Parks, regional→State & Regional Parks, protected→Nature Reserves; landmark→World Heritage for `world_heritage`, Historic Sites for `archaeological_site`, `castle`, `temple`, `mosque`, `cathedral`, `basilica`, `gate`; everything else→Landmarks. City/capital are excluded from the base groups only when their primary subtype is exactly `city`/`capital`. Interest groups include tagged places even when not featured. A place can be in multiple groups with no duplicate in a multi-chip union.
5. **Presentation order**: `Roampass/UI/SearchView.swift` sorts selected category's unvisited union by descending `pop`, then ID. No category: `Catalog.popular` ranks by descending `pop`, then folded name and ID, takes 40, and shows the first six unvisited. `.regionalCities` does not widen global suggestions (`Catalog.swift::popular`). Empty/single-item category chips may be hidden. There is no per-country/category minimum of meaningful curated places nor automatic bonus for named artwork. Category selection and sorting are separate from featured selection.

## Classification findings (observed, not automatic correction instructions)

| Example | Current subtype / behavior | Concern / suggested review |
|---|---|---|
| Athens, Cairo, Damascus, Cologne, Alexandria, Xi'an, Messina, Maastricht | `archaeological_site` with city/region/capital tags | Modern city as archaeological site; use actual entity type as primary and separate heritage tags; keep distinct archaeological objects. |
| Quito, Jaipur, Verona, Cusco, Brasília | `world_heritage` and city tags | Heritage status is independent of being a city; should not turn an entire city into a landmark by accident. Distinguish real city entries from separate UNESCO property where possible. |
| Petra | World Heritage plus city tag | Historic archaeological settlement is not a contemporary city destination in the same sense as regional urban centers. |
| São Tomé and Príncipe | `nature_reserve` | Country-level entity in the protected-area list; source/class resolution needs review. |
| White House, Forbidden City, Buckingham Palace | `castle` | Castle vs palace, government residence, or historic complex are not interchangeable. Distinct subtype or a broader intentionally named castles-and-palaces interest. |
| Uffizi Gallery | `castle` plus museums | Museum in historic palace is better modeled with independent museum and architecture tags. |
| Smithsonian Institution | `museum` | Institution/collection may not represent a single visitable building. Examine individual museums vs umbrella institution. |
| 130 `national_monument` places under `protected` | Nature Reserves | Contains natural sites but also archaeological/historic monuments, e.g. Aztec Ruins, African Burial Ground, Cabrillo. Administrative designation is not physical place category. |
| Miguasha National Park (Quebec) | `nature_park`, State & Regional Parks | Might be legitimately provincially managed despite name. Avoid reclassifying solely from English words; verify jurisdiction. |
| Dinosaur Provincial Park | `nature_park`, biome `forest` | Correct provincial level but visual biome seems wrong for badlands; review biome separately from category. |
| Coney Island | `beach` | Beach, neighborhood and attractions overlap; prefer the precise physical entity or separate interests. |
| Danube Delta, Ancient and Primeval Beech Forests | World Heritage with `monument` / `historic` biome | Heritage status should not imply architectural visuals; correct the natural biome and allow shared/serial-site visual treatment. |
| Mount Damavand | `landmark` with mountains tag | Physical mountain should be consistently recognized by subtype. |
| Gibraltar | `city` under GB scope | Review scope/territory conventions and distinguish territory vs city; not necessarily a classification error. |

Snapshot counts: 42 city-tagged records with primary subtype other than city/capital; 6 museum-tagged records with primary subtype other than museum (some are valid multilabel cases, e.g. Museum Island and botanical museums); 130 protected national monuments. These are review sets, not counts of proven errors.

## Art coverage: every country/category

See `Art/art-country-category-audit.csv`. It recreates selected-category order with all optional interests enabled, no visits, and all base groups enabled. For every country membership and available category containing >1 place, the CSV records the first six, stable ID, subtype, biome, `pop`, effective featured flag, category count and `art_status` (`named`, `queued`, `missing`). Known catalog aliases are canonicalized when checking PNG masters; related but distinct places are not treated as aliases. A locality with multiple country memberships or tags may occur in multiple rows. This is the maximum-visibility audit, not an exact recreation of every user's settings or visit history.

Refreshed snapshot after featured pass: 19,474 active places (7,748 featured), 216 catalog countries, 843 browse category/country combinations, 3,871 rows representing 3,573 unique place IDs. At capture time 215 had named art, 0 were in an active art queue, 3,358 were not covered. These numbers remain a time-stamped snapshot while artworks are changing. The full list is a **candidate pool**, not a recommendation to generate 3,358 images. Many small parks and generic cities are appropriate for generic illustration.

### Recommended next named-image priorities (examples verified absent from Art/places at audit time)

| Theme | High-value candidates |
|---|---|
| Ukraine | Lviv, Odesa, Dnipro, Zaporizhzhia, Kyiv Pechersk Lavra, Sofiyivsky Park, Carpathian National Nature Park, Podilski Tovtry, Mariinskyi Palace, Boryspil Airport. |
| Major world cities | Osaka, Lyon, Montreal, Quebec City, Edinburgh, Seville, Kraków, Strasbourg, Marseille, Houston, Dallas, Tel Aviv, Perth. The cities layer is optional, so start with genuinely recognizable skylines, not every highly linked municipality. |
| Museums | Louvre Museum, British Museum, Metropolitan Museum of Art, National Gallery London, Guggenheim Bilbao, Solomon R. Guggenheim Museum, Royal Ontario Museum, National Gallery of Canada, Olympic Museum Lausanne. Distinctive architectural exteriors, not copyrighted exhibits/artworks. Review umbrella entities separately. |
| Airports | Frankfurt, Los Angeles, O’Hare, Atlanta, Denver, Toronto Pearson, Vancouver, Zurich, Geneva, Gatwick, Rome Fiumicino, Shanghai Pudong, Bangkok Suvarnabhumi, Madrid-Barajas, Boryspil. Only prominent hubs: previous brief specified 12 named and generic for others. |
| Parks/nature | Wood Buffalo National Park, Dinosaur Provincial Park, Cairngorms, New Forest, Mistaken Point, Saguenay–St. Lawrence Marine Park, Fingal’s Cave, St Kilda, Danube Delta. |
| Ski resorts | Chamonix, Zermatt, Davos, St. Moritz, Banff, Whistler, Aspen, Vail; distinctive village/lift/mountain setting, not generic slopes. |
| Sightseeing/heritage | Stonehenge, Acropolis of Athens, Chillon Castle, Kew Gardens, L’Anse aux Meadows. Check related named artworks before generating duplicate sites (Giza pyramid complex vs Great Pyramid; Angkor vs Angkor Wat; serial UNESCO properties vs individual components). |
| Entertainment, beaches and zoos | Disneyland, Walt Disney World Resort, Bronx Zoo, San Diego Zoo, London Zoo, Coney Island, Siesta Key. No brand logos or copyrighted character artwork. |

Mecca and Al-Masjid Al-Haram may be drawn like any other place (the earlier "do not generate Mecca (owner preference)" note had no owner statement behind it; removed 2026-12-15). Some artwork proposals may already be underway in a separate batch; recheck the master and plan before requesting generation. Prioritize visually specific subjects rather than names that merely rank high.

## Recommendations for catalog / Core agents

- Separate physical entity type, administrative protection/designation, UNESCO status, and interest membership. Do not overload a single `subtype` to describe all of these. Keep existing stable IDs/user visits intact; no schema or migration changes without owner approval.
- Introduce a reproducible per-country/per-category short-list score and a small curated minimum, so prominent landmarks are not crowded out by unrelated categories in the national featured slice. Preserve the existing global score as a fallback; do not equate featured membership with rank.
- Use a category-aware ordering score: e.g. airport passenger count as primary signal when available (with data year), mountains elevation/prominence plus recognizable cultural significance, museums recognition/visitor data where license allows, parks designation/area/recognition, cities category-specific notability. Sitelinks remain a useful but imperfect tie-breaker, not a universal notion of importance. Missing numbers must never be invented.
- Establish explicit manual overrides for clearly wrong Wikidata classifications and the most important visitor sites. Verify exact entities, not names alone. Show correct primary group while permitting meaningful secondary group membership.
- Treat cover art as a separate editorial layer: protect the first 3–6 actual high-quality candidates per category/country (where recognizable, culturally appropriate and feasible), then expand. Generic art remains valid for ordinary places. Do not let an existing image determine whether a place is featured.
- Add audit regressions such as Cologne vs Cologne Cathedral, White House vs castle, São Tomé country, museum institution vs building, US historic national monument vs Nature Reserves, mountain and airport category ordering, and missing-featured key behavior. Any Core behavior change must use the project test-first pipeline. This report makes no behavior changes.
- Re-run this audit after the catalog agent completes the build and `apply_featured.py`, then before deciding the next artwork batch. Reconcile alias keys, art queue and current compressed resources. Compare the top six with and without optional interests; default Home and Global suggestions use a different membership and ordering path from a single selected category.
