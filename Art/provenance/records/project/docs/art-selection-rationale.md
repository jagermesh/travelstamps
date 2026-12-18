# Named artwork selection rationale — rating calibration

**Reconstructed editorial history, not a rating dataset.** Owner requested this audit on 2026-12-15. It inventories actual PNG masters, cross-references production plans and records the documented reason for choosing each place. It does not classify any illustration as proof of significance or automatically select golden benchmarks. Catalog IDs and existing artwork are unchanged.

## Usage

- A named PNG is an **output** of an editorial/coverage decision, not an independent input into `rating`, `crating`, featured, or tourism significance. Never boost an item for having artwork or use a missing illustration as a negative.
- G and C are only **candidate pools for hand-reviewed benchmark selection**, not positive labels. For G, review global relevance; for C, review the relevant category. P and O are explicitly unsuitable as rating labels. M and U require separate human review.
- Use actual human-approved anchor pairs and a holdout set; do not infer that every item in a batch deserves the same rank. Owner requests may be useful for an artwork queue, not universal importance.
- Source plans preserve exact place IDs, original prompts, batch names and production history. A file may be covered by several plans: the table chooses the latest completed matching entry, otherwise an existing plan reference, otherwise the documented initial US national-park coverage or unknown. This is a retrospective inference at batch level, not a claim about each creator’s original intent.
- Full category-coverage runs (US parks, Canadian parks, airports, waterfalls, major capitals) explicitly include places that need not be world-class landmarks. `art-natural-world-plan.json` also contains popular category selections; they cannot imply global rank. The three unspecified extra US airports in the owner follow-up were chosen by existing `pop` among unillustrated US hubs, not new tourism rating.
- Deferred art (e.g. Millau Viaduct and Disney parks) is excluded from the inventory, and may still have generic fallback. Existing aliases are only used to resolve display metadata, not to merge distinct artworks or change IDs.

## Summary

| Reason class | Named masters |
|---|---:|
| G — global reference candidate (review individually) | 60 |
| C — category reference candidate (review individually) | 90 |
| P — planned coverage, not ranking evidence | 244 |
| O — owner/editorial request, not rating evidence | 74 |
| M — mixed/ambiguous selection, manual review | 106 |
| U — original selection rationale not recorded | 0 |
| **Total** | **574** |

## Inventory (one row per actual named PNG)

### G — global reference candidate (review individually)

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|
| wd:Q39739 | Aconcagua | mountain | AR | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q47476 | Alhambra | castle | ES | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q80299 | Angel Falls | waterfall | VE | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q43473 | Angkor Wat | archaeological_site | KH | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q64436 | Arc de Triomphe | monument | FR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q29317 | Bagan | archaeological_site | MM | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q41225 | Big Ben | tower | GB | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q42798 | Borobudur | archaeological_site | ID | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q82425 | Brandenburg Gate | gate | DE | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q12495 | Burj Khalifa | landmark | AE | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q79961 | Christ the Redeemer | monument | BR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q1886487 | Cinque Terre National Park | national_park | IT | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q134883 | CN Tower | tower | CA | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q10285 | Colosseum | archaeological_site | IT | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q243 | Eiffel Tower | tower | FR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q80290 | Forbidden City | landmark | CN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q7343 | Great Barrier Reef | marine_protected_area | AU | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q37200 | Great Pyramid of Giza | archaeological_site | EG | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q620593 | Göreme National Park | national_park | TR | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. legacy_id wd:Q64705367 (alias of wd:Q620593). |
| wd:Q1033019 | Hallstatt-Dachstein Salzkammergut cultural landscape | cultural_landscape | AT | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q15924669 | Hierapolis-Pamukkale | archaeological_site | TR | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q188754 | Himeji Castle | castle | JP | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q3331815 | Historic Sanctuary of Machu Picchu | archaeological_site | PE | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q190128 | Hạ Long Bay | nature_reserve | VN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q36332 | Iguazu Falls | waterfall | AR/BR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q43512 | K2 | mountain | PK | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q82019 | Kanchenjunga | mountain | IN/NP | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q270983 | Kinkaku-ji Temple | temple | JP | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q648902 | Lake Bled | archaeological_site | SI | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q39054 | Leaning Tower of Pisa | tower | IT | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q1374 | Matterhorn | mountain | CH/IT | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q72303 | Mount Ararat | mountain | TR | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q513 | Mount Everest | mountain | CN/NP | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q39231 | Mount Fuji | mountain | JP | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q229107 | Mount Kailash | mountain | CN | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q4152 | Neuschwanstein Castle | castle | DE | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q2981 | Notre-Dame de Paris | cathedral | FR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q10288 | Parthenon | archaeological_site | GR | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q5788 | Petra | archaeological_site | JO | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q189849 | Plitvice Lakes National Park | national_park | HR | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q71229 | Potala Palace | castle | CN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q48435 | Sagrada Família | basilica | ES | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q2860218 | Socotra Archipelago | nature_reserve | YE | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q44889 | Son Doong Cave | cave | VN | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q129846 | St. Basil's Cathedral | cathedral | RU | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q12512 | St. Peter's Basilica | cathedral | VA | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q45178 | Sydney Opera House | monument | AU | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q9141 | Taj Mahal | archaeological_site | IN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q38954 | Teide | mountain | ES | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q125445 | Temple of Heaven | temple | CN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q47672 | Terracotta Army | archaeological_site | CN | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q65028346 | The Dolomites | nature_reserve | IT | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q130958 | The Great Sphinx | archaeological_site | EG | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q83125 | Tower Bridge | bridge | GB | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q62378 | Tower of London | castle | GB | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q33910 | Uluru | mountain | AU | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q133423 | Valley of the Kings | archaeological_site | EG | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q43278 | Victoria Falls | waterfall | ZM/ZW | art-round-3-plan.json (A) | Brief 3 priority A: declared most famous/visited candidates |
| wd:Q40729 | Wadi Rum | nature_reserve | JO | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |
| wd:Q29294 | Willis Tower | skyscraper | US | art-top-places-plan.json (top-places) | Editorial shortlist of visually distinctive top places; candidate only, not a verified global label. |

### C — category reference candidate (review individually)

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|
| wd:Q126084 | Acre | historic_town | IL | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q5059 | Aoraki / Mount Cook | mountain | NZ | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q309436 | Aït Benhaddou | historic_town | MA | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q2305375 | Bell Rock Lighthouse | lighthouse | GB | art-natural-world-plan.json (lighthouse) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q104674 | Ben Nevis | mountain | GB | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q180996 | Broad Peak | mountain | CN/PK | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q5484 | Caspian Sea | lake | AZ/IR/KZ/RU/TM | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q14081 | Chimborazo | mountain | EC | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q170089 | Cho Oyu | mountain | CN/NP | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q199234 | Cordouan Lighthouse | lighthouse | FR | art-natural-world-plan.json (lighthouse) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q181476 | Cotopaxi | mountain | EC | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q23883 | Dead Sea | lake | IL/JO/PS | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q130018 | Denali | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q306201 | Devils Tower | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q165440 | Dhaulagiri | mountain | NP | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q4425 | Eiger | mountain | CH | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q275 | Forth Bridge | bridge | GB | art-natural-world-plan.json (bridge) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q187138 | Gasherbrum | mountain | CN/PK | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q186853 | Gasherbrum II | mountain | CN/PK | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q215429 | Grand-Place | historic_town | BE | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q178741 | Great Salt Lake | lake | US | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q3388 | Grossglockner | mountain | AT | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q515719 | Haleakalā | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q627508 | Hoverla | mountain | UA | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q42191 | Issyk-Kul | lake | KG | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q15312 | Jungfrau | mountain | CH | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q189657 | Kakadu National Park | national_park | AU | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q192764 | Kaziranga National Park | national_park | IN | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q4520 | Komodo National Park | national_park | ID | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q24451 | Kruger National Park | national_park | ZA | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q188698 | Kīlauea | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q5513 | Lake Baikal | lake | RU | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q6383 | Lake Balaton | lake | HU | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q15523 | Lake Como | lake | IT | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q4127 | Lake Constance | lake | AT/CH/DE | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q11811449 | Lake District National Park | national_park | GB | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. legacy_id wd:Q211778 (alias of wd:Q11811449). |
| wd:Q6414 | Lake Garda | lake | IT | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q6403 | Lake Geneva | lake | CH/FR | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q5532 | Lake Malawi | lake | MW/MZ/TZ | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q1169 | Lake Michigan | lake | US | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q1062 | Lake Ontario | lake | CA/US | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q1066 | Lake Superior | lake | CA/US | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q5511 | Lake Tanganyika | lake | BI/CD/TZ/ZM | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q183360 | Lake Toba | lake | ID | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q126307 | Lake Van | lake | TR | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q5505 | Lake Victoria | lake | KE/TZ/UG | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q168702 | Lhotse | mountain | CN/NP | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q49650 | Loch Ness | lake | GB | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q215992 | Los Glaciares National Park | national_park | AR | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q169986 | Makalu | mountain | CN/NP | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q170070 | Manaslu | mountain | NP | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q131230 | Mauna Kea | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q159762 | Mauna Loa | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q1484 | Mayon | mountain | PH | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q594387 | Mount Baker | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q657225 | Mount Elbert | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q43105 | Mount Elbrus | mountain | RU | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q275662 | Mount Hood | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q172070 | Mount Kenya | mountain | KE | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q60967 | Mount Kinabalu | mountain | MY | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q178167 | Mount Kosciuszko | mountain | AU | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q120306 | Mount Logan | mountain | CA | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q615337 | Mount Mitchell | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q80344 | Mount Olympus | national_park | GR | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q194057 | Mount Rainier | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q4777 | Mount Roraima | mountain | BR/GY/VE | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q770496 | Mount Saint Elias | mountain | CA/US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q748355 | Mount Shasta | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q377485 | Mount Sinai | mountain | EG | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q4675 | Mount St. Helens | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q572801 | Mount Washington | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q235539 | Mount Whitney | mountain | US | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q130736 | Nanga Parbat | mountain | PK | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q193241 | Nesebar | world_heritage | BG | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q23513 | Phong Nha–Kẻ Bàng National Park | national_park | LA/VN | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q238147 | Pico de Orizaba | mountain | MX | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q1045888 | Puncak Jaya | mountain | ID | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q54898 | San Cristóbal de La Laguna | historic_town | ES | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q11812902 | Serengeti National Park | national_park | TZ | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q192518 | Shibam | historic_town | YE | art-natural-world-plan.json (historic) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q105124 | Shishapangma | mountain | CN | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q217142 | Snowdon | mountain | GB | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q54495 | Sydney Harbour Bridge | bridge | AU | art-natural-world-plan.json (bridge) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q107370 | Thingvellir National Park | national_park | IS | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q35342 | Titicaca | lake | BO/PE | art-natural-world-plan.json (lake) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q245151 | Tower of Hercules | lighthouse | ES | art-natural-world-plan.json (lighthouse) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q1024 | Triglav | mountain | SI | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q163758 | Vinson Massif | mountain | AQ | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |
| wd:Q223589 | Virunga National Park | national_park | CD | art-natural-world-plan.json (park) | Selected recognizable missing examples of lakes, parks, bridges, lighthouses or historic towns; not a global ordering. |
| wd:Q3375 | Zugspitze | mountain | AT/DE | art-mountains-plan.json (mountains) | Owner requested prominent peaks, including continental high points and eight-thousanders; category selection. |

### P — planned coverage, not ranking evidence

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|
| wd:Q1519 | Abu Dhabi | capital | AE | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3787 | Abuja | capital | NG | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q337396 | Acadia National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q3761 | Accra | capital | GH | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3624 | Addis Ababa | capital | ET | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3561 | Algiers | capital | DZ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3805 | Amman | capital | JO | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q727 | Amsterdam | capital | NL | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q9694 | Amsterdam Schiphol Airport | airport | NL | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1863 | Andorra la Vella | capital | AD | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3640 | Ankara | capital | TR | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q223969 | Arches National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q23438 | Ashgabat | capital | TM | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1520 | Astana | capital | KZ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1524 | Athens | city | GR | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q23556 | Atlanta | city | US | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q306216 | Badlands National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1530 | Baghdad | capital | IQ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q9248 | Baku | capital | AZ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q41858 | Banff National Park | national_park | CA | canada-parks-plan.json (P1) | Canadian national park coverage plan; priority within production is not a tourism rating. |
| wd:Q1861 | Bangkok | capital | TH | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1492 | Barcelona | city | ES | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q956 | Beijing | capital | CN | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1139574 | Beijing Daxing International Airport | airport | CN | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3820 | Beirut | capital | LB | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3711 | Belgrade | capital | RS | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q64 | Berlin | capital | DE | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q70 | Bern | capital | CH | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1427197 | Big Bend National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q866080 | Biscayne National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q9361 | Bishkek | capital | KG | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q305880 | Black Canyon of the Gunnison National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q2841 | Bogotá | capital | CO | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q100 | Boston | city | US | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q38417 | Boyoma Falls | waterfall | CD | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q2844 | Brasília | capital | BR | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1780 | Bratislava | capital | SK | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q239 | Brussels | capital | BE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q219562 | Bryce Canyon National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q19660 | Bucharest | capital | RO | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1781 | Budapest | capital | HU | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1486 | Buenos Aires | capital | AR | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q85 | Cairo | city | EG | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q3114 | Canberra | capital | AU | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q541856 | Canyonlands National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q5465 | Cape Town | capital | ZA | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q129902 | Capitol Reef National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1533 | Caracas | capital | VE | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q273195 | Carlsbad Caverns National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q306193 | Channel Islands National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1297 | Chicago | city | US | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1074719 | Chiricahua National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q21197 | Chișinău | capital | MD | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q175688 | Congaree National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1748 | Copenhagen | capital | DK | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q239304 | Crater Lake National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q4361 | Curitiba | city | BR | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q152820 | Cuyahoga Valley National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q3766 | Damascus | city | SY | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q242111 | Death Valley National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1353 | Delhi | city | IN | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q217136 | Denali National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q330015 | Denver International Airport | airport | US | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q210280 | Dettifoss | waterfall | IS | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q1354 | Dhaka | capital | BD | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3861 | Doha | capital | QA | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1143655 | Dry Tortugas National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q612 | Dubai | city | AE | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q193439 | Dubai International Airport | airport | AE | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1761 | Dublin | capital | IE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q274131 | Everglades National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q2044 | Florence | city | IT | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1794 | Frankfurt | city | DE | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q46033 | Frankfurt Airport | airport | DE | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q605657 | Gates of the Arctic National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q45234 | Gateway Arch National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q71 | Geneva | city | CH | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q289972 | Geneva International Airport | airport | CH | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q261577 | Glacier Bay National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q373567 | Glacier National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q220289 | Grand Canyon National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q222695 | Grand Teton National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1137657 | Great Basin National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q609097 | Great Sand Dunes National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q464004 | Great Smoky Mountains National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q370501 | Guadalupe Mountains National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q38519 | Gullfoss | waterfall | IS | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q1137640 | Haleakalā National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1055 | Hamburg | city | DE | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1858 | Hanoi | capital | VN | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q214861 | Hartsfield–Jackson Atlanta International Airport | airport | US | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q1563 | Havana | capital | CU | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q205952 | Hawaiʻi Volcanoes National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1757 | Helsinki | capital | FI | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1854 | Ho Chi Minh City | city | VN | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q8646 | Hong Kong | city | CN | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q17704 | Hong Kong International Airport | airport | CN | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1143416 | Hot Springs National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q20932 | Incheon International Airport | airport | KR | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q6023179 | Indiana Dunes National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1362 | Islamabad | capital | PK | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q163515 | Isle Royale National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q406 | Istanbul | city | TR | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q3661908 | Istanbul Airport | airport | TR | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3630 | Jakarta | capital | ID | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q503429 | Jasper National Park | national_park | CA | canada-parks-plan.json (P2) | Canadian national park coverage plan; priority within production is not a tourism rating. |
| wd:Q1218 | Jerusalem | capital | IL | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q672241 | Jog Falls | waterfall | IN | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q8685 | John F. Kennedy International Airport | airport | US | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q735202 | Joshua Tree National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q5838 | Kabul | capital | AF | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3894 | Kampala | capital | UG | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q8660 | Karachi | city | PK | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3037 | Kathmandu | capital | NP | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q609902 | Katmai National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q841503 | Kenai Fjords National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1963 | Khartoum | capital | SD | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q38161 | Khone Phapheng Falls | waterfall | LA | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q936623 | Kings Canyon National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q3838 | Kinshasa | capital | CD | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q836264 | Kobuk Valley National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1348 | Kolkata | city | IN | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q903323 | Kootenay National Park | national_park | CA | canada-parks-plan.json (P2) | Canadian national park coverage plan; priority within production is not a tourism rating. |
| wd:Q1865 | Kuala Lumpur | capital | MY | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1899 | Kyiv | capital | UA | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q34600 | Kyoto | city | JP | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q8673 | Lagos | city | NG | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q712296 | Lake Clark National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1163542 | Lassen Volcanic National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q2868 | Lima | capital | PE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q597 | Lisbon | capital | PT | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q437 | Ljubljana | capital | SI | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q84 | London | capital | GB | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q8703 | London Gatwick Airport | airport | GB | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q8691 | London Heathrow Airport | airport | GB | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q65 | Los Angeles | city | US | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q8731 | Los Angeles International Airport | airport | US | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q3897 | Luanda | capital | AO | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q14773 | Macau | city | CN | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q2807 | Madrid | capital | ES | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q166276 | Madrid-Barajas Airport | airport | ES | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q242681 | Mammoth Cave National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1461 | Manila | capital | PH | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3141 | Melbourne | city | AU | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q237128 | Mesa Verde National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1489 | Mexico City | capital | MX | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q8652 | Miami | city | US | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q490 | Milan | city | IT | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q2280 | Minsk | capital | BY | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q235 | Monaco | capital | MC | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1335 | Montevideo | capital | UY | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q649 | Moscow | capital | RU | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q944329 | Mount Rainier National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1156 | Mumbai | city | IN | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1726 | Munich | city | DE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q131402 | Munich Airport | airport | DE | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3870 | Nairobi | capital | KE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q2634 | Naples | city | IT | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q843075 | National Park of American Samoa | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q987 | New Delhi | capital | IN | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q7011245 | New River Gorge National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q60 | New York City | city | US | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q3856 | Nicosia | capital | CY | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1163799 | North Cascades National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q213717 | O'Hare International Airport | airport | US | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q372093 | Olympic National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q585 | Oslo | capital | NO | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1930 | Ottawa | capital | CA | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q90 | Paris | capital | FR | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q46280 | Paris-Charles de Gaulle Airport | airport | FR | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q305949 | Petrified Forest National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1345 | Philadelphia | city | US | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1783768 | Pinnacles National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q23564 | Podgorica | capital | ME | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1085 | Prague | capital | CZ | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q3926 | Pretoria | capital | ZA | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q18808 | Pyongyang | capital | KP | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3551 | Rabat | capital | MA | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q191824 | Redwood National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1764 | Reykjavík | capital | IS | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q214924 | Rhine Falls | waterfall | CH | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q1773 | Riga | capital | LV | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q8678 | Rio de Janeiro | city | BR | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q3692 | Riyadh | capital | SA | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q777183 | Rocky Mountain National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q19101 | Roma Fiumicino Airport | airport | IT | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q220 | Rome | capital | IT | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q676206 | Saguaro National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q656 | Saint Petersburg | city | RU | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q62 | San Francisco | city | US | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q2887 | Santiago | capital | CL | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q11194 | Sarajevo | capital | BA | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q777882 | Seljalandsfoss | waterfall | IS | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q8684 | Seoul | capital | KR | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q152660 | Sequoia National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q8686 | Shanghai | city | CN | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q36420 | Shanghai Pudong International Airport | airport | CN | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q1137401 | Shenandoah National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q334 | Singapore | capital | SG | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q32159 | Singapore Changi Airport | airport | SG | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q384 | Skopje | capital | MK | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q472 | Sofia | capital | BG | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1754 | Stockholm | capital | SE | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q194316 | Suvarnabhumi Airport | airport | TH | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q3130 | Sydney | city | AU | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q174 | São Paulo | city | BR | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1867 | Taipei | capital | TW | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q1770 | Tallinn | capital | EE | art-round-4-plan.json (B2) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q269 | Tashkent | capital | UZ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q994 | Tbilisi | capital | GE | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q3616 | Tehran | capital | IR | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1137669 | Theodore Roosevelt National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q19689 | Tirana | capital | AL | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1490 | Tokyo | capital | JP | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q204853 | Tokyo International Airport | airport | JP | art-round-5-plan.json (A) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q172 | Toronto | city | CA | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q242066 | Toronto Pearson International Airport | airport | CA | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q3579 | Tripoli | capital | LY | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q223649 | Tugela Falls | waterfall | ZA | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q3572 | Tunis | capital | TN | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q23430 | Ulaanbaatar | capital | MN | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1844 | Vaduz | capital | LI | art-round-5-plan.json (C3) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q33986 | Valparaíso | city | CL | art-round-5-plan.json (K) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q321224 | Vancouver International Airport | airport | CA | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |
| wd:Q237 | Vatican City | capital | VA | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q641 | Venice | city | IT | art-round-3-plan.json (C) | Brief 3 priority C: major-city coverage. |
| wd:Q1741 | Vienna | capital | AT | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q216 | Vilnius | capital | LT | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q491005 | Virgin Islands National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1368788 | Voyageurs National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q270 | Warsaw | capital | PL | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q61 | Washington, D.C. | capital | US | art-round-4-plan.json (B1) | Planned coverage of major cities and capitals (brief 4). |
| wd:Q23661 | Wellington | capital | NZ | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q1200164 | White Sands National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1334313 | Wind Cave National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q748597 | Wrangell–St. Elias National Park and Preserve | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q351 | Yellowstone National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1953 | Yerevan | capital | AM | art-round-5-plan.json (C1) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q828404 | Yoho National Park | national_park | CA | canada-parks-plan.json (P2) | Canadian national park coverage plan; priority within production is not a tourism rating. |
| wd:Q491677 | Yosemite Falls | waterfall | US | art-natural-world-plan.json (waterfall) | Complete the remaining waterfall subtype, including less famous entries. |
| wd:Q180402 | Yosemite National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q1435 | Zagreb | capital | HR | art-round-5-plan.json (C2) | Planned world capital / major city coverage or major airport coverage (brief 5). |
| wd:Q205325 | Zion National Park | national_park | US | Initial US national parks collection (conversation context) | Owner explicitly requested full US national park coverage; early master without a per-place journal entry. |
| wd:Q15114 | Zurich Airport | airport | CH | art-audit-priority-plan.json (airport) | Major-airport art coverage, selected from audit; not an overall tourism benchmark. |

### O — owner/editorial request, not rating evidence

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|
| wd:Q28271 | Annapolis | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q216344 | Arlington National Cemetery | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q16559 | Austin | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q94895 | Baltimore/Washington International Thurgood Marshall Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q477677 | Boryspil International Airport | airport | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q29265 | Canterbury Cathedral | cathedral | GB | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q4215646 | Carpathian National Nature Park | national_park | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q216185 | Charing Cross | monument | GB | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q44564 | Charleston | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q157053 | Chernihiv | city | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q157725 | Chernivtsi | city | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q129677 | Chernobyl | archaeological_site | UA | art-top-places-plan.json (top-places) | Ukraine owner preference in editorial top-places round. |
| wd:Q1100795 | Cleveland Hopkins International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q202730 | Copacabana | beach | BR | art-us-airports-followup-plan.json (beach) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q459096 | Dallas/Fort Worth International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q16554 | Denver | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q12132941 | Dniester Canyon National Nature Park | national_park | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q48256 | Dnipro | city | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q158491 | Feodosiia | city | UA | art-top-places-plan.json (top-places) | Ukraine owner preference in editorial top-places round. |
| wd:Q5453179 | First Landing State Park | state_park | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q18094 | Honolulu | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q390028 | Independence Hall | archaeological_site | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q6346 | Indianapolis | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q326183 | Jefferson Memorial | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q743881 | Khan's Palace | landmark | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q42308 | Kharkiv | city | UA | art-round-4-plan.json (B3-owner) | Owner additions Zurich/Kharkiv (B3) |
| wd:Q141012 | Khotyn Fortress | castle | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q242711 | Kyiv Pechersk Lavra | sacred_site | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q319654 | LaGuardia Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q23768 | Las Vegas | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q1303662 | Letchworth State Park | state_park | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q319821 | Liberty Island | world_heritage | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q213559 | Lincoln Memorial | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q671475 | Logan International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q930276 | Lombard Street | landmark | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q160659 | London Eye | tourist_attraction | GB | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q7550 | Lutsk | city | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q36036 | Lviv | city | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q125050 | Manhattan Bridge | bridge | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q732489 | Mariinskyi Palace | landmark | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q127530 | Miami International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q15830656 | Monticello and the University of Virginia in Charlottesville | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q23197 | Nashville | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q1043283 | National Zoological Park | zoo | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q466786 | Newark Liberty International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q1874 | Odesa | city | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q16682903 | Oleshky Sands National Nature Park | national_park | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q512128 | Philadelphia International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q16556 | Phoenix | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q912916 | Phoenix Sky Harbor International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q1964845 | Podilski Tovtry National Park | national_park | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q170456 | Pripyat | archaeological_site | UA | art-top-places-plan.json (top-places) | Ukraine owner preference in editorial top-places round. |
| wd:Q43421 | Richmond | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q676576 | Ronald Reagan Washington National Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q18013 | Sacramento | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q23337 | Salt Lake City | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q8688 | San Francisco International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q38555 | Santa Fe | city | US | art-us-cities-plan.json (US) | Owner requested US cities; editorial coverage selection. |
| wd:Q14295 | Seattle–Tacoma International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q1321012 | Shatsk National Natural Park | national_park | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q2297522 | Sofiyivsky Park | landmark | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q167321 | St Andrew's Church | sacred_site | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q173882 | St Paul's Cathedral | cathedral | GB | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q868772 | Trump Tower | skyscraper | US | art-us-airports-followup-plan.json (skyscraper) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q1848855 | United States Botanic Garden | garden | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q238990 | United States Holocaust Memorial Museum | museum | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q8203264 | United States National Arboretum | garden | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q156711 | Uzhhorod | city | UA | art-natural-world-plan.json (Ukraine) | Owner preference for Ukraine and explicitly requested places. |
| wd:Q713628 | Vietnam Veterans Memorial | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q466835 | Washington Dulles International Airport | airport | US | art-us-airports-followup-plan.json (airport) | Owner requested named airport coverage / explicit beach or skyscraper request; three additional US hubs selected by existing catalog pop. |
| wd:Q178114 | Washington Monument | monument | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q668710 | Washington National Cathedral | sacred_site | US | art-mountains-plan.json (landmarks) | Owner-specified landmarks / Washington DC and later requests; not ranking evidence. |
| wd:Q157835 | Zaporizhzhia | city | UA | art-audit-priority-plan.json (Ukraine) | Ukraine owner preference; audit shortlist. |
| wd:Q72 | Zurich | city | CH | art-round-4-plan.json (B3-owner) | Owner additions Zurich/Kharkiv (B3) |

### M — mixed/ambiguous selection, manual review

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|
| wd:Q134140 | Abu Simbel | archaeological_site | EG | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q131013 | Acropolis of Athens | archaeological_site | GR | art-audit-priority-plan.json (heritage) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q428858 | Al-Masjid Al-Haram | landmark | SA | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q205842 | Aspen | ski_resort | US | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q58337 | Banff | ski_resort | CA | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q6373 | British Museum | museum | GB | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q739792 | Bronx Zoo | zoo | US | art-audit-priority-plan.json (leisure) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q125006 | Brooklyn Bridge | bridge | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q42182 | Buckingham Palace | landmark | GB | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q1025953 | Cairngorms National Park | national_park | GB | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q83236 | Chamonix-Mont-Blanc | ski_resort | FR | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q204871 | Charles Bridge | bridge | CZ | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q372647 | Chillon Castle | castle | CH | art-audit-priority-plan.json (heritage) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q4176 | Cologne Cathedral | cathedral | DE | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q628201 | Coney Island | beach | US | art-audit-priority-plan.json (leisure) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q5582862 | Cusco | city | PE | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q16557 | Dallas | city | US | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q184429 | Danube Delta | nature_reserve | RO/UA | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q68097 | Davos | ski_resort | CH | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q289466 | Dinosaur Provincial Park | nature_park | CA | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q172077 | Dome of the Rock | mosque | PS | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q23436 | Edinburgh | city | GB | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q212065 | Edinburgh Castle | archaeological_site | GB | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q9188 | Empire State Building | skyscraper | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q47611 | Ephesus | archaeological_site | TR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q403134 | Fingal's Cave | cave | GB | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q38095 | Galapagos Islands | world_heritage | EC | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q106187 | Giant's Causeway | nature_reserve | GB | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q44440 | Golden Gate Bridge | bridge | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q873769 | Grand Palace | archaeological_site | TH | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q179199 | Guggenheim Museum Bilbao | museum | ES | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q482485 | Gyeongbokgung | landmark | KR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q180422 | Harmandir Sahib | temple | IN | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q180376 | Hollywood Sign | landmark | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q16555 | Houston | city | US | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q66485 | Jaipur | city | IN | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q188617 | Kew Gardens | world_heritage | GB | art-audit-priority-plan.json (heritage) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q31487 | Kraków | city | PL | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q133274 | Kremlin | castle | RU | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q189113 | L'Anse aux Meadows | archaeological_site | CA | art-audit-priority-plan.json (heritage) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q1491 | La Paz | capital | BO | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q205131 | Leshan Giant Buddha | archaeological_site | CN | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q270263 | London Zoo | zoo | GB | art-audit-priority-plan.json (leisure) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q19675 | Louvre Museum | museum | FR | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q1842 | Luxembourg | capital | LU | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q456 | Lyon | city | FR | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q23482 | Marseille | city | FR | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q160236 | Metropolitan Museum of Art | museum | US | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q18068 | Milan Cathedral | cathedral | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q3301928 | Mistaken Point Ecological Reserve | nature_reserve | CA | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q43286 | Mogao Caves | archaeological_site | CN | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q583 | Mont Blanc | mountain | FR/IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q17117964 | Mont-Saint-Michel and its Bay | temple | FR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q340 | Montreal | city | CA | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q16990 | Mount Etna | mountain | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q7296 | Mount Kilimanjaro | mountain | TZ | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q524 | Mount Vesuvius | mountain | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q3826 | Muscat | capital | OM | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q180788 | National Gallery | museum | GB | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q1068063 | National Gallery of Canada | museum | CA | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q277755 | New Forest | national_park | GB | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q34221 | Niagara Falls | waterfall | CA/US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q598646 | Olympic Museum | museum | CH | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q35765 | Osaka | city | JP | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q2946 | Palace of Versailles | landmark | FR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q3306 | Panama City | capital | PA | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q99309 | Pantheon | archaeological_site | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q3183 | Perth | city | AU | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q83063 | Petronas Towers | skyscraper | MY | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q43332 | Pompeii | archaeological_site | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q193369 | Prague Castle | castle | CZ | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q2145 | Quebec City | city | CA | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q2900 | Quito | capital | EC | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q649250 | Royal Ontario Museum | museum | CA | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q862222 | Saguenay–St. Lawrence Marine Park | marine_protected_area | CA | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q818395 | San Diego Zoo | zoo | US | art-audit-priority-plan.json (leisure) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q1848 | San Marino | capital | SM | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q8717 | Seville | city | ES | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q464535 | Shwedagon Pagoda | temple | MM | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q1787284 | Siesta Key | beach | US | art-audit-priority-plan.json (leisure) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q201469 | Solomon R. Guggenheim Museum | museum | US | art-audit-priority-plan.json (museum) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q5317 | Space Needle | tower | US | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q166479 | St Kilda | nature_reserve | GB | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q68986 | St. Moritz | ski_resort | CH | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q188528 | Stari Most | bridge | BA | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q9202 | Statue of Liberty | monument | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q39671 | Stonehenge | monument | GB | art-audit-priority-plan.json (heritage) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q6602 | Strasbourg | city | FR | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q210722 | Sugarloaf Mountain | mountain | BR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q80541 | Sultan Ahmed Mosque | mosque | TR | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q4132 | Summer Palace | landmark | CN | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q213360 | Table Mountain | mountain | ZA | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q83101 | Taipei 101 | skyscraper | TW | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q33935 | Tel Aviv | city | IL | art-audit-priority-plan.json (city) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q181172 | Tikal | archaeological_site | GT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q57965 | Tokyo Skytree | tower | JP | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q185382 | Trevi Fountain | monument | IT | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q747987 | Vail | ski_resort | US | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q23800 | Valletta | capital | MT | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q2028 | Verona | city | IT | art-top-places-plan.json (top-places) | Editorial top-places round also included city coverage; manual review. |
| wd:Q5933 | Westminster Abbey | cathedral | GB | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q203122 | Whistler | ski_resort | CA | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q35525 | White House | landmark | US | landmarks-plan.json (P1) | Early named landmark list, production priority P1; original global rating threshold not documented. |
| wd:Q42646 | Windsor Castle | castle | GB | art-round-3-plan.json (B) | Brief 3 priority B: additional notable places; mixed selection |
| wd:Q391338 | Wood Buffalo National Park | national_park | CA | art-audit-priority-plan.json (nature) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |
| wd:Q27494 | Zermatt | ski_resort | CH | art-audit-priority-plan.json (ski) | Audit shortlist of missing high-visibility and distinctive places, mixed with category coverage. |

### U — original selection rationale not recorded

| ID | Current place | Subtype | Country | Source plan / priority | Reconstructed selection reason |
|---|---|---|---|---|---|

