# Store and site screenshots (repeatable)

Owner rules: no tip jar screen; **no Russia and no Moscow anywhere** (no Russian place, flag, country section or map view; keep the map viewport away from Russia, and check every frame for a Russian place in a list, Popular places row or Stamps section before keeping it).

## Setup (never the owner's simulator or data)
- Create or reuse a dedicated simulator device named `Roampass-Shots` (iPhone 17 Pro Max class, 6.9 inch, 1320 x 2868 px). Never touch simulator `02D875D9-7A32-407F-A087-DCEC5360A626` (the owner's).
- Build Debug for that device with `CODE_SIGNING_ALLOWED=NO` into a private derived-data dir. Launch with the DEBUG demo mode: argument `-RoampassDemo YES` (see `docs/architecture.md`, "Screenshots"). It seeds only into an empty store: erase the device (`xcrun simctl erase`) before a new run.
- Status bar: `xcrun simctl status_bar <udid> override --time 09:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName ''`.
- Dark first, then light (`xcrun simctl ui <udid> appearance light`). Same shots in both.
- Capture with `xcrun simctl io <udid> screenshot` as PNG (1320 x 2868) into `AppStore/original-6.9/` (dark) and `AppStore/light/original-6.9/` (light), then JPG copies (1206 x 2622, quality about 90) in `AppStore/` and `AppStore/light/`. Names `NN-name.png` / `.jpg`. The site copy goes to `/Users/jagermesh/projects/jagermesh.com/apps/roampass/images/publishing/` (files only: copy, no git, no deploy).

## Shots (10, in this order; the App Store allows 10)
1. `01-explore` Explore, home US, a category chip selected, large cards.
2. `02-search` Explore with a search typed (for example "yo"), ranked results.
3. `03-map` Map with clusters and the chip row, US West viewport.
4. `04-place` a place page of a checked-in visit (Golden Gate Bridge): "Visited" bar with the Checked in marker, action buttons.
5. `05-checkin` the check-in result card (simulate location near a seeded place with `xcrun simctl location`; if it cannot be reached, skip and say so).
6. `06-journey` Journey, "Visited places" with the numbers card, chips and month headers.
7. `07-progress` Places segment of Progress (rings).
8. `08-stamps` Stamps (passport paper, country sections; scroll so no Russian stamp appears, the demo has none).
9. `09-activity` Activity journal (visited, checked in, award and tip events).
10. `10-awards` Badges with earned badges; open one badge detail sheet in a separate extra shot `11-badge` for the site only.

Also update `AppStore/texts.md` after the shots: the numbers (places count, countries) and the tab names (Explore, Journey, Progress, Settings; no "Passport tab", no 12,800) must match the app and the catalog at the time of the run.
