# Rating prototype (stage 1, offline)

Implements stage 1 of `docs/catalog-algorithms-final.md`: a deterministic `rating` / `crating` / `confidence` per place from
**Wikidata only** (CC0) plus fields already in `catalog.json` / `details.json`. Nothing here changes the catalog, the app or any
existing script; outputs go to `Scripts/ratings/` and the review report to `docs/rating-prototype-report.md`.
Standard library only, Python 3. No pageviews, no Wikipedia API, no GeoNames, no other site.

## Run

Use a frozen copy of the inputs so a concurrent catalog rebuild cannot change them mid-run (every output records the sha256):

    S=/private/tmp/claude-501/s/987171293061/scratchpad/rating-input     # copy of catalog.json + details.json
    python3 Scripts/rating/collect_signals.py --catalog $S/catalog.json --details $S/details.json   # network; resumable
    python3 Scripts/rating/compute_ratings.py --catalog $S/catalog.json --details $S/details.json [--freeze]
    python3 Scripts/rating/selfcheck.py       --catalog $S/catalog.json --details $S/details.json
    python3 Scripts/rating/report.py          --catalog $S/catalog.json --details $S/details.json

Without `--catalog/--details` the scripts read `Roampass/Resources/*.json`; `signals.json` must have been collected for the same
catalog (sha256 is checked).

## Pieces

- `collect_signals.py`: SPARQL batches of 200 ids (sitelinks per Wikipedia/Wikivoyage project; P1174, P3872, P2044, P2660,
  P2046, P2048, P2043, P4511, P571, P1435, reverse P610; P1082 for cities; Seven Summits / eight-thousanders set). User-Agent
  `RoampassRatingProbe/1.0`, strictly sequential, >= 2.5 s between requests, exponential backoff on 429/5xx, honours
  Retry-After. Every raw response is cached with its fetch date in `Scripts/ratings/cache/<job>/`; a rerun never refetches.
  If throttled, just run the same command again (resume). Output: `Scripts/ratings/signals.json`.
- `compute_ratings.py`: components R, T, S, U (spec 3.3), confidence (3.5), shrink, caps, delta, floors, rounding, manual
  override (3.4), fallback by `pop` percentile within subtype, `crating` with the regional term (3.6), airport `skey` (4.5).
  Percentiles use the frozen reference `Scripts/ratings/reference_v1.json` (created once with `--freeze`; `--refreeze` replaces it).
  Writes `ratings.json` (compact per place) and `breakdown.json` (components, weights, signals, trace). No timestamps, so two runs are
  byte-identical. Reads `Scripts/overrides.json` if it exists (rating, crating, ratingDelta, tier golden); it does not exist now.
- `selfcheck.py`: schema, ranges, NaN, floors/caps, monotonic sanity, rank correlation, determinism (two runs compared with each other and with the files).
- `report.py` + `pairs.json` + `report_notes.md`: builds `docs/rating-prototype-report.md` (Russian).

## Stage 1 simplifications (stated, not hidden)

- R = 10 * Q(log10(1 + Wikipedia sitelinks)); the pageview term is absent (not approved). Language spread (how many of en, de, fr, es, it,
  ja, zh, pt, ru, uk have an article) is stored for diagnostics only.
- `crating` uses R_c = R (no country-language pageviews yet); only the regional-percentile and flags part of 3.6 is applied.
- Wikivoyage presence is read from the Wikidata sitelinks only (1.0 en page, 0.5 other language, 0 none).

## Pageviews (bulk dumps, CC0; collector ready, download NOT run by this agent)

    python3 Scripts/rating/collect_titles.py --catalog $S/catalog.json         # done: titles.json, country_langs.json (Wikidata)
    python3 Scripts/rating/collect_pageviews.py --dry-run --user-agent RoampassRatingProbe/1.0          # HEAD checks only
    nice python3 Scripts/rating/collect_pageviews.py --user-agent RoampassRatingProbe/1.0 --confirm-download > Scripts/ratings/pageviews.log 2>&1 &
    python3 Scripts/rating/compute_ratings.py --catalog $S/catalog.json --details $S/details.json --pageviews on --freeze
    python3 Scripts/rating/selfcheck.py --catalog $S/catalog.json --details $S/details.json --pageviews on
    python3 Scripts/rating/report.py --catalog $S/catalog.json --details $S/details.json

One monthly file at a time is streamed through memory (about 4-6 GB each, 53.7 GB for the 12 months 202512-202611) and only the filtered rows
are kept in `Scripts/ratings/cache/pageviews/month-YYYYMM.json` (a few MB each); finished months are skipped on rerun. `--pageviews on`
writes to `Scripts/ratings/pv/` with its own frozen reference (`reference_pv_v1.json`); without the flag the Wikidata-only outputs
are unchanged and reproducible. Integration: R = 10*(0.6*PVs + 0.4*Q(sitelinks)), PVs = mean of the three best per-language percentiles
(en, de, fr, es, it, ja, zh, pt, ru, uk); crating uses R_c = 0.5 R + 0.5 * 10 * best local-language percentile. Caveat: views arriving
through a redirect title are not attributed to the article. The pv path was tested only with synthetic data in the scratchpad.

Note: `titles_pageviews_run.json` is the title set that was actually used to filter the dumps (copy of titles.json at that time); compute with
`--pageviews on` reads it, so places added to the catalog later have no pageview signal (R falls back to sitelinks only) instead of a false zero.
