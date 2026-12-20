Open questions for the owner (collected 2026-12-17; answer here or in the chat)
- [x] DONE 2026-12-19 (rel39, owner decisions in the chat): six Ukrainian cities added by hand (Mariupol Q37133, Horlivka Q157260, Kamianske Q156719, Kremenchuk Q156724, Bila Tserkva Q33342, Kerch Q157065), countryCodes UA only, featured on merit (ratings 5.47-6.48; older Ukrainian cities featured only by art have 3.8-4.2: lower the new ones if wanted); name 'Kamianske' (Wikipedia/artist spelling; 'Kamyanske' is no longer searchable, aliases map ids only); no facts/population yet (facts job needs network, not run). Luhansk (Q134279) has art but stays NOT featured by owner decision: `Scripts/art_not_featured.json`, the sync skips it. Websites of occupation authorities removed for 13 places via `Scripts/details_blocklist.json` + an automatic rule (rk.gov.ru etc. for UA-only places in occupied regions). Art compression 1280/75 is now in the real `Scripts/optimize_art.py` (bundled resources about 933 MB). Enamel is the default badge style (owner, 2026-12-19). Pro for extra badge styles: owner leaning to paid; my advice was free in 1.0 and a paid pack of NEW things in 1.1 (decision still open; needs AGENTS.md edit + StoreKit unlock if paid).
  - [ ] TO check on the phone (rel39): Enamel everywhere (dark/light, collections, badge sheet, Share, rank sheet, notices, onboarding); city lines; the six new Ukrainian cities in search; Kerch page has no website; the stand-in picture note and the mail request; Explore deep scroll with marks.
  - [ ] Still open: 'Pro' decision; facts for the six new cities; occupied-territory Ukrainian places still featured only by art (Makiivka, Melitopol, Kherson...): fine unless the owner wants a rule like Luhansk's.
- [ ] (2026-12-19) Store screenshots: re-shoot requested after Enamel became the default and the stand-in note appeared (screenshots agent run 2026-12-19; result to be checked by the owner before the next upload; the previous shots showed Classic badges).
- [ ] (2026-12-19) Open from the review: city values that are correct but odd as a subtitle (Vatican City, El Prat de Llobregat, Vers-Pont-du-Gard); trailing comma in a city string is shown as is (no such data today); two places in two lists keep the picture of the first list (rare neighbour repeat); Art Institute of Chicago missing from the catalog; AppStore text updated in the repo, App Store Connect copy to be updated by the owner on the next upload.
- [ ] (2026-12-19) Stand-in picture note (rel37): "Send a request" builds a mailto: to the existing contact address; only the simulator fallback (no Mail) was seen. TO check on the phone with a mail account. Store screenshots: the note shows on every place with a stand-in picture; existing shots were NOT re-checked (rule added in docs/screenshots.md): look at them before the next upload.
- [x] DONE 2026-12-19 (rel38): session review of commit 9e96bb4 (base e372c36) by code-reviewer, docs-reviewer, test-reviewer; one round. Fixed: stale/cross-list picture picks (published only after the staleness check, set once per list), id-indexed own-art lookup, ExploreLog safe (@MainActor, switch `-exploreLog NO`, still on in Release), ScrollAnchor guard, BadgeDetailPresenter race, stale comments, Sources copy (cities, "Everymilestory.com"), App Store text "about 21,400 places", tests strengthened (1,716 pass; the timing test `aPageCostScalesRoughlyLinearlyWithTheCatalogSize` fails only under heavy machine load and passes on rerun: never loosen).
  - [ ] TO check: nothing was run on a phone for these fixes; ExploreLog must be defaulted off or removed once the Explore jump is confirmed fixed; reviewers did not read BadgeStyleArt, PostcardArt/View, ProgressRings, RankLevelsSheet, SettingsView, ShareCardArt, PlaceShareCardArt, OnboardingView, AwardCollectionsView and did not run the city script or check city data correctness/licence of new images.
- [ ] (2026-12-19) Art compression: phone builds use 1280 px / quality 75 from a scratch copy (938 MB app, looks fine to the owner so far); the real `Scripts/optimize_art.py` is still 1600 / 80 (1.3 GB). Accept variant B and move the parameters into the real script?
- [ ] (2026-12-19) City line: Art Institute of Chicago is not in the catalog (Field Museum and Museum of Science and Industry are). Add it? 46 places with a tie between two cities have no city on purpose; some small-commune values read oddly (Vatican City, El Prat de Llobregat, Vers-Pont-du-Gard). Show the city on the postcard too? (the postcard builds its own line)
- [ ] (2026-12-19) Design-owned files touched by the developer: `ShareCardArt.swift` (new `ShareCardBadgeView`), earlier `OutlineArt.swift`, `PostcardArt.swift`: design agent to confirm. Badge faces are off-centre in the PNGs (0.5-10 px of 540, different disc sizes): code now centres them; ask design to re-export centred. Field Patch `collectionBase` centre is dark slate: lighten?
- [ ] (2026-12-19) Compact Journey card: stamp or date in the corner? (date in the bottom-right overlay where no stamp is drawn); Pro unlock for extra badge styles (currently free; needs the owner's word and an AGENTS.md edit).
- [ ] (2026-12-19) Artist: 3 more `historic_boreal` generic pictures (`_04…_06`), see support/cities-art-missing.md section Е.
- [x] DONE 2026-12-17 (owner approved): AGENTS.md network paragraph now records it. Was: add to the network paragraph that outbound links are handed to the system and that Travel stories open in a system Safari sheet (SFSafariViewController, out of process, our code makes no request). The code reviewer flagged the missing record as a rule gap.
- [x] Credit of the blog stories: "Everymilestory.com" (the blogger asked to stay anonymous, 2026-12-19); changed in stories.json, Sources text and scripts. In code, not seen on screen: TO check on the phone, a story row reads "by Everymilestory.com" and Settings > Sources > Travel stories has no personal name.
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
- [x] DONE 2026-12-17 (in-app sheet is NOT yet on a phone, rel24 has the external-Safari version): Travel stories. A 'Travel story' row on the place page (before About) opens the blogger's review (Everymilestory.com, Every Mile Story, everymilestory.com) INSIDE the app in a system Safari sheet (SFSafariViewController, out of process; our code makes no request; every other outbound link stays external), URL + ref=roampass&pid=<place id>. Data: Scripts/stories.json -> Scripts/build_stories.py -> Roampass/Resources/stories.json (https only, max 5 per place; 62 blog stories on 72 places, entered in bulk via Scripts/blog/attach_stories.py; the owner adds more in the admin tool: Stories tab / place editor). Credited in Settings > Sources and licenses. Added with it: 54 catalog places from the blog (Wikidata) with Claude opinions. Blog side: the blogger hides his header for ref=roampass himself. Phase 2, NOT started and needs the owner's written agreement with the blogger plus an AGENTS.md art-rule change: author illustrations replacing ours where they exist (keep ours as the fallback; a revocation means a new app release, there is no server), flag + attribution.
- [x] Report wrong picture
- [x] DONE 2026-12-16 (in rel23): Onboarding (welcome tour) on first launch: 4-5 swipeable pages, scaled-down live app screens with a one-line caption each (explore + films, map with clusters, passport stamps, badges/progress, share cards), Skip + Get started, shown once (a local "seen" flag on the device is fine, owner confirmed; nothing in iCloud), replay from Settings. No permission requests, no subscription. Idea from the owner 2026-12-16; needs design before work.
- [x] Более хаотичное расположение штампов как в welcome tour DONE 2026-12-17 (in sources, owner approved the look on the simulator): Progress > Stamps overlap sideways ~12% and between rows, right column hangs lower, stable per-place nudge and rotation, newest on top; VoiceOver order unchanged (ProgressTabView.swift, StampScatter)
  - [ ] TO check: на телефоне и на узком экране (SE): печати не обрезаются, в светлой теме читаемо; много печатей в стране (сотни) не тормозит

Issues (open)
- [x] Sloboda National Park - картинка показывает северное сияние :) DONE 2026-12-17 (in sources, owner: all ok)
- [ ] Explore: при отметке visited / возврате из карточки список «скачет», карточка пропадает. REOPENED 2026-12-19: владелец воспроизвёл на rel31–rel34 (запись экрана и логи Console). Настоящая причина (лог rel33: `scroll offset jumped 8234 -> 6694`, список НЕ пересобирался): высота отмеченной карточки менялась (штамп выше текстового блока, строка даты, лишние строки названия/фильмов), ленивый список пересчитывал оценку высоты и сдвигал offset, сильнее на большой глубине. Сделано (rel35/rel36, в коде, на экране владельца НЕ подтверждено): карточки одной детерминированной высоты (название в одну строку, фильмы капсулой на картинке, штамп 96 pt поверх угла, высота при отметке не меняется), якорь прокрутки на iOS 18+, расширенный лог `explore` (любой скачок >400 pt с контекстом). iOS 17 без якоря. Pull-to-refresh, поиск и компактный вид не проверены.
  - (rel37, 2026-12-19, в коде, не проверено на экране) ещё: компактные строки получили фиксированную высоту (масштабируется с шрифтом), метка типа большой карточки в одну строку (после отметки она могла переноситься и увеличивать карточку), DEBUG-проверка `ROW HEIGHT MISMATCH`. Не гарантировано: крупные размеры шрифта (высоты могут различаться), iOS 17 (нет восстановления позиции), «уплыло само» не воспроизведено.
  - (rel38) картинки видимых карточек публикуются один раз на список и не меняются при смене списка; якорь прокрутки сброс отменяется и требует смены высоты содержимого; лог `explore` по-прежнему включён в Release (выключатель `-exploreLog NO`).
  - [ ] TO check: на телефоне (rel38), глубина 8000+ pt: отметить из списка и из карточки, вернуться; «сам по себе» скачок; если скачет: Console, фильтр `explore`, строки `scroll offset jumped … last event`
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
- (added 2026-12-19, in rel35/rel36, NOT yet seen by the owner on a phone unless noted) Four badge styles in Settings (Classic, Enamel, Postcard, Field Patch), 32 illustrated faces each, collection medals with their own locked base; rank emblems in the three illustrated styles.
- Place share card: the picture is cropped around the main subject; panorama cards let you choose the corner for the title plate.
- Settings: one equal padding for all cards; the badge sheet no longer opens full screen by mistake.
- Explore: places you mark visited stay where they are until you pull to refresh, change a filter or search; cards have the same height, a bigger visited stamp, film locations on the picture.
- Museums, towers, bridges, castles and other landmarks show their city ("Chicago, Illinois, United States"), 2,347 places.
- Serial-site components have readable names ("Alta rock art: Bergbukten 1", "Cusco: Casa de Carmen Alto 166").
- Neighbouring places no longer show the same picture in Explore lists and search.
- Bigger badges in Progress with centred rings; badge sheet with a 1.5x medal and a Share button ("I earned a badge"); bigger emblem in the rank levels sheet; clearer outlines on state, province and country badges.
- (added 2026-12-19, rel37) Badge share opens the standard share window with the badge card first (cream paper, big centred medal); badge faces centred in their rings; collection medals (states, provinces, countries) and Places rings are as big as the main badges and "All ..." is no longer larger.
- A small paintbrush note on places that show a close-match picture instead of their own: opens "A close match for now" and offers to send a request by e-mail (opens in the user's mail app; nothing is sent by the app).
- Link buttons on the place page stack when they do not fit on one line.
- Three more pictures for historic places in the north.
- (rel38) Pictures of visible cards no longer change when you move between lists; faster picture lookup; settings and sources text mention cities.
- (added 2026-12-19, rel39) Enamel is the default badge style for new installs (anyone who already chose a style keeps it); locked collection medals are clearly dimmer than earned ones; the badge style picker marks the chosen style with a ring and a check.
- Six more Ukrainian cities (Mariupol, Horlivka, Kamianske, Kremenchuk, Bila Tserkva, Kerch) and new illustrations for 18 Ukrainian cities.
- Websites of occupation authorities are no longer shown on place pages (13 places).
- Travel stories are credited to Everymilestory.com (no personal name).
- Cities have their own art by region (city regions), fun facts for more places, nationalpark art.
- TO check on a phone: stamps on a narrow screen (SE) and in light mode, map pin icons, picture spread in lists, Travel story sheet.
- Draft "What to test" text (English) for the next upload is in the chat of 2026-12-18; the app was installed on the owner's phone up to rel39 (2026-12-19; not uploaded to TestFlight). rel39 = everything above; the app is about 944 MB with art compressed to 1280 px / quality 75 (see open questions).

Draft "What to test" text for the next TestFlight upload (written 2026-12-19, English, covers everything up to rel39):
- Badges: open Progress > Badges. Badges are bigger now. Tap one to see it large; share it with the new Share button. Try the four badge styles in Settings.
- Ranks: tap your rank on Journey to see the levels sheet with the new emblems.
- Cities: museums, towers, bridges and castles now show their city under the name (for example "Chicago, Illinois, United States").
- Explore: mark places as visited in a long list, open a place and come back. The list should stay where it is, with no jumping and no cards disappearing. Pull down to refresh.
- Pictures: scroll Explore and search; neighbouring places should not show the same picture.
- Stamps and cards: visited places show a bigger stamp; all cards have the same height.
- Close-match pictures: on a state park or reserve with a small paintbrush on its picture, tap it and try "Send a request" (it opens your mail app with a prepared message).
- Badges again: Enamel is the default style now; in Settings > Badge style the chosen style has a ring and a check. In the collections (states, provinces, countries) the places you have not visited are clearly dimmer.
- Please tell us about: anything that jumps, cut-off text in large text sizes or light mode, and badge rings that look off-centre.

Archive (shipped versions):
- (none yet)
