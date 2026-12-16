# Probe: "Film locations" interest (read-only)

Script: `Scripts/probe_film_locations.py` (Wikidata SPARQL, CC0 only; cache in `Scripts/.cache-film/`; nothing in catalog.json or any bundle was touched).
Query: items with P31 in {film Q11424, television series Q5398426, television program Q15416, miniseries Q1259759, television film Q506240},
sitelinks >= 30, with P915 "filming location", reversed to the location items (7,592 film-location pairs, 3,076 films/series, 2,332 locations).

## Headline finding
Wikidata P915 is shallow. Most values are a country, a US state, or a big city (Game of Thrones has 10 values, all country or region level: Canada,
Spain, Scotland, Iceland, Morocco, ...; The Return of the King, The Hobbit, The Sound of Music, Gladiator: only "New Zealand", "Austria", "Malta",
"Morocco"). Only the first Lord of the Rings film and a few others list specific places (Fiordland National Park, Mavora Lakes, Mount Owen).
So a CC0-only tag would be good for Harry Potter cathedrals and castles, Star Wars (Lake Como, Dolomites, Salar de Uyuni, Fuerteventura), Mission
Impossible, Pirates, Skyfall, Dune (Wadi Rum), but would NOT contain the headline cases the owner named (Game of Thrones in Croatia/N. Ireland, The
Hobbit): those are not available at place level in Wikidata.

## (1) Counts by film threshold N (sitelinks of the film/series)
Location classes are judged only from Wikidata P31 (never by name): broad = country/state/province/region/county/city/town/commune/municipality/
neighbourhood classes; studio = film studio, sound stage, backlot; noise = street, road, station, airport, hotel, skyscraper, university, company,
stadium, square ...; want = castle, palace, country house, abbey, cathedral, church, fort, ruin, island, mountain, volcano, lake, waterfall, cave,
canyon, beach, national park, nature reserve, park, forest, glacier, bay, valley, desert, museum, garden, bridge, house, village, landmark ...

| N | films | distinct locations | want | broad | noise | studio | no coordinates | already in catalog | want and in catalog | want, not in catalog (coordinates and country present) |
|---|---|---|---|---|---|---|---|---|---|---|
| 30 | 3,076 | 2,332 | 500 | 1,140 | 589 | 57 | 45 | 345 | 92 | 408 |
| 60 | 378 | 870 | 195 | 405 | 220 | 30 | 20 | 157 | 49 | 146 |
| 100 | 19 | 62 | 7 | 43 | 8 | 2 | 2 | 11 | 1 | 6 |

(a) Live in catalog.json already: 345 of 2,332 (N=30); 235 of them are cities/countries/regions (the catalog's own city/capital/region places), 92 are
specific "want" places.
(b) Addable: every "want" place has coordinates and a country (P17), so the usual builder rules (kind/subtype/biome mapping, countries, region)
apply: 408 at N=30, 146 at N=60. Not verified by running the builder (probe is read-only); the class to kind mapping reuses the existing
interest_sets/classification code, villages and houses would need a decision.
(c) Not wanted: broad (1,140), studios (57), noise (589), no coordinates (45): about 1,830 of 2,332 locations (78 percent).

### Proposed exclusion rule
1. Location must have coordinates (P625) and a country (P17).
2. Skip by Wikidata class (P31, any depth not needed): country/sovereign state/state/province/region/county/city of any size/commune/municipality/
   neighbourhood/area; film studio, sound stage, backlot; street, road, station, airport (airports are their own interest), hotel, skyscraper,
   university building, company/organisation, stadium, square.
3. Require a specific place or natural/heritage site class (the "want" list above).
4. Location itself needs >= 10 sitelinks (drops obscure houses and residential addresses such as "3828 Piermont Drive Northeast").
5. Film side: >= 30 sitelinks (>= 60 for the stricter variant).
6. Per-film cap: a film contributes its 8 best locations (by location sitelinks); a place keeps at most 3 film titles (by film sitelinks).

Resulting tag size (want only, country present):

| film sl | location sl | cap/film | places | already in catalog |
|---|---|---|---|---|
| >= 30 | >= 5 | 8 | 334 | 74 |
| >= 30 | >= 10 | 8 | 265 (312 after adding château/chapel/bridge/house classes) | 71 |
| >= 30 | >= 20 | 8 | 184 | 65 |
| >= 60 | >= 10 | 8 | 106 | 37 |
| >= 100 | any | any | 4 | 1 |

The cap hardly matters because data is thin; the location-sitelink threshold is what sizes the tag. The 300-600 target is reachable only with
film >= 30 and location >= 5..10 (about 310-340 places). It will not reach 600 from Wikidata P915 alone, and it is dominated by UK, US, France,
Germany, Italy.

## (2) Top 40 films/series (sitelinks, locations in P915, qualifying specific places, examples)
Run `python3 Scripts/probe_film_locations.py` for the full list. Selected rows (qualifying = "want" class):
- Game of Thrones 139: 10 locations, 0 qualifying (all country/region level)
- Titanic 139: 7 / 0; Forrest Gump 138: 12 / 1 (Chippewa Square); The Godfather 133: 4 / 1 (Long Island); Avatar 122: 4 / 0; The Matrix 114: 3 / 0
- Squid Game 110: 3 / 1; Gladiator 108: 2 / 0 (Malta, Morocco); Pulp Fiction, Dark Knight, Casablanca: 0 qualifying
- The Shawshank Redemption 107: 4 / 2; The Silence of the Lambs 103: 8 / 1 (Carnegie Museum of Natural History)
- Jurassic Park 99: 2 / 1 (Kauai); Harry Potter and the Philosopher's Stone 99: 10 / 3 (Durham Cathedral, Gloucester Cathedral, Alnwick Castle)
- Interstellar 98: 4 / 1 (Cheyenne Mountain); Inception 97: 17 / 3 (pont de Bir-Hakeim, Palais Galliera)
- The Fellowship of the Ring 97: 10 / 5 (Fiordland National Park, Waiau River, Mount Owen); Return of the King 93: 1 / 0 (New Zealand)
- Pirates of the Caribbean: The Curse of the Black Pearl 91: 3 / 0
- Star Wars Episode I 91: 6 / 2 (Royal Palace of Caserta, Cassiobury Park); 2001: A Space Odyssey 90: 7 / 2 (Monument Valley)
Named franchises across all their films (locations / qualifying places / examples): Lord of the Rings 4 films, 11 / 6 (Fiordland National Park, Mavora
Lakes); The Hobbit 2 films, 1 / 0; Game of Thrones 10 / 0; Star Wars 10 films, 40 / 12 (Lake Como, Dolomites, Fuerteventura, Salar de Uyuni);
Harry Potter 8 films, 24 / 4 (Durham, Gloucester, Alnwick, Windsor Great Park); Pirates 5 films, 27 / 7 (Kauai, Hampton Court Palace, Saint
Vincent, Morne Trois Pitons NP); Mission: Impossible 7 films, 79 / 11 (Tower Bridge, Charles Bridge, Rub' al Khali); Jurassic 7 films, 21 / 5
(Oahu, Kauai); Mamma Mia 4 / 2 (Skiathos); Dune 11 / 3 (Wadi Rum, Rub' al Khali); Indiana Jones 3 films, 23 / 1; Narnia 2 films, 8 / 1
(Adrspach-Teplice Rocks); Gladiator 2 / 0; Sound of Music 1 / 0; Braveheart: not in the 30+ set with P915; James Bond: the series items have no P915,
only Skyfall (16 / 4: Hashima Island, Old Royal Naval College) among the 30+ films matched by the title search.

## (3) Country distribution (qualifying set, film >= 30, location >= 10, cap 8: 312 places)
United Kingdom 67, United States 47, France 39, Germany 20, Italy 16, Spain 13, Czech Republic 12, Canada 9, Greece 9, Ireland 8, Norway 7, Turkey 5,
Switzerland 4, Australia 4, New Zealand 3, Russia 3, Iceland 3; every other country 2 or fewer (Mexico, Romania, Japan, Hungary, Austria, Poland,
Uganda, South Korea 2 each). Heavily Europe-biased; New Zealand has 3 because LOTR/Hobbit data is country level.
(Country-level values such as "Kingdom of England" show Wikidata P17 quirks that the builder's region_countries step already normalizes.)

## (4) Film titles per place and size
Yes: Wikidata labels and QIDs only, no images or plot text, up to 3 titles per place by film sitelinks, e.g. `"filmLocations":[{"qid":"Q127367","title":"The Lord of the Rings: The Fellowship of the Ring"}]`.
Measured on the 312-place set: about 21 KB of JSON (about 67 bytes per place). That fits in details.json even at 14.73 MB (limit 15 MiB leaves about
0.6 MB), and with the planned move of details to SQLite the limit stops being an issue. No separate file needed. Titles: English label (7 of 3,076
films have no English label; the builder must skip or use a fallback). A franchise could be shown by series title (Wikidata "part of the series")
instead of per film, to avoid "Harry Potter and the Philosopher's Stone" plus "... Chamber of Secrets": a dedupe by series is a small builder step.

## (5) Licence and trademark
All inputs (P915, labels, sitelinks counts, coordinates) come from Wikidata, CC0 1.0: no attribution needed; the details line can add the usual
Wikidata source entry. No Wikipedia text, posters, stills or logos are used. Film and series titles are facts shown as plain text in a descriptive
way ("Filming location: ...") which is nominative fair use; the risk is low. Rules to keep: no logos, posters, character names or taglines,
no "official", "licensed" or "inspired by" wording, no generic art depicting film IP (no hobbit holes, castles styled like Hogwarts); App Store text
and screenshots should not use film titles or imply affiliation (add a disclaimer line to the credits like the NPS one).

## Suggested name and tagging
Tag `filmLocations`, title "Film locations", Settings description "Places where well-known films and series were shot". New place-level
items get the tag (and the normal build rules decide kind/subtype/biome/country/region); existing places that match the rule gain the tag through a
`film_set.py` step like `lake_set.py`; with a guard that never tags countries, cities, capitals, regional cities, airports. The featured flag stays
ai_featured-based (new film-only places would need AI opinions before they show up for the interest, as for waterfalls/museums). Placement at the end of
`INTEREST_ORDER`.

## Recommendation / open decision
The CC0 data supports roughly 300 to 340 place-level locations at best, none for Game of Thrones and almost none for The Hobbit. Decide whether to
(a) build it with the proposed rule (about 310 places, UK/US/France-heavy), (b) skip the interest, or (c) add a small hand-curated list
(`Scripts/film_locations.json`, Wikidata QIDs plus film QIDs chosen by the owner) to fill gaps such as Hobbiton, Dubrovnik or Giant's Causeway;
that list would still only reference Wikidata items. Nothing was built.
