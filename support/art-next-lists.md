# Резервная копия списков для художника (2026-12-18)

Основной файл `support/cities-art-missing.md` периодически перезаписывается и чистится, поэтому копия лежит здесь.

### А. Уникальные места: список выполнен (2026-12-18, 0 осталось)

Критерий: избранное, рейтинг AI ≥ 7.5, тип не парк, озеро, гора, пляж и т. п. Это места, где общая картинка читается как подмена. Что не хотите рисовать отдельно, не отмечайте.

### Б. Общие картинки для городов: по региону стиля (решение владельца 2026-12-18)

Города получают общую картинку по **региону застройки** страны, климат остаётся второй осью (ближайший подбирается сам). Для этого в приложении появляется 10 новых категорий; старые `metropolis_*` (11 файлов) остаются запасными. Файлы называть `<категория>_<климат>_<NN>.png` в `Art/generic`, нумерация с 01 в каждом климате. **3 варианта на регион, всего 30 файлов, около 11 МБ**; больше не нужно.

- [ ] `citywesteurope`: Западная и Южная Европа, Великобритания, Скандинавия. Старый центр, набережная, черепичные крыши; `temperate`
- [ ] `cityeasteurope`: Восточная Европа, Балтия, Кавказ, Россия, Украина. Панельные кварталы и старый центр; `temperate`, `boreal`
- [ ] `citynamerica`: США и Канада. Даунтаун с сеткой улиц, пригороды; `temperate`
- [ ] `citylatam`: Латинская Америка. Колониальный центр, плотные склоны; `subtropical`, `tropical`
- [ ] `cityeastasia`: Китай, Япония, Корея, Тайвань, Монголия. Высотки, плотные кварталы; `temperate`, `subtropical`
- [ ] `citysoutheastasia`: Таиланд, Вьетнам, Индонезия, Филиппины. Каналы, низкая плотная застройка, зелень; `tropical`
- [ ] `citysouthasia`: Индия, Пакистан, Бангладеш, Шри-Ланка, Непал. Плотная застройка, рынки, храмовые башни; `subtropical`, `tropical`
- [ ] `citymena`: Ближний Восток, Северная Африка, Турция, Иран, Центральная Азия. Плоские крыши, минареты, глинобитные стены; `subtropical`
- [ ] `cityafrica`: Африка южнее Сахары. Низкая застройка, широкие улицы, красная земля, пальмы; `tropical`
- [ ] `cityoceania`: Австралия, Новая Зеландия, острова Тихого океана. Низкая застройка, бухта, небоскрёбы вдали; `temperate`, `tropical`

Правила как у остальных общих картинок: без логотипов и узнаваемых зданий, стиль по `docs/art-style.md`. Файлы можно готовить заранее; разработчик подключит категории отдельно.

### В. Общие картинки: где перекос (2026-12-18, решение владельца)

Именные больше не рисуем (кроме отмеченного ниже). Добавляем варианты в общие категории, где одна картинка приходится на сотни мест. Всего около 50 файлов, примерно 18 МБ. Файлы `<категория>_<климат>_<NN>.png` в `Art/generic`, нумерация продолжается. Без логотипов и узнаваемых мест, стиль по `docs/art-style.md`.

- [ ] `statepark`: ещё **15** (сейчас 7 на 4,556 мест: парки штатов США, провинциальные Канады, региональные). Климаты: temperate и boreal побольше, subtropical, немного tropical. Сделать узнаваемо «парк штата»: тропа, кемпинг, смотровая площадка, озеро с пирсом, лес; не копировать национальные парки
- [ ] `nationalpark` (новая категория): **25** вариантов, по климатам: temperate 8, boreal 5, subtropical 5, tropical 4, polar 3. Крупные пейзажи: каньоны, леса, горные долины, саванна, ледник. Сейчас национальные парки берут картинку по биому; после этих файлов разработчик подключит категорию (тесты сначала). Рисовать можно заранее
- [ ] `museum`: ещё **8–10** (сейчас 15 на 903 места), по климату: фасад музея, зал с витринами, внутренний двор, современное здание, историческое; без узнаваемых музеев
- [ ] Именная: **Corning Museum of Glass** (`wd_Q1134188.png`, США, музей). Рейтинг AI у него 5.95, поэтому в «уникальные» не попал; рисуем по просьбе владельца

### Г. Общие картинки: плотность (2026-12-18, вечер)

Считали мест на один файл (места без именной картинки). Нужно сбить перекос; всего около 80 файлов, около 30 МБ. Файлы `<категория>_<климат>_<NN>.png` в `Art/generic`, нумерация продолжается. Правила как у остальных общих картинок.

Города (категории по региону, подтип `city`). Сейчас в каждой по 3 файла:
- [ ] `cityeasteurope`: ещё 5 (518 мест; temperate и boreal)
- [ ] `cityafrica`: ещё 5 (493; tropical, добавить хотя бы 1–2 subtropical: север и юг континента)
- [ ] `citylatam`: ещё 5 (428; subtropical и tropical, 1–2 temperate: юг Южной Америки)
- [ ] `cityeastasia`: ещё 5 (404; temperate и subtropical)
- [ ] `citywesteurope`: ещё 5 (394; temperate, 1 boreal для Скандинавии, 1 subtropical для юга)
- [ ] `citymena`: ещё 5 (392; subtropical, 1–2 temperate)
- [ ] `citysoutheastasia`: ещё 3 (274; tropical)
- [ ] `citysouthasia`: ещё 2 (174; subtropical и tropical)
Северная Америка и Океания пока не нужны.

Парки:
- [ ] `statepark`: ещё **20** (сейчас 22 на 4,556 мест; temperate и boreal побольше, subtropical, 1–2 tropical; полярных нет, не нужны)
- [ ] `nationalpark`: ещё **15** (сейчас 25 на 3,040 мест; разные типы рельефа и климаты)

Размер города (малый и большой) пока не вводим: потребует отдельной категории на регион и правки Core; вернёмся после этой партии.

### Д. Подложки для непосещённых элементов коллекций (2026-12-18, по просьбе владельца)

Контекст: в иллюстрированных стилях (Enamel, Postcard, Field Patch) непосещённые штаты, страны и провинции сейчас должны выглядеть как в Classic: слабый контур, без диска. Владельцу хочется, чтобы у каждого стиля была своя спокойная «пустая подложка» для таких элементов, в характере стиля, но заметно тише посещённой медали.

- [ ] **3 файла**: `collectionBaseLocked` для `enamel`, `postcard`, `fieldpatch`; 540 × 540 PNG RGBA, прозрачные углы, как остальные лица. Положить в `Art/badges/<style>/collectionBaseLocked.png` и добавить в `Art/badges/styles.json` (ключ, файл, sha256, размер).
- Характер: тот же материал, что у стиля (эмаль, открытка, нашивка), но светлая или нейтральная, без насыщенных цветов и без золота, с узким тонким ободком. Центр пустой, чтобы поверх рисовался слабый контур страны (около 58% диаметра, как у `collectionBase`). Контраст контура в светлой и тёмной теме должен читаться: тёмный контур на светлой подложке, светлый на тёмной, либо подложка нейтральная.
- Не рисовать: чисел, текста, символов, значков замка.
- Размер маленький: подложка видна на 44–80 pt, так что детализировать не нужно.


### Е. Добавить варианты generic-картинок (2026-12-19, выполнено)
`historic_boreal_04…06` добавлены в реестр. Другие перегруженные группы: [generic-density-audit.md](generic-density-audit.md).

### Ж. Именные картинки: новые места после релиза rel40 (2026-12-21, Ж1 и Ж2 выполнены)

Контекст: в каталоге появилось 467 новых мест (370 городов от 200 тысяч жителей и 97 частей серий). При постановке задачи 74 были избранными и имели только общую картинку. Решение от 2026-12-18 «ради охвата не рисуем» остаётся: ниже только места, где общая картинка читается как подмена. Файлы `Art/places/wd_<Q…>.png`, стиль `docs/art-style.md`, без логотипов и узнаваемых чужих иллюстраций. После партии: `Scripts/sync_art_overrides.py --write`, `apply_featured.py`, `optimize_art.py`.

**Ж1. Шесть украинских городов (художник сам просил добавить их в каталог)**
- [x] Mariupol `wd_Q37133`
- [x] Horlivka `wd_Q157260`
- [x] Kamianske `wd_Q156719`
- [x] Kremenchuk `wd_Q156724`
- [x] Bila Tserkva `wd_Q33342`
- [x] Kerch `wd_Q157065`

**Ж2. Самые заметные новые избранные места (20)**
Города: 
- [x] Southampton `wd_Q79848`, Portsmouth `wd_Q72259`, Plymouth `wd_Q43382`, Nottingham `wd_Q41262`, Aberdeen `wd_Q36405`, Swansea `wd_Q23051` (Великобритания: порты и университетские города)
- [x] Aachen `wd_Q1017`, Lübeck `wd_Q2843`, Freiburg im Breisgau `wd_Q2833` (Германия)
- [x] Ghent `wd_Q1296` (Бельгия), Aarhus `wd_Q25319` (Дания), Cork `wd_Q36647` (Ирландия), Padua `wd_Q617` (Италия)
- [x] Batumi `wd_Q25475` (Грузия), Anchorage `wd_Q39450` (США), Puerto Vallarta `wd_Q853258` (Мексика)

Курортные города (части серии «Великие курортные города Европы»):
- [x] Baden-Baden `wd_Q4100`, Vichy `wd_Q93351`, Spa `wd_Q39865`, Montecatini Terme `wd_Q49605`

Остальные новые избранные места остаются на общих картинках региона.

**Ж3. Общие картинки (из аудита плотности, без изменений)**
Тонкие категории: `wilderness` (4 картинки на 246 мест), `naturepark` и `naturereserve` (4–10 на категорию при ~1 800 мест). Подробности и кандидаты: [generic-density-audit.md](generic-density-audit.md).

**Ж4. Для дизайна — выполнено (2026-12-21)**

- [x] Все 96 лиц Enamel, Postcard и Field Patch перевыгружены по центру (540 × 540 RGBA, смещение непрозрачного силуэта не более 1 px).
- [x] У Field Patch `collectionBase` осветлён тканевый центр; сохранена вышитая кайма и контраст светлого контура.

Обновлены хеши в `Art/badges/styles.json`. Исходники, промпты и журнал преобразований сохранены в `Art/provenance/`.

## З. New featured places from audit phase 2 without a named picture (2026-12-22)

Places added by audit phase 2 (689 + 34 protected areas + Nikopol) that are featured and have no named art, best first by Claude global rating. No drawing is required: the generic category badge is shown. Owner decision 2026-12-18: no drawing for coverage; this is an optional list.

Total: 485. Top 60:

- Perito Moreno Glacier (landmark, AR) `wd:Q367943` rating 8.5
- Panama Canal (landmark, PA) `wd:Q7350` rating 8.5
- Antelope Canyon (landmark, US) `wd:Q308926` rating 8.5
- Registan (landmark, UZ) `wd:Q1373583` rating 8.0
- Marina Bay Sands (landmark, SG) `wd:Q548679` rating 8.0
- Jungfraujoch (landmark, CH) `wd:Q665676` rating 8.0
- Grand Central Terminal (landmark, US) `wd:Q11290` rating 8.0
- Geirangerfjord (landmark, NO) `wd:Q193989` rating 8.0
- Gardens by the Bay (garden, SG) `wd:Q630135` rating 8.0
- Cape of Good Hope (landmark, ZA) `wd:Q4092` rating 8.0
- Bondi Beach (beach, AU) `wd:Q673418` rating 8.0
- Wat Pho (temple, TH) `wd:Q1059910` rating 7.5
- Victoria Peak (mountain, CN) `wd:Q17541` rating 7.5
- Sossusvlei (landmark, NA) `wd:Q1932730` rating 7.5
- Père Lachaise Cemetery (landmark, FR) `wd:Q311` rating 7.5
- Oia (historic_town, GR) `wd:Q1655349` rating 7.5
- Château de Chenonceau (castle, FR) `wd:Q193215` rating 7.5
- Château de Chambord (castle, FR) `wd:Q205367` rating 7.5
- Casa Milà (landmark, ES) `wd:Q207870` rating 7.5
- Casa Batlló (landmark, ES) `wd:Q461371` rating 7.5
- Blue Lagoon (landmark, IS) `wd:Q886946` rating 7.5
- Annapurna Conservation Area (nature_reserve, NP) `wd:Q2982581` rating 7.5
- Amalfi Coast (cultural_landscape, IT) `wd:Q212214` rating 7.5
- Aletsch Glacier (landmark, CH) `wd:Q204658` rating 7.5
- Zócalo (landmark, MX) `wd:Q1348507` rating 7.0
- Wat Rong Khun (temple, TH) `wd:Q496543` rating 7.0
- Tre Cime di Lavaredo (mountain, IT) `wd:Q1257207` rating 7.0
- Transfăgărășan (landmark, RO) `wd:Q934803` rating 7.0
- Tanah Lot (sacred_site, ID) `wd:Q515253` rating 7.0
- Swayambhunath (sacred_site, NP) `wd:Q12946982` rating 7.0
- Seongsan Ilchulbong (mountain, KR) `wd:Q122225` rating 7.0
- Sanctuary of Fátima (sacred_site, PT) `wd:Q2627029` rating 7.0
- Rothenburg ob der Tauber (historic_town, DE) `wd:Q153494` rating 7.0
- Recoleta Cemetery (landmark, AR) `wd:Q831322` rating 7.0
- Potemkin Stairs (landmark, UA) `wd:Q1413595` rating 7.0
- Positano (city, IT) `wd:Q81345` rating 7.0
- Ollantaytambo (archaeological_site, PE) `wd:Q916382` rating 7.0
- Nærøyfjord (landmark, NO) `wd:Q212205` rating 7.0
- Nyhavn (landmark, DK) `wd:Q943946` rating 7.0
- Monteverde Cloud Forest Reserve (nature_reserve, CR) `wd:Q864538` rating 7.0
- Monte Carlo Casino (landmark, MC) `wd:Q1779905` rating 7.0
- Jaisalmer Fort (castle, IN) `wd:Q3634368` rating 7.0
- Imperial City of Hue (castle, VN) `wd:Q10769129` rating 7.0
- Gornergrat (mountain, CH) `wd:Q666796` rating 7.0
- Fisherman's Bastion (landmark, HU) `wd:Q493117` rating 7.0
- Deadvlei (landmark, NA) `wd:Q1180957` rating 7.0
- City of Arts and Sciences (landmark, ES) `wd:Q239935` rating 7.0
- Cape Point (landmark, ZA) `wd:Q378109` rating 7.0
- Yu Garden (garden, CN) `wd:Q1328025` rating 6.5
- Vernazza (historic_town, IT) `wd:Q270328` rating 6.5
- Valley of Geysers (landmark, RU) `wd:Q1235610` rating 6.5
- U Bein Bridge (bridge, MM) `wd:Q2157246` rating 6.5
- Titanic Belfast (museum, GB) `wd:Q924254` rating 6.5
- Tiger Leaping Gorge (landmark, CN) `wd:Q1460797` rating 6.5
- Tianmen Mountain (mountain, CN) `wd:Q3861073` rating 6.5
- Templo Mayor (landmark, MX) `wd:Q774021` rating 6.5
- Taormina (city, IT) `wd:Q199952` rating 6.5
- Sveti Stefan (historic_town, ME) `wd:Q844192` rating 6.5
- Suzdal (historic_town, RU) `wd:Q15757` rating 6.5
- Sultan Qaboos Grand Mosque (mosque, OM) `wd:Q1548443` rating 6.5

## И. All featured places without a named picture, rating 7.5 and above (2026-12-22)

Owner decision 2026-12-22: draw by rating, threshold 7.5. Source: the final catalog (Claude + GPT combined `ai_rating`), featured places with no `Art/places/<id>.png`, best first. The 7.0 to 7.5 band (about 550 places) is the optional second stage.

Total: 320.

| # | Place | Type | Country | Rating | Id |
|---:|---|---|---|---:|---|
| 1 | Milford Sound / Piopiotahi | landmark | NZ | 9.43 | `wd:Q187197` |
| 2 | Panama Canal | landmark | PA | 9.36 | `wd:Q7350` |
| 3 | Marina Bay Sands | landmark | SG | 9.26 | `wd:Q548679` |
| 4 | Perito Moreno Glacier | landmark | AR | 9.23 | `wd:Q367943` |
| 5 | Registan | landmark | UZ | 9.18 | `wd:Q1373583` |
| 6 | Antelope Canyon | landmark | US | 9.15 | `wd:Q308926` |
| 7 | Gardens by the Bay | garden | SG | 9.14 | `wd:Q630135` |
| 8 | Annapurna Conservation Area | nature_reserve | NP | 9.08 | `wd:Q2982581` |
| 9 | Cape of Good Hope | landmark | ZA | 9.08 | `wd:Q4092` |
| 10 | Bondi Beach | beach | AU | 9.06 | `wd:Q673418` |
| 11 | Jungfraujoch | landmark | CH | 8.95 | `wd:Q665676` |
| 12 | Blue Lagoon | landmark | IS | 8.93 | `wd:Q886946` |
| 13 | Geirangerfjord | landmark | NO | 8.91 | `wd:Q193989` |
| 14 | Oia | historic_town | GR | 8.88 | `wd:Q1655349` |
| 15 | Sossusvlei | landmark | NA | 8.88 | `wd:Q1932730` |
| 16 | Grand Central Terminal | landmark | US | 8.87 | `wd:Q11290` |
| 17 | Château de Chambord | castle | FR | 8.85 | `wd:Q205367` |
| 18 | Amalfi Coast | cultural_landscape | IT | 8.83 | `wd:Q212214` |
| 19 | Casa Batlló | landmark | ES | 8.77 | `wd:Q461371` |
| 20 | Wat Pho | temple | TH | 8.77 | `wd:Q1059910` |
| 21 | Château de Chenonceau | castle | FR | 8.75 | `wd:Q193215` |
| 22 | Monteverde Cloud Forest Reserve | nature_reserve | CR | 8.73 | `wd:Q864538` |
| 23 | Nyhavn | landmark | DK | 8.71 | `wd:Q943946` |
| 24 | Casa Milà | landmark | ES | 8.70 | `wd:Q207870` |
| 25 | Lake Tahoe | lake | US | 8.68 | `wd:Q169962` |
| 26 | Monte Carlo Casino | landmark | MC | 8.65 | `wd:Q1779905` |
| 27 | Père Lachaise Cemetery | landmark | FR | 8.62 | `wd:Q311` |
| 28 | Victoria Peak | mountain | CN | 8.61 | `wd:Q17541` |
| 29 | Aletsch Glacier | landmark | CH | 8.58 | `wd:Q204658` |
| 30 | Moremi Game Reserve | nature_reserve | BW | 8.56 | `wd:Q353112` |
| 31 | Deadvlei | landmark | NA | 8.53 | `wd:Q1180957` |
| 32 | Imperial City of Hue | castle | VN | 8.50 | `wd:Q10769129` |
| 33 | Swayambhunath | sacred_site | NP | 8.49 | `wd:Q12946982` |
| 34 | Fisherman's Bastion | landmark | HU | 8.48 | `wd:Q493117` |
| 35 | Landmannalaugar | nature_reserve | IS | 8.46 | `wd:Q950447` |
| 36 | Merlion Park | landmark | SG | 8.45 | `wd:Q6819812` |
| 37 | Seongsan Ilchulbong | mountain | KR | 8.45 | `wd:Q122225` |
| 38 | Ahu Tongariki | archaeological_site | CL | 8.44 | `wd:Q3448354` |
| 39 | Rothenburg ob der Tauber | historic_town | DE | 8.43 | `wd:Q153494` |
| 40 | Maracanã Stadium | landmark | BR | 8.40 | `wd:Q155174` |
| 41 | Zócalo | landmark | MX | 8.40 | `wd:Q1348507` |
| 42 | Cape Point | landmark | ZA | 8.39 | `wd:Q378109` |
| 43 | Citadelle Laferrière | castle | HT | 8.39 | `wd:Q206194` |
| 44 | Tanah Lot | sacred_site | ID | 8.39 | `wd:Q515253` |
| 45 | Sanctuary of Fátima | sacred_site | PT | 8.37 | `wd:Q2627029` |
| 46 | Copper Canyon | nature_reserve | MX | 8.35 | `wd:Q674485` |
| 47 | Wat Rong Khun | temple | TH | 8.35 | `wd:Q496543` |
| 48 | Mostar | city | BA | 8.33 | `wd:Q93347` |
| 49 | Danakil Depression | landmark | ET | 8.32 | `wd:Q14213070` |
| 50 | Interlaken | city | CH | 8.31 | `wd:Q68103` |
| 51 | Potemkin Stairs | landmark | UA | 8.31 | `wd:Q1413595` |
| 52 | Sultan Qaboos Grand Mosque | mosque | OM | 8.31 | `wd:Q1548443` |
| 53 | Langkawi | landmark | MY | 8.30 | `wd:Q273303` |
| 54 | Nærøyfjord | landmark | NO | 8.30 | `wd:Q212205` |
| 55 | Olduvai Gorge | archaeological_site | TZ | 8.30 | `wd:Q217043` |
| 56 | Transfăgărășan | landmark | RO | 8.30 | `wd:Q934803` |
| 57 | Tre Cime di Lavaredo | mountain | IT | 8.28 | `wd:Q1257207` |
| 58 | Jaisalmer Fort | castle | IN | 8.27 | `wd:Q3634368` |
| 59 | Positano | city | IT | 8.27 | `wd:Q81345` |
| 60 | City of Arts and Sciences | landmark | ES | 8.25 | `wd:Q239935` |
| 61 | Chuuk Lagoon | dive_site | FM | 8.23 | `wd:Q3593555` |
| 62 | Hill of Crosses | monument | LT | 8.22 | `wd:Q223726` |
| 63 | Alishan National Scenic Area | nature_park | TW | 8.21 | `wd:Q707585` |
| 64 | Ko Samui | landmark | TH | 8.21 | `wd:Q270375` |
| 65 | Gergeti Trinity Church | sacred_site | GE | 8.20 | `wd:Q1511206` |
| 66 | Richat Structure | landmark | MR | 8.20 | `wd:Q744591` |
| 67 | Lauterbrunnen | city | CH | 8.18 | `wd:Q64011` |
| 68 | Lighthouse Reef | dive_site | BZ | 8.17 | `wd:Q21601149` |
| 69 | Recoleta Cemetery | landmark | AR | 8.17 | `wd:Q831322` |
| 70 | Nara Park | garden | JP | 8.16 | `wd:Q1186358` |
| 71 | Sveti Stefan | historic_town | ME | 8.16 | `wd:Q844192` |
| 72 | Shah-i-Zinda | sacred_site | UZ | 8.15 | `wd:Q671935` |
| 73 | Khan el-Khalili | historic_town | EG | 8.14 | `wd:Q1061621` |
| 74 | Ollantaytambo | archaeological_site | PE | 8.14 | `wd:Q916382` |
| 75 | Atlantic Ocean Road | landmark | NO | 8.13 | `wd:Q756561` |
| 76 | Bled Castle | castle | SI | 8.13 | `wd:Q2049047` |
| 77 | Puente Nuevo | bridge | ES | 8.12 | `wd:Q2004707` |
| 78 | Pula Arena | archaeological_site | HR | 8.11 | `wd:Q474998` |
| 79 | San Sebastián | city | ES | 8.11 | `wd:Q10313` |
| 80 | Sentosa | landmark | SG | 8.11 | `wd:Q870844` |
| 81 | Caño Cristales | landmark | CO | 8.10 | `wd:Q2624957` |
| 82 | Hunza Valley | cultural_landscape | PK | 8.10 | `wd:Q1196145` |
| 83 | Kolmanskop | historic_town | NA | 8.10 | `wd:Q819123` |
| 84 | Punakha Dzong | castle | BT | 8.10 | `wd:Q4383728` |
| 85 | Rishikesh | city | IN | 8.10 | `wd:Q502141` |
| 86 | Cape Coast Castle | castle | GH | 8.09 | `wd:Q1254826` |
| 87 | Herculaneum | archaeological_site | IT | 8.09 | `wd:Q178813` |
| 88 | Rano Raraku | archaeological_site | CL | 8.09 | `wd:Q937167` |
| 89 | Gornergrat | mountain | CH | 8.07 | `wd:Q666796` |
| 90 | San Pedro de Atacama | landmark | CL | 8.07 | `wd:Q187893` |
| 91 | Stanley Park | landmark | CA | 8.07 | `wd:Q1126258` |
| 92 | Stratford-upon-Avon | historic_town | GB | 8.07 | `wd:Q189288` |
| 93 | Valley of Geysers | landmark | RU | 8.07 | `wd:Q1235610` |
| 94 | Kigali Genocide Memorial | monument | RW | 8.06 | `wd:Q6405906` |
| 95 | Museum of Old and New Art | museum | AU | 8.06 | `wd:Q2353030` |
| 96 | Bhaktapur | historic_town | NP | 8.05 | `wd:Q843138` |
| 97 | Mdina | historic_town | MT | 8.05 | `wd:Q207277` |
| 98 | Tianmen Mountain | mountain | CN | 8.05 | `wd:Q3861073` |
| 99 | Chefchaouen | city | MA | 8.03 | `wd:Q676778` |
| 100 | Parliament Hill | landmark | CA | 8.02 | `wd:Q1589289` |
| 101 | North Cape | landmark | NO | 8.01 | `wd:Q4069` |
| 102 | Ronda | historic_town | ES | 8.01 | `wd:Q13153` |
| 103 | Yu Garden | garden | CN | 8.00 | `wd:Q1328025` |
| 104 | Çatalhöyük | world_heritage | TR | 8.00 | `wd:Q192522` |
| 105 | High Line | landmark | US | 7.99 | `wd:Q843869` |
| 106 | Pha That Luang | sacred_site | LA | 7.99 | `wd:Q1059720` |
| 107 | Tiger Leaping Gorge | landmark | CN | 7.99 | `wd:Q1460797` |
| 108 | Titanic Belfast | museum | GB | 7.98 | `wd:Q924254` |
| 109 | Baa Atoll | nature_reserve | MV | 7.97 | `wd:Q949513` |
| 110 | Cocora Valley | cultural_landscape | CO | 7.97 | `wd:Q965776` |
| 111 | Freedom Trail | landmark | US | 7.97 | `wd:Q49131` |
| 112 | Miniatur Wunderland | museum | DE | 7.97 | `wd:Q685524` |
| 113 | Samburu National Reserve | nature_reserve | KE | 7.97 | `wd:Q1817380` |
| 114 | Sete Cidades | lake | PT | 7.97 | `wd:Q2003616` |
| 115 | Rovinj | historic_town | HR | 7.96 | `wd:Q5316` |
| 116 | Ballestas Islands | nature_reserve | PE | 7.95 | `wd:Q2749240` |
| 117 | Salt Cathedral of Zipaquirá | cathedral | CO | 7.95 | `wd:Q2565876` |
| 118 | Banteay Srei | temple | KH | 7.94 | `wd:Q790099` |
| 119 | Coron | landmark | PH | 7.94 | `wd:Q111414` |
| 120 | Phobjikha Valley | nature_reserve | BT | 7.94 | `wd:Q7186615` |
| 121 | Suzdal | historic_town | RU | 7.93 | `wd:Q15757` |
| 122 | Amalfi | city | IT | 7.92 | `wd:Q80563` |
| 123 | Akrotiri | archaeological_site | GR | 7.91 | `wd:Q421232` |
| 124 | Andasibe-Mantadia National Park | national_park | MG | 7.91 | `wd:Q2519690` |
| 125 | Intramuros | historic_town | PH | 7.91 | `wd:Q772211` |
| 126 | Souq Waqif | landmark | QA | 7.91 | `wd:Q4117959` |
| 127 | U Bein Bridge | bridge | MM | 7.91 | `wd:Q2157246` |
| 128 | Golden Mountains of Altai | world_heritage | RU | 7.90 | `wd:Q155495` |
| 129 | Taormina | city | IT | 7.90 | `wd:Q199952` |
| 130 | Wai-O-Tapu | landmark | NZ | 7.90 | `wd:Q1139689` |
| 131 | Erdene Zuu Monastery | temple | MN | 7.89 | `wd:Q1058965` |
| 132 | El Capitolio | landmark | CU | 7.87 | `wd:Q1352908` |
| 133 | Colonial Williamsburg | landmark | US | 7.86 | `wd:Q841700` |
| 134 | Guaita | castle | SM | 7.86 | `wd:Q2711604` |
| 135 | Roatán | city | HN | 7.86 | `wd:Q1419813` |
| 136 | Central Kalahari Game Reserve | nature_reserve | BW | 7.85 | `wd:Q194732` |
| 137 | Templo Mayor | landmark | MX | 7.85 | `wd:Q774021` |
| 138 | Bletchley Park | museum | GB | 7.84 | `wd:Q155921` |
| 139 | Grossglockner High Alpine Road | landmark | AT | 7.84 | `wd:Q694270` |
| 140 | El Tatio | landmark | CL | 7.83 | `wd:Q519756` |
| 141 | Lotte World | theme_park | KR | 7.83 | `wd:Q494668` |
| 142 | Quinta da Regaleira | landmark | PT | 7.83 | `wd:Q2630165` |
| 143 | Ritsa | lake | GE | 7.83 | `wd:Q946194` |
| 144 | Troy National Park | national_park | TR | 7.83 | `wd:Q1616641` |
| 145 | Dubai Miracle Garden | garden | AE | 7.82 | `wd:Q21036724` |
| 146 | Glendalough | sacred_site | IE | 7.82 | `wd:Q691153` |
| 147 | Casa Rosada | landmark | AR | 7.81 | `wd:Q478926` |
| 148 | Chilika Lake | lake | IN | 7.81 | `wd:Q2047322` |
| 149 | Dyrhólaey | nature_reserve | IS | 7.81 | `wd:Q968999` |
| 150 | Sharm el-Sheikh | city | EG | 7.81 | `wd:Q644` |
| 151 | Shkhara | mountain | GE | 7.81 | `wd:Q217457` |
| 152 | Bandhavgarh National Park | national_park | IN | 7.80 | `wd:Q806310` |
| 153 | Bukchon Hanok Village | historic_town | KR | 7.80 | `wd:Q490981` |
| 154 | Dohány Street Synagogue | sacred_site | HU | 7.80 | `wd:Q754397` |
| 155 | Murchison Falls | waterfall | UG | 7.80 | `wd:Q495475` |
| 156 | Sangha Trinational | nature_reserve | CF | 7.80 | `wd:Q2580451` |
| 157 | Spanish Riding School | landmark | AT | 7.80 | `wd:Q269273` |
| 158 | Tambopata National Reserve | nature_reserve | PE | 7.80 | `wd:Q530628` |
| 159 | Volcanoes and Forests of Mount Pelée and the Pitons of Northern Martinique | nature_reserve | FR | 7.80 | `wd:Q64842970` |
| 160 | Waterton-Glacier International Peace Park | national_park | CA | 7.80 | `wd:Q828212` |
| 161 | Darjeeling | city | IN | 7.79 | `wd:Q169997` |
| 162 | Ani | world_heritage | TR | 7.78 | `wd:Q546010` |
| 163 | Hallstätter See | lake | AT | 7.78 | `wd:Q666705` |
| 164 | Keoladeo National Park | national_park | IN | 7.78 | `wd:Q235878` |
| 165 | Nineveh | archaeological_site | IQ | 7.78 | `wd:Q5680` |
| 166 | Promenade des Anglais | landmark | FR | 7.78 | `wd:Q1849491` |
| 167 | Baikonur Cosmodrome | landmark | KZ | 7.77 | `wd:Q177477` |
| 168 | California Academy of Sciences | zoo | US | 7.77 | `wd:Q965731` |
| 169 | Hvannadalshnúkur | mountain | IS | 7.77 | `wd:Q140084` |
| 170 | Haridwar | city | IN | 7.76 | `wd:Q273030` |
| 171 | Kjeragbolten | landmark | NO | 7.76 | `wd:Q6419456` |
| 172 | Luberon Regional Nature Park | nature_park | FR | 7.76 | `wd:Q2138343` |
| 173 | Temple of Kom Ombo | temple | EG | 7.76 | `wd:Q1243401` |
| 174 | Athabasca Falls | waterfall | CA | 7.75 | `wd:Q739181` |
| 175 | Helmcken Falls | waterfall | CA | 7.75 | `wd:Q747408` |
| 176 | Musala | mountain | BG | 7.75 | `wd:Q209341` |
| 177 | Rigi | mountain | CH | 7.75 | `wd:Q15291` |
| 178 | Vernazza | historic_town | IT | 7.75 | `wd:Q270328` |
| 179 | Matobo National Park | national_park | ZW | 7.74 | `wd:Q1778838` |
| 180 | Monte Titano | mountain | SM | 7.74 | `wd:Q158526` |
| 181 | Albertina | museum | AT | 7.73 | `wd:Q371908` |
| 182 | Annecy | city | FR | 7.73 | `wd:Q50189` |
| 183 | Gondwana Rainforests of Australia | nature_reserve | AU | 7.73 | `wd:Q643063` |
| 184 | Kalahari Gemsbok National Park | nature_park | ZA | 7.73 | `wd:Q1721915` |
| 185 | Kanha National Park | national_park | IN | 7.73 | `wd:Q1480481` |
| 186 | Manarola | historic_town | IT | 7.73 | `wd:Q917970` |
| 187 | Tsitsikamma National Park | national_park | ZA | 7.73 | `wd:Q428102` |
| 188 | Adirondack Park | state_park | US | 7.72 | `wd:Q357550` |
| 189 | Burgess Shale | nature_reserve | CA | 7.72 | `wd:Q852085` |
| 190 | Calakmul Biosphere Reserve | nature_reserve | MX | 7.72 | `wd:Q3457136` |
| 191 | Hong Kong Disneyland | theme_park | CN | 7.72 | `wd:Q605959` |
| 192 | Olkhon Island | landmark | RU | 7.72 | `wd:Q756774` |
| 193 | Pitch Lake | landmark | TT | 7.72 | `wd:Q717351` |
| 194 | Ramanathaswamy Temple | sacred_site | IN | 7.72 | `wd:Q14565670` |
| 195 | Salar de Atacama | landmark | CL | 7.72 | `wd:Q1142015` |
| 196 | San Blas Islands | beach | PA | 7.72 | `wd:Q1670879` |
| 197 | Voroneț Monastery | sacred_site | RO | 7.72 | `wd:Q384463` |
| 198 | Great Mosque of Touba | mosque | SN | 7.71 | `wd:Q3114987` |
| 199 | Méribel | ski_resort | FR | 7.71 | `wd:Q914361` |
| 200 | Skara Brae | archaeological_site | GB | 7.71 | `wd:Q816437` |
| 201 | Gangkhar Puensum | mountain | BT | 7.70 | `wd:Q219986` |
| 202 | Great Otway National Park | national_park | AU | 7.70 | `wd:Q68472` |
| 203 | Hraunfossar | waterfall | IS | 7.70 | `wd:Q427971` |
| 204 | Madidi National Park and Integrated Management Natural Area | national_park | BO | 7.70 | `wd:Q647206` |
| 205 | Naoshima | landmark | JP | 7.70 | `wd:Q1350060` |
| 206 | Tombs of the Kings | archaeological_site | CY | 7.70 | `wd:Q1796353` |
| 207 | Huascarán | mountain | PE | 7.69 | `wd:Q200935` |
| 208 | Ilha Grande State Park | state_park | BR | 7.69 | `wd:Q10345027` |
| 209 | Kronotsky Nature Reserve | nature_reserve | RU | 7.69 | `wd:Q1789960` |
| 210 | Ismoil Somoni Peak | mountain | TJ | 7.68 | `wd:Q41413` |
| 211 | National park Šar Planina | national_park | MK | 7.68 | `wd:Q109450874` |
| 212 | Sans-Souci Palace | castle | HT | 7.68 | `wd:Q930795` |
| 213 | St Michael's Mount | castle | GB | 7.68 | `wd:Q1431121` |
| 214 | Ark of Bukhara | castle | UZ | 7.67 | `wd:Q4069358` |
| 215 | Blarney Castle | castle | IE | 7.67 | `wd:Q881739` |
| 216 | Caminito del Rey | landmark | ES | 7.67 | `wd:Q857763` |
| 217 | Château d'Amboise | castle | FR | 7.67 | `wd:Q389908` |
| 218 | Colmar | city | FR | 7.67 | `wd:Q130994` |
| 219 | Dingle Peninsula | landmark | IE | 7.67 | `wd:Q1127558` |
| 220 | El Peñón de Guatapé | landmark | CO | 7.67 | `wd:Q2244727` |
| 221 | Gravensteen | castle | BE | 7.67 | `wd:Q1543972` |
| 222 | Kibale National Park | national_park | UG | 7.67 | `wd:Q1740785` |
| 223 | Southwest National Park | national_park | AU | 7.67 | `wd:Q967541` |
| 224 | Dallol | landmark | ET | 7.66 | `wd:Q590742` |
| 225 | Gardaland | theme_park | IT | 7.66 | `wd:Q1144922` |
| 226 | Siwa Oasis | landmark | EG | 7.66 | `wd:Q2008735` |
| 227 | Wadi Shab | landmark | OM | 7.66 | `wd:Q3409476` |
| 228 | Aquarium of Genoa | zoo | IT | 7.65 | `wd:Q623163` |
| 229 | Grindelwald | ski_resort | CH | 7.65 | `wd:Q64004` |
| 230 | Haedong Yonggungsa | temple | KR | 7.65 | `wd:Q2494268` |
| 231 | Lake Turkana National Parks | national_park | KE | 7.65 | `wd:Q1647948` |
| 232 | Los Alerces National Park | national_park | AR | 7.65 | `wd:Q828291` |
| 233 | Salina Turda | industrial_heritage | RO | 7.65 | `wd:Q1855800` |
| 234 | Sydney Harbour National Park | national_park | AU | 7.65 | `wd:Q746452` |
| 235 | Waza National Park | national_park | CM | 7.65 | `wd:Q1751924` |
| 236 | Cape Floristic Region | nature_reserve | ZA | 7.64 | `wd:Q1974274` |
| 237 | Great Pyramid of Cholula | landmark | MX | 7.64 | `wd:Q1417475` |
| 238 | Maya Biosphere Reserve | nature_reserve | GT | 7.64 | `wd:Q1573483` |
| 239 | Carretera Austral | landmark | CL | 7.63 | `wd:Q595165` |
| 240 | Garden Route National Park | national_park | ZA | 7.63 | `wd:Q1381341` |
| 241 | St Andrews | city | GB | 7.63 | `wd:Q207736` |
| 242 | Ferrari World Abu Dhabi | theme_park | AE | 7.62 | `wd:Q673656` |
| 243 | Fjaðrárgljúfur | landmark | IS | 7.62 | `wd:Q956845` |
| 244 | Lake Kariba | lake | ZM | 7.62 | `wd:Q1047206` |
| 245 | Wells Gray Provincial Park | nature_park | CA | 7.62 | `wd:Q540106` |
| 246 | Chinatown | historic_town | SG | 7.61 | `wd:Q1318670` |
| 247 | Lahemaa National Park | national_park | EE | 7.61 | `wd:Q1132561` |
| 248 | Lake Nasser | lake | EG | 7.61 | `wd:Q182796` |
| 249 | Mont-Tremblant | ski_resort | CA | 7.61 | `wd:Q142082` |
| 250 | Saona Island | beach | DO | 7.61 | `wd:Q1339113` |
| 251 | Alpe d'Huez | ski_resort | FR | 7.60 | `wd:Q214364` |
| 252 | Bibliotheca Alexandrina | landmark | EG | 7.60 | `wd:Q501851` |
| 253 | Cabo da Roca | landmark | PT | 7.60 | `wd:Q169175` |
| 254 | Chūbu-Sangaku National Park | national_park | JP | 7.60 | `wd:Q764357` |
| 255 | Garibaldi Provincial Park | nature_park | CA | 7.60 | `wd:Q1143621` |
| 256 | Garmisch-Partenkirchen | ski_resort | DE | 7.60 | `wd:Q127043` |
| 257 | Kokoda Track | landmark | PG | 7.60 | `wd:Q1424748` |
| 258 | Mamanuca Islands | landmark | FJ | 7.60 | `wd:Q1754342` |
| 259 | Mont Ventoux | nature_park | FR | 7.60 | `wd:Q22771884` |
| 260 | Negril | city | JM | 7.60 | `wd:Q974239` |
| 261 | Nikkō National Park | national_park | JP | 7.60 | `wd:Q580873` |
| 262 | Pelourinho | landmark | BR | 7.60 | `wd:Q1928594` |
| 263 | Siam Park | theme_park | ES | 7.60 | `wd:Q1843206` |
| 264 | Spitzkoppe | mountain | NA | 7.60 | `wd:Q2124779` |
| 265 | Sulaiman-Too | mountain | KG | 7.60 | `wd:Q750190` |
| 266 | Victoria Falls National Park | national_park | ZW | 7.60 | `wd:Q1640800` |
| 267 | Yungas Road | landmark | BO | 7.60 | `wd:Q385206` |
| 268 | Dja Faunal Reserve | nature_reserve | CM | 7.59 | `wd:Q843147` |
| 269 | Kourion | archaeological_site | CY | 7.59 | `wd:Q1785592` |
| 270 | Bob Marley Museum | museum | JM | 7.58 | `wd:Q650517` |
| 271 | Ischgl | ski_resort | AT | 7.58 | `wd:Q664330` |
| 272 | Mount Apo | mountain | PH | 7.58 | `wd:Q455963` |
| 273 | Mount Cameroon National Park | national_park | CM | 7.58 | `wd:Q56489196` |
| 274 | Ras Dashen | mountain | ET | 7.58 | `wd:Q275435` |
| 275 | Skansen | zoo | SE | 7.58 | `wd:Q725108` |
| 276 | Al-Hamidiyah Souq | landmark | SY | 7.57 | `wd:Q1338588` |
| 277 | Chaîne des Puys - Limagne fault tectonic arena | nature_reserve | FR | 7.57 | `wd:Q64832437` |
| 278 | Corsica Regional Natural Park | nature_park | FR | 7.57 | `wd:Q2385782` |
| 279 | Fortified city of Bergamo | historic_town | IT | 7.57 | `wd:Q3867341` |
| 280 | Gerlachovský štít | mountain | SK | 7.57 | `wd:Q81213` |
| 281 | Kamianets-Podilskyi | city | UA | 7.57 | `wd:Q193965` |
| 282 | Białowieża Forest | nature_reserve | BY | 7.56 | `wd:Q192666` |
| 283 | Butrint National Park | national_park | AL | 7.56 | `wd:Q975250` |
| 284 | Gir National Park | national_park | IN | 7.56 | `wd:Q337028` |
| 285 | Hardangervidda National Park | national_park | NO | 7.56 | `wd:Q1140044` |
| 286 | Lake Inari | lake | FI | 7.56 | `wd:Q203137` |
| 287 | Loch Lomond and The Trossachs National Park | national_park | GB | 7.56 | `wd:Q116661` |
| 288 | Niokolo-Koba National Park | national_park | SN | 7.56 | `wd:Q679891` |
| 289 | Pinacoteca Vaticana | museum | VA | 7.56 | `wd:Q774940` |
| 290 | Bodrum Castle | castle | TR | 7.55 | `wd:Q1113602` |
| 291 | Burren National Park | national_park | IE | 7.55 | `wd:Q3895694` |
| 292 | Manas National Park | national_park | IN | 7.55 | `wd:Q506511` |
| 293 | Marlborough Sounds | landmark | NZ | 7.55 | `wd:Q25455` |
| 294 | Nimrud | archaeological_site | IQ | 7.55 | `wd:Q237614` |
| 295 | Santa Monica State Beach | state_park | US | 7.55 | `wd:Q7419811` |
| 296 | Bonaire National Marine Park | national_park | NL | 7.54 | `wd:Q2642108` |
| 297 | Lamington National Park | national_park | AU | 7.54 | `wd:Q751274` |
| 298 | Megève | ski_resort | FR | 7.54 | `wd:Q259283` |
| 299 | Saint-Malo | city | FR | 7.54 | `wd:Q163108` |
| 300 | Space Center Houston | museum | US | 7.54 | `wd:Q2749172` |
| 301 | Temppeliaukio Church | sacred_site | FI | 7.54 | `wd:Q1132809` |
| 302 | Byron Bay | city | AU | 7.52 | `wd:Q1018597` |
| 303 | Chania | city | GR | 7.52 | `wd:Q182299` |
| 304 | Grouse Mountain | ski_resort | CA | 7.52 | `wd:Q841926` |
| 305 | Ikara-Flinders Ranges National Park | national_park | AU | 7.52 | `wd:Q426073` |
| 306 | Mole National Park | national_park | GH | 7.52 | `wd:Q1585600` |
| 307 | Ojos del Salado | mountain | AR | 7.52 | `wd:Q233836` |
| 308 | Casapueblo | landmark | UY | 7.51 | `wd:Q377792` |
| 309 | Lake Manyara National Park | national_park | TZ | 7.51 | `wd:Q607533` |
| 310 | Lake Peipus | lake | EE | 7.51 | `wd:Q19253` |
| 311 | Laponia | national_park | SE | 7.51 | `wd:Q1137314` |
| 312 | Longwood House | museum | SH | 7.51 | `wd:Q578060` |
| 313 | Seven Rila Lakes | lake | BG | 7.51 | `wd:Q1661327` |
| 314 | Gamcheon Culture Village | historic_town | KR | 7.50 | `wd:Q18641306` |
| 315 | Islands and Protected Areas of the Gulf of California | nature_reserve | MX | 7.50 | `wd:Q2383410` |
| 316 | Kegon Falls | waterfall | JP | 7.50 | `wd:Q37580` |
| 317 | Khangchendzonga National Park | national_park | IN | 7.50 | `wd:Q2605019` |
| 318 | Parc Naturel Régional des Volcans d'Auvergne | nature_park | FR | 7.50 | `wd:Q2138367` |
| 319 | Saas-Fee | ski_resort | CH | 7.50 | `wd:Q69693` |
| 320 | Salonga National Park | national_park | CD | 7.50 | `wd:Q328488` |
