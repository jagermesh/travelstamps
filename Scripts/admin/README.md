# Roampass catalog admin (local dev tool)

> **NOT WIRED UP YET.** The catalog builder does **not** apply `Scripts/overrides.json` yet. That integration will be added later by the catalog owner. Until then, edits made here are only stored in `overrides.json`; they do not change `catalog.json`, `details.json` or the app.

A local web tool for tidying catalog data by hand. Node.js + Express, plain HTML and vanilla JS. Not part of the app target.

## Start

    cd Scripts/admin && npm install   # once
    node Scripts/admin/server.js      # from the repo root; then open http://127.0.0.1:4780

Binds to 127.0.0.1 only. Port: `PORT=4790 node Scripts/admin/server.js`. Stop with Ctrl-C.

## What it does

- **Places**: search by name or id, filter by country, kind, subtype, interest, featured, has art, has details, edited by me; sort by popularity or name; paging. Click a row to edit.
- **Editor**: catalog fields (read-only), details summary and sources, art thumbnail, and your overrides: display name, subtype, interests (13 tags), region, featured (true / false / auto), retired ("remove from catalog"), note.
- **Duplicates**: reads the duplicates probe (`/private/tmp/claude-501/s/987171293061/scratchpad/duplicates-probe.md`, KEEP / drop lines of Rule A and Rule B; the Rule B-strict summary is ignored). Per group: "Merge into kept id" (writes `aliases`), "Keep both / ignore group" (writes `ignoredDuplicateGroups`), "Undo".
- **Missing art**: featured or interest places without `Art/places/wd_Q<n>.png`, by popularity. "Export list as brief" writes `Scripts/admin/out/art-wanted.md`.
- **Stamps**: the `wd:Q...` ids in the `case` lines of `Roampass/UI/PassportStampView.swift`, checked against the catalog (read-only; also warns if overrides retire or alias a stamp place).
- **Flagged**: review flags from the phone app's reviewer mode (`Documents/review-flags.json`, version 1). Load by file upload, paste, or the buttons for `imports/review-flags.json` / `imports/sample-review-flags.json` (a valid file in `imports/review-flags.json` is also loaded at start). The import is validated, kept in memory, and every upload or review-flags.json load also saves a timestamped copy `imports/import-<time>.json`. Filter by reason, country, subtype. Each card shows the snapshot taken at flag time next to the current catalog (changes in red), the note, the art thumbnail, and quick actions that write to `overrides.json` (set name, set subtype, set region, remove from catalog = `retired`, "Mark as duplicate" opens the Duplicates view for that id, with a manual merge-into-kept-id box). "Mark resolved" is stored only in `imports/resolved.json` (key id + flaggedAt), so a later import hides it. "Art brief from flags" writes the unresolved `art` flags to `Scripts/admin/out/art-flagged.md`.
- **Diff**: what overrides change versus the current catalog (id, field, before, after); "Download diff" saves JSON (`GET /api/diff`).

## Pulling flags from the phone

    Scripts/pull_review_flags.sh [device UDID or name]   # default: the owner phone

Runs `xcrun devicectl device copy from` (app data container of com.jagermesh.roampass, `Documents/review-flags.json`) into `Scripts/admin/imports/review-flags.json`. Then press "Load imports/review-flags.json" in the Flagged tab. `imports/` is git-ignored except the sample file.

## Files written

Only `Scripts/overrides.json` (atomic: temp file + rename; before each save the previous file is copied to `Scripts/admin/backups/`, last 20 kept) `Scripts/admin/out/` (art briefs, thumbnails) and `Scripts/admin/imports/` (import copies, `resolved.json`). It never writes `catalog.json`, `details.json` or anything under `Roampass/`.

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

- `null` means "no override, keep the catalog value". `interests: null` keeps the catalog tags; `[]` clears them. Valid tags: lighthouses, castles, mountains, diveSites, caves, capitals, cities, beaches, skiResorts, sacredPlaces, airports, entertainmentParks, zoosAndGardens.
- `feat: null` is automatic. Note the catalog stores `feat: false` for non-featured places and no key for featured ones.
- `aliases`: the dropped id is merged into the kept id (the kept id must not itself be an alias).
- `ignoredDuplicateGroups`: the KEEP id of each probe group marked "not a duplicate".
- `note` is for the owner only and is never applied.

## Rule for the builder (to be implemented)

The catalog builder is meant to apply `overrides.json` on every rebuild, so hand edits survive: overridden fields win over rebuilt values, `retired` places become `retired: true` tombstones, aliased ids are folded into the kept id. **This is not implemented yet.**

## Security

127.0.0.1 only, no CORS, requests must carry the local Host header, writes accept `application/json` only (64 KB limit, 5 MB for flag import), ids are validated against the catalog, all output is built with `textContent` (no `innerHTML`), CSP forbids inline scripts. The only subprocess is `sips -Z 480 <png> --out <png>` for thumbnails, with a fixed argument list and an id-validated path.
