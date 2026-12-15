# Roampass art style ("Modern Explorer")

Everything visual is **ours**: drawn in code (SwiftUI `Canvas` / `Shape`) or as our own vector/PNG assets. Never trace, recolor or imitate a specific copyrighted illustration: not National Park Passport stickers, NPS arrowhead or park logos, WPA poster originals, UNESCO emblem, or any park authority's branding. Our artwork is an interpretation, not an official representation or a photograph.

## Mood

A personal atlas and collection of travel postcards. Deep navy-graphite in dark appearance, cool light surfaces in light appearance, blue accents, and calm, crisp typography. Art is the hero: original AI-generated painterly landscape postcards with brush texture, atmospheric depth, region-appropriate natural tones, and generous negative space. The native vector fallback uses flat, layered shapes without gradients or noisy outlines. Neither source dims artwork for unvisited places.

## Palette

All UI and native drawing colors are tokens in `Theme.swift`; never hard-code hex elsewhere in code. UI colors adapt to light and dark appearance. Primary UI text on canvas and surface and secondary UI text maintain accessible contrast. The native artwork and paper swatches are fixed; the round Passport stamps keep the same six ink families in both appearances, with lighter values on midnight paper. The generated PNG illustrations retain their original colors.

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `canvas` | #EEF2F8 | #0A1018 | background |
| `surface` | #FFFFFF | #141D2A | cards, rows |
| `ink` | #0E1B33 | #EEF3FA | primary text |
| `slate` | #4B5C73 | #9FAEC4 | secondary text |
| `line` | #D6DEEA | #263449 | dividers, tracks |
| `accent` / `forest` | #2B6CB0 | #8CCBFF | app accent, actions (blue in both themes) |
| `actionFill` | #1F4E8C | #1F4E8C | solid fills for primary buttons, selected chips, the Map card capsule and the shared Visited badge (0.96 opacity on art); white text (8.3:1). |
| `mapVisited` | #5AB0FF | #5AB0FF | visited map markers (22 pt pin with a white ring and check) and the Map legend swatch; brighter than `accent` for contrast on the dark map. Unvisited places are 8 pt `slate` dots |
| `dangerFill` | #B03B3B | #B03B3B | removal confirmations (visit chip prompt, place-page bar); white text |
| `chipScrim` | #0A1429 at 50% | clear | darkening over the frosted "Mark as visited" chip in light mode, so its white label is legible on pale art |
| `cardScrim` | #F5F8FC | #0A0F1A | Dark-mode plate veil (ink, slate text) and the fill of the small label capsules; light mode uses a bottom band of `ink` with white text instead |
| `bannerSurface`, `bannerBlue`, `bannerGold` | fixed | fixed | milestone banner surface, ring and icon tints |
| `groupNational` | #355C8C text, #3F6C9E fill (white on it) | #9DBBDC | National parks, symbol `tree` (muted blue) |
| `groupNature` | #2F7391 text, #3E86A6 fill (white on it) | #8EC3DB | Nature reserves, `pawprint` (steel blue) |
| `groupRegional` | #62568A text, #6E6296 fill (white on it) | #B8AED8 | State and regional parks, `tent` (muted violet) |
| `groupLandmark` | #7A6A55 text, #8C7B65 fill (white on it) | #D2C3A8 | Landmarks, `mappin.and.ellipse` (stone) |
| `groupWorldHeritage` | #4C5BAE | #A9B4F0 | Heritage sites (display name; raw value `worldHeritage`; plain words only, no UNESCO emblem; the place page still names the designation "UNESCO World Heritage"), `globe.europe.africa` (indigo) |
| `groupHistoric` | #84507F | #D3A6CE | Historic sites, `building.columns` (mauve) |
| | | | The six `PlaceGroup` colours are used by the Journey rings, Explore rows and chips; no green, amber or red. |
| `danger` / `coral` | #9E4946 | #FF9E9A | errors and destructive actions only; never a group colour |
| `paper` / `paperInk` / `paperSlate` / `paperLine` | #E8EFEB / #243F35 / #516C60 / #BACBC0 | same | passport pages and stamp background |
| `art*` | natural fixed palette | same | native fallback artwork |

The native fallback `art*` colors are organized into natural families: blue-green sky, distant fog, deep pine, water, mountains, moss, sandstone, clay, and sun. Use a few complementary tones per scene, not random category colors. White die-cut borders and white snow are fixed.

The standalone passport design kit uses additional fixed swatches in `Theme.swift`:

| Paper tone | Ground | Engraved linework | Suggested text / custom stamp ink |
| --- | --- | --- | --- |
| Cream | #F3EBD7 | #998365 | #544733 |
| Pale blue | #E1EAF0 | #768EA4 | #334F66 |
| Midnight blue | #263B54 | #809EB8 | #CFDFEF |

The cover uses deep blue-green leather (#203A42), shaded blue-green edges and warm gold foil (#D1B477). The paper linework is translucent so the collected content remains dominant.

## Home, Explore, and cards

Journey begins with compact statistics and the shared Home / Global switcher; Explore's suggested places use the same single-column `PlaceList` as the other lists. Every place card uses the entire available content width with a 16:9 landscape illustration, then category, place name and country; visits have a compact checkmark badge and date. Unvisited artwork is just as beautiful; there is no empty silhouette or “Not yet” badge. The detail page starts with full-bleed postcard art, then place details and the collected sticker. Earned stamps live in the Stamps segment of Progress, not on the postcard or detail.

## Postcards and stickers

- The full-bleed postcard and die-cut sticker first use optimized, bundled copies of our original AI-generated PNG artwork from `Art/places/wd_Q<id>.png`, matched by stable place ID (including known aliases). When no named illustration is present, use the generic painterly artwork collection by art category and climate (see below); `PlaceIllustration` is the native vector fallback.
- The named master collection contains 449 individually generated PNG compositions, including US and Canadian parks and worldwide landmarks. Named artwork is registered by stable place ID, including known aliases. Other places use deterministic generic illustrations or the native fallback. Generic and procedural artwork are stylized interpretations, not assertions of an actual vista.
- The native scene primitives are normalized paths and fills; composition includes sky, distant landscape, a recognizable focal element, foreground, and one accent (sun, moon, bird). Bundled illustrations are aspect-filled, downsampled and cached at display resolution, with the original PNGs retained for future printing. Both sources work without device networking.
- Die-cut shapes: circle, rounded square, shield, arch-top, arrowhead-free pennant. No NPS arrowhead. A white border separates the sticker silhouette from the artwork. No text or visit badge is part of the illustration.
- These assets can be reused for a future print service; no print export, print ordering, or purchases are offered today.

## Generic painterly postcard collection

The original generated postcard collection now extends beyond the 64 named US national parks. Generic images illustrate a biome and approximate latitude band, not a particular park or landmark. They must not contain place names, copies of specific copyrighted illustrations, text, borders, logos, or official emblems. Maintain the same painterly travel-postcard grammar as the named PNG collection: 16:9 landscape compositions, region-appropriate vegetation and landforms, atmospheric perspective, varied seasons, lighting, and focal subjects. Each source PNG is 1672 × 941 pixels.

Generic source images live in `Art/generic/` and use `<biome>_<climate>_<NN>.png` (e.g. `forest_boreal_01.png`). The registry `Art/generic/generic.json` is a JSON array of objects with exactly `biome`, `climate`, and `file` string keys; `file` is the PNG basename, not a path. Only actual existing images belong in the registry. Keep entries and filenames unique, with stable names, and use Core `Biome` raw values as art categories, plus art-only category keys from the design briefs (including `skyscraper` and round 3 categories). These keys do not add Core biomes; subtype mapping is separate application integration.

Climate keys are defined by absolute latitude in degrees, identically in both hemispheres:

| Key | Absolute latitude |
| --- | --- |
| `polar` | > 66° |
| `boreal` | 55°–66° inclusive |
| `temperate` | 35° to less than 55° |
| `subtropical` | 23° to less than 35° |
| `tropical` | Less than 23° |

Aurora is reserved for a few polar variants only. All boreal and warmer generic artwork uses ordinary skies; aurora is present only in `forest_polar_02.png` and `glacier_polar_03.png` after the full visual audit of 322 registry entries on 2026-12-14.

The offline selection order is named place-ID artwork (including known aliases), exact art-category and climate group, closest climate group in the same art category, and finally the existing native vector fallback when no usable generic group exists. Select among a group's variants deterministically by stable place ID, not random per render. Both postcards and die-cut stickers share the choice. The art-only skyscraper category is intended for selection by the catalog subtype, before the general biome category; its selector is part of the separate application integration work. The asset registry itself does not select artwork.

The generic artwork registry comprises 387 distinct variants in 125 art-category/climate groups:

| Art category | Polar | Boreal | Temperate | Subtropical | Tropical |
| --- | ---: | ---: | ---: | ---: | ---: |
| airport | – | 2 | 3 | 2 | 2 |
| beach | – | 1 | 3 | 3 | 4 |
| canyon | – | – | 3 | 3 | 2 |
| capital | – | 2 | 4 | 3 | 3 |
| cave | – | – | 3 | 2 | 2 |
| city | – | – | 3 | 2 | – |
| coast | – | 8 | 10 | 3 | 8 |
| desert | – | – | 2 | 3 | – |
| forest | 2 | 10 | 14 | 11 | 11 |
| glacier | 3 | – | – | – | – |
| historic | – | 3 | 9 | 5 | 3 |
| lake | – | 3 | 10 | 3 | 3 |
| metropolis | – | 1 | 4 | 3 | 3 |
| monument | – | 3 | 6 | 3 | 3 |
| mountain | 2 | 8 | 10 | 3 | 3 |
| plains | – | – | 3 | – | 3 |
| sacred | – | 1 | 3 | 3 | 2 |
| ski | 1 | 3 | 3 | 1 | – |
| skyscraper | – | 2 | 3 | 3 | 3 |
| volcano | – | – | – | – | 3 |
| wetland | – | – | 3 | 3 | 3 |
| themepark | – | – | 3 | 2 | 1 |
| zoo | – | – | 3 | 2 | 2 |
| garden | – | – | 3 | 2 | 1 |
| divesite | – | – | 1 | 2 | 3 |
| cavern | – | – | 2 | 2 | 1 |
| peak | 1 | 3 | 3 | 2 | 2 |
| statepark | – | 2 | 3 | 2 | – |
| lighthouse | – | 2 | 3 | 2 | 1 |
| castle | – | 2 | 3 | 2 | – |
| bridge | – | 2 | 3 | 2 | 2 |
| ruins | – | 1 | 2 | 3 | 2 |
| temple | – | – | 2 | 2 | 2 |
| tower | – | 1 | 2 | 2 | – |
| cathedral | – | 1 | 3 | – | – |
| mosque | – | – | 1 | 2 | – |
| gate | – | – | 2 | 1 | – |
| museum | – | 3 | 5 | 3 | 1 |
| **Total** | **9** | **64** | **143** | **92** | **79** |

Coastal variants include both sandy and rocky shorelines; temperate canyon variants include a waterfall and a river valley. The 11 skyscraper variants cover boreal, temperate, subtropical and tropical settings. Neutral modern city scenes (tree-lined residential street, waterfront bridge and urban park) now occupy `city_temperate_01–03.png`; the former European-style city originals are preserved byte-for-byte as `historic_temperate_07–09.png`. The registry is the source of truth for actual asset counts.

Production queue metadata is kept separately in `Art/generic-plan.json`, `Art/landmarks-plan.json`, `Art/canada-parks-plan.json`, `Art/art-round-3-plan.json`, `Art/art-round-4-plan.json`, `Art/art-round-5-plan.json`, `Art/art-us-cities-plan.json`, `Art/art-top-places-plan.json`, `Art/art-mountains-plan.json`, `Art/art-audit-priority-plan.json` and `Art/art-museums-lakes-plan.json`; only actual verified PNG masters belong in the generic registry.

## Stamps

- Collected visit stamps in the Stamps segment of Progress use one original round design, `VisaStamp`, with two fine concentric rings and optional small dot or star accents. Transparent ink sits directly on cream, sepia-leaning engraved passport paper, or midnight paper in dark appearance.
- The upper name follows a left-to-right arc of up to 220°. Fixed-size bold type fits using measured glyph advances, down to 60% of its starting size; when necessary, common descriptive phrases are shortened and the label is capped at 34 characters including an ellipsis. The lower arc reads region and country left to right (upright), reducing its type and dropping the country if needed.
- The date is centered in tracked monospaced capitals (`JUN 09 2022`) with an optional original monochrome engraving beneath. An undated stamp uses a larger engraving instead. Original single-color path engravings follow the specific place subtype where defined: bridges, castles, lighthouses, monuments, towers, skyscrapers, cities, capitals, ruins, temples, cathedrals/basilicas, mosques, sacred sites (faith-neutral), gates, airports, beaches, ski resorts, dive sites, zoos, gardens, theme parks and generic landmarks/attractions. Mountains, caves, rivers, waterfalls and islands use their matching landscape symbols; protected areas, mixed heritage sites and unrecognized subtypes retain their biome engraving. Eighteen original named engravings take precedence by stable place ID: Statue of Liberty, Eiffel Tower, Big Ben, Taj Mahal, the Giza pyramids, Sydney Opera House, Sagrada Família, Leaning Tower of Pisa, Notre-Dame de Paris, Christ the Redeemer, Great Wall, Stonehenge, Petra, Angkor Wat, Great Sphinx, Burj Khalifa, Kyiv and Kharkiv. All other places retain their subtype or biome engraving. The same selector serves the collected and newly pressed stamp; never use a real park seal, emblem or logo.
- Six country-stable ink families (blue, graphite, pine, violet, wine, ochre) have corresponding light and dark paper swatches in `Theme.swift`. Small deterministic variations in rotation and position, pinprick-sized ink wear and a lightly faded edge give the impression character.
- Country pages show up to six stamps in two columns, sized at 160 pt (200 pt on larger pages) and proportionally fitted only when the available slot is smaller. Stamp lettering is not independently affected by Dynamic Type. Tapping an impression opens the place detail; the accessibility name retains the full place name and visit date or unknown-date state.
- Twelve example impressions in each theme are available as Xcode previews and in [the light proof](../Art/passport/visa-stamps-light.png) and [the dark proof](../Art/passport/visa-stamps-dark.png). The proof dates are illustrative.

## Passport design kit (standalone components)

Three scalable, code-drawn packages are available for passport layouts. These separate drawing components do not select visits or change stored stamp seeds. The production visit impression is the round `VisaStamp` described above.

- **Paper:** `PassportPaper(tone: .cream)`, `PassportPaper(tone: .paleBlue)`, and `PassportPaper(tone: .midnightBlue)` provide interwoven guilloché, engraved border ribbons and an abstract globe watermark. The flexible background fills its supplied dimensions without introducing any page text or stamp positions. Use `PassportPaper()` for cream in light appearance and midnight blue in dark appearance. Use the selected `PassportPaperTone.ink` for custom text and stamps (particularly on midnight blue); round visit-stamp inks choose contrast appropriate to the paper appearance.
- **Cover:** `ClosedPassportCover()` is a closed notebook in a 5:7 aspect ratio. The layered cover boards, page block, spine groove, fine leather grain, original globe-compass emblem and gold-foil “ROAMPASS” title are all rendered locally. The cover contains no government seal, park logo or borrowed design.
- **Frames:** `VisaStampFrame(shape:ink:angle:)` gives an empty frame. Add a `text:` argument for a centered, automatically fitted inscription, or use a trailing view-builder closure for a fully custom interior. All six legacy `StampTemplate` shapes share their double-stroke geometry with the standalone `StampView`; the frame and custom content rotate together. The custom content is laid out in a central 156 × 134 safe region of a 300 × 300 design (`VisaStampFrame<EmptyView>.safeTextArea`) and scales with the whole frame. Strokes and content can use the paper tone's contrasting ink or any caller-selected color. The earlier `StampFrame(template:color:angle:)` spelling remains an alias for compatibility.

```swift
VisaStampFrame(shape: .notchedRect, ink: PassportPaperTone.cream.ink, angle: .degrees(-4)) {
    VStack(spacing: 8) {
        Text("YELLOWSTONE")
            .font(.system(size: 24, weight: .bold, design: .serif))
        Text("13 DEC 2026")
            .font(.system(size: 18, weight: .medium, design: .monospaced))
    }
    .multilineTextAlignment(.center)
}
```

The “Passport papers”, “Closed passport cover”, and light/dark stamp-frame Xcode previews demonstrate the design kit independently of any production screen. The native SwiftUI drawings are the scalable source of truth. The PNG proofs in [`Art/passport/`](../Art/passport/) are not bundled by the app:

- [`preview.png`](../Art/passport/preview.png) — design sheet (1500 × 1760) rendered from the native linework on macOS, with example custom text; not an iOS app screenshot.
- `paper_cream.png`, `paper_pale_blue.png`, `paper_midnight_blue.png` — unlettered 1200 × 1680 paper samples.
- `cover.png` — 900 × 1260 cover with transparent surroundings.
- `frames/frame_*.png` — six 900 × 900 transparent, unrotated and empty frames in the pale-blue paper ink, ready for visual layout experiments. Use the SwiftUI component to customize ink, rotation, and content at any scale in the app.

## Icon and empty states

The app icon shows a single warm cream location pin with a midnight-navy check mark in negative space, set against a dark midnight-navy background. The large, clean silhouette keeps the symbol readable at small icon sizes. It represents a personal collection of visited places. It is a text-free, opaque 1024 × 1024 RGB PNG in `Roampass/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`, with no baked-in rounded corners. The project generator preserves this checked-in icon asset. Empty states use a single system symbol and concise, helpful copy.

## Accessibility

Use standard system typography with Dynamic Type for UI; artwork, including stamp text, scales as a fixed design. Card and round Passport stamp accessibility labels describe the full place name and visit state including date; the legacy standalone `StampView` label also includes any stored inscription. Never rely on color alone for visit state (use a checkmark and explicit text). Artwork described by its parent may be decorative.


## Provenance of artwork
- **Code-drawn art** (biome kits, stamps, standalone passport papers and cover): written by us in SwiftUI / Python, fully ours.
- **App icon:** original artwork generated with OpenAI image tools specifically for Roampass, with no logos, official emblems or copied designs. The bundled PNG is resized from the original square image. The same OpenAI output rights and caveats below apply.
- **Tip jar illustrations** (`Art/tips/tip_1.png` through `tip_4.png`): original 2000 × 800 (2.5:1) painterly travel vignettes generated with OpenAI image tools specifically for Roampass, composed with subjects on the left, generous vertical crop-safe margins and calm, low-contrast natural painted details (not artificial blur or vignettes) on the bottom right for the app's text overlay, without logos, text, borders or copied designs. The same OpenAI output rights and caveats below apply.
- **Place illustrations** (`Art/places/wd_Q<id>.png`, 322 files at the time of writing) and **generic art-category/climate illustrations** (`Art/generic/<biome>_<climate>_<NN>.png`, 375 files): original illustrations generated with OpenAI image tools for Roampass, commissioned by the project owner, no logos, no copies of existing posters or stickers. Per OpenAI's terms of use the owner holds the rights OpenAI has in the output and may use it commercially (app, printed stickers, postcards, books), no royalty. The project owner confirmed this on 2026-12-13 (statement pasted into the session; the terms themselves should be re-checked before the paid launch).
- **Caveats the owner accepted:** purely AI-generated images generally get no copyright protection of their own in the US, so competitors could copy them; human-made composition and collection design can be protected. Third-party rights still apply: never add logos, park-service emblems or copies of existing illustrations; never present products as official NPS souvenirs; a lawyer should check trademarks and product wording before mass-producing merchandise.
- **Disclosure:** the About screen must say: "Roampass features original AI-generated travel illustrations created specifically for our collection. Roampass is an independent project and is not affiliated with the National Park Service." (UI task: add it to Settings > About.)
- New named illustrations retain `wd_Q<id>.png` (or `.svg`); generic PNGs retain the biome/climate/variant naming and registry described above. Both collections follow the same visual grammar; record in the PR/commit message how each was produced.

## Pipeline
- Masters (print quality) live in `Art/places/`, `Art/generic/` and `Art/tips/`; never edit them for the app.
- The app bundles compressed copies: `Scripts/optimize_art.py` writes HEIC (max width 1600 px, quality 80) into `Roampass/Resources/PlaceArt/` (same structure and base names). It runs automatically from `Scripts/generate_project.py` and `Scripts/check.sh`, and is idempotent.
- Never edit `Roampass/Resources/PlaceArt/` by hand; it is regenerated and orphaned files are removed. `Art/` is not part of the app target.

## Awards

Medals (shown to the user as "badges", shown on the Awards tab, screen title "Awards", which has only badges) are drawn there: earned = filled 16% tint disc with a 4 pt ring in the series colour and an SF Symbol; the next, locked medal = dashed `line` ring and a grey symbol with "N of M" under it. Series colours reuse existing tokens (`awardPlaces` = `accent`, `awardCountries` = `groupNature` cyan, `awardContinents` = `groupRegional` violet; "firsts" use their `PlaceGroup` colour). Symbols: places `mappin` (1), `mappin.and.ellipse` (up to 10), `star.fill` (up to 100), `trophy.fill`; countries `flag.fill`; continents `globe.europe.africa`; firsts the group symbol (`mountain.2`, `tree`, `pawprint`, `globe.europe.africa`, `building.columns`, `mappin.and.ellipse`). No green, amber or red.

The Cities layer (`regionalCities`, title "Cities", off by default, no badges) reuses the existing `ocean` token (teal-blue, no new colour) and the symbol `building.fill`, distinct from Iconic cities (`building.2.crop.circle`) and Capitals (`building.2`). Settings shows a plain footnote under its row: "Regional capitals and large cities. Off by default." Interest group tokens (light / dark): `groupLighthouses` #2C5F9E / #8FB6E8, `groupCastles` #6B4F9A / #C1A9E6, `groupMountains` #3A6E86 / #9CCADF, `groupDive` #2A7A8C / #86D0DE, `groupCaves` #56637A / #B7C3D6, `groupCapitals` #84489A / #D9A6EA, `groupCities` #3F5F8F / #A3BCE0 (blue, violet, cyan and slate families; no green, amber or red). Symbols: `light.beacon.max`, `shield` (castles), `mountain.2`, `water.waves`, `circle.dotted`, `building.2` (capitals), `building.2.crop.circle` (iconic cities). Later interests (light / dark; muted, no green, red or amber): `groupBeaches` #978455 / #E0D199 (sand, `beach.umbrella`), `groupSki` #5B7FA6 / #B5CDE6 (icy blue, `figure.skiing.downhill`), `groupSacred` #8E6470 / #DDB8C2 (rose-grey, `sun.max`: religion-neutral), `groupAirports` #4A6572 / #AFC4CF (steel slate, `airplane`), `groupEntertainment` #6C5BA8 / #C4BBF0 (periwinkle, `ticket`), `groupZoos` #7E6A5A / #D0BFAF (taupe, `hare`). Every group has its own symbol: national parks `tree`, state and regional `tent`, nature reserves `pawprint`, UNESCO World Heritage `globe.europe.africa`, historic sites `building.columns`, landmarks `mappin.and.ellipse`. Interest medals use the group colour and symbol.

Progress rings (Progress tab; the old Explore "Explore by category" plates no longer exist) list only groups with more than one place in the current scope and at least one visited place there, three per row (two at accessibility text sizes) in a `RingGrid`, ignoring the Settings group switches; smaller or unvisited groups are left out. Accessibility label stays "Title, X of Y visited".

Explore lists only the enabled groups (as category chips); the Progress rings do not follow the Settings switches.

Awards tab display rules: a badge series appears only once its first badge is earned (earned badges, then the single dashed next badge at the end of the flat grid); series with nothing earned are hidden. When a segment has nothing to show it uses one centred empty state (`EmptyStateView`: 56 pt `slate` symbol, title, one secondary line, about 55% of the height): Badges `rosette` "No badges yet" (a second line names the badge categories: national parks, heritage sites, castles and so on), Progress `chart.pie` "No progress yet" ("Nothing visited here yet" in a country scope when visits exist elsewhere; the scope switcher stays on top), Activity `clock.arrow.circlepath` "No activity yet".


Explore layout, top to bottom: search field, country filter, ONE horizontally scrolling row of category chips, then the "Suggested places" header with the compact / large toggle (`explore.listCompact.v2`, default large cards) and the list. A chip is a capsule with the group symbol (group colour) and the title on one line: neutral `surface` fill when off; selected = soft group-colour fill plus a 1.5 pt group-colour border (trait selected, label = title). Chips are MULTI-select filters combined as a union: tapping toggles a chip, nothing selected means no filter, and VoiceOver announces "N categories selected". Only groups that are enabled in Settings and have more than one place in scope appear, followed by a neutral "Customize" chip (`slider.horizontal.3`) that opens Settings at Interests. The selection survives scope and tab changes, categories that stop being listed drop out, and a ring on Awards or Journey replaces the selection with that one category (scrolled into view). The search field reads "Search <category>" (one selected) or "Search selected categories" and searches inside the selection. With no selection the list is the short suggested list; with a selection it is every unvisited place of any selected category in scope by popularity (windowed, about 30 rows at a time), or the empty state "You have visited every place here". The same chip row (same selection) floats over the map under the header buttons on a `regularMaterial` capsule per chip; with a selection the map shows only pins of those categories (visited ones styled as visited). Visited places live only in Journey. There are no category plates, progress bars or group list screen on Explore. Tab order: Explore (start tab), Journey, Passport, Awards.

Journey (screen title "Visited places"; the compact / large toggle is a round header button beside the gear), top to bottom: the search field, the scope switcher, one `surface` card with three numbers (Places, Countries, Continents; `title` bold numerals in the accent colour, `footnote` labels, dividers between them, stacked at accessibility sizes) and one thin accent `ProgressBar` with the caption "N of M places explored", the category chip row (same chips as Explore; only groups with a visited place in the scope; hidden below two), then the visits newest first under pinned month headers (uppercase footnote on the canvas colour, e.g. "DECEMBER 2026"; a final "DATE UNKNOWN" group). Rows are the large `ListedPlaceCard` or the compact `PlaceMapCard` row, with the quiet checked-in marker. Empty: the standard centred empty state (56 pt slate `safari` symbol, "Nothing marked yet", one line) and a prominent "Find places" button.

Awards tab (screen title "Awards"): only the badges, in one flat grid on a `surface` card; no segmented control. Progress tab (screen title "Progress", tab symbol `chart.bar`, same slot as the old Passport tab): a segmented control "Progress | Stamps | Activity" (menu style at accessibility sizes). Progress = the ring grid (only groups with a visited place) under the scope switcher; Activity = the journal under month headers; Stamps = `PassportPaper` filling the whole screen (the header strip is transparent, so the paper shows under the status bar, the title and the tab bar) with one long sheet of `VisaStamp`s in two columns (160 pt, 200 pt on regular widths; one column at accessibility sizes), under country headers in the paper ink colour (flag emoji, name); stamp rotation, ink and labels as before; tapping a stamp opens the place. Empty Stamps: the standard empty state "No stamps yet" with a "Find places" button.

Checked-in marker: every place card whose visit has a check-in time (large cards, compact and map cards, the Check-in sheet) shows a small capsule `location.fill` + "Checked in" at the top left over the art (`CheckedInMarker`: `cardScrim` fill at 85%, ink text, so it reads over any picture), level with the Visited badge at the top right; the card's VoiceOver label ends with "checked in". On the place page the same marker sits at the left of the Visited bar content (VoiceOver "Visited on <date>, checked in"), and the "Check in here" button is hidden once the visit has a check-in; a plain visit keeps the button, which only adds `checkedInAt` and never changes the visit date.

Activity journal: a check-in is its own row ("Checked in at <place>", `location.fill` in a slate disc like the other rows, tapping opens the place) next to the plain "Visited <place>" row, which carries no check-in marker.

Place page: the "Wrong picture?" link under the hero is gone. A full-width "Report error" button (same style as "Official website": group fill, `exclamationmark.bubble`) sits right before the Sources card, with the caption "Tell us if the picture, the description or anything else about this place is wrong." in secondary footnote text. Source rows are footnote text in 44 pt link rows with no extra spacing between them.

Place plate (map card, compact row, Check-in match): the top third of the art stays clear. Dark: `cardScrim` veil with `ink`/`slate` text. Light: a bottom-anchored `ink` (navy) gradient up to 90% with white title and 92% white subtitle plus a soft `ink` shadow, so title, location and the Visited line stay readable over any picture, also beside the fresh stamp; the group label and Checked-in capsules keep their `cardScrim` fill. On the map, a pushed place page hides the floating locate, check-in, map, settings buttons and the chips (they live outside the navigation stack, so the stack's path drives their visibility).

Place page buttons: every action button on the place page (and "Suggest this place" in the Check-in sheet) uses one look, `.placeAction(_:)` in `UI/PlaceActionButton.swift`: minimum height 52 pt, corner radius 14, headline semibold rounded font (Dynamic Type aware), 16 pt horizontal padding, icon before the title via `Label`, 10 pt between buttons. Variants differ only by fill: primary (`actionFill`, white text: Mark as visited, the Visited bar), secondary (`surface` with a `line` hairline, `accent` text: Check in here, Official website, Search on Google, Report error), destructive (`dangerFill`, white: the removal confirmation only). Official website and Search on Google sit side by side with equal widths and heights, and stack at accessibility text sizes. The Visited bar keeps its blue fill, the checked-in marker and the 44 pt remove X, with the same height, radius and font. Table rows inside cards (Visited on, contact rows) are not action buttons and keep their row style.

Generic art categories by subtype: besides the biome categories (forest, mountain, desert, glacier, volcano, city, cave, historic, monument, lake, wetland, canyon, plains, coast), `GenericArtChoice.category(forSubtype:)` maps exact catalog subtypes to art-only categories: beach to `beach`, ski_resort `ski`, sacred_site `sacred`, airport `airport`, theme_park `themepark`, zoo `zoo`, garden `garden`, dive_site `divesite`, capital `capital`, city `metropolis`, cave `cavern`, mountain `peak`, state_park / provincial_park / regional_park / national_recreation_area `statepark`, skyscraper `skyscraper`, lighthouse `lighthouse`, castle `castle`, bridge `bridge`, archaeological_site `ruins`, tower `tower`, temple `temple`, cathedral and basilica `cathedral`, mosque `mosque`, gate `gate`, museum `museum`. `pick(for:available:)` uses that category (with the place's climate and the nearest-climate fallback) only when the bundle has at least one file for it; otherwise, and for every unmapped subtype (national_park, ...), the biome decides. A named illustration still wins over any generic art. `GenericArtChoice.knownCategories` lists every selectable category; files are named `<category>_<climate>_<NN>`, so a new category needs no code or script change beyond this table.

Support Roampass screen (Settings, a heart row at the very top, above Home country, system `heart` symbol in the default tint): the short explanation, then four full-width tip cards with the tier name and localized price over the right side, 10 pt apart. States: loading row, "Tips are not available right now" with a Retry button, buttons dimmed and disabled while a purchase runs, and a single "Thank you!" state (`checkmark.seal.fill` in `accent`, one bounce unless Reduce Motion) after success. Cancel is silent; Ask to Buy shows a short note. VoiceOver reads "Trail snack, $0.99".

Tip pictures: `Art/tips/tip_1.png` to `tip_4.png` (2000 x 800, 2.5:1 masters; tip_1 Trail snack, tip_2 Coffee on the road, tip_3 A treat for Neeka, tip_4 A book for the journey) are original illustrations generated for this project, with the same provenance and no-text, no-logo rules as the rest of the collection. `Scripts/optimize_art.py` writes them as HEIC at 1600 px max width (quality 80) to `Roampass/Resources/PlaceArt/tips/`, inside the existing `PlaceArt` folder resource; the optimized copies must be regenerated from the current PNG masters for the app to display them.

Tip cards: each tier is a low wide strip (`TipCard` in `TipJarView`, 18 pt corners like the compact place cards, `line` hairline, one per row, 10 pt apart). At default text sizes the four strips share the height left under the intro text, `(available - 3 x 10) / 4`, clamped to 90...130 pt, so the screen does not scroll on any current iPhone (it scrolls only if the height is still too small); at accessibility sizes the strips are 130 pt and the screen scrolls. The tip art is aspect-filled, anchored at the left edge and vertically centred. The 2000 x 800 (2.5:1) paintings retain the same scenes with the subjects on the left inside the vertical safe area; the top and bottom bands contain atmospheric background so further cropping by up to 10 percent from either edge preserves the important details. The bottom-right area has quiet, mid-dark, natural low-contrast painted details. `PlateScrim(trailing: true)` (the place-card veil running diagonally, darkest in the bottom-right corner) sits under the text, which is right-aligned in the bottom-right corner with a 12 pt inset: the localized price in title2 bold (white in light mode, ink on the dark veil in dark mode, with the plate soft shadow; no capsule) and under it the tier name in subheadline semibold (up to two lines). A `ProgressView` replaces the price while that tier is being bought. The whole strip is the button with a pressed dim; the others dim and all are disabled during a purchase. At accessibility text sizes the text moves into a `surface` band under the picture. The picture is decorative; the label stays "<name>, <price>". Tip art is converted at up to 1600 px wide like the other art (see docs/design-brief-tips.md).
Pinned to the bottom of the tip screen (safe-area inset, outside the scroll area, always visible) is a centred footnote in `slate`: "Payments are handled by Apple. Roampass never sees your payment details." (Dynamic Type aware, plain static text).

The tip screen intro uses the secondary line style of the empty states (rounded subheadline, `slate`), centred, and its height counts in the strip-height computation.

Supporter heart: before any tip the Settings "Support Roampass" row shows the outline `heart` in `accent`; after the first tip, permanently, a `heart.fill` in `violet` (never coral or red, those stay for errors), with the footnote "Thank you for your support. It means a lot." under the row (footnote, `slate`). In Progress > Activity a tip is a row with a `heart.fill` in `violet`, "You left a tip: <tier name>" (just "You left a tip" for an unknown tier), and the date.

Badge detail: every badge cell in Awards is a button that opens a compact sheet (medium detent, grabber): the same `MedalArt` drawing at up to 180 pt (earned tinted ring, or dashed ring when locked), the title, a status line, and a one-or-two-sentence meaning. VoiceOver reads the cell as "<title> badge, <status>" with the hint "Double tap for details". Rims show progress: a medal's level is its position in the series' thresholds; levels 1 to 2 have a thin single ring in the series colour, 3 to 4 a double ring (outer ring plus a thin inner one), 5 and up a thicker outer ring with the inner one. Completion medals (all countries, all continents, Curiosity, all of an interest) wear a gold double rim (`passportFoil` outer ring, thin `passportFoilShade` inner ring) when earned and the dashed ring while locked; the series colour stays inside for recognition. New symbols: check-ins `location.fill` in `accent`, Curiosity `sparkle.magnifyingglass` in `ocean` (no coral, red, orange or green; not violet, which belongs to Trail Companion and continents). Trail Companion is a `heart.fill` in `violet` on the same ring, shown only once earned. The tip screen intro reads "Tips do not unlock any features. As a thank-you you get a Trail Companion badge."

Notices (`MilestoneBanners`, `MarkMoment`): ONE frosted-glass card for every kind (milestones and awards): `.regularMaterial` fill (readable in light and dark), no border or outline, a soft shadow (dark: black 45 percent, radius 18, y 6; light: `ink` at 16 percent), 20 pt corners, full width minus 14 pt margins and one fixed height of 60 pt, so a queue of mixed notices never jumps. At the left a 40 pt circle filled with its tint at 20 percent holding the symbol (awards: the badge symbol in the series tint; milestones: `mappin`, `flag.fill` or `location.fill` in `accent`); at the right a bold 15 pt `ink` title ("Badge earned", "New country!", "Your first stamp!", "N places visited", "Checked in") and a 13 pt `slate` second line (the badge name, the country, "Keep exploring", the place), each truncated to one line. No caption, no medal art and no gold rim in a notice. At accessibility sizes every kind grows the same way (text wraps, the card gets taller). Notices sit at the top of the screen below the safe area and slide down from the top edge; they show one at a time in a queue (the next after the previous is dismissed or timed out, short notices first, medals after, at most three per action; never stacked). Every notice stays 5 s, medals included; the timer pauses while a finger is on the notice and never runs out with VoiceOver on. Tap or swipe up dismisses the current one.

Museums (`museums`, title "Museums", off by default) reuse the existing `groupHistoric` mauve token (no new colour; no green, red, orange or coral) and the symbol `photo.artframe`, which no other group uses (`building.columns` stays with Historic sites). Settings shows the plain footnote "Art, history and science museums. Off by default." Subtype `museum` selects the climate-matched generic `museum` postcard/sticker art when no named artwork exists; the existing biome fallback remains available if the museum category has no assets. Museum scenes depict invented building exteriors, never copyrighted exhibits or artwork.

Lakes (`lakes`, title "Lakes", off by default) reuse the existing `groupLighthouses` deep blue token (#2C5F9E / #8FB6E8; no new colour, and distinct from the Cities `ocean` teal) and the symbol `drop.fill`, used by no other group. Settings footnote: "Lakes and reservoirs. Off by default." Subtype `lake` keeps its normal base group.

UNESCO World Heritage is now the interest group `unesco` (no longer a base group). It keeps the old World Heritage indigo token `groupWorldHeritage` (#4C5BAE / #A9B4F0) and the symbol `globe.europe.africa`; the badge "First heritage site" (`firsts.worldHeritage`) uses the same colour and symbol. Subtype `historic_town` uses the generic `historic` art; `cultural_landscape` and `industrial_heritage` have no own art yet and fall back to their biome art (note for the designer).
