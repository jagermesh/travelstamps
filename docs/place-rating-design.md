# Roampass: composite place rating and editorial curation

**Status:** proposed design for discussion and dry-run experiments; not an implementation task or approval to alter the catalog or user data. See [the catalog/art audit](art-catalog-audit.md) for the current selection algorithm and concrete classification findings, and [ranking probe](ranking-probe.md) for the earlier featured-score experiment.

## 1. Goal

Replace reliance on the Wikidata sitelink count (`pop`) with an explainable, repeatable Roampass rating from 0 to 10. The rating should reflect tourism relevance, cultural and natural significance, distinctiveness, and importance within a country, while accommodating the very different meanings of importance for airports, mountains, cities, museums and parks.

The same inputs should help rank Explore results, select meaningful featured places across categories and countries, and generate a prioritized named-art queue. These are distinct editorial decisions: a high score is not an automatic featured flag or an unconditional requirement to commission art.

No live app requests. Build offline-ready catalog assets with scripts and let the existing local catalog admin review the results. No IDs, visits, iCloud schema or public-facing app behavior change until approved and implemented through the normal project pipeline.

## 2. Source policy and signals

The builder may only query and retain evidence from sources permitted by AGENTS.md. Deriving a new score from a restricted data source does not in itself make automatic retrieval, use, storage or redistribution permissible. No Google Places, TripAdvisor, Booking, restricted review data, search-result scraping, OpenStreetMap, Protected Planet or unlicensed photos. Do not add a network dependency to the iOS app.

Candidates below are **not blanket approval** of all endpoints or fields: confirm each particular dataset, API terms, attribution and redistribution rights before enabling it. Ask the owner before introducing a source not already authorized by project policy.

| Candidate evidence | Intended use | Caveats |
|---|---|---|
| Wikidata CC0: sitelinks, identifiers, population, elevation, prominence, area, visitor/traffic counts, inscriptions and designation | Entity matching; baseline recognition and type-specific factual signals | Preserve dates, units, statements and qualifiers; distinguish missing from zero; treat outdated metrics as lower confidence. |
| Wikimedia pageview aggregates and eligible link statistics | Interest over a rolling 12 months across a consistent set of language editions | Use permitted API/dumps, cache results, record the exact period and policy. Normalize language-size and seasonal differences where useful. Article views are not visitor counts. Disambiguation and redirects must be handled. |
| Wikivoyage article/link coverage and eligible article metadata | Travel interest and destination-context evidence | Verify reuse/attribution and share-alike obligations; do not copy article text or treat absence as a negative fact. |
| Wikipedia presence and eligible metadata | Recognition, context | Sitelinks, incoming links and pageviews are correlated; avoid counting them as independent importance signals. No unattributed copied text. |
| Wikimedia Commons category/media counts, where supported | Weak proxy for public interest/recognizability | Counts are highly skewed and reflect contributor coverage and category structure, not tourist demand. No redistribution of images without individual rights review. |
| NPS public-domain official data, permitted visitor statistics | US park visitation, designation and area | Check year, scope and exact park unit. A park system total is not an individual site count. Credit NPS. |
| Other explicitly authorized open/public-domain official data | Airport passenger flows, municipal population, protected areas, official museum visitation, etc. | Confirm actual license and terms for each dataset and endpoint. Natural Earth or GeoNames require applicable owner approval before use beyond already permitted sources; GeoNames attribution must be addressed if approved. |

Only keep data necessary for the ranking and its explainability. Maintain a source registry (name, URL, licence, explicitly allowed fields, retrieval policy, attribution, units, update cadence) and per-observation provenance (stable place ID, source, metric, value, date/period, retrieval time, quality and matching notes). No licensed prose or photographs in the ranking output. Cache only what is permitted; use bulk datasets where available, throttled/incremental requests, retries with backoff, and explicit query budgets.

## 3. Five component ratings

Every component is a numeric score in [0,10] when enough evidence exists; otherwise it is unknown. These are editorial estimates, not scientific measurements or actual visitor review ratings.

| Component | Meaning |
|---|---|
| Recognition | How well known the specific place is nationally/internationally. |
| Travel Interest | Whether it is a destination travelers actively seek out, as supported by relevant evidence. |
| Significance | Historical, cultural, geographical, ecological or infrastructural importance appropriate to its type. |
| Uniqueness | How distinctive the place itself is: landscape, architecture, cultural context or unusual characteristics; not simply whether named artwork already exists. |
| Regional Importance | Local or national importance relative to its country and category. |

Example initial weight hypotheses (sum to 100%). Calibrate against a reviewed benchmark set instead of presenting these as established facts.

| Type/profile | Recognition | Travel Interest | Significance | Uniqueness | Regional Importance |
|---|---:|---:|---:|---:|---:|
| Mountains | 20 | 15 | 25 | 30 | 10 |
| Airports | 20 | 5 | 50 | 10 | 15 |
| Historic sites | 20 | 25 | 30 | 15 | 10 |
| National parks | 15 | 30 | 20 | 25 | 10 |
| Cities | 20 | 30 | 20 | 10 | 20 |
| Museums (initial proposal) | 20 | 30 | 30 | 10 | 10 |
| General landmark fallback (initial proposal) | 25 | 25 | 25 | 15 | 10 |

### Type-specific evidence

- **Mountains:** elevation, prominence, national/continental high point, mountaineering recognition, landscape distinctiveness; compare with mountains, not cities. Elevation by itself is not tourism interest.
- **Airports:** recent annual passenger traffic, connectivity (only when available from permitted sources), hub role; architecture/uniqueness as a separate small signal. No conflation of throughput with sightseeing value.
- **Parks/reserves:** attendance, designation, ecological significance, area within comparable park type, distinctive natural features; separate natural and historic protected places. A small park can outrank a large one locally.
- **Historic sites/castles/cathedrals:** cultural significance, heritage status, age where relevant, architectural recognition and travel interest; separate castle/palace/museum/place type rather than assuming older is always better.
- **Cities:** travel interest, heritage, role as a regional or national center, population and recognition. Avoid population-only ranking and compare the city rather than a monument within it.
- **Museums:** eligible visitation, recognition, specific venue significance, and travel interest. Distinguish institutions and individual visitable buildings. No copyrighted collections/images in the data or artwork.
- **Other interests:** select relevant profile for beaches, caves, zoos/gardens, ski resorts, dive sites, bridges, etc.; use fallback and lower confidence until enough examples are reviewed. Optional interests remain explicit settings, not inferred from score alone.

## 4. Global and country ratings, normalization and missing data

Produce both `globalScore` and `countryScore` (for every relevant country membership). A place with multiple countries can have multiple country scores but one stable place ID. Keep objective normalized recognition and geographic significance separate from local percentile rank. Global sort must not simply compare raw within-type percentiles across incomparable types: use calibrated common anchors and cross-type benchmark pairs. Country sort should give regional gems a fair opportunity without giving every ordinary place in a small country a perfect rating.

Proposed method:

1. Normalize skewed numeric metrics (e.g. logarithm for counts; validated units), take robust percentiles within comparable type cohorts, and use fixed/versioned global reference anchors or bounded calibration for cross-type comparability.
2. Compute components from their applicable evidence, reducing correlation/double counting (e.g. Wikipedia sitelinks, backlinks, pageviews, and Commons counts). Use quality and freshness weighting. Preserve raw components separately so a future formula can be recomputed without new downloads.
3. For a component aggregation, use a weighted mean over valid evidence only. Never impute missing evidence as zero. Guard against overconfident high ratings from one surviving favorable signal: establish minimum effective weight, shrink weak estimates toward a conservative type prior, and expose uncertainty. A score can be absent when evidence is insufficient.
4. Build global score from calibrated components. Build country score from a versioned blend of global score, country/category percentile and verified regional importance. Small cohorts should blend toward a larger cohort or global estimate; do not grant first-of-two automatically a 10. Preserve multi-country membership.
5. Bound scores to [0,10]. Store sufficient internal precision for ordering; use rounded values for display only. Deterministic tie-breakers (e.g. score, approved legacy `pop`, stable ID). Version the normalization population, weights and input snapshot. Do not make scores change drastically just because unrelated catalog entries were added.

Illustrative desired relationships, **not calculated scores and not data to seed the catalog**:

| Place | Example global | Example country |
|---|---:|---:|
| Eiffel Tower | 10.0 | 10.0 |
| Yosemite | 9.8 | 9.9 |
| Hoverla | 5.8 | 9.9 (Ukraine) |
| Letchworth State Park | 6.2 | 8.5 (US) |
| First Landing State Park | 4.5 | 7.2 (US) |
| Sofiyivsky Park | 5.3 | 9.4 (Ukraine) |

### Confidence

Record an explicit confidence metric (e.g. normalized 0–1) with evidence coverage, independent sources, freshness, match quality and reliability. Suggested rank quality is not the same as the factual certainty of a particular metric. Use `null` for unknowns; expose coverage/unknown signals in the admin. Low-confidence candidates should be flagged for manual review rather than unfairly suppressed, rewarded, or treated as known unpopular.

## 5. Reuse the existing local admin and overrides

The project already has a local Node/Express admin at `Scripts/admin/` (see [README](../Scripts/admin/README.md)). It can search/filter places, inspect art/details, edit overrides, compare diffs, review imported flags, and export missing-art lists. Do **not** create another admin app. The README currently states `Scripts/overrides.json` integration into the catalog builder is not implemented yet; confirm current implementation when picking up this task. Do not assume admin edits are already applied to production catalog data.

Use the **existing `Scripts/overrides.json` file** (versioned schema, keyed by stable place ID) as the only durable owner-curated override store. Extend it, subject to design review, rather than creating a separate manual rating file. Keep automatic score data and evidence in a generated rating cache/artifact, not in overrides. Preserve existing name, subtype, interests, region, feat, retired, note, aliases, and ignoredDuplicateGroups behavior and all existing entries. New optional fields might include `globalScore`, country-score map, component overrides, rating profile override, artist priority override, and rationale/notes; null/absent means automatic. Do not overwrite existing overrides during rating rebuilds. A numeric override of 0 is distinct from null. Scope explicit country overrides only to valid country memberships. Validate ranges and references; show invalid/inconsistent inputs rather than accepting them silently. Keep audit dates and rationale for manual numeric changes.

Admin additions to propose:

- **Place list:** sorting/filtering by calculated and effective global score, country score, confidence, category, source coverage, missing/stale evidence, missing artwork and rank change. Compare old `pop` and new calculated ranking side by side.
- **Place editor:** see component breakdown, weights/profile, raw metric/date/source/link, unknown values, confidence, computed scores, effective scores, manual overrides, and note. Set/reset global/country/component override without editing generated files; distinguish manual values visibly.
- **Rating review:** per-country/category top lists and old-vs-new ranking deltas, especially questionable type assignments and low-confidence high ranks. Dry-run previews of candidate featured and art queue, with rejected/accepted decisions captured in the existing overrides if the owner chooses.
- **Missing art:** extend current export to use score and regional/category coverage rather than just `pop`; display existing/queued/alias art and direct stable ID. Allow curator to mark visually uninteresting or duplicate-related site as low priority without changing its tourist rating. Never overwrite existing art automatically.
- **Diff and backups:** extend existing atomic save, backup and diff mechanism. Show changes to both manual overrides and derived output. Preserve local-only security boundary; no external server writes or app build dependencies.

The ranking engine belongs in `Scripts/`, not in the admin JavaScript or iOS code. The admin is the review/edit/preview interface; a reproducible CLI generates exactly the same result from the same inputs. If adding a local admin action to run an offline preview, constrain it to an explicit allowed script and validated options; do not pass arbitrary commands from browser input. Network refresh is a separate explicit operation with a budget and log.

## 6. Separate rating, featured and art decisions

- **Rating** asks how relevant/important the place is, under clearly documented dimensions.
- **Featured** asks whether to recommend/show it by default. Use country and category coverage, meaningful minima, existing scope/interest settings, policy and manual flags. Keep the existing featured policy during initial shadow runs; revise separately after validation. Do not inflate the score just to force a place into featured.
- **Explore ordering** can use global or country score according to selected scope after approval; use a single Core implementation shared by screens, and keep stable tie-breakers. Match existing category, visited-state and search semantics, unless an explicit product decision changes them. No new user settings or data migration implied here.
- **Art priority** asks where named original artwork will contribute most: high global score, high country/category rank, likely Suggested Places visibility, no usable master or alias, recognizable distinctive landscape/architecture, cultural appropriateness and manual curation. A large airport with a generic terminal may not need art despite high infrastructural significance. Protect top 3–6 candidates in each relevant country/category only where there is a genuinely recognizable subject. Keep generic art valid and do not generate images just because a score is high. Check current art plans and aliases to avoid duplicates; respect the existing owner preference not to generate Mecca.

The art queue should be deterministic, export stable ID, country, category, scores/confidence, reason, visual specificity, art/queue status, and recommended priority. Generate a shortlist, not automatic bulk commissions.

## 7. Build design

Suggested CLI responsibilities (names are proposals, not current files):

1. `collect_rating_signals.py`: explicitly permitted source collection, cached incremental retrieval, resumable per-source checkpoints, rate limits and logs. No external requests in app target. Report coverage, failures, fresh/stale/unknown values and unverifiable matches.
2. `compute_place_ratings.py`: offline deterministic computation from the catalog snapshot, evidence cache, versioned weights/calibration and existing overrides (resolve aliases and manual subtype/profile corrections first). Preserve IDs and source provenance, no changes to user data. Produce calculated and effective ratings plus machine-readable explanation for admin access. Keep raw `pop` for diagnostics/fallback. After builder/override integration, export approved compact score fields into the bundled catalog only through explicit apply step (no direct hand edit).
3. `rating_probe.py`: read-only shadow comparison. Report old and new top six per country/category, global top examples, major rank gains/drops, missing evidence, dubious classification, confidence, coverage and art gaps. Use a representative benchmark set and human review, including countries with very few entries and multiple-language cases.
4. Apply featured and art-shortlist generation as separate policy steps after rating output. `apply_featured.py` currently handles actual featured flags; avoid changing it during the first probe and preserve the manual `feat` override once wired up.

Version and record source snapshot, formula/profile, cohort/calibration, manual override version, and generation date. Prefer a small compact final app payload and retain detailed evidence locally for admin/audit. Every required data source and derived attribute must satisfy current project licensing and attribution rules. Missing or failed retrieval must not silently replace a previous valid observation with zero. Use atomic generated-file writes and preserve the previous successful result. Backfills should be resumable and incremental, not a full 20,000-place multi-API crawl every run.

## 8. Rollout and acceptance checks

1. Audit source permissions and measure actual signal coverage. Start with existing permitted local facts and sitelinks, plus any independently approved Wikimedia aggregate source. Run a sample on US, Ukraine, Switzerland, UK, Japan and a few small countries covering different categories. Do not launch an unlimited crawl or catalog rewrite.
2. Create an editorial benchmark (reviewed positive/negative pairs, global and local importance) and tune weights. Compare top results before and after, e.g. Yosemite vs a city of little tourism relevance, Atlanta/O'Hare vs a minor regional airport, Hoverla within Ukraine, significant historic US monuments vs nature reserves, famous museums, recognized regional state parks and heritage cities. Use human judgment as validation, not an opaque LLM-generated number as the only evidence.
3. Expand dry run across the full catalog, review coverage, outliers and per-category diversity in admin. Show a histogram, top ranks, category/country gaps and rank deltas; verify reported uncertainty when inputs are sparse. Keep previous ranking intact until review.
4. Integrate persistent overrides and approved score outputs, after the owner approves schema and ranking policy. Re-run with the same inputs and verify byte-identical ordering and reproducibility. Validate no unintended catalog ID/alias or visit migration.
5. Any Core behavior change follows AGENTS.md: separate test-writer before implementation, independent review, `./Scripts/check.sh`, simulator build as appropriate. Tests should cover global vs country ranking, multiple country memberships, missing values, confidence, tiny cohorts, deterministic ties, legacy catalogs without scores, explicit 0 overrides vs null, alias handling, preserved featured decisions, and category-aware interest ordering.
6. Only after validation and explicit adoption use the new scores for Explore, then generate prioritized art briefs through the existing admin.

**Decision to make before implementation:** whether to first build an offline ranking prototype using currently authorized inputs (recommended), or to approve and add specific external open-data sources up front. Initial weights, threshold/calibration and score storage schema are proposals for benchmark review; no production behavior change is authorized merely by this brief.
