Ideas
- [ ] Уровень путешественника
- [x] DONE 2026-12-16 (in rel23): Traveler rank (owner idea 2026-12-16: beginner / traveler / guru...): proposal in the chat, computed on the fly from visits (no stored rank, no schema change), 7 levels, points = places + 5/country + 15/continent + 2x for check-ins; show on Journey summary + share card; level-up notice. Needs owner OK on names/weights before work (Core + tests first).
- [ ] Pro candidates (owner asked for an opinion 2026-12-16; nothing is implemented, see AGENTS.md): decide BEFORE the first public release what is free, so nothing free is taken away later. Leaning: keep recording/search/map/stamps/badges/basic share free; Pro = passport themes/covers, year-in-review poster and extra share templates, widgets, photos on visits, wish list ("Want to go"), maybe export; one-time unlock, no subscription.
- [ ] First tester feedback (full text and status in feedbacks/FEEDBACKS.md, entry 1; TestFlight tester, build 3, 2026-12-16, English, verbatim idea): "differentiate locations from attractions and organize by that: Washington DC is a location, Washington Monument / Smithsonian / White House are attractions in that location. Maybe different badges for locations vs attractions. Locations are where you will monetize. Set up referral links to buy tickets to attractions." Notes: (a) hierarchy = new catalog data (Wikidata P131 / located-in links) and UI (place page 'Attractions here', a location's progress ring), Core + tests first, no schema change for visits; (b) badges per location ("all 10 attractions in X") fit the existing ring/badge model; (c) ticket referral/affiliate links CONTRADICT current rules (AGENTS.md: no monetization beyond the tip jar, no accounts/analytics, outbound links only; a referral link also tells a partner what the user looks at): owner decision needed, not planned. Needs owner decision before any work.
- [ ] Second tester feedback (full text and status in feedbacks/FEEDBACKS.md, entry 2; TestFlight, iPad in iPhone compatibility mode, 2026-12-16): (A) add a place that is not in the catalog (e.g. a small town) so it counts toward the state; (B) notes on a visit: ALREADY EXISTS (Notes card on the place page), only discoverability; (C) bucket list / 'want to go' (same as the 'wish list' Pro candidate above). A and C each need an additive CloudKit schema change (production schema is deployed, owner re-deploys), so they need the owner's decision before work.
- [ ] (IN PROGRESS 2026-12-16, owner approved) Travel stories: a 'Travel story' row on the place page opens a blogger's review (the owner's acquaintance, everymilestory.com, Europe) in an in-app Safari sheet (SFSafariViewController, a link-out: the app itself makes no request). Data: Scripts/stories.json -> Scripts/build_stories.py -> Roampass/Resources/stories.json (https only, max 5 per place); the owner fills it in the admin tool (Stories tab / place editor). First entry: Schwyz (CH). Phase 2, NOT started and needs the owner's written agreement with the blogger plus an AGENTS.md art-rule change: author illustrations replacing ours where they exist (keep ours as the fallback; a revocation means a new app release, there is no server), flag + attribution.
- [ ] Report wrong picture
- [ ] Sloboda National Park - картинка показывает северное сияние :)
- [x] DONE 2026-12-16 (in rel23): Onboarding (welcome tour) on first launch: 4-5 swipeable pages, scaled-down live app screens with a one-line caption each (explore + films, map with clusters, passport stamps, badges/progress, share cards), Skip + Get started, shown once (a local "seen" flag on the device is fine, owner confirmed; nothing in iCloud), replay from Settings. No permission requests, no subscription. Idea from the owner 2026-12-16; needs design before work.

Issues (open)
- [x] Map: ~100% CPU idle on the map tab (feedback loop in `PlaceClusterView.prepareForDisplay()` setting `displayPriority`). Fixed 2026-12-16 in PlaceMapView.swift (properties set once, guarded); simulator: 0% idle, clusters OK after chip on/off. In rel20 on the phone the loop is still present: ships with rel21.
- [x] Map clusters did not collapse back on the phone (rel19): fixed in sources, verified on the simulator; to confirm on the phone with rel21.
- [ ] Map still sluggish on the phone with rel21 (owner, 2026-12-16; a lot of visited places). Owner's hypothesis: visited pins are never clustered (VisitedPinView: nil clusteringIdentifier, `.required` priority), so many visited pins = many always-on views. Check: profile with a store of hundreds of visits (demo data or a copy), consider clustering visited too (or a cheaper marker), and the add path (batched Task.yield adds). Do after the screenshots. CLOSED 2026-12-16: owner confirmed on rel23 the map no longer lags (the idle-CPU feedback loop fix, item 40); no investigation needed.
- [x] Notices must float above EVERYTHING on every screen (owner 2026-12-16): rel21 still shows the "Badge earned" notice in the content flow under the title on the Support Roampass (tip jar) screen. Audit all hosts, one mechanism, Debug way to show a notice per screen kind. Done in sources (one passthrough UIWindow host; Debug flag `-RoampassNoticeDemo YES` shows a notice per screen); verified on the simulator: Settings, tip jar, check-in sheet. Not yet on the phone (rel22).
- [x] Explore list<->map button gets a text label ("Map" on the list, "List" on the map) so it stands out (owner 2026-12-16). Done and verified on the simulator (list: "Map", map: "List"); SE width not checked; not yet on the phone.
- [x] Explore search: the keyboard stays up while scrolling the results and hides the cards; it should hide on scroll (`scrollDismissesKeyboard`, interactive). Owner 2026-12-16. Done in sources: it was `.interactively` (only hides on a downward drag), now `.immediately` in SearchView, DashboardView (Journey search) and the country picker; not yet on the phone, not seen on screen.
- [ ] Badge-earned notice: tapping it only dismisses it, it does not open Progress and the badge section (2026-12-16, owner: do not fix now, risk of breaking things). Code reading says `router.showAward` from the tap in MarkMoment.swift:334 should do it; verify on a device first.
- [x] Search got slower (2 ms -> ~20 ms per short prefix; bound 20 ms): CatalogLookup.select optimised 2026-12-16 (Debug 18.5 -> 6.6 ms, Release 2.3 -> 1.6 ms), same results; new SearchRankingEquivalenceTests (12 tests, ~10 s). Code review: no bug. Test review: running. In sources only, not on the phone yet.
- [ ] Unverified on screen (blocked by machine load): Home=Ukraine map chips include categories that exist only elsewhere (Film locations, Waterfalls...); badge notice floats above the round buttons (list, map, place page); Progress sections start collapsed; film line on cards uses the clapperboard; Europe share card without Russia.
- [ ] Progress segment name "Places": rename to "Interests"? (owner has not answered)
- [x] AGENTS.md wording (done 2026-12-16 on owner's word): location is requested on the locate-me button AND on check-in (one fix on tap); needs owner OK to edit AGENTS.md.
- [x] DONE 2026-12-16 (owner: delete): leftovers of the removed reviewer mode: `Scripts/admin/imports/sample-review-flags.json`, mentions in `docs/rating-prototype-report.md:763`, `Scripts/rating/report.py:266` (owner decides).
- [ ] Idle-CPU question closed for the Explore list (0%); only the map tab is affected.

Outstanding (to do)
- [x] New App Store screenshots (10, dark + light) done 2026-12-16 in AppStore/ (PNG in original-6.9/), site copies + site gallery and numbers updated in /Users/jagermesh/projects/jagermesh.com/apps/roampass (source only, owner publishes; old site images deleted on his word, backup in scratchpad `site-publishing-backup-2026-12-16`). Old unused files in AppStore/ deleted 2026-12-16 on owner's word (backup in scratchpad appstore-backup-2026-12-15). Open: AppStore/texts.md numbers; 09-share-story has empty space at the bottom of the Story card (design).
- [ ] Full test run on a quiet machine: `./Scripts/check.sh --skip DetailsDataTests` and `--filter DetailsDataTests`.
- [x] DONE 2026-12-16 (owner asks): phone builds. rel23 (tour, ranks, fast search, keyboard, buttons, 28 featured places, map CPU fix) is on both phones: JM-IPH15PRO and Anna's. Next phone build only on his explicit ask in that message.
- [x] DONE 2026-12-16 (owner created it; sync works on his phone): iCloud container `iCloud.com.jagermesh.roampass` was not registered (sync shows "iCloud is not available"); owner creates it in Xcode before the first real device run with iCloud.
- [x] DONE 2026-12-16 (owner): CloudKit schema deployed to production. Any later model change must be a CloudKit-compatible additive change and re-deployed by the owner.
- [ ] App Store Connect: record "Roampass: Travel Passport" is awaiting approval.
- [ ] Upload fresh screenshots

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
