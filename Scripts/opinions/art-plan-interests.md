# Art plan: top places in app interests and base groups

Generated from current local catalog on 2026-12-15. Read-only selection; no changes to catalog, ratings, or featured.

## Selection rule

- Use actual catalog interests (18 browsing groups, including regionalCities), not subtype as a proxy. Include five base groups using Place.swift group mapping.
- Require ai_featured=true and ai_rating present; sort by ai_rating descending, stable ID as reproducible tie-break. Top 12 per group is the first coverage target, not a quota on featured. A place appearing in multiple groups is drawn once.
- Count existing PNG masters, the five app art alias groups and potential catalog-alias reuse. Catalog aliases may still need developer integration; no artwork duplication or merging place IDs merely for art.
- Expand to top 20 in a later pass, then evaluate visually distinctive lower-ranked places. Current file is a queue, not a completed art report.
- Prioritize recognizable silhouettes and landscapes. Sensitive memorials and branded entertainment parks require separate briefs; owner has explicitly cleared Mecca for artwork. Related entries are reviewed against existing paintings before generating new assets.

**Initial uncovered top-12 IDs: 128 — 118 DONE, 10 REUSE READY (integration pending), 0 DRAW, 0 DEFER.**

## Coverage by interest and base group (initial snapshot)

| Group | Featured with rating | Top 12 covered | Top 20 covered | Missing in top 12 |
|---|---:|---:|---:|---:|
| nationalParks | 1384 | 7/12 | 10/20 | 5 |
| stateAndRegionalParks | 562 | 1/12 | 1/20 | 11 |
| natureReserves | 469 | 5/12 | 6/20 | 7 |
| historicSites | 926 | 9/12 | 16/20 | 3 |
| landmarks | 2731 | 10/12 | 17/20 | 2 |
| lighthouses | 13 | 1/12 | 1/13 | 11 |
| castles | 63 | 7/12 | 8/20 | 5 |
| mountains | 114 | 12/12 | 18/20 | 0 |
| diveSites | 11 | 1/11 | 1/11 | 10 |
| caves | 32 | 2/12 | 2/20 | 10 |
| capitals | 203 | 12/12 | 20/20 | 0 |
| cities | 133 | 12/12 | 20/20 | 0 |
| beaches | 45 | 1/12 | 1/20 | 11 |
| skiResorts | 49 | 7/12 | 7/20 | 5 |
| sacredPlaces | 63 | 10/12 | 13/20 | 2 |
| airports | 93 | 9/12 | 16/20 | 3 |
| entertainmentParks | 31 | 0/12 | 0/20 | 12 |
| zoosAndGardens | 43 | 3/12 | 4/20 | 9 |
| museums | 528 | 3/12 | 5/20 | 9 |
| lakes | 283 | 7/12 | 10/20 | 5 |
| waterfalls | 217 | 8/12 | 8/20 | 4 |
| unesco | 940 | 9/12 | 12/20 | 3 |
| regionalCities | 918 | 5/12 | 7/20 | 7 |

## Unique production queue

Sorted by AI score; each ID is represented only once. Group positions show why a lower-scoring place may still have priority.

| Status | ID | Place | Country | AI rating | Top-12 group rank(s) | Art direction / note |
|---|---|---|---|---:|---|---|
| DONE | wd:Q65961372 | The Great Wall | CN | 9.86 | historicSites #8, unesco #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| REUSE READY | wd:Q7473516 | Tokyo | JP | 9.85 | regionalCities #2 | Use Art/places/wd_Q1490.png: Tokyo skyline with Skytree; representative of both Tokyo entries, artwork only, not a catalog-identity decision. |
| REUSE READY | wd:Q163607 | Angkor | KH | 9.83 | historicSites #10 | Use Art/places/wd_Q43473.png: Angkor Wat is a representative view of the wider Angkor complex; no catalog merge. |
| REUSE READY | wd:Q13217298 | Giza Necropolis | EG | 9.82 | historicSites #11 | Use Art/places/wd_Q37200.png: existing painting shows the Great Pyramid and two other Giza pyramids; representative of the necropolis. |
| DONE | wd:Q5806 | Mecca | SA | 9.79 | landmarks #7, sacredPlaces #5, regionalCities #3 | Owner cleared on 2026-12-15; respectful city panorama |
| REUSE READY | wd:Q112375 | Galápagos National Park | EC | 9.78 | nationalParks #2 | Use Art/places/wd_Q38095.png: marine iguana, lava coast and volcanic islands representative of the protected archipelago. |
| DONE | wd:Q2211959 | Sagarmatha National Park | NP | 9.78 | nationalParks #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q251999 | Uluṟu-Kata Tjuṯa National Park | AU | 9.77 | nationalParks #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q51252 | Uffizi Gallery | IT | 9.77 | landmarks #12, museums #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| REUSE READY | wd:Q16482294 | Fujisan, sacred place and source of artistic inspiration | JP | 9.76 | unesco #9 | Use Art/places/wd_Q39231.png: Mount Fuji with lake and autumn foliage; suitable for the wider heritage property. |
| REUSE READY | wd:Q117188122 | Galápagos Islands | EC | 9.74 | natureReserves #2, unesco #11 | Use Art/places/wd_Q38095.png: existing Galápagos lava-coast landscape with marine iguana. |
| DONE | wd:Q2943 | Sistine Chapel | VA | 9.72 | sacredPlaces #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q182955 | Vatican Museums | VA | 9.66 | museums #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q160112 | Museo del Prado | ES | 9.61 | museums #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q190804 | Rijksmuseum | NL | 9.61 | museums #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q901646 | Torres del Paine National Park | CL | 9.58 | nationalParks #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q101625 | Marrakech | MA | 9.57 | regionalCities #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q206859 | Walt Disney World Resort | US | 9.56 | entertainmentParks #1 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q23402 | Musée d'Orsay | FR | 9.55 | museums #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q5753 | Samarkand | UZ | 9.55 | regionalCities #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| REUSE READY | wd:Q1373778 | Horseshoe Falls | CA,US | 9.54 | waterfalls #6 | Use Art/places/wd_Q34221.png: painting clearly depicts the curved Horseshoe Falls. |
| REUSE READY | wd:Q742315 | Iguaçu National Park | BR | 9.52 | nationalParks #12 | Use Art/places/wd_Q36332.png: representative panorama of the waterfalls and surrounding subtropical forest. |
| DONE | wd:Q1722 | Dubrovnik | HR | 9.45 | regionalCities #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q201219 | Egyptian Museum | EG | 9.43 | museums #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q224124 | Van Gogh Museum | NL | 9.42 | museums #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q86486 | Great Blue Hole | BZ | 9.41 | diveSites #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q181185 | Disneyland | US | 9.39 | entertainmentParks #2 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q1367398 | Lake Louise | CA | 9.38 | lakes #1 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2583681 | Grand Egyptian Museum | EG | 9.37 | museums #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q650872 | Okavango Delta | BW | 9.35 | natureReserves #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q819729 | Auschwitz-Birkenau State Museum | PL | 9.35 | museums #12 | Restrained present-day remembrance landscape, no reenactment or celebratory treatment. |
| REUSE READY | wd:Q1031716 | Niagara Falls State Park | US | 9.32 | stateAndRegionalParks #1 | Use Art/places/wd_Q34221.png: Niagara Falls panorama depicts the visitor destination shared with the state park; later distinct US-side view optional. |
| DONE | wd:Q1072342 | Moraine Lake | CA | 9.27 | lakes #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q468540 | Ipanema District | BR | 9.25 | beaches #2 | Distinct original painting; visually verified. |
| DONE | wd:Q1324340 | Magic Kingdom | US | 9.24 | entertainmentParks #3 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q42941 | Agra | IN | 9.24 | regionalCities #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1217726 | Ngorongoro Conservation Area | TZ | 9.22 | natureReserves #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q12994 | Bruges | BE | 9.21 | regionalCities #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q206521 | Disneyland Paris | FR | 9.21 | entertainmentParks #4 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q110289 | Tivoli Gardens | DK | 9.18 | entertainmentParks #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q12269990 | West Norwegian Fjords | NO | 9.16 | natureReserves #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q65241628 | Namib Sand Sea | NA | 9.15 | natureReserves #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q184427 | Ajanta Caves | IN | 9.11 | caves #1 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q511933 | Jökulsárlón | IS | 9.10 | lakes #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q46313 | Buda Castle | HU | 9.05 | castles #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q828071 | Ilulissat Icefjord | DK,GL | 9.02 | natureReserves #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1130718 | Skógafoss | IS | 9.01 | waterfalls #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| REUSE READY | wd:Q359939 | Statue of Liberty National Monument | US | 8.98 | natureReserves #12 | Use Art/places/wd_Q9202.png: Statue of Liberty and Liberty Island, appropriate representative view of the monument. |
| DONE | wd:Q390275 | Bran Castle | RO | 8.98 | castles #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1320475 | American Falls | US | 8.97 | waterfalls #9 | Distinct original painting; visually verified. |
| DONE | wd:Q613602 | Queenstown | NZ | 8.97 | skiResorts #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q189616 | Ellora Caves | IN | 8.96 | caves #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q3046409 | Singapore Botanic Gardens | SG | 8.96 | zoosAndGardens #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q273276 | Lake Atitlán | GT | 8.94 | lakes #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q605492 | Tokyo Disney Resort | JP | 8.90 | entertainmentParks #6 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q7071561 | Nā Pali Coast State Park | US | 8.85 | stateAndRegionalParks #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q38120 | Kaieteur Falls | GY | 8.84 | waterfalls #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1043461 | Inle Lake | MM | 8.83 | lakes #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q172125 | Lascaux | FR | 8.80 | caves #3 | Original geological landscape interpretation; no copying of cave paintings. |
| DONE | wd:Q456817 | Amber Fort | IN | 8.78 | castles #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2460851 | Navagio | GR | 8.75 | beaches #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q177549 | Krak des Chevaliers | SY | 8.69 | castles #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1552568 | Jeita Grotto | LB | 8.67 | caves #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q843997 | Tokyo Disneyland | JP | 8.67 | entertainmentParks #7 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q2709506 | Singapore Zoo | SG | 8.60 | zoosAndGardens #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q500376 | Škocjan Caves | SI | 8.60 | caves #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1052042 | Epcot | US | 8.59 | entertainmentParks #8 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q15903 | Postojna Cave | SI | 8.56 | caves #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q5000424 | Burren and Cliffs of Moher Geopark | IE | 8.56 | stateAndRegionalParks #3 | Distinct original painting; visually verified. |
| DONE | wd:Q498261 | Reales Alcázares | ES | 8.55 | castles #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q687629 | Batu Caves | MY | 8.52 | caves #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q17132555 | Ischigualasto / Talampaya Natural Parks | AR | 8.48 | stateAndRegionalParks #4 | Distinct original painting; visually verified. |
| DONE | wd:Q733234 | Efteling | NL | 8.47 | entertainmentParks #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q122421675 | Rottnest Island State Reserve | AU | 8.46 | stateAndRegionalParks #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1543478 | Algonquin Provincial Park | CA | 8.45 | stateAndRegionalParks #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q464257 | Omaha Beach | FR | 8.45 | beaches #4 | Restrained present-day remembrance landscape, no reenactment or celebratory treatment. |
| DONE | wd:Q1155919 | Georgia Aquarium | US | 8.44 | zoosAndGardens #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1375103 | Universal Studios Japan | JP | 8.44 | entertainmentParks #10 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q639503 | Ischigualasto Provincial Park | AR | 8.44 | stateAndRegionalParks #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q764186 | Disney's Animal Kingdom | US | 8.44 | entertainmentParks #11, zoosAndGardens #6 | Original unbranded interpretive resort/park scene, not a literal depiction of proprietary attractions. |
| DONE | wd:Q1209035 | Diani Beach | KE | 8.42 | beaches #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q499242 | Etna Park | IT | 8.42 | stateAndRegionalParks #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1262826 | Zlatni Rat | HR | 8.38 | beaches #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1570460 | Camargue Regional Natural Park | FR | 8.38 | stateAndRegionalParks #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q41158 | Cortina d'Ampezzo | IT | 8.38 | skiResorts #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q159144 | Europa-Park | DE | 8.37 | entertainmentParks #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1690573 | Verdon Regional Natural Park | FR | 8.31 | stateAndRegionalParks #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q752283 | Schönbrunn Zoo | AT | 8.27 | zoosAndGardens #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q254117 | Eisriesenwelt | AT | 8.26 | caves #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q605185 | Blue Grotto | IT | 8.26 | caves #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q919184 | Krubera Cave | GE | 8.25 | caves #12 | Original geological landscape interpretation; no copying of cave paintings. |
| DONE | wd:Q49483147 | Diamond Head State Monument | US | 8.24 | stateAndRegionalParks #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1198791 | Hamad International Airport | QA | 8.23 | airports #2 | Terminal exterior; no protected indoor sculpture, signage or logos |
| DONE | wd:Q264665 | Kitzbühel | AT | 8.18 | skiResorts #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q207589 | Val-d'Isère | FR | 8.17 | skiResorts #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1026835 | Val Thorens | FR | 8.10 | skiResorts #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q13064270 | Ngapali Beach | MM | 8.09 | beaches #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q922921 | Maho Beach | SX | 8.09 | beaches #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q8770950 | Maspalomas Dunes | ES | 8.07 | beaches #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q18748726 | Royal Botanic Gardens, Kew | GB | 7.99 | zoosAndGardens #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q895056 | Boulders Beach | ZA | 7.98 | beaches #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q220086 | Prague Zoo | CZ | 7.96 | zoosAndGardens #10 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1064813 | Taronga Zoo | AU | 7.95 | zoosAndGardens #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q596642 | Eden Project | GB | 7.95 | zoosAndGardens #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q491203 | Haeundae Beach | KR | 7.92 | beaches #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2720154 | La Concha Beach | ES | 7.89 | beaches #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q885734 | Blue Hole | EG | 7.85 | diveSites #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2206180 | Rubjerg Knude lighthouse | DK | 7.34 | lighthouses #1 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q193682 | Kansai International Airport | JP | 7.08 | airports #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q36454 | Narita International Airport | JP | 7.08 | airports #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2597058 | Sacred Cenote | MX | 6.86 | diveSites #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q776666 | Lighthouse of Genoa | IT | 6.75 | lighthouses #2 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q215692 | HMHS Britannic | GR | 6.72 | diveSites #5 | Artistically interpreted side-lying wreck; revised to remove red cross markings. |
| DONE | wd:Q3737012 | Bengtskär lighthouse | FI | 6.57 | lighthouses #3 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2616711 | Antikythera wreck | GR | 6.53 | diveSites #6 | Archaeological interpretation of pottery fragments; no intact ship or claim of current artifact position. |
| DONE | wd:Q3378140 | Les Eclaireurs Lighthouse | AR | 6.50 | lighthouses #4 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q454681 | Lighthouse Westerheversand | DE | 6.41 | lighthouses #5 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q1795607 | Kõpu Lighthouse | EE | 6.20 | lighthouses #6 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q773320 | Lindesnes Lighthouse | NO | 6.20 | lighthouses #7 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q623540 | Ar Men | FR | 6.13 | lighthouses #8 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q900379 | HMS Bounty | PN | 6.13 | diveSites #7 | Rocky shallow seabed and scattered ballast, no intact vessel or recovered anchor. |
| DONE | wd:Q1339472 | RMS Empress of Ireland | CA | 5.89 | diveSites #8 | Revised to depict heavily tilted liner in cold, murky water; not a measured reconstruction. |
| DONE | wd:Q546122 | Eddystone Lighthouse | GB | 5.70 | lighthouses #9 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q170363 | SMS Schleswig-Holstein | EE | 5.61 | diveSites #9 | Fragmented steel remains, approximate interpretation; precise present condition not established by primary survey. |
| DONE | wd:Q28375893 | Thridrangaviti Lighthouse | IS | 5.43 | lighthouses #11 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q2085015 | Vieille Light | FR | 5.14 | lighthouses #12 | Original recognizable landscape or architecture; no logos or copied artwork |
| DONE | wd:Q573852 | Uluburun shipwreck | TR | 4.94 | diveSites #10 | Archaeological scene inspired by excavated cargo, not a depiction of objects still present today. |
| DONE | wd:Q475704 | HMS Birkenhead | ZA | 4.92 | diveSites #11 | Rocky reef with modest scattered remains; exact current condition not verified by survey. |

## Generic waterfall set

421 total waterfall-interest places, 217 featured: 84 temperate, 76 tropical, 39 boreal, 18 subtropical, no polar featured (3 polar overall). Created distinct, generic climate variants under Art/generic/waterfall_*; avoid named real waterfalls or aurora. Completed 14 visually verified PNG masters: polar 1, boreal 3, temperate 4, subtropical 2, tropical 4. Existing canyon variants stay unchanged.

App integration (separate tested Core change): add waterfall as art-only subtype category in GenericArtChoice, with existing canyon biome fallback when a waterfall group is unavailable. Do not change catalog data or existing biome mapping merely to add art.

## First batch verification

13 named masters and 14 generic waterfall masters generated with the built-in OpenAI image tool, visually inspected, and validated as 1672 × 941 PNGs. Uluru was corrected to remove unwanted lettering; Great Blue Hole was normalized by one pixel in height. All existing masters preserved. Generic registry and production plan updated.

## Queue completion — 2026-12-15

All 80 remaining DRAW entries are now DONE: original full-bleed 1672 × 941 PNG masters generated, visually reviewed, and registered by stable ID. 93 DONE at the end of that batch. Subsequently, the owner cleared Mecca and its original city panorama was added, bringing the plan to 94 DONE; 14 REVIEW/REUSE and 20 DEFER remain intentionally unresolved. Sensitive memorials and deferred branded parks were not drawn. Existing masters were preserved. Art assets only; no catalog or Core changes.

Mecca (wd:Q5806): `Art/places/wd_Q5806.png`, 1672 × 941, original OpenAI-generated painterly city panorama, visually inspected. SHA-256: `021a789399b4f19f22a0ce7b1154200bb0417f96ddcf6d7c9e7558b67379d0ba`. Generated source: `generated_images/exec-9094d7ed-26c0-4851-9bf3-06b8c67b5aab.png`.

## Reuse and deferral audit — 2026-12-15

All 14 review entries checked against the current catalog and visually against candidate PNG masters. 10 are editorially suitable for representative artwork reuse (REUSE READY), 4 need distinct illustrations (DRAW). REUSE READY is not implemented: the current app's `BundledPlaceArt.relatedIDs` has only five pre-existing US park alias groups, and none of these 10 target IDs has its own master. Add art-only mappings in a separate developer task; do not merge or rename catalog IDs. No source PNGs or app code were changed by this audit.

All 20 DEFER entries currently lack individual PNGs. They are production-priority/brief decisions, not owner prohibitions:

- 9 branded entertainment parks: original landscape/architecture briefs without logos, characters, copied designs, or branded ride artwork; third-party rights questions remain for owner review.
- 2 memorial destinations (Auschwitz-Birkenau, Omaha Beach): recommend neutral, restrained, respectful illustrations, no decorative romanticization or reenactments. No blanket prohibition.
- 2 caves (Lascaux, Krubera): Lascaux can use a neutral cave scene without depicting specific painted panels; Krubera can depict a deep vertical cavern. Lower priority was a production choice, not a restriction.
- 7 wreck-related dive sites: use site-appropriate, historically grounded and respectful submerged remains; no invented intact wrecks or claims about access. Check entity and wreck condition before illustration. Lower ranking and factual/visual uncertainty were the reasons to defer, not a blanket ban.

The 20 statuses are retained pending decisions on revised briefs/priority; no claims of legal clearance or current dive-site access are made.

## Owner-approved closeout — 2026-12-15

All four new DRAW entries and all twenty previously deferred entries completed as original 1672 × 941 PNG masters. Park artwork is an unbranded scenic interpretation, not a faithful reproduction of branded structures or characters. Memorials are restrained; caves are original geological scenes; shipwreck imagery is an informed artistic interpretation, not a surveyed reconstruction or assertion of access. Research links, individual prompts, source paths and SHA-256 hashes are recorded in `Art/art-interests-closeout-plan.json`. 118 DONE and 10 REUSE READY; no outstanding DRAW or DEFER entries in this queue. Alias integration remains a separate task.

The Millau postcard master depicts the Tarn valley without the viaduct. The original focal-bridge draft remains in `Art/rights-review/`. See `Art/art-natural-world-plan.json`.
