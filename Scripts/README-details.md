# Place details builder

`Scripts/build_details.py` builds `Scripts/data/details.sqlite` (via `Scripts/details_store.py`; each row is one record in the format of Core `PlaceDetails`:
`{"details": {"wd:Q…": {…PlaceDetails…}}}`) for the places in `Scripts/data/catalog.json`.
Python 3 standard library only.

## Rerun

    python3 Scripts/build_details.py            # build (resumable, idempotent)
    python3 Scripts/build_details.py --selftest # fixtures: Wikidata units, Wikipedia cleaning, NPS parsing
    ./Scripts/check.sh --filter DetailsDataTests

Every HTTP response is cached gzip-compressed in `Scripts/.cache-details/` (git-ignored), so an interrupted
run resumes where it stopped and a rerun after a catalog change only fetches new places. Delete that folder
to force a refresh. Requests are paced at 1 per second with a descriptive User-Agent, 3 retries, 60 s timeout.
A full cold run is ~850 requests (about 15 minutes). The script prints a coverage report at the end.

## Sources and licences

| Source | Used for | Licence | Attribution written to `sources` |
|---|---|---|---|
| Wikidata (`wbgetentities`) | shortDescription, inceptionYear, website, areaSquareKm, elevationMeters, annualVisitors, unescoYear, managedBy, phone, email, wikipediaURL | CC0 1.0 | `Wikidata / CC0 1.0 / https://www.wikidata.org/wiki/<QID>` |
| English Wikipedia intro (MediaWiki extracts API) | summary (<= 900 chars, whole sentences, text otherwise unaltered) | CC BY-SA 4.0 | `Wikipedia / CC BY-SA 4.0 / <article URL>` |
| NPS Data API (optional) | hours, fees, phone, email, address for US national places | US public domain | `National Park Service / Public domain (US Government) / https://www.nps.gov/<parkCode>/` |

Nothing else (no OpenStreetMap, Google, Protected Planet). The app must show the sources next to the data.

Own text (owner decision 2026-12-25): an entry of `owner_landmarks.json` may carry `details` (our own text with the source `Roampass / Original text`, empty url), which `details_store.save` puts in place of the fetched record, so no rebuild brings the Wikipedia / Wikidata fields back (today only Massanutten, whose Wikipedia article is the census-designated place).

Owner corrections (2026-12-25): `details_blocklist.json` lists fields to `drop` and values to `set` per place, and `details_store.save` applies both, so every writer (`apply_facts.py` too) keeps them. `dropValue` removes a field only while it has the listed wrong value. `dropArticle` (2026-12-26) removes `wikipediaURL`, `summary` and the Wikipedia credit together while a record links an article about a different object.

## NPS data (optional)

Get a free key at https://www.nps.gov/subjects/developer/get-started.htm and pass it in the environment only;
never write it into a file or commit it:

    NPS_API_KEY=xxxxxxxx python3 Scripts/build_details.py

Without the variable the NPS step is skipped with one printed note. With it, parks are matched to US `national`
places by exact or normalized name (designation words and accents ignored, unique matches only); unmatched NPS
parks are printed so an alias can be added to `match_nps` if needed. NPS phone and email replace the Wikidata ones.
The NPS response is cached under the key `nps-parks`; delete the cache folder to refetch.
