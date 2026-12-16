# Roampass catalog admin (local dev tool)

> **Wired up.** The catalog builder applies `Scripts/overrides.json` on every rebuild (after duplicate removal, before the castle/lighthouse tag cleanup); `feat` overrides are applied by `Scripts/apply_featured.py`, and ignored duplicate groups are skipped by `dedupe_places.py`. A missing or empty file changes nothing (catalog byte-identical apart from `generatedAt`). Apply edits with `python3 Scripts/build_catalog.py && python3 Scripts/apply_featured.py`.

A local web tool for tidying catalog data by hand. Node.js + Express, plain HTML and vanilla JS. Not part of the app target.

## Start

    cd Scripts/admin && npm install   # once
    node Scripts/admin/server.js      # from the repo root; then open http://127.0.0.1:4780

Binds to 127.0.0.1 only. Port: `PORT=4790 node Scripts/admin/server.js`. Stop with Ctrl-C.

## What it does

- Russian places are scored like any other (no data exclusion); the app hides them from the Global list by a scope rule.
- **Places**: search by name or id, filter by country, kind, subtype, interest, featured, has art, has details, edited by me; sort by popularity or name; paging. Click a row to edit.
- **Editor**: catalog fields (read-only), details summary and sources, art thumbnail, and your overrides: display name, subtype, interests (18 tags), region, featured (true / false / auto), retired ("remove from catalog"), note.
- **Duplicates**: reads the probe from `Scripts/admin/data/duplicates-probe.md` (written by `python3 Scripts/probe_duplicates.py`; `DUPLICATES_PROBE=<path>` overrides it; if it is missing the tab shows the regenerate command). The main view compares one group at a time in neutral panels (A, B, and C for the rare 3-place groups) with name, ids (Wikidata / Wikipedia links), kind, country, region, coordinates and distance, interests, sitelinks, AI / old featured, art, summary, live-in-catalog or "not in catalog", and a difference line. A small badge marks the probe's suggested keeper and why. Each panel has "Keep this one" (merge the others into it: writes `aliases[other] = this`); below: Keep both (writes `ignoredDuplicateGroups`), Skip, Undo (removes either decision, in any direction), Prev / Next, counter "N of M". Keys: 1 / 2 / 3 keep that panel, B keep both, S skip, J / K or arrows prev / next. Filters: status, rule, only where both are live. "All groups" is the dense table. A drop id that is not a live catalog place only records an alias.
- **Missing art**: featured or interest places without `Art/places/wd_Q<n>.png`, by popularity. "Export list as brief" writes `Scripts/admin/out/art-wanted.md`.
- **Stamps**: the `wd:Q...` ids in the `case` lines of `Roampass/UI/PassportStampView.swift`, checked against the catalog (read-only; also warns if overrides retire or alias a stamp place).
- **Flagged**: review flags from the phone app's reviewer mode (`Documents/review-flags.json`, version 1). Load by file upload, paste, or the buttons for `imports/review-flags.json` / `imports/sample-review-flags.json` (a valid file in `imports/review-flags.json` is also loaded at start). The import is validated, kept in memory, and every upload or review-flags.json load also saves a timestamped copy `imports/import-<time>.json`. Filter by reason, country, subtype. Each card shows the snapshot taken at flag time next to the current catalog (changes in red), the note, the art thumbnail, and quick actions that write to `overrides.json` (set name, set subtype, set region, remove from catalog = `retired`, "Mark as duplicate" opens the Duplicates view for that id, with a manual merge-into-kept-id box). "Mark resolved" is stored only in `imports/resolved.json` (key id + flaggedAt), so a later import hides it. "Art brief from flags" writes the unresolved `art` flags to `Scripts/admin/out/art-flagged.md`.
- **AI opinions** (Places columns, group "AI opinions"): read-only values from `Scripts/opinions/claude-sonnet.json` and `gpt-6.2.json` (key `places`: id -> `f`, `rg`, `rgc`, `rc`, `rcc`, `conf`, `n`), reloaded when a file changes, never written. Columns: per model featured opinion (tick / dash), global, category, country and country+category ratings, confidence; plus "Models agree on featured" and "Old featured" (catalog `feat`). Default visible: Claude f, GPT f, Old featured. Toolbar filters: Claude featured, GPT featured, Models agree. The model notes (`n`) show in the place editor.
- **AI featured (final flag)**: the grid's editable "AI featured" column (second by default) shows the final flag: catalog `ai_featured` if present, else `Scripts/opinions/ai_featured-preview.json` (`ai_featured`), else the old `feat`. Extra columns: AI rating (`ai_rating` / `ai_rating`), AI confidence (`ai_confidence` / `ai_confidence`), Needs review (`ai_review` / `needs_review` plus `review_reason`), "AI featured differs from old featured", and the read-only Old featured, Claude and GPT opinions. Toolbar filters: AI featured, Needs review, AI differs from old.
  - **What the checkbox writes:** a `feat` override (true / false, ↺ clears it) in `Scripts/overrides.json`. **Overrides win over `ai_featured`, and `apply_overrides.py` / `apply_featured.py` apply the same `feat` override to the old `feat` flag too (true today).** So one override changes both the AI featured value and the old featured value in the rebuilt catalog; the old value shown in the "Old featured" column is the catalog value before overrides.
- **Review queue**: places with `needs_review`, sortable, filter by reason, with both models' notes and Set featured On / Off (same override as above). Nothing is excluded or deleted automatically.
- **Diff**: what overrides change versus the current catalog (id, field, before, after); "Download diff" saves JSON (`GET /api/diff`).

## Pulling flags from the phone

    Scripts/pull_review_flags.sh [device UDID or name]   # default: the owner phone

Runs `xcrun devicectl device copy from` (app data container of com.jagermesh.roampass, `Documents/review-flags.json`) into `Scripts/admin/imports/review-flags.json`. Then press "Load imports/review-flags.json" in the Flagged tab. `imports/` is git-ignored except the sample file.

## Files written

Only `Scripts/overrides.json` (atomic: temp file + rename; before each save the previous file is copied to `Scripts/admin/backups/`, last 20 kept) `Scripts/admin/out/` (art briefs, thumbnails) and `Scripts/admin/imports/` (import copies, `resolved.json`). It never writes `catalog.json`, `details.sqlite` or anything under `Roampass/`.

## overrides.json format

    {
      "version": 1,
      "places": {
        "wd:Q243": {
          "name": "display name or null",
          "subtype": "string or null",
          "interests": ["castles", "cities"] or null,
          "region": "string or null",
          "feat": true | false | null,
          "retired": true | null,
          "note": "free text or null"
        }
      },
      "aliases": { "wd:Qdropped": "wd:Qkept" },
      "ignoredDuplicateGroups": ["wd:Qkept", "..."]
    }

- `null` means "no override, keep the catalog value". `interests: null` keeps the catalog tags; `[]` clears them. Valid tags: lighthouses, castles, mountains, diveSites, caves, capitals, cities, beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens, museums, lakes, unesco, regionalCities.
- `feat: null` is automatic. Note the catalog stores `feat: false` for non-featured places and no key for featured ones.
- `aliases`: the dropped id is merged into the kept id (the kept id must not itself be an alias).
- `ignoredDuplicateGroups`: the KEEP id of each probe group marked "not a duplicate".
- `note` is for the owner only and is never applied.

## Rule for the builder (to be implemented)

The builder applies `overrides.json` on every rebuild: `build_catalog.py` calls `apply_overrides.apply` (applied: `name`, `subtype`, `interests`, `region`, `retired` tombstones, `aliases`), `dedupe_places.py` reads `ignoredDuplicateGroups`, and `apply_featured.py` applies `feat` (it also changes the old `feat`). `note` is never applied. Command: `python3 Scripts/build_catalog.py` then `python3 Scripts/apply_featured.py`, then a new app build.

## Security

127.0.0.1 only, no CORS, requests must carry the local Host header, writes accept `application/json` only (64 KB limit, 5 MB for flag import), ids are validated against the catalog, all output is built with `textContent` (no `innerHTML`), CSP forbids inline scripts. The only subprocess is `sips -Z 480 <png> --out <png>` for thumbnails, with a fixed argument list and an id-validated path.
