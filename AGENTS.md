# Roampass: universal rules (always)

Roampass is a global "passport" for visited parks, protected areas and landmarks. Native SwiftUI, iOS 17+, English UI, no third-party packages, no backend. Architecture: `docs/architecture.md`. Art direction: `docs/art-style.md`. Read both before touching data or visuals.

**Git (hard):** without an **explicit** ask in **that same user message**, do none of:

- `git add` / `git commit` / `git push` / force anything;
- delete branches, tags or worktrees, a remote branch, `gh pr` / `gh api` deletes;
- `git reset --hard`, `git checkout --` / `git restore` that discards work, `git clean`, rebase / squash onto shared branches.

Leave edits **unstaged**. "Done", "recheck", "this is not a bug", reverting a mistaken approach or the end of a task is not permission to commit, push or delete a branch: ask first and wait. Subagents never touch git state. Narrow exceptions, only when the same message asks for them: "commit" may commit; "create PR" may commit what belongs in the PR and push the branch when nothing blocks and there is no doubt (`docs/agent-protocols/create-pull-request.md`, "Proceed or ask"); "delete branch X" may delete that branch. The one local git action the pipeline itself allows is step 0 (merging the base into the working branch, never a push).

**Comments in code are English.** UI copy is English.

**Tests first (hard):** a change to `Core` behavior (models, catalog, search, scoping, stats, merge rules, stamps logic) needs a Swift Testing test under `Tests/RoampassCoreTests/` that fails without the change and passes with it. The test is written before the production change, from the task text and not from a planned fix, in a separate context (the `test-writer` subagent). The implementer never changes, deletes, skips or loosens a test; a disputed test goes back to the test writer. After the suite is green the tests are reviewed by someone who did not write them. At most **four** writer/reviewer rounds. Run the suite with `./Scripts/check.sh`.

**Checks:**

- `./Scripts/check.sh`: the quick check (lint, parse, the whole test suite). Run after every fix round.
- `./Scripts/check.sh --build`: also the build (and, where it exists, the self-test). Run before reporting DONE.
- One focused test: `swift test --disable-xctest --filter <TestName>`. Run only the tests for your change plus the existing classes that cover the files you touched, unless the whole suite is fast.

**Backlog:** mode `product` (see `docs/agent-protocols/backlog.md`). `product`: one `support/BACKLOG.md` for the whole project. `branch`: one `docs/backlog/<branch>.md` per task branch. `both`: the branch file for the task, the product file for what outlives it. Every question and assumption is written there **before** it is asked; every decision goes under its question with the date; nothing lives only in the chat.

**Agent pipeline (summary; full rules in `docs/agent-protocols/agent-pipeline.md`, read it before implementing a change):** write the steps as a visible checklist first and tick each, or mark it `skipped: <reason>`. One orchestrator runs independent agents, each in a fresh context, one after another: (1) `test-writer`, confirm red; (2) `developer`, green; (3) `code-reviewer`; (4) `docs-reviewer`, only for user-visible changes; (5) `test-reviewer`. Send back only real bugs, security holes, perf problems, rule breaks and empty assertions, at most 4 rounds per pair. The orchestrator does not write or review code or tests, with one allowance: a trivial fix (typo, label, comment, obvious one-liner; never tests and never anything listed under "Never a small fix") in files no agent is working on, named in the final report. A follow-up that falls inside what an agent was already given goes to that agent, not into your own edit. Never review a branch in the session that wrote it: hand branch / PR reviews to `branch-reviewer`. Skills with the full rules for each role are in `.agents/skills/`; Claude Code subagents of the same names are in `.claude/agents/`.

## Project rules (project)

**No third-party dependencies, no analytics, no accounts.** Network is allowed only in `Scripts/` (catalog building), never in the app target. The one exception is Apple MapKit in the Explore map: the system loads map tiles, our code makes no network requests. Location (When In Use) is requested only on a user tap: the locate-me button on the Explore map, or the check-in button (one fix to offer the places around you); it is used on the device only, never stored or sent anywhere (owner decisions 2026-12-13, wording 2026-12-16). Outbound links (Wikipedia, official sites, Google, IMDb, Maps, contact) are handed to the system and open outside the app; the one exception is the "Travel story" link, which opens in a system Safari sheet (`SFSafariViewController`, out of process, `SafariSheet.swift` is the only place that uses it): our code makes no request and sees no page content, the URL carries only `ref=roampass` and the place id, and the use is disclosed in Settings > Sources (owner decision 2026-12-17).

**Project layout (hard):** same shape as Tomarium/Gameography. `Roampass/Core/` is plain Swift with no SwiftUI, compiled by the app target and by `Package.swift` (target `RoampassCore`); `Roampass/UI/` is SwiftUI; the Xcode project is generated by `Scripts/generate_project.py`, never edited by hand. A new file under `Core/` or `UI/` needs no project edit if the generator globs the folders.

**Core rules (hard):**
- Place IDs are stable strings from the catalog (`wd:Q…` Wikidata QID, or `tsp:<slug>` assigned once; never `osm:…`, OpenStreetMap data is not allowed); never array indexes, never regenerated. The user's data refers to places by ID only.
- The catalog is bundled and read-only. User data (visits, settings) is the only thing stored in CloudKit. Never copy catalog fields into a visit.
- Every user-data model must stay CloudKit-compatible (see `docs/architecture.md`): no unique constraints, all stored properties optional or defaulted, no required relationships.
- Scope (`Home` / `Global`) is applied by one function in Core, used by every screen. No screen filters by country itself.
- Monetization is a stub: `Entitlements` (Core) answers "is this feature available"; Pro features are declared, never implemented, until the user asks. The paywall screen only describes the future plan and says it is not available yet. The only StoreKit use is the tip jar (four consumable tips that unlock no feature, `Store/TipJarService.swift`; any tip earns one cosmetic "Trail Companion" badge, nothing else; owner decisions 2026-12-14); do not add any other purchases, Pro unlocks, friend feeds or print ordering.

**Art (hard):** every stamp, sticker and icon follows `docs/art-style.md`. All artwork is ours: code-drawn SwiftUI shapes, our own vector/PNG files, or original illustrations generated with OpenAI image tools for this project (provenance and licence notes in `docs/art-style.md`, "Provenance"). Never trace, copy or imitate a specific copyrighted illustration (including National Park Passport / NPS stickers, park logos, UNESCO emblem). No park logos or official emblems; no real photographs we do not own.

**Data licensing (hard):** bundled data may come only from sources whose licence allows redistribution inside an app: Wikidata (CC0), Wikipedia text (CC BY-SA 4.0: show the attribution "Text from Wikipedia, CC BY-SA 4.0" and a link to the article next to the text, never edit the text beyond truncating at a sentence), NPS Data API (US public domain, credit "National Park Service"), other public-domain government data, Wikimedia Analytics pageview data (CC0 1.0; used only offline in `Scripts/` to compute our own rating, raw counts never bundled), OurAirports (public domain; airport identification only), Natural Earth (public domain). Source licences used for ratings are recorded with official links in `Scripts/ratings/rating_sources.json` (owner decision 2026-12-14, after the licence pages were read). Every details record carries its `sources` (name, licence, url) and the UI shows them. Forbidden: OpenStreetMap (ODbL), Google Places and any source that forbids caching, scraping, Protected Planet, photos without a per-file licence check. Optional fields are shown only when present: never show empty rows or invent data.

**Catalog opinions and scope (owner decision 2026-12-15):** `ai_featured`, `ai_rating` and `ai_confidence` are our own editorial data (model opinions computed offline in `Scripts/`), not third-party data. Places in the occupied Ukrainian regions carry country code UA only, never RU. Russia is featured like any other country; its places are kept out of the Global lists by the country-only scope rule (`Place.globallyHiddenCountries`, `countryOnly`) and shown when the Home or selected country is Russia; visited places are always counted.

**Privacy:** no personal data leaves the device except through the user's own iCloud. `PrivacyInfo.xcprivacy` stays accurate. The developer-only reviewer mode (`REVIEW_TOOLS`) was removed from the app (owner decision 2026-12-15).

**Do not** run `xcodebuild` with signing for archive or upload. Signed device builds (team 836JZC63SK, `-allowProvisioningUpdates`, install with `xcrun devicectl`) only when the user asks for one in that message; otherwise simulator builds and `swift test` only. The iCloud container `iCloud.com.jagermesh.roampass` is registered and the CloudKit schema is deployed to production (owner, 2026-12-16); device builds use the project entitlements. Schema changes must be additive and are re-deployed by the owner in CloudKit Console.

**Briefs:** briefs for `developer` and `code-reviewer` name `docs/architecture.md` and, for anything visual, `docs/art-style.md`; agents do not open them on their own. Artwork changes follow `docs/art-style.md` and are reviewed by `code-reviewer` against it. Catalog data changes (`Scripts/` catalog builder, bundled JSON): follow `docs/architecture.md` "Catalog"; tests check invariants (unique stable IDs, valid country codes, categories, coordinates).

## Never a small fix (project)

- Anything that can change a CloudKit model (iCloud data), catalog IDs, or scope logic.
- StoreKit (only the tip jar exists), deletion of user data.

## Review focus (project)

- **Correctness:** edge cases, empty states, offline, first launch with no iCloud, duplicate visits arriving from two devices, a place missing from a newer or older catalog.
- **Data safety:** CloudKit-compatible models (no unique constraints, optional / defaulted properties, no required relationships); user data never copies catalog fields; nothing deletes user visits as a side effect; stable place IDs only (`wd:Q…` / `tsp:<slug>`, never `osm:…`).
- **Scope:** Home / Global goes through the single Core function, not per-screen filtering.
- **Monetization:** the tip jar is the only StoreKit use and tips unlock no feature, only one cosmetic Trail Companion badge; no other purchase, Pro unlock, friend feed or print ordering.
- **Network:** none in the app target (the one MapKit exception is the system's); location only on a user tap and never stored or sent.
- **Art and UI** against `docs/art-style.md`: palette tokens, shapes, no real logos or copied illustrations; accessibility labels, Dynamic Type, dark mode. `Core` free of SwiftUI.
- **Data licensing:** only sources allowed in `AGENTS.md`; no OpenStreetMap, Google Places, Protected Planet.

## Docs that must match the code (project)

- `README.md`, `AppStore/texts.md`: names, counts, supported countries and categories, what iCloud stores, and what Pro does today (nothing: the paywall must say it is not available yet).
- Honest claims: no friend feeds, printed books or purchases; no official affiliation with any park authority; no data completeness the catalog does not have. Wikipedia text keeps its attribution.
- In-app terms: Home / Global, the four category names.

## Stop and ask the user only when

(a) a decision affects user data in iCloud (schema changes, deletion, migration), (b) the task does not fix a name, rule or behavior and someone assumed one, (c) agents still disagree after the round limit, (d) the scope grows, (e) a licence or copyright question about data or art; (f) anything about release, signing, App Store text or the update of a signed build; (g) anything the "Git" rule above makes the user's call.

## Multi-step workflows

Do **not** guess long checklists from memory. Open `docs/agent-protocols/README.md`, pick the matching protocol, read it and follow it. Do not open a protocol "just in case"; a short one-off fix that matches no row needs none.

| User asks for | Read and follow |
| --- | --- |
| Implement a change with independent agents (tests, developer, code review, docs review, test review): the default for "implement X" | `docs/agent-protocols/agent-pipeline.md` |
| Writing or changing tests | `docs/agent-protocols/testing.md` |
| Backlog: record a question, decision, issue or idea; "what is left"; start a branch task file | `docs/agent-protocols/backlog.md` |
| Audit existing code or a whole project; "find what is wrong / untested" | `docs/agent-protocols/whole-project-audit.md` |
| Branch / PR code review, review a diff (run it in a fresh context) | `docs/agent-protocols/branch-code-review.md` |
| Create / update a PR (text: `pr-description-format.md`) | `docs/agent-protocols/create-pull-request.md` |
| Pasted Copilot (or other bot) review comments to check or fix | `docs/agent-protocols/copilot-review-comments.md` |
| Check the PR for problems / open review threads / close threads | `docs/agent-protocols/pr-review-threads.md` |
| Skip a review finding but keep it: "skip this and create an issue" | `docs/agent-protocols/skipped-pr-items.md` |
| Comment on my changes / what I fixed after the developer | `docs/agent-protocols/change-comment.md` |
| QA change list / what changed for QA | `docs/agent-protocols/qa-change-list.md` (optional) |
| Build, sign, notarize, publish a release | `docs/agent-protocols/release.md` (optional) |
