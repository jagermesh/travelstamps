Ideas
- [ ] Уровень путешественника
- [ ] Traveler rank (owner idea 2026-12-16: beginner / traveler / guru...): proposal in the chat, computed on the fly from visits (no stored rank, no schema change), 7 levels, points = places + 5/country + 15/continent + 2x for check-ins; show on Journey summary + share card; level-up notice. Needs owner OK on names/weights before work (Core + tests first).
- [ ] Pro candidates (owner asked for an opinion 2026-12-16; nothing is implemented, see AGENTS.md): decide BEFORE the first public release what is free, so nothing free is taken away later. Leaning: keep recording/search/map/stamps/badges/basic share free; Pro = passport themes/covers, year-in-review poster and extra share templates, widgets, photos on visits, wish list ("Want to go"), maybe export; one-time unlock, no subscription.
- [ ] Report wrong picture
- [ ] Sloboda National Park - картинка показывает северное сияние :)
- [ ] (IN PROGRESS with the developer, 2026-12-16) Onboarding (welcome tour) on first launch: 4-5 swipeable pages, scaled-down live app screens with a one-line caption each (explore + films, map with clusters, passport stamps, badges/progress, share cards), Skip + Get started, shown once (a local "seen" flag on the device is fine, owner confirmed; nothing in iCloud), replay from Settings. No permission requests, no subscription. Idea from the owner 2026-12-16; needs design before work.

Issues (open)
- [x] Map: ~100% CPU idle on the map tab (feedback loop in `PlaceClusterView.prepareForDisplay()` setting `displayPriority`). Fixed 2026-12-16 in PlaceMapView.swift (properties set once, guarded); simulator: 0% idle, clusters OK after chip on/off. In rel20 on the phone the loop is still present: ships with rel21.
- [x] Map clusters did not collapse back on the phone (rel19): fixed in sources, verified on the simulator; to confirm on the phone with rel21.
- [ ] Map still sluggish on the phone with rel21 (owner, 2026-12-16; a lot of visited places). Owner's hypothesis: visited pins are never clustered (VisitedPinView: nil clusteringIdentifier, `.required` priority), so many visited pins = many always-on views. Check: profile with a store of hundreds of visits (demo data or a copy), consider clustering visited too (or a cheaper marker), and the add path (batched Task.yield adds). Do after the screenshots.
- [x] Notices must float above EVERYTHING on every screen (owner 2026-12-16): rel21 still shows the "Badge earned" notice in the content flow under the title on the Support Roampass (tip jar) screen. Audit all hosts, one mechanism, Debug way to show a notice per screen kind. Done in sources (one passthrough UIWindow host; Debug flag `-RoampassNoticeDemo YES` shows a notice per screen); verified on the simulator: Settings, tip jar, check-in sheet. Not yet on the phone (rel22).
- [x] Explore list<->map button gets a text label ("Map" on the list, "List" on the map) so it stands out (owner 2026-12-16). Done and verified on the simulator (list: "Map", map: "List"); SE width not checked; not yet on the phone.
- [x] Explore search: the keyboard stays up while scrolling the results and hides the cards; it should hide on scroll (`scrollDismissesKeyboard`, interactive). Owner 2026-12-16. Done in sources: it was `.interactively` (only hides on a downward drag), now `.immediately` in SearchView, DashboardView (Journey search) and the country picker; not yet on the phone, not seen on screen.
- [ ] Badge-earned notice: tapping it only dismisses it, it does not open Progress and the badge section (2026-12-16, owner: do not fix now, risk of breaking things). Code reading says `router.showAward` from the tap in MarkMoment.swift:334 should do it; verify on a device first.
- [x] Search got slower (2 ms -> ~20 ms per short prefix; bound 20 ms): CatalogLookup.select optimised 2026-12-16 (Debug 18.5 -> 6.6 ms, Release 2.3 -> 1.6 ms), same results; new SearchRankingEquivalenceTests (12 tests, ~10 s). Code review: no bug. Test review: running. In sources only, not on the phone yet.
- [ ] Unverified on screen (blocked by machine load): Home=Ukraine map chips include categories that exist only elsewhere (Film locations, Waterfalls...); badge notice floats above the round buttons (list, map, place page); Progress sections start collapsed; film line on cards uses the clapperboard; Europe share card without Russia.
- [ ] Progress segment name "Places": rename to "Interests"? (owner has not answered)
- [x] AGENTS.md wording (done 2026-12-16 on owner's word): location is requested on the locate-me button AND on check-in (one fix on tap); needs owner OK to edit AGENTS.md.
- [ ] Leftovers of the removed reviewer mode: `Scripts/admin/imports/sample-review-flags.json`, mentions in `docs/rating-prototype-report.md:763`, `Scripts/rating/report.py:266` (owner decides).
- [ ] Idle-CPU question closed for the Explore list (0%); only the map tab is affected.

Outstanding (to do)
- [x] New App Store screenshots (10, dark + light) done 2026-12-16 in AppStore/ (PNG in original-6.9/), site copies + site gallery and numbers updated in /Users/jagermesh/projects/jagermesh.com/apps/roampass (source only, owner publishes; old site images deleted on his word, backup in scratchpad `site-publishing-backup-2026-12-16`). Old unused files in AppStore/ deleted 2026-12-16 on owner's word (backup in scratchpad appstore-backup-2026-12-15). Open: AppStore/texts.md numbers; 09-share-story has empty space at the bottom of the Story card (design).
- [ ] Full test run on a quiet machine: `./Scripts/check.sh --skip DetailsDataTests` and `--filter DetailsDataTests`.
- [ ] Phone build rel21 (map CPU-loop fix is in the sources) for the owner's phone, only on his explicit ask; rel20 on the phone has the map lag. Anna's phone is still on rel19 (has the time-of-day toggle, old map).
- [ ] iCloud container `iCloud.com.jagermesh.roampass` not registered yet (sync shows "iCloud is not available"); owner creates it in Xcode before the first real device run with iCloud.
- [ ] CloudKit production schema deploy (owner only, CloudKit Console).
- [ ] App Store Connect: record "Roampass: Travel Passport" is awaiting approval.

Parked / later
- [ ] Artist art needed: Chichen Itza, Persepolis, Teotihuacan, Hagia Sophia + 113 places (`docs/art-priority.csv`); Red Square stays in the artist list.
- [ ] Artist keeps adding place pictures in `Art/places/` (untracked, 2026-12-16): when he says a batch is done, run `python3 Scripts/optimize_art.py`, update `docs/art-priority.csv` / art coverage, and rebuild; they ship only with the next build.
- [ ] Five near-duplicate pairs not merged (Courchevel, Can Tho, Mont Ventoux, Strbske Pleso, Tokyo: different objects).
- [ ] Friend feed
- [ ] Tip product naming
- [x] Site numbers (counts on the website): 20,600 places, tab names, film locations updated 2026-12-16
- [ ] Pro preview
- [ ] Terms additions
- [ ] Natural Earth terms URL unconfirmed
- [ ] GPT opinion run

What's new (for the next TestFlight / App Store text)
Written for users, English, short, no internal jargon. Every user-visible change after the last uploaded build is appended here as it lands; the text is written from this list with the next upload.

Last uploaded build: TestFlight build 3, uploaded by the owner on 2026-12-16 (about 02:00 local), built from git `67ee506`. The working tree was clean then (only the artist's untracked `Art/places/*.png` outside it), so everything in the repo up to that commit is IN build 3. Anything changed after it is NOT.

Changes since build 3:
- Welcome tour on first launch (5 pages; replay from Settings > Welcome tour).
- Traveler rank (Beginner to Legend) on the Journey summary, with a levels sheet and a "New rank" notice.
- Search for national parks and similar queries is faster.
- The keyboard hides when you scroll the search results.
- The Journey summary card's first page is headed "Summary".
- Named-art places: 28 more places are featured (catalog).
- Journey card: Rank is its own first page; headings removed, constant height.
- Prominent buttons are readable in dark mode.

Archive (shipped versions):
- (none yet)
