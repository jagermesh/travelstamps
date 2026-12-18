Open questions for the owner (collected 2026-12-17; answer here or in the chat)
- [x] DONE 2026-12-17 (owner approved): AGENTS.md network paragraph now records it. Was: add to the network paragraph that outbound links are handed to the system and that Travel stories open in a system Safari sheet (SFSafariViewController, out of process, our code makes no request). The code reviewer flagged the missing record as a rule gap.
- [x] Author name of the blog stories: Vadym Lavryk (owner, 2026-12-17); changed in stories.json, Sources and docs.
- [x] CLOSED 2026-12-17 (owner: nothing to share with zero visits, keep it disabled): Progress share button is disabled with zero visits; since the rank card is now shared only from Progress, should sharing be possible with zero visits (a "Level 1, 0 points" card)?
- [x] CLOSED 2026-12-17 (owner: keep pid as is): Privacy note: the story link carries `pid=<place id>` to the blog (disclosed in Settings > Sources). OK to keep?
- [x] DONE 2026-12-17 (owner: add): Richmond VA museums added by hand (Valentine Q7911006, Virginia Museum of History & Culture Q7934315 = Wikidata item 'Virginia Historical Society', Black History Museum Q117072297); none featured.
  - [ ] TO check: Virginia Museum of History & Culture is mapped to the old-name item Q7934315 (the item literally named so has no coordinates): veto if wrong.
- [ ] Typed search results are NOT art-spread (relevance order kept, earlier decision): several neighbours can show the same picture (e.g. 'nature reserve' in the tropics: 2 images). Spread them too (order changes by at most 8 positions)? 
- [ ] Artist: new generic categories are thin: wilderness 4 images for 246 places, naturepark/naturereserve 4-10 per category for 1,800 places, marineprotectedarea/wildliferefuge only subtropical-tropical. More variants would reduce repeats (see support/cities-art-missing.md style list on request).
- [ ] Cities rule B added 460 cities (>=300k people and >=20 sitelinks, 38 featured, see Scripts/README-catalog.md). 15 items without an English label were skipped (mostly Philippines, Q4035 Brazil with 215 sitelinks needs a manual look); small African/Asian cities featured by country rank: keep or raise the threshold?
- [ ] New phone build (rel25: in-app story sheet, art spread, featured-first category lists, share rank card, list/notice fixes, 287 new places incl. museums): only on the owner's explicit ask; Anna's phone has rel23 and needs "поставь на телефон Анны".
- [ ] Feedback follow-ups needing a decision: filter chips more noticeable (FEEDBACKS Part A), place hierarchy/badges per location (Part B), ticket referral links (conflict with rules), custom user places and bucket list (additive CloudKit schema), notes discoverability, native iPad.
- [ ] Travel stories Phase 2 (author illustrations): needs the owner's written agreement with the blogger and an AGENTS.md art-rule change.

Ideas
- [x] Уровень путешественника
- [x] DONE 2026-12-16 (in rel23): Traveler rank (owner idea 2026-12-16: beginner / traveler / guru...): proposal in the chat, computed on the fly from visits (no stored rank, no schema change), 7 levels, points = places + 5/country + 15/continent + 2x for check-ins; show on Journey summary + share card; level-up notice. Needs owner OK on names/weights before work (Core + tests first).
- [ ] Pro candidates (owner asked for an opinion 2026-12-16; nothing is implemented, see AGENTS.md): decide BEFORE the first public release what is free, so nothing free is taken away later. Leaning: keep recording/search/map/stamps/badges/basic share free; Pro = passport themes/covers, year-in-review poster and extra share templates, widgets, photos on visits, wish list ("Want to go"), maybe export; one-time unlock, no subscription.
- [ ] First tester feedback (full text and status in feedbacks/FEEDBACKS.md, entry 1; TestFlight tester, build 3, 2026-12-16, English, verbatim idea): "differentiate locations from attractions and organize by that: Washington DC is a location, Washington Monument / Smithsonian / White House are attractions in that location. Maybe different badges for locations vs attractions. Locations are where you will monetize. Set up referral links to buy tickets to attractions." Notes: (a) hierarchy = new catalog data (Wikidata P131 / located-in links) and UI (place page 'Attractions here', a location's progress ring), Core + tests first, no schema change for visits; (b) badges per location ("all 10 attractions in X") fit the existing ring/badge model; (c) ticket referral/affiliate links CONTRADICT current rules (AGENTS.md: no monetization beyond the tip jar, no accounts/analytics, outbound links only; a referral link also tells a partner what the user looks at): owner decision needed, not planned. Needs owner decision before any work.
- [ ] Second tester feedback (full text and status in feedbacks/FEEDBACKS.md, entry 2; TestFlight, iPad in iPhone compatibility mode, 2026-12-16): (A) add a place that is not in the catalog (e.g. a small town) so it counts toward the state; (B) notes on a visit: ALREADY EXISTS (Notes card on the place page), only discoverability; (C) bucket list / 'want to go' (same as the 'wish list' Pro candidate above). A and C each need an additive CloudKit schema change (production schema is deployed, owner re-deploys), so they need the owner's decision before work.
- [x] DONE 2026-12-17 (in-app sheet is NOT yet on a phone, rel24 has the external-Safari version): Travel stories. A 'Travel story' row on the place page (before About) opens the blogger's review (Vadym Lavryk, Every Mile Story, everymilestory.com) INSIDE the app in a system Safari sheet (SFSafariViewController, out of process; our code makes no request; every other outbound link stays external), URL + ref=roampass&pid=<place id>. Data: Scripts/stories.json -> Scripts/build_stories.py -> Roampass/Resources/stories.json (https only, max 5 per place; 62 blog stories on 72 places, entered in bulk via Scripts/blog/attach_stories.py; the owner adds more in the admin tool: Stories tab / place editor). Credited in Settings > Sources and licenses. Added with it: 54 catalog places from the blog (Wikidata) with Claude opinions. Blog side: the blogger hides his header for ref=roampass himself. Phase 2, NOT started and needs the owner's written agreement with the blogger plus an AGENTS.md art-rule change: author illustrations replacing ours where they exist (keep ours as the fallback; a revocation means a new app release, there is no server), flag + attribution.
- [x] Report wrong picture
- [x] DONE 2026-12-16 (in rel23): Onboarding (welcome tour) on first launch: 4-5 swipeable pages, scaled-down live app screens with a one-line caption each (explore + films, map with clusters, passport stamps, badges/progress, share cards), Skip + Get started, shown once (a local "seen" flag on the device is fine, owner confirmed; nothing in iCloud), replay from Settings. No permission requests, no subscription. Idea from the owner 2026-12-16; needs design before work.
- [x] Более хаотичное расположение штампов как в welcome tour DONE 2026-12-17 (in sources, owner approved the look on the simulator): Progress > Stamps overlap sideways ~12% and between rows, right column hangs lower, stable per-place nudge and rotation, newest on top; VoiceOver order unchanged (ProgressTabView.swift, StampScatter)
  - [ ] TO check: на телефоне и на узком экране (SE): печати не обрезаются, в светлой теме читаемо; много печатей в стране (сотни) не тормозит

Issues (open)
- [x] Sloboda National Park - картинка показывает северное сияние :) DONE 2026-12-17 (in sources, owner: all ok)
- [x] Когда отмечаешь место visited в листинге и появляется badge notification - список скролится куда-то вверх. UPD. Сначала думал при badge notification но похоже не только. Воспроизводится нестабильно. DONE 2026-12-17 (in sources, in rel25, not on a phone yet)
  - [ ] TO check: на телефоне: отметить места в длинном списке (More places, список категории), в т.ч. с badge notification: список не должен прыгать
- [ ] Badge не смахивается вверх. Было отмечено DONE 2026-12-17 (rel25), но владелец 2026-12-18 проверил на телефоне (rel27): плашки (Badge earned, New rank) по-прежнему НЕ смахиваются пальцем вверх. Исправление не проверялось на экране. Поручено developer (найти настоящую причину жеста), проверка на симуляторе и телефоне после rel28.
  - [ ] TO check: на телефоне: смахнуть плашку вверх; короткий неудачный свайп возвращает плашку; свайп от верхнего края не ломает автозакрытие; палец на плашке ставит таймер на паузу
- [x] Когда из листинга идешь в карточку места и потом обратно - оказываешься не на том же месте. Похоже в начало списка кидает. DONE 2026-12-17 (in sources, in rel25; ленту Popular проверил на симуляторе)
  - [ ] TO check: длинные списки: список категории и More places (глубокий скролл, открыть место, назад)
- [x] Надо в списке раскидывать места у которых generic картинки одного типа - они не должны идти подряд DONE 2026-12-17 (in sources, in rel25, tests green)
  - [ ] TO check: на экране: нет двух соседних карточек с одной общей картинкой (Popular, список категории, More places)
- [x] Листинги по категории - сначала featured - потом все остальные. Сейчас после Featured листинг заканчивается - хочу безлимит. DONE 2026-12-17 (in sources, in rel25, tests green)
  - [ ] TO check: на экране: Landmarks / National parks: сначала featured, потом все остальные, без конца списка; два чипа вместе; поиск внутри категории находит непопулярные места
- [x] Share - еще олин вариант - расшарить rank DONE 2026-12-17 (in sources, in rel25; only from Progress, disabled at zero visits by owner decision)
  - [ ] TO check: на экране: Progress > Share: последняя карточка «Traveler rank», форматы Feed и Story, подпись
- [x] Corning Museum of Glass - почему нету даже в поиске? DONE 2026-12-17 (in sources, data: catalog 20,944 places)
  - [ ] TO check: поиск: «Corning» находит Corning Museum of Glass
- [ ] Музеи Ричмонда (Wikidata не нашла The Valentine, Virginia Museum of History & Culture, Black History Museum: нужны QID вручную; Virginia: 14 музеев добавлено)
- [x] Музеи Нью Йорка DONE 2026-12-17 (in sources, data: catalog 20,944 places)
  - [ ] TO check: поиск/список: музеи Нью-Йорка есть (33 добавлено)
- [x] Европейские музеи DONE 2026-12-17 (in sources, data: catalog 20,944 places)
  - [ ] TO check: выборочно: Louvre-класс уже был; новые 235 (FR/DE/IT/GB/UA/GR/PL/CH) выглядят нормально, названия, страны, картинки
- [x] Buffalo DONE 2026-12-17 (in sources, data: catalog 20,944 places)
- [x] Rochester DONE 2026-12-17 (in sources, data: catalog 20,944 places)
- [x] Sedona DONE 2026-12-17 (in sources, data: catalog 20,944 places)
- [x] Bearizona DONE 2026-12-17 (in sources, data: catalog 20,944 places)
- [x] Ama Dablam - проверить горы DONE 2026-12-17 (in sources, exists and is featured (8.35), nothing to fix)
- [x] Map: ~100% CPU idle on the map tab (feedback loop in `PlaceClusterView.prepareForDisplay()` setting `displayPriority`). Fixed 2026-12-16 in PlaceMapView.swift (properties set once, guarded); simulator: 0% idle, clusters OK after chip on/off. In rel20 on the phone the loop is still present: ships with rel21.
- [x] Map clusters did not collapse back on the phone (rel19): fixed in sources, verified on the simulator; to confirm on the phone with rel21.
- [x] Map still sluggish on the phone with rel21 (owner, 2026-12-16; a lot of visited places). Owner's hypothesis: visited pins are never clustered (VisitedPinView: nil clusteringIdentifier, `.required` priority), so many visited pins = many always-on views. Check: profile with a store of hundreds of visits (demo data or a copy), consider clustering visited too (or a cheaper marker), and the add path (batched Task.yield adds). Do after the screenshots. CLOSED 2026-12-16: owner confirmed on rel23 the map no longer lags (the idle-CPU feedback loop fix, item 40); no investigation needed.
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
- (added 2026-12-18) Share your rank as a card from Progress.
- Travel stories: a "Travel story" row on the place page opens a blogger's review in an in-app Safari sheet.
- Passport stamps are laid out like a real passport page: overlapping, slightly tilted, newest on top.
- Catalog is 21,407 places (was 20,600): 460 more big cities (rule B: 300k+ people and 20+ Wikipedia languages), more museums (New York, Europe, Richmond, Corning Museum of Glass), Sedona, Bearizona, Buffalo, Rochester.
- Many more places have their own illustration (2,783), and 11 new nature categories have their own art (nature parks, reserves, wilderness, national forests, monuments, seashores and more); 553 generic pictures by category and climate.
- Category lists continue after the featured places (no cut-off).
- Opening a place and going back keeps the position in the list; the list no longer jumps up when a place is marked visited.
- Neighbouring places in a list rarely share the same picture.
- The "badge earned" notice can be swiped away.
- Map pins show the category icon for places without a specific interest.
- TO check on a phone: stamps on a narrow screen (SE) and in light mode, map pin icons, picture spread in lists, Travel story sheet.
- Draft "What to test" text (English) for the next upload is in the chat of 2026-12-18; the app was installed on the owner's phone as rel25 and rel26 (not uploaded to TestFlight).

Archive (shipped versions):
- (none yet)
