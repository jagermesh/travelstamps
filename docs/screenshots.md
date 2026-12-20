# Store and site screenshots (repeatable)

Owner rules: no tip jar screen; **no Russia and no Moscow anywhere** (no Russian place, flag, country section or map view; keep the map viewport away from Russia, and check every frame for a Russian place in a list, Popular places row or Stamps section before keeping it).

## Setup (never the owner's simulator or data)
- Create or reuse a dedicated simulator device named `Roampass-Shots` (iPhone 17 Pro Max class, 6.9 inch, 1320 x 2868 px). Never touch simulator `02D875D9-7A32-407F-A087-DCEC5360A626` (the owner's).
- Build Debug for that device with `CODE_SIGNING_ALLOWED=NO` into a private derived-data dir. Launch with the DEBUG demo mode: argument `-RoampassDemo YES` (see `docs/architecture.md`, "Screenshots"). The demo mode also skips the welcome tour (on a normal first launch a full-screen cover would block the UI; `-RoampassShowOnboarding YES` forces it). It seeds only into an empty store: erase the device (`xcrun simctl erase`) before a new run.
- Status bar: `xcrun simctl status_bar <udid> override --time 09:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName ''`.
- Dark first, then light (`xcrun simctl ui <udid> appearance light`). Same shots in both.
- Capture with `xcrun simctl io <udid> screenshot` as PNG (1320 x 2868) into `AppStore/original-6.9/` (dark) and `AppStore/light/original-6.9/` (light), then JPG copies (1206 x 2622, quality about 90) in `AppStore/` and `AppStore/light/`. Names `NN-name.png` / `.jpg`. The site copy goes to `/Users/jagermesh/projects/jagermesh.com/apps/roampass/images/publishing/` (files only: copy, no git, no deploy).

## Shots (10, in this order; the App Store allows 10)
1. `01-explore` Explore, home US, a category chip selected (National parks), large cards.
2. `02-films` Explore search "star wars" (Worldwide scope, no chip selected): cards with the clapperboard film line "Title (year)" (Lake Como first). Check that no frame shows a film title with "Russia".
3. `03-map` Map with category icon markers and clusters, legend visible, US West viewport (no Russia). No chip selected; wait for the tiles to settle (the app is slow in the simulator).
4. `04-place` place page of a checked-in visit (Golden Gate Bridge): "Visited" bar with the Checked in marker.
5. `05-journey` Journey, "Visited places": the compact summary card on its first page, Rank (large emblem, Traveler, 248 points, "52 to Pathfinder"); the numbers (58 places, 20 countries, 6 continents) are its second page.
6. `06-progress` Progress, Places segment (rings, Worldwide; the sections below the rings are closed by default).
7. `07-stamps` Progress, Stamps (passport paper, US stamps; no Russian stamp).
8. `08-badges` Progress, Badges with earned badges.
9. `09-share-story` Progress share sheet, Story 9:16, the interests rings card. The share sheet is always dark and the card is paper, so dark and light files are the same.
10. `10-share-regions` Share sheet, Story 9:16, the "United States, 8 of 50 states" card (swipe the pager; avoid the continents card, its maps include Russia). Same in dark and light.

Do not capture any frame with a "Badge earned" notice. Old shots (02-search, 05-checkin, 06-journey, 07-progress, 08-stamps, 09-activity, 10-awards, 11-badge, 12-notice) are no longer part of the set.

Also update `AppStore/texts.md` after the shots: the numbers (places count, countries) and the tab names (Explore, Journey, Progress, Settings; no "Passport tab", no 12,800) must match the app and the catalog at the time of the run.

- The small paintbrush note over a stand-in picture (`GenericPictureIndicator`, top left of a card, bottom left of the place page hero) appears wherever a place has no illustration of its own. Store shots must stay clean: choose places with their own illustration (the demo Popular lists of cities and landmarks do), and re-shoot any existing shot that shows the note.

Badge style: Enamel is the default style (owner decision 2026-12-19), so store screenshots taken on a fresh install show Enamel medals and rank emblems. Screenshots taken before that date show Classic; re-shoot any that show badges, collections or the rank emblem.
