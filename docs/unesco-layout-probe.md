# Проба раскладки ЮНЕСКО по обычным группам (вариант C)

Дата пробы: 2026-12-14. Только анализ: ни код, ни каталог, ни `details.json`, ни `geo.json` не менялись. Выходные файлы: этот документ и `Scripts/admin/imports/unesco-layout-probe.csv` (1 100 строк, по одной на место).

База пробы: снимок `catalog.json` на начало работы (19 949 мест, 1 100 с subtype `world_heritage`, все `feat` = true). Пока шла работа, агент каталога уже перетипировал 15 из них (13 живых городов и столиц по `LIVING_WH` в `Scripts/classification_fixes.py`, плюс Петра и Анурадхапура в `archaeological_site`): в «живом» каталоге на момент проверки осталось 1 085 мест `world_heritage`. Колонка CSV `liveSubtypeAtProbeTime` показывает текущий subtype каждой строки. Все 1 100 id в живом каталоге на месте.

## CSV: колонки

`id, name, countryCodes, currentSubtype, biome, proposedKind, proposedSubtype, resultingGroup, confidence, reason, flags`, плюс три справочные колонки: `currentInterests` (теги интересов в снимке), `featuredAfterRetypeUnderNormalRules` (yes/no, сценарий B раздела 4) и `liveSubtypeAtProbeTime`. `resultingGroup` равно одному из `nationalParks`, `stateAndRegionalParks`, `natureReserves`, `historicSites`, `landmarks` или `none (city; only via interest)`. Метки `flags` (через `;`): `natural`, `cultural`, `mixed` (знак `?` значит оценка без критериев ЮНЕСКО), `serial`, `city`, `city?`, `needs_tag` (у кандидата в город нет тега), `component`, `duplicate`, `data_issue`, `twin:<id>@<км>`.

## 1. Ответ на вопрос владельца

**«Ляжет ли всё по другим группам?» Почти да: 1 087 из 1 100 (98,8 %) ложатся в пять существующих базовых групп; 13 (1,2 %) живых городов и столиц остаются вне базовых групп (так и должно быть по правилу про города).**

| Куда | Мест | Доля |
| --- | ---: | ---: |
| Historic Sites | 700 | 63,6 % |
| Landmarks | 256 | 23,3 % |
| Nature Reserves | 110 | 10,0 % |
| National Parks | 20 | 1,8 % |
| State & Regional Parks | 1 | 0,1 % |
| без базовой группы (city, capital) | 13 | 1,2 % |

Остаток, который не ложится уверенно (низкая уверенность, части чужих надписей, дубли Wikidata, подозрительные сущности): **154 места (14,0 %)** плюс 13 городов, вместе 167 (15,2 %). Ни у одного места нет «бездомного» состояния: у каждого есть предварительная группа. Остаток надо решать по сути (раздел 6), а не группой.

Три вещи важнее самой раскладки:

1. **Флаг featured.** Сейчас каждое место `world_heritage` всегда featured (`Scripts/featured_lib.py`: строки 34, 36, 60, 69 дают бонус +3 и неснимаемый featured по subtype). После перетипизации без нового правила **из 1 100 featured останутся только 395, 705 пропадут из базовых списков** (симуляция, раздел 4). Нужен флаг ЮНЕСКО в каталоге и правило «флаг = всегда featured».
2. **Historic Sites вырастет с 388 до 1 088 featured мест** (в 2,8 раза), 64 % группы станут местами ЮНЕСКО; Landmarks вырастет с 850 до 1 106.
3. **Наградам нужен флаг.** Серия firsts и Curiosity считают группу места по `Place.group` (один базовый subtype). После перетипизации место ЮНЕСКО уже не попадает в `worldHeritage`, пока награды не читают флаг (раздел 11).

## 2. Как считали и чему можно верить

Источники: поля каталога (имя, biome, страны, interests, координаты, pop), краткие описания и первые предложения Wikipedia из `Roampass/Resources/details.json` и вежливые запросы к Wikidata (CC0): всего около 25 запросов по одному, партиями до 150 QID, пауза 2 с, User-Agent `RoampassCatalogProbe/1.0`, ответов 429 не было (в выводе повторов не зафиксировано). Получено: классы `P31` (1 093 из 1 100 мест), критерии ЮНЕСКО `P2614` из утверждения `P1435 = World Heritage Site` (**только для 536 мест, 49 %**: у остальных квалификатор в Wikidata не заполнен) и число частей `P527`. Других сайтов не использовали.

Метод: правила по классам `P31`, словам в названии и описании, затем **364 ручные правки** по QID для мест, где правило ошибалось или место из серии. Подробности в колонке `reason`. Ограничения:

- Природное / культурное / смешанное: по критериям (vii-x природные, i-vi культурные) известно для 536 мест (76 природных, 443 культурных, 17 смешанных); для остальных 564 это оценка по названию, `P31` и описанию, в CSV помечена знаком `?` (`natural?`, `cultural?`, `mixed?`). Точность этой оценки не проверена.
- Уверенность: `high` 372, `medium` 616, `low` 112. `high` значит «название или класс прямо называют тип» (собор, археологический памятник, национальный парк). Это не проверка человеком.
- Классификация сделана по тексту, без просмотра карты и фото. Любую строку `medium` и `low` стоит просматривать глазами по списку в CSV.

## 3. Сводная раскладка

### По группам и уверенности

| Группа | Мест | Доля | high | medium | low |
| --- | ---: | ---: | ---: | ---: | ---: |
| Historic Sites | 700 | 63.6 % | 309 | 356 | 35 |
| Landmarks | 256 | 23.3 % | 28 | 154 | 74 |
| Nature Reserves | 110 | 10.0 % | 13 | 94 | 3 |
| National Parks | 20 | 1.8 % | 9 | 11 | 0 |
| State & Regional Parks | 1 | 0.1 % | 0 | 1 | 0 |
| без базовой группы (city/capital) | 13 | 1.2 % | 13 | 0 | 0 |

### По kind и subtype

Три subtype новые (раздел 7): `historic_town`, `cultural_landscape`, `industrial_heritage`. Остальные уже существуют в каталоге.

| kind | subtype | Группа | Мест | high | medium | low |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| landmark | `archaeological_site` | Historic Sites | 252 | 216 | 35 | 1 |
| landmark | `historic_town` | Historic Sites | 207 | 26 | 159 | 22 |
| protected | `nature_reserve` | Nature Reserves | 103 | 6 | 94 | 3 |
| landmark | `monument` | Landmarks | 103 | 15 | 30 | 58 |
| landmark | `cultural_landscape` | Landmarks | 89 | 7 | 71 | 11 |
| landmark | `temple` | Historic Sites | 83 | 32 | 49 | 2 |
| landmark | `cathedral` | Historic Sites | 78 | 17 | 58 | 3 |
| landmark | `castle` | Historic Sites | 66 | 11 | 54 | 1 |
| landmark | `industrial_heritage` | Landmarks | 44 | 4 | 40 | 0 |
| national | `national_park` | National Parks | 20 | 9 | 11 | 0 |
| landmark | `city` | без базовой группы (city/capital) | 10 | 10 | 0 | 0 |
| protected | `marine_protected_area` | Nature Reserves | 7 | 7 | 0 | 0 |
| landmark | `museum` | Landmarks | 7 | 0 | 4 | 3 |
| landmark | `mosque` | Historic Sites | 7 | 5 | 0 | 2 |
| landmark | `gate` | Historic Sites | 4 | 0 | 0 | 4 |
| landmark | `capital` | без базовой группы (city/capital) | 3 | 3 | 0 | 0 |
| landmark | `lighthouse` | Landmarks | 3 | 0 | 3 | 0 |
| landmark | `cave` | Landmarks | 3 | 0 | 2 | 1 |
| landmark | `basilica` | Historic Sites | 3 | 2 | 1 | 0 |
| landmark | `tower` | Landmarks | 3 | 0 | 3 | 0 |
| landmark | `bridge` | Landmarks | 2 | 2 | 0 | 0 |
| landmark | `mountain` | Landmarks | 1 | 0 | 1 | 0 |
| regional | `regional_park` | State & Regional Parks | 1 | 0 | 1 | 0 |
| landmark | `lake` | Landmarks | 1 | 0 | 0 | 1 |

### Природные места

Помечено природными 124 места (76 по критериям ЮНЕСКО, 48 по оценке), смешанными 22. Из природных 98 ушли в Nature Reserves, 18 в National Parks, 1 в State & Regional; ещё 7 помеченных природными остались вне парковых групп: это места, где культурная часть главнее или объект по сути пещера или озеро (Škocjan Caves, Caves of Aggtelek Karst, Reichenau Island, Island of Saint-Louis, Portovenere / Cinque Terre, Caves and Ice Age Art in the Swabian Jura, Zendan-e Soleyman Lake). Правило выбора: в имени или `P31` «national park» значит `national_park` (20 мест, из них 9 уверенно); «provincial / natural park» значит `regional_park` (1 место: Ischigualasto / Talampaya); рифы, атоллы, морские системы значит `marine_protected_area` (7 мест); всё остальное природное значит `nature_reserve` (103). Группы парков из нескольких национальных парков (Rocky Mountain Parks, Sumatra, Atsinanana) идут одним пином как `national_park`.

Пещеры: только 3 места остались `cave` в Landmarks (Škocjan, Aggtelek, Slatinski Izvor). Остальные пещеры с рисунками или храмами (Chauvet, Altamira, Долина Везер, Mogao, Ellora) ушли в Historic Sites по правилу про наскальное и пещерное искусство; тег `caves` у них сохраняется (13 мест с тегом `caves`, ещё одно, Škocjan, осталось пещерой в Landmarks).

## 4. Размеры Historic Sites и Landmarks, и скрытый риск featured

Считано воспроизведением `Scripts/apply_featured.py` (код прочитан без запуска; воспроизведение даёт **0 расхождений** с флагами `feat` снимка на всех 19 949 местах).

| Группа | Было featured / всего | После, сценарий A: ЮНЕСКО всегда featured (по флагу) | После, сценарий B: обычные правила |
| --- | ---: | ---: | ---: |
| Historic Sites | 388 / 492 | **1 088** / 1 192 | **665** / 1 192 |
| Landmarks | 850 / 3 479 | **1 106** / 3 735 | 1 069 / 3 735 |
| Nature Reserves | 651 / 1 395 | 761 / 1 505 | 721 / 1 505 |
| National Parks | 2 466 / 3 291 | 2 486 / 3 311 | 2 516 / 3 311 |
| State & Regional | 841 / 5 987 | 842 / 5 988 | 861 / 5 988 |
| World Heritage (как базовая группа) | 1 100 / 1 100 | 0 (становится коллекцией) | 0 |
| без базовой группы (city, capital, airport) | 1 499 / 4 205 | 1 512 / 4 218 | 1 767 / 4 218 |
| Всего featured | 7 795 | 7 795 | 7 599 |

- Сценарий A: правило `subtype == world_heritage` в `featured_lib.py` заменено на проверку флага ЮНЕСКО; остальные места не меняются. Это то, что нужно владельцу («каждое место ЮНЕСКО видно»).
- Сценарий B: ничего не делать со скриптом. Остаются featured 395 из 1 100 мест ЮНЕСКО (по группам: Historic 235 из 700, Landmarks 78 из 256, Nature Reserves 55 из 110, National Parks 16 из 20, State & Regional 0 из 1, города 11 из 13). Исчезновение бонуса и защиты сдвигает ранги по странам, поэтому в сценарии B меняется featured и у мест не из ЮНЕСКО (в «без базовой группы» +268, всего 7 795 → 7 599). Показан для масштаба риска, не как рекомендация.
- Рост Historic Sites в сценарии A: +700 мест (+180 %). После этого Historic Sites на 64 % состоит из ЮНЕСКО. Landmarks растёт на 256 (+30 %).
- Группы, включённые по умолчанию на первом запуске: National Parks, Landmarks и Cities (`AppSettings.defaultGroups`, проверено в коде). Группа Heritage sites по умолчанию выключена. Значит в стандартном Explore после перетипизации появятся 256 мест ЮНЕСКО в Landmarks и 20 в National Parks (раньше их не было). Остальные 700 + 111 попадают в группы, которые по умолчанию выключены, то есть видимость по умолчанию для них не меняется.

## 5. Примеры по группам

Обозначения: H, M, L = уверенность high, medium, low. «Сомнительные» выбраны сначала из low, потом из medium с метками mixed, duplicate, data_issue и из спорных subtype.

### Historic Sites (700)

**Уверенные (15):**

- Taj Mahal (IN) → `archaeological_site`, M: mausoleum (owner rule: tombs go to historic sites); doubtful: also a standalone monument
- Petra (JO) → `archaeological_site`, H: archaeological/ancient/tomb/necropolis
- Acre (IL) → `historic_town`, M: Old City of Acre; item is the living city, if retyped it has no tag and vanishes
- Acropolis of Athens (GR) → `archaeological_site`, H: archaeological/ancient/tomb/necropolis
- Samarra (IQ) → `archaeological_site`, H: archaeological/ancient/tomb/necropolis
- Olympia (GR) → `archaeological_site`, H: archaeological/ancient/tomb/necropolis
- Tower of London (GB) → `castle`, H: castle
- Baalbek (LB) → `archaeological_site`, H: archaeological/ancient/tomb/necropolis
- San Cristóbal de La Laguna (ES) → `historic_town`, M: colonial city La Laguna; living city, if retyped to city it has no tag and vanishes
- Cologne Cathedral (DE) → `cathedral`, H: cathedral/basilica by name
- Ajanta Caves (IN) → `temple`, M: temple (P31)
- Agra Fort (IN) → `castle`, M: fort/castle/palace (castle covers palaces, forts)
- Ellora Caves (IN) → `temple`, M: rock-cut cave temples
- Red Fort (IN) → `castle`, M: fort/castle/palace (castle covers palaces, forts)
- Prambanan (ID) → `temple`, M: temple (P31)

**Сомнительные (10):**

- Kyoto Prefecture (JP) → `historic_town`, L (сомнительно): entity is Kyoto Prefecture (wrong Wikidata item for Historic Monuments of Ancient Kyoto: temples and shrines); data check needed
- Axum (ET) → `historic_town`, L (сомнительно): living town of Axum; if retyped to city it has no tag and vanishes (ruins have a separate item Q107183452)
- Bam (IR) → `historic_town`, L (сомнительно): city of Bam; if retyped to city it has no tag and vanishes (citadel has a separate item Q43277)
- Dengfeng (CN) → `historic_town`, L (сомнительно): county-level city of Dengfeng; if retyped it has no tag and vanishes (monuments have a separate item Q5934942)
- Asante Traditional Buildings (GH) → `historic_town`, L (сомнительно): Asante traditional building group (village)
- Decorated Farmhouses of Hälsingland (SE) → `historic_town`, L (сомнительно): decorated farmhouses (rural buildings)
- Sebastia (PS) → `historic_town`, L (сомнительно): Sebastia town; unclear which inscription this item stands for
- Central Axis of Beijing (CN) → `historic_town`, L (сомнительно): axis of palaces and urban ensemble in Beijing
- Church of Our Lady of the Spasm, Jerusalem (IL) → `cathedral`, L (сомнительно): church in Jerusalem (probably component of Old City)
- Derbent Mosque (RU) → `mosque`, L (сомнительно): mosque in Derbent (component)


### Landmarks (256)

**Уверенные (15):**

- Statue of Liberty (US) → `monument`, H: colossal statue
- Sydney Opera House (AU) → `monument`, H: single iconic building
- Hiroshima Peace Memorial (JP) → `monument`, H: memorial building
- Grand Canal (CN) → `industrial_heritage`, M: industrial / canal / mine / railway heritage
- Museum Island (DE) → `museum`, M: ensemble of museums
- Wachau (AT) → `cultural_landscape`, M: cultural landscape / terraces / vineyards / route
- Forth Bridge (GB) → `bridge`, H: bridge
- Tower of Hercules (ES) → `lighthouse`, M: ancient lighthouse (lighthouse subtype, base group landmarks)
- Mehmed Paša Sokolović Bridge (BA) → `bridge`, H: bridge
- Inca road system (AR/BO/CL) → `cultural_landscape`, M: cultural landscape / terraces / vineyards / route
- Quebrada de Humahuaca (AR) → `cultural_landscape`, M: cultural landscape / terraces / vineyards / route
- Centennial Hall (PL) → `monument`, H: single modernist hall
- Škocjan Caves (SI) → `cave`, M: cave/karst by name
- Jantar Mantar (IN) → `monument`, M: astronomical observatory
- Singapore Botanic Gardens (SG) → `cultural_landscape`, M: botanic garden

**Сомнительные (10):**

- Djerba (TN) → `cultural_landscape`, L (сомнительно): island (cultural landscape of Djerba)
- Curonian Spit (LT/RU) → `cultural_landscape`, L (сомнительно): landscape / mountain / island / river (cultural or sacred landscape)
- Liberty Island (US) → `monument`, L (сомнительно): island with Statue of Liberty (duplicate of Q9202)
- Skogskyrkogården (SE) → `monument`, L (сомнительно): 20th-century cemetery landscape; not an archaeological necropolis
- Schokland (NL) → `cultural_landscape`, L (сомнительно): landscape / mountain / island / river (cultural or sacred landscape)
- Santiniketan (IN) → `monument`, L (сомнительно): Tagore campus ensemble
- Mount Kumgang (KP) → `cultural_landscape`, L (сомнительно): landscape / mountain / island / river (cultural or sacred landscape)
- Vegaøyan (NO) → `cultural_landscape`, L (сомнительно): landscape / mountain / island / river (cultural or sacred landscape)
- Australian Convict Sites (AU) → `monument`, L (сомнительно): 11 convict sites (prisons, barracks), serial
- Le Morne Brabant (MU) → `cultural_landscape`, L (сомнительно): landscape / mountain / island / river (cultural or sacred landscape)


### Nature Reserves (110)

**Уверенные (15):**

- Great Barrier Reef (AU) → `marine_protected_area`, H: reef/marine/atoll
- Heard Island and McDonald Islands (AU) → `nature_reserve`, M: natural site -> nature reserve
- Hạ Long Bay (VN) → `nature_reserve`, M: natural site -> nature reserve
- Giant's Causeway (GB) → `nature_reserve`, H: basalt columns coast (geological natural site)
- Aeolian Islands (IT) → `nature_reserve`, M: natural site -> nature reserve
- Pantanal (BO/BR/PY) → `nature_reserve`, M: natural site -> nature reserve
- Danube Delta (RO/UA) → `nature_reserve`, M: natural site -> nature reserve
- Macquarie Island (AU) → `nature_reserve`, M: natural site -> nature reserve
- Okavango Delta (BW) → `nature_reserve`, M: natural site -> nature reserve
- Dasht-e Lut (IR) → `nature_reserve`, M: natural site -> nature reserve
- Okapi Wildlife Reserve (CD) → `nature_reserve`, M: natural site -> nature reserve
- K'gari (AU) → `nature_reserve`, M: natural site -> nature reserve
- Valdés Peninsula (AR) → `nature_reserve`, M: natural site -> nature reserve
- Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe (AL/AT/BA) → `nature_reserve`, M: natural site -> nature reserve
- Selous Game Reserve (TZ) → `nature_reserve`, H: game reserve

**Сомнительные (10):**

- Lake Neusiedl (AT/HU) → `nature_reserve`, L (сомнительно): steppe lake; duplicate of Fertő/Neusiedlersee cultural landscape
- Møns Klint (DK) → `nature_reserve`, L (сомнительно): chalk cliffs; probably not an inscription (Stevns Klint is the WH one): check
- Wadi Wurayah (AE) → `nature_reserve`, L (сомнительно): wadi nature reserve; not a known inscription: check
- Galapagos Islands (EC) → `nature_reserve`, H (сомнительно): archipelago (duplicate of Q117188122)
- Ngorongoro Conservation Area (TZ) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve
- Wadi Rum (JO) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve
- Wuyi Mountains (CN) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve
- Tasmanian Wilderness (AU) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve
- Willandra Lakes Region (AU) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve
- Ennedi Plateau (TD) → `nature_reserve`, M (сомнительно): mixed site, natural part dominates: natural site -> nature reserve


### National Parks (20, показаны все)

**Уверенные (9):**

- Lake District (GB) → `national_park`, H: national park
- Lake Turkana National Parks (KE) → `national_park`, H: national park in name/P31
- Redwood National and State Parks (US) → `national_park`, H: National Park Service unit
- Coiba (PA) → `national_park`, H: Coiba National Park
- Gola-Tiwai complex (SL) → `national_park`, H: national park in name/P31
- Göreme National Park and the Rock Sites of Cappadocia (TR) → `national_park`, H: national park in name/P31
- Cerrado Protected Areas: Chapada dos Veadeiros and Emas National Parks (BR) → `national_park`, H: national park in name/P31
- Iguazú National Park World Heritage Site (AR) → `national_park`, H: national park in name/P31
- Cilento and Vallo di Diano National Park with the Archeological Sites of Paestum and Velia, and the Certosa di Padula (IT) → `national_park`, H: national park in name/P31

**Сомнительные (11):**

- Tropical Rainforest Heritage of Sumatra (ID) → `national_park`, M (сомнительно): summary mentions national park
- Rainforests of the Atsinanana (MG) → `national_park`, M (сомнительно): summary mentions national park
- Three Parallel Rivers (CN) → `national_park`, M (сомнительно): summary mentions national park
- Waterton-Glacier International Peace Park (CA/US) → `national_park`, M (сомнительно): summary mentions national park
- Kluane / Wrangell – St. Elias / Glacier Bay / Tatshenshini-Alsek (CA/US) → `national_park`, M (сомнительно): summary mentions national park
- Laponia (SE) → `national_park`, M (сомнительно): mixed site made of national parks (Sarek, Padjelanta, Stora Sjofallet)
- Canadian Rocky Mountain Parks (CA) → `national_park`, M (сомнительно): summary mentions national park
- W-Arly-Pendjari Complex (BF/BJ/NE) → `national_park`, M (сомнительно): summary mentions national park
- John Crow Mountains (JM) → `national_park`, M (сомнительно): mixed site, Blue and John Crow Mountains National Park
- Boma-Badingilo Migratory Landscape (SS) → `national_park`, M (сомнительно): Boma and Badingilo national parks
- The wider area of Mount Olympus (GR) → `national_park`, M (сомнительно): Olympus (national park)


### State & Regional Parks (1)

**Уверенные (0):**



**Сомнительные (1):**

- Ischigualasto / Talampaya Natural Parks (AR) → `regional_park`, M (сомнительно): regional/natural park


### Без базовой группы: города и столицы (13, показаны все)

**Уверенные (13):**

- Vatican City (VA) → `capital`, H: already retyped to capital by the catalog agent (classification_fixes.py LIVING_WH); capitals + sacredPlaces tags
- Brasília (BR) → `capital`, H: already retyped to capital by the catalog agent; tags capitals, cities
- Quito (EC) → `capital`, H: already retyped to capital by the catalog agent; tag capitals
- Jaipur (IN) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Verona (IT) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Timbuktu (ML) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Cusco (PE) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Luang Prabang (LA) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Kandy (LK) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Kairouan (TN) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Hội An (VN) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- M'banza-Kongo (AO) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only
- Salt (JO) → `city`, H: already retyped to city by the catalog agent; tag regionalCities only

**Сомнительные (0):**




## 6. Остаток: что ложится плохо

Всего 154 места без городов (167 с городами). Категории пересекаются (например, часть частей серий ещё и low).

| Категория | Мест | Что это | Предложение |
| --- | ---: | --- | --- |
| Части чужих надписей (`component`) | 101 | отдельные Wikidata-элементы дома, улицы, часовни, ворот, кладбища внутри большой надписи: Cusco 52 (Casa ..., Calle ..., Plazoleta ...), Macao 16, Walls of Ávila (4 ворот), Rock Art of Alta (4 панели), кладбища WWI, Susa, дома в Aachen, Jerusalem и др. | не выставлять как самостоятельные пины: либо влить в родителя через `aliases` (как делает `dedupe_places.py`), либо оставить, но не featured. 86 из 101 и так вылетают из featured по обычным правилам |
| Дубли Wikidata одной надписи (`duplicate`) | 21 | Galápagos Islands (2 места), Dolomites (2), Pilot Plan и Plano Piloto Brasília, Banská Štiavnica (2), Kew Gardens (2), Ayutthaya (2), Susa I-III, Neusiedl и др. | объединить через `aliases`; полный список ниже |
| Подозрительные сущности (`data_issue`) | 11 | элемент Wikidata, скорее всего, не та сущность или не надпись | проверить QID вручную; список ниже |
| Кандидаты в «город» (`city?`) | 14 | живые города или поселения, которые при перетипизации в city станут невидимыми (нет тега города) | оставить физический тип или поставить тег `regionalCities`; список в разделе 8 |
| Низкая уверенность (`low`) | 112 | 58 мест `monument` по умолчанию (архитектурные ансамбли, мемориалы, кладбища), 22 `historic_town` (деревни, групповые объекты), 11 `cultural_landscape` (острова, горы, косы), пересечения с категориями выше | просмотр человеком; для `monument` решение «Landmarks» устойчиво, ошибка не критична |

Дубли:

- Axum (wd:Q5832) → `historic_town`: living town of Axum; if retyped to city it has no tag and vanishes (ruins have a separate item Q107183452)
- Lake Neusiedl (wd:Q6396) → `nature_reserve`: steppe lake; duplicate of Fertő/Neusiedlersee cultural landscape
- Galapagos Islands (wd:Q38095) → `nature_reserve`: archipelago (duplicate of Q117188122)
- Bam (wd:Q106636) → `historic_town`: city of Bam; if retyped to city it has no tag and vanishes (citadel has a separate item Q43277)
- Derbent (wd:Q131416) → `historic_town`: city of Derbent; if retyped it has no tag and vanishes (citadel has a separate item Q64763166)
- Kew Gardens (wd:Q188617) → `cultural_landscape`: botanic garden (duplicate of Q18748726)
- Nesebar (wd:Q193241) → `historic_town`: municipality of Nesebar; if retyped it has no tag and vanishes (old town has a separate item Q64617320)
- Solovetsky Islands (wd:Q205711) → `temple`: monastery islands (duplicate-ish of Q15980181)
- Liberty Island (wd:Q319821) → `monument`: island with Statue of Liberty (duplicate of Q9202)
- Santa Cruz de Mompós (wd:Q740288) → `historic_town`: historic town of Mompos (duplicate of Q8343767)
- Dengfeng (wd:Q877609) → `historic_town`: county-level city of Dengfeng; if retyped it has no tag and vanishes (monuments have a separate item Q5934942)
- Ayutthaya Historical Park (wd:Q1025100) → `archaeological_site`: ancient capital ruins (duplicate of Q111905239)
- World Heritage Dolomites (wd:Q2558177) → `nature_reserve`: Dolomites (duplicate of Q65028346)
- Pilot Plan of Brasília (wd:Q3391360) → `historic_town`: planned capital pilot plan (duplicate-ish of Brasilia city entry)
- Plano Piloto (wd:Q3643852) → `historic_town`: Brasilia Plano Piloto (duplicate of Q3391360)
- Monte Perdido Massif (wd:Q8554028) → `nature_reserve`: massif; duplicate of Pyrenees-Mont Perdu Q3411434
- Solovetsky state Museum-reserve (wd:Q18785988) → `temple`: museum-reserve of Solovetsky monastery (component, duplicate)
- Susa I (wd:Q29295943) → `archaeological_site`: Susa period I (part of Susa; separate Wikidata items)
- Susa II (wd:Q29296213) → `archaeological_site`: Susa period II (part of Susa; separate Wikidata items)
- Susa III (wd:Q29296295) → `archaeological_site`: Susa period III (part of Susa; separate Wikidata items)
- historical town of Banska Stiavnica and the technical monuments in its vicinity (wd:Q61122251) → `historic_town`: duplicate of Q16912647 (Banska Stiavnica)

Подозрительные сущности (`data_issue`, элемент мог быть выбран по ошибке при сборке: не проверено):

- Kyoto Prefecture (wd:Q120730): entity is Kyoto Prefecture (wrong Wikidata item for Historic Monuments of Ancient Kyoto: temples and shrines); data check needed
- Alminhas da Ponte (wd:Q665878): wayside shrine in Portugal; not a known inscription: check
- Møns Klint (wd:Q1517331): chalk cliffs; probably not an inscription (Stevns Klint is the WH one): check
- Jantar Mantar (wd:Q2045115): Jantar Mantar in Delhi, not the inscribed Jaipur one; possible wrong WH entry
- Wadi Wurayah (wd:Q2538723): wadi nature reserve; not a known inscription: check
- Sebastia (wd:Q2918480): Sebastia town; unclear which inscription this item stands for
- Buildings and architecture of Bath (wd:Q4986623): aspect of the City of Bath, not the city item: check
- Śródmieście (wd:Q9395907): centre of Gdynia; not a known inscription, check the Wikidata item
- Confluence Beach (wd:Q54806811): beach on the Loire; not a clear inscription: check
- The Beit HaHamera clandestine weapons cache in Kibbutz Na’an (wd:Q97974477): small museum building; not a known inscription, check
- Marktplein (Sint-Lievens-Houtem) (wd:Q126902614): market square in a village; not a known inscription, check the item

Сложные сериалы, которые нельзя разрезать на несколько групп и поэтому получили доминирующий тип: Le Corbusier (17 объектов, `monument`), Great Wall (`castle`, фортификация), Jesuit missions (`cathedral`), Frontiers of the Roman Empire (`archaeological_site`), Fortifications of Vauban (`castle`), Great Spa Towns of Europe (`historic_town`), Stone Circles of Senegambia (`archaeological_site`).

## 7. Новые subtype (предложено ровно три)

| Subtype | Мест | Группа | Зачем | Нужна правка Core? |
| --- | ---: | --- | --- | --- |
| `historic_town` | 207 | Historic Sites | старые города, исторические центры, медины, укреплённые и колониальные города, деревни-памятники (Kraków Old Town, Medina of Fez, Prague, Hoi An Ancient Town и др.). Ни `archaeological_site`, ни `castle` по смыслу не подходят, а в Landmarks они не по правилу владельца | **да**: добавить в список Historic Sites в `Place.baseGroup` (иначе все 207 упадут в Landmarks) |
| `cultural_landscape` | 89 | Landmarks | культурные ландшафты, террасы, виноградники, ботанические сады и парки, маршруты, ирригация (Wachau, Rice Terraces, Tokaj, Kew). Подтип `garden` не взят намеренно: по варианту A владельца он теряет базовую группу | нет: падает в «остальные landmark» |
| `industrial_heritage` | 44 | Landmarks | шахты, заводы, каналы, железные дороги, акведуки (Zollverein, Blaenavon, Rideau Canal) | нет |

Остальные места получили уже существующие subtype: `archaeological_site` 252, `monument` 103, `temple` 83, `cathedral` 78, `castle` 66, `museum` 7, `mosque` 7, `gate` 4, `lighthouse` 3, `cave` 3, `basilica` 3, `tower` 3, `bridge` 2, `mountain` 1, `lake` 1, `nature_reserve` 103, `national_park` 20, `marine_protected_area` 7, `regional_park` 1, `city` 10, `capital` 3. Монастыри и христианские церкви получили `temple` и `cathedral` (подтип `cathedral` уже покрывает церкви по `reclass_subtypes.py`); отдельный `monastery` не предложен, чтобы не выходить за три новых subtype. Цена: у монастырей будет арт и гравюра `temple`; как они выглядят для христианских монастырей, не проверено.

## 8. Места под риском невидимости

**А. Живые города и столицы (13, уже перетипированы агентом каталога).** Все 13 имеют тег города, значит базовой группы нет, но видны через интерес. Видны ли они на деле:

- 10 несут только тег `regionalCities` (слой Cities выключен по умолчанию, наград нет): Verona, Cusco, Jaipur, Luang Prabang, Kandy, Timbuktu, Kairouan, Hội An, Salt, M'banza-Kongo.
- 3 столицы: Quito (только `capitals`), Vatican City (`capitals` + `sacredPlaces`), Brasília (`capitals` + `cities`). Группа `cities` включена по умолчанию, значит по умолчанию виден один Brasília.
- Если коллекция ЮНЕСКО показывает все места флага независимо от базовой группы, все 13 остаются видимыми там. Это условие надо закрепить явно.

**Б. Кандидаты в «город» без тега (14).** Если агент каталога решит перетипировать их в city, они пропадут целиком, потому что тега города нет. Я оставил им физический тип; при желании сделать их городами им нужен тег (`regionalCities`):

- Soltaniyeh (wd:Q4531, IR), теги: нет → предложено `archaeological_site`
- Axum (wd:Q5832, ET), теги: нет → предложено `historic_town`
- Sawahlunto (wd:Q7263, ID), теги: нет → предложено `industrial_heritage`
- San Cristóbal de La Laguna (wd:Q54898, ES), теги: нет → предложено `historic_town`
- Bam (wd:Q106636, IR), теги: нет → предложено `historic_town`
- Acre (wd:Q126084, IL), теги: нет → предложено `historic_town`
- Derbent (wd:Q131416, RU), теги: нет → предложено `historic_town`
- Zabid (wd:Q138986, YE), теги: нет → предложено `historic_town`
- Fatehpur Sikri (wd:Q179046, IN), теги: нет → предложено `archaeological_site`
- Nesebar (wd:Q193241, BG), теги: нет → предложено `historic_town`
- Island of Mozambique (wd:Q331099, MZ), теги: нет → предложено `historic_town`
- Dengfeng (wd:Q877609, CN), теги: нет → предложено `historic_town`
- Antigua Guatemala (wd:Q65130425, GT), теги: нет → предложено `historic_town`
- Salamanca City (wd:Q116442617, ES), теги: нет → предложено `historic_town`

**В. Потеря featured (705 мест)** без нового правила, см. раздел 4. Пропали бы в основном части серий и малоизвестные места (медиана `pop` у мест ЮНЕСКО 19).

**Г. Подтипы, которые сейчас в Landmarks, но чьи интересы владелец обсуждает.** `cave` 3, `lighthouse` 3, `mountain` 1, `museum` 7, `lake` 1: всего 15 мест. Если решение варианта B (убрать базовую группу у cave, lighthouse, sacred_site) примут, эти 15 перестанут быть видны в базовых списках, если не имеют тега; при этом среди всех 1 100 мест 2 несут тег `museums` и 1 тег `lakes`. Не проверено по каждому месту.

**Д. Двойники в той же группе.** 241 место ЮНЕСКО имеет рядом (до 5 км) место с похожим названием (совпадение 50 % слов), не из ЮНЕСКО (пометка `twin:wd:Q...@км` в CSV). Около 69 из них после перетипизации окажутся в той же группе, что и двойник (например, Borobudur Temple Compounds и Borobudur, Lahore Fort и Fort and Shalamar Gardens, Stonehenge, Avebury и Stonehenge). Это эвристика по названию, она не проверена человеком; строгое правило B в `dedupe_places.py` сейчас убирает только пары с полностью совпавшими словами.

## 9. Где пришлось бы менять таблицу subtype → группа в Core и скрипты

Точный список:

| Где | Сейчас | Нужно | Затронуто |
| --- | --- | --- | --- |
| `Roampass/Core/Place.swift`, `baseGroup` | `case "world_heritage": return .worldHeritage` | удалить ветку; группа ЮНЕСКО становится коллекцией по флагу (отдельное решение по реализации) | 1 085 мест (живой каталог) |
| там же, список Historic Sites | `archaeological_site, castle, temple, mosque, cathedral, basilica, gate` | добавить `historic_town` | 207 |
| там же, `monument` | Landmarks | **не менять**. Если перенести `monument` в Historic Sites, туда уйдут все 103 монумента ЮНЕСКО и 221 существующий монумент (статуи, современные мемориалы: Statue of Liberty, Sydney Opera House попадут в Historic) | 324 |
| `cultural_landscape`, `industrial_heritage`, `museum`, `lake`, `lighthouse`, `cave`, `mountain`, `tower`, `bridge` | Landmarks (остальные landmark) | без изменений | 153 |
| `Roampass/Core/CheckIn.swift:58` | `case "world_heritage": 2000 м` | ветка мёртвая, можно удалить. Новые subtype `historic_town`, `cultural_landscape`, `industrial_heritage`, `museum`, `lake` попадут в default 2 км. Для мест без площади (434 из 1 100; у 666 есть `areaSquareKm` и радиус по площади) радиус станет: 1 км у 291 (замки, храмы, археология, монументы), 2 км у 119, 10 км у 23 (парки и заповедники), 25 км у 1 | 434 |
| `featured_lib.py:34,36,60,69` | бонус +3 в score; место ЮНЕСКО не получает +0,5 за `monument` и biome historic; `want = ... or subtype == 'world_heritage'`; защита от обрезки по CAP | заменить проверкой флага ЮНЕСКО | все 1 100 |
| `build_catalog.py:71,776` | job с `subtype="world_heritage"`; присвоение subtype | job должен ставить флаг, а тип определять по P31 (а при pinning существующие места сохраняют subtype, значит перетипизацию нужно делать правкой, как `classification_fixes.py`) | 1 100 |
| `dedupe_places.py:97-98,116`, `classification_fixes.py`, `museum_set.py:21,123`, `regional_cities.py`, `rank_probe.py:30` | читают subtype `world_heritage` | перевести на флаг | не проверено в деталях |
| Тесты | см. ниже | обновить через test-writer | см. ниже |

Тесты, в которых по поиску встречается `world_heritage` или `.worldHeritage`: `FeaturedDataTests` (`everyWorldHeritagePlaceIsFeatured`), `PlaceGroupDataTests` (счётчик 1116 ЮНЕСКО в комментарии), `InterestHiddenBaseTests`, `InterestMultiTests`, `InterestCapitalsTests`, `InterestTests`, `AwardsTests`, `AwardsExtendedTests`, `RememberedCompletionTests`, `LakesTests`, `MuseumsTests`, `SkyscraperArtTests`, `CatalogPerformanceTests`. Какие из них реально упадут, не проверено (тесты не запускались).

## 10. Марки и арт

- Сейчас subtype `world_heritage` не имеет своей арт-категории: используется арт по biome (`monument` 630 мест, `historic` 344, природные и прочие). Гравюра на круглой марке тоже берётся по biome.
- После перетипизации по таблице `GenericArtChoice.category(forSubtype:)` (architecture.md и art-style.md): subtype-арт получат **518 мест**: `archaeological_site` 252 (`ruins`), `castle` 66, `temple` 83, `cathedral` + `basilica` 81 (`cathedral`), `mosque` 7, `gate` 4, `bridge` 2, `tower` 3, `lighthouse` 3, `cave` 3 (`cavern`), `mountain` 1 (`peak`), `city` и `capital` 13 (`metropolis`, `capital`). Файлы для всех этих категорий в `PlaceArt/generic` есть (например `ruins` 8, `temple` 6, `cathedral` 4, `mosque` 3, `gate` 3), но 252 археологических места будут делить 8 картинок на климат, это заметное повторение.
- Остальные 582 места (в том числе новые `historic_town` 207, `cultural_landscape` 89, `industrial_heritage` 44, `monument` 103, `museum`, природные) остаются на арте по biome, как сейчас. Подтип `monument` имеет свою гравюру на марке, остальные новые подтипы остаются на гравюре biome.
- Марки уже собранные пользователем изменят вид, потому что вид выбирается по subtype; хранимых данных это не затрагивает.
- Названный арт (по ID) есть у 27 из 1 100 мест по совпадению имени файла; алиасы не учитывались, не проверено.

## 11. Награды

- `PlaceGroup.worldHeritage` входит в `baseGroups`, а значит в 21 группу Curiosity (шесть базовых + 15 интересов с наградами). Место засчитывается в Curiosity по `v.place.group` (базовая группа) и по интересам.
- **Серия firsts** (`firsts.worldHeritage`, подпись «First heritage site» в `AwardsView.swift:291`) берёт первую дату визита по `place.group`. После перетипизации место ЮНЕСКО даст `firsts.historicSites`, `firsts.landmarks` и т. п., а `firsts.worldHeritage` у существующих пользователей исчезнет, если серия не будет читать флаг. Награды вычисляются, не хранятся, поэтому схема iCloud не меняется, но старая медаль пропадёт, а новые медали появятся задним числом.
- **Curiosity** (`curiosity.all`, 21 из 21): ЮНЕСКО перестаёт быть базовой группой, но должна остаться одной из 21. Нужно считать её по флагу (как интерес). Иначе общее число групп или условие завершения меняется. Сохранённая память завершения (`RememberedCompletion`) хранит `curiosity.all`, поэтому полученное «всё закрыто» не должно сломаться, но это не проверено.
- Побочный выигрыш: один визит в Petra, Cologne Cathedral или Great Barrier Reef теперь засчитывается и в физическую группу, а значит ускоряет первые три-четыре Curiosity-группы. Это подарок пользователю, но меняет баланс сложности награды.
- 13 живых городов (Verona, Quito и др.) сейчас не дают ни firsts, ни Curiosity по базовой группе (`hasBaseGroup == false`); флаг ЮНЕСКО вернул бы им покрытие группы ЮНЕСКО.

## 12. Серийные и многострановые места

Многострановых мест (в `countryCodes` 2 и более кодов) 41; серийными или составными по `P527`, описанию и названию помечено 500 (метка `serial` в CSV; это широкая эвристика, не проверено). Как обрабатываются: **один пин и одна запись**, координаты точки у каталога одна, `countryCodes` перечисляет все страны, `regions` перечисляют области. Первая страна для паспорта определяется как сейчас (`primaryCountry`, по порядку в данных). Серия не режется на несколько групп: место получает доминирующий тип (Le Corbusier — `monument`; Great Wall — `castle`; Stone Circles of Senegambia — `archaeological_site`). Радиус check-in берётся из площади или полигона, если они есть, иначе по subtype; для крупных серий (Great Wall, Frontiers of the Roman Empire) один радиус не отражает реальность, не проверено.

## 13. Чего не проверено

- Природа/культура для 564 мест (оценка, не критерии ЮНЕСКО).
- Корректность каждого `medium` и `low` без просмотра человеком; корректность 241 «двойника» (эвристика по словам).
- Действительно ли 11 `data_issue` — ошибки выбора QID при сборке или особенности Wikidata.
- Поведение тестов и награды после перетипизации (код читался, тесты и приложение не запускались).
- Все пересчёты featured получены воспроизведением `apply_featured.py` на снимке; живой каталог агента уже отличается (1 085 мест `world_heritage`, 19 938 мест).

## 14. Итог одной строкой для владельца

Да, всё ложится в существующие группы: 1 087 из 1 100 по пяти базовым группам (Historic 700, Landmarks 256, Nature 110, National 20, Regional 1) и 13 городов вне групп; нужны три новых subtype, одна строка в таблице Core (`historic_town` в Historic Sites), флаг ЮНЕСКО для featured и наград, и ручной разбор остатка в 154 места.
