# Прототип рейтинга (этап 1): отчёт для ревью владельца

Не используется приложением. Отбор мест идёт по ai_featured (docs/architecture.md, Featured places); отчёт и Scripts/rating/ только исторические.

Статус: **офлайн-прототип, ничего не применено**. `catalog.json`, `details.json`, `geo.json`, приложение и существующие скрипты не изменены. Спецификация: `docs/catalog-algorithms-final.md` (разделы 3-5, 7, ревизия 2). Все числа ниже посчитаны скриптами `Scripts/rating/` по снимку входов.

## Снимок входов

| Параметр | Значение |
| --- | --- |
| catalog.json sha256 | `cc80b163f5eee287918a61a9a61f28f1e33e8d46a0a0acf3b3ceccc3397ea7d6` |
| details.json sha256 | `e25fef5d30d9b26b4c82e157b7d91c7df5d813ac79cb289cf56b73c4651a9e0a` |
| мест в снимке | 19933 |
| дата входных сигналов (Wikidata) | 2026-12-15 |
| версия конфига / референса | stage1-wikidata-v2-tuned / v1 (заморожен на том же снимке) |
| источники | только Wikidata (CC0, SPARQL) плюс поля catalog/details; просмотры Википедии не используются |
| сигналы собраны полностью | да |
| overrides.json применён | нет (файла нет) |

## 1. Покрытие данных

Покрытие по сигналам (из 19933 мест):

| Сигнал | Мест | Доля |
| --- | --- | --- |
| Seven Summits / восьмитысячники | 23 | 0.1% |
| sitelinks получены | 19933 | 100.0% |
| высота (details) | 6112 | 30.7% |
| высота над уровнем моря P2044 | 235 | 1.2% |
| высота объекта P2048 | 320 | 1.6% |
| высшая точка страны P610 | 82 | 0.4% |
| глубина P4511 | 450 | 2.3% |
| год основания (details) | 11160 | 56.0% |
| год основания P571 (Wikidata) | 148 | 0.7% |
| длина P2043 | 101 | 0.5% |
| заметность P2660 | 186 | 0.9% |
| население P1082 | 3606 | 18.1% |
| официальный сайт (details) | 11062 | 55.5% |
| охранный статус P1435 | 3885 | 19.5% |
| пассажиры P3872 | 248 | 1.2% |
| площадь (details) | 10324 | 51.8% |
| площадь P2046 (Wikidata) | 27 | 0.1% |
| посетители (details.annualVisitors) | 765 | 3.8% |
| посетители P1174 (Wikidata) | 765 | 3.8% |
| статья в Wikivoyage (en) | 4556 | 22.9% |
| статья в Wikivoyage (любой язык) | 5952 | 29.9% |
| статья в Википедии (>=1) | 19457 | 97.6% |

Сверка: число статей Википедии из Wikidata совпадает с `pop` каталога у 4945 из 19933 мест (расхождения: каталог собран раньше, слияния и удаления sitelinks, исключена abstract.wikipedia).

**Аэропорты: пассажиры P3872 есть у 243 из 243 (100.0%).** Порог покрытия для `skey` по спецификации 70%: выполнен.


Покрытие по типам (доля мест, где сигнал присутствует; `sl`: R; `wv`: Wikivoyage известен; остальные: сигналы S и T). Сигнал, неприменимый к типу, не показан; «status/summit/highpoint» это флаги, не измерения.

| Тип (family) | Мест | Средняя достоверность | Запасное значение | Покрытие сигналов |
| --- | --- | --- | --- | --- |
| regional_park | 5988 | 0.66 | 0 | age 64%, area 39%, sl 96%, visitors 0%, wv 5% |
| city | 3772 | 0.83 | 11 | population 90%, sl 100%, wv 79% |
| national_park | 3307 | 0.73 | 0 | area 81%, sl 98%, visitors 3%, wv 36% |
| protected_other | 1498 | 0.63 | 0 | area 60%, sl 99%, visitors 8%, wv 15% |
| historic | 942 | 0.66 | 0 | age 36%, sl 96%, visitors 8%, wv 26% |
| museum | 728 | 0.70 | 0 | age 98%, sl 100%, visitors 41%, wv 3% |
| attraction | 633 | 0.62 | 2 | age 65%, height 43%, sl 100%, visitors 5%, wv 8% |
| lake | 538 | 0.82 | 0 | area 97%, depth 84%, sl 100%, wv 28% |
| other:beach | 288 | 0.60 | 0 | length 24%, sl 100%, visitors 0%, wv 23% |
| other:ski_resort | 244 | 0.68 | 0 | sl 100%, visitors 0%, wv 49% |
| airport | 243 | 0.88 | 0 | passengers 100%, sl 100% |
| mountain | 238 | 0.83 | 0 | elevation 99%, prominence 78%, sl 100%, wv 33% |
| capital | 203 | 0.90 | 0 | population 99%, sl 100%, wv 100% |
| other:historic_town | 177 | 0.52 | 28 | sl 84%, visitors 2%, wv 13% |
| other:cave | 169 | 0.58 | 0 | length 18%, sl 100%, visitors 2%, wv 8% |
| other:theme_park | 154 | 0.67 | 0 | age 64%, area 23%, sl 100%, visitors 40%, wv 23% |
| world_heritage | 154 | 0.63 | 0 | age 26%, sl 88%, visitors 1%, wv 14% |
| other:sacred_site | 146 | 0.67 | 0 | age 55%, sl 100%, visitors 3%, wv 12% |
| other:zoo | 141 | 0.69 | 0 | age 94%, area 43%, sl 100%, visitors 26%, wv 7% |
| other:dive_site | 100 | 0.59 | 0 | sl 100%, visitors 0%, wv 3% |
| other:garden | 92 | 0.67 | 0 | age 87%, area 52%, sl 100%, visitors 7%, wv 4% |
| other:cultural_landscape | 77 | 0.60 | 4 | sl 95%, visitors 1%, wv 26% |
| other:lighthouse | 57 | 0.71 | 0 | age 91%, height 82%, sl 100%, visitors 4%, wv 2% |
| other:industrial_heritage | 44 | 0.60 | 2 | sl 95%, visitors 0%, wv 23% |

## 2. Старый порядок (`pop`) и новый (`rating`)

Старый порядок: `pop` по убыванию, затем имя и id. Новый: `rating` по убыванию, затем `pop`, затем id (спецификация 3.4). Списки стран (GB, UA, US) упорядочены по `crating` для этой страны (Home scope). Airports: `skey` (пассажиры), затем `rating`. В списки входят все места (featured и нет). Колонка «Было» это место в этом же списке по `pop`.

### Global (все места) (мест в списке: 19933)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Lake Baikal | RU | lake | 187 | 9.7 | 9.5 | 0.95 | 162 |
| 2 | Lake Tanganyika | BI,CD | lake | 151 | 9.7 | 7.7 | 0.95 | 318 |
| 3 | Mount Everest | CN,NP | mountain | 238 | 9.5 | 10.0 | 0.95 | 63 |
| 4 | Titicaca | BO,PE | lake | 133 | 9.5 | 8.3 | 0.95 | 450 |
| 5 | Issyk-Kul | KG | lake | 88 | 9.5 | 7.9 | 0.95 | 1063 |
| 6 | Mount Kilimanjaro | TZ | mountain | 188 | 9.3 | 8.0 | 0.95 | 158 |
| 7 | Aconcagua | AR | mountain | 113 | 9.3 | 9.8 | 0.95 | 615 |
| 8 | Lake Ontario | CA,US | lake | 109 | 9.3 | 9.2 | 0.95 | 664 |
| 9 | Kanchenjunga | IN,NP | mountain | 104 | 9.3 | 9.3 | 0.95 | 734 |
| 10 | London Heathrow Airport | GB | airport | 98 | 9.3 | 8.4 | 0.93 | 845 |
| 11 | Dubai International Airport | AE | airport | 78 | 9.3 | 7.8 | 0.93 | 1344 |
| 12 | Hartsfield–Jackson Atlanta International Airport | US | airport | 71 | 9.3 | 9.4 | 0.93 | 1588 |
| 13 | Mont Blanc | FR,IT | mountain | 128 | 9.2 | 9.8 | 0.95 | 489 |
| 14 | Byblos | LB | archaeological_site | 85 | 9.2 | 8.0 | 0.82 | 1149 |
| 15 | Assur | IQ | archaeological_site | 81 | 9.2 | 8.6 | 0.82 | 1257 |
| 16 | Tokyo International Airport | JP | airport | 73 | 9.2 | 8.6 | 0.93 | 1538 |
| 17 | Yellowstone National Park | US | national_park | 117 | 9.1 | 10.0 | 0.93 | 590 |
| 18 | Yosemite National Park | US | national_park | 87 | 9.1 | 10.0 | 0.97 | 1112 |
| 19 | Lake Toba | ID | lake | 78 | 9.1 | 7.7 | 0.95 | 1356 |
| 20 | O'Hare International Airport | US | airport | 67 | 9.1 | 9.1 | 0.93 | 1778 |
| 21 | Shanghai Pudong International Airport | CN | airport | 66 | 9.1 | 9.3 | 0.93 | 1831 |
| 22 | Istanbul Airport | TR | airport | 63 | 9.1 | 8.1 | 0.93 | 1951 |
| 23 | Dallas/Fort Worth International Airport | US | airport | 55 | 9.1 | 9.1 | 0.93 | 2419 |
| 24 | Amsterdam Schiphol Airport | NL | airport | 94 | 9.0 | 7.0 | 0.93 | 918 |
| 25 | Banff National Park | CA | national_park | 71 | 9.0 | 10.0 | 0.93 | 1576 |
| 26 | Los Angeles International Airport | US | airport | 68 | 9.0 | 8.9 | 0.93 | 1724 |
| 27 | Indira Gandhi International Airport | IN | airport | 66 | 9.0 | 8.0 | 0.93 | 1805 |
| 28 | Khövsgöl Lake | MN | lake | 63 | 9.0 | 8.2 | 0.95 | 1954 |
| 29 | Olympic National Park | US | national_park | 57 | 9.0 | 10.0 | 0.97 | 2326 |
| 30 | Denver International Airport | US | airport | 53 | 9.0 | 8.9 | 0.93 | 2583 |

Общих мест в старом и новом топ-30: 0 из 30. Вышли из старого топ-30 (было): Paris (1); London (2); Vatican City (3); Rome (4); Moscow (5); Berlin (6); Singapore (7); New York City (8); Monaco (9); Beijing (10); Madrid (11); Tokyo (12); Hong Kong (13); Rio de Janeiro (14); Jerusalem (15).

### GB (Home, по crating) (мест в списке: 307)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Cairngorms National Park | GB | national_park | 32 | 8.2 | 9.4 | 0.82 | 130 |
| 2 | Loch Lomond and The Trossachs National Park | GB | national_park | 28 | 8.0 | 9.1 | 0.82 | 149 |
| 3 | Stonehenge | GB | monument | 136 | 8.4 | 8.9 | 0.80 | 9 |
| 4 | British Museum | GB | museum | 110 | 8.4 | 8.9 | 0.76 | 12 |
| 5 | Antonine Wall | GB | archaeological_site | 52 | 8.3 | 8.8 | 0.60 | 52 |
| 6 | Bannau Brycheiniog National Park | GB | national_park | 26 | 7.9 | 8.8 | 0.82 | 161 |
| 7 | Tower of London | GB | castle | 88 | 8.2 | 8.6 | 0.77 | 17 |
| 8 | Northumberland National Park | GB | national_park | 25 | 7.8 | 8.6 | 0.82 | 167 |
| 9 | Canterbury Cathedral, St Augustine's Abbey, and St Martin's Church | GB | temple | 0 | 8.2 | 8.6 | 0.49 | 303 |
| 10 | Studley Royal Park including the Ruins of Fountains Abbey | GB | temple | 0 | 8.2 | 8.6 | 0.49 | 307 |
| 11 | London Heathrow Airport | GB | airport | 98 | 9.3 | 8.4 | 0.93 | 13 |
| 12 | Ben Nevis | GB | mountain | 78 | 7.3 | 8.3 | 0.95 | 21 |
| 13 | National Portrait Gallery | GB | museum | 48 | 7.5 | 8.3 | 0.73 | 63 |
| 14 | Ashmolean Museum | GB | museum | 46 | 7.5 | 8.3 | 0.66 | 67 |
| 15 | Castles and Town Walls of King Edward in Gwynedd | GB | castle | 41 | 8.1 | 8.3 | 0.60 | 84 |
| 16 | Loch Ness | GB | lake | 80 | 7.9 | 8.1 | 0.95 | 20 |
| 17 | Giant's Causeway | GB | nature_reserve | 75 | 7.4 | 8.1 | 0.66 | 26 |
| 18 | The Shard | GB | skyscraper | 61 | 7.0 | 8.1 | 0.60 | 33 |
| 19 | Heart of Neolithic Orkney | GB | archaeological_site | 33 | 8.0 | 8.1 | 0.60 | 118 |
| 20 | Birmingham | GB | city | 164 | 7.2 | 8.0 | 0.87 | 5 |
| 21 | National Gallery | GB | museum | 71 | 7.4 | 8.0 | 0.76 | 30 |
| 22 | Victoria and Albert Museum | GB | museum | 61 | 7.4 | 8.0 | 0.76 | 34 |
| 23 | Natural History Museum | GB | museum | 56 | 7.4 | 8.0 | 0.76 | 42 |
| 24 | New Forest | GB | national_park | 33 | 7.7 | 8.0 | 0.71 | 123 |
| 25 | Pembrokeshire Coast National Park | GB | national_park | 25 | 7.7 | 8.0 | 0.82 | 169 |
| 26 | Eryri National Park | GB | national_park | 18 | 7.7 | 8.0 | 0.82 | 210 |
| 27 | Big Ben | GB | tower | 88 | 6.9 | 7.9 | 0.71 | 16 |
| 28 | Silbury Hill | GB | monument | 28 | 6.9 | 7.9 | 0.60 | 153 |
| 29 | New Lanark | GB | industrial_heritage | 42 | 8.0 | 7.8 | 0.77 | 81 |
| 30 | Stonehenge, Avebury and Associated Sites | GB | archaeological_site | 17 | 7.6 | 7.8 | 0.60 | 217 |

Общих мест в старом и новом топ-30: 10 из 30. Вышли из старого топ-30 (было): London (1); Gibraltar (2); Edinburgh (3); Belfast (4); Cardiff (6); Oxford (7); Cambridge (8); York (10); Bath (11); Buckingham Palace (14); Westminster Abbey (15); Tower Bridge (18); Windsor Castle (19); London Bridge (22); London Eye (23).

### UA (Home, по crating) (мест в списке: 169)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Podilski Tovtry National Park | UA | national_park | 26 | 6.8 | 9.2 | 0.71 | 77 |
| 2 | Carpathian National Nature Park | UA | national_park | 28 | 6.4 | 8.9 | 0.71 | 72 |
| 3 | Azov-Syvash National Nature Park | UA | national_park | 24 | 6.3 | 8.7 | 0.71 | 79 |
| 4 | Shatsk National Natural Park | UA | national_park | 20 | 6.3 | 8.7 | 0.60 | 95 |
| 5 | Wooden Tserkvas of the Carpathian Region in Poland and Ukraine | PL,UA | cathedral | 46 | 8.7 | 8.6 | 0.71 | 45 |
| 6 | Uzhanskyi National Nature Park | UA | national_park | 26 | 6.1 | 8.4 | 0.82 | 78 |
| 7 | Oleshky Sands National Nature Park | UA | national_park | 11 | 6.1 | 8.4 | 0.60 | 150 |
| 8 | Kharkiv | UA | city | 172 | 7.4 | 8.3 | 0.90 | 4 |
| 9 | Chernobyl | UA | archaeological_site | 106 | 8.5 | 8.2 | 0.60 | 12 |
| 10 | Azov National Nature Park | UA | national_park | 12 | 6.0 | 8.2 | 0.71 | 129 |
| 11 | Upper Pobuzhia National Nature Park | UA | national_park | 10 | 6.0 | 8.2 | 0.60 | 159 |
| 12 | National Nature Park Holy Mountains | UA | national_park | 18 | 5.9 | 8.1 | 0.71 | 102 |
| 13 | Odesa | UA | city | 177 | 7.2 | 8.0 | 0.90 | 3 |
| 14 | Dnipro | UA | city | 146 | 7.2 | 8.0 | 0.90 | 6 |
| 15 | Lviv | UA | city | 178 | 7.2 | 7.9 | 0.90 | 2 |
| 16 | Donetsk | UA | city | 149 | 7.2 | 7.9 | 0.90 | 5 |
| 17 | Danube Delta | RO,UA | nature_reserve | 68 | 7.9 | 7.9 | 0.80 | 35 |
| 18 | National Nature Park Prypiat-Stokhid | UA | national_park | 14 | 5.8 | 7.9 | 0.71 | 124 |
| 19 | Kyiv: Saint-Sophia Cathedral and Related Monastic Buildings, Kyiv-Pechersk Lavra | UA | temple | 0 | 8.2 | 7.9 | 0.49 | 169 |
| 20 | Tuzly Lagoons National Nature Park | UA | national_park | 16 | 5.7 | 7.7 | 0.71 | 110 |
| 21 | Zaporizhzhia | UA | city | 125 | 7.1 | 7.6 | 0.90 | 9 |
| 22 | Lower Dnieper National Nature Park | UA | national_park | 6 | 5.7 | 7.6 | 0.60 | 162 |
| 23 | Kuialnyk National Nature Park | UA | national_park | 5 | 5.7 | 7.6 | 0.60 | 165 |
| 24 | Kreminna Woods National Nature Park | UA | national_park | 5 | 5.7 | 7.6 | 0.60 | 164 |
| 25 | Simferopol | UA | city | 125 | 6.9 | 7.3 | 0.93 | 8 |
| 26 | Mykolaiv | UA | city | 100 | 6.9 | 7.3 | 0.90 | 18 |
| 27 | Hoverla | UA | mountain | 59 | 6.6 | 7.3 | 0.84 | 40 |
| 28 | Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | AL,AT | nature_reserve | 57 | 7.4 | 7.3 | 0.80 | 41 |
| 29 | Arabat Spit | UA | beach | 41 | 7.0 | 7.3 | 0.81 | 50 |
| 30 | Odesa Fine Arts Museum | UA | museum | 24 | 5.8 | 7.2 | 0.66 | 84 |

Общих мест в старом и новом топ-30: 9 из 30. Вышли из старого топ-30 (было): Kyiv (1); Luhansk (7); Kherson (10); Chernihiv (11); Chernivtsi (13); Poltava (14); Zhytomyr (15); Vinnytsia (16); Uzhhorod (17); Ternopil (19); Cherkasy (20); Ivano-Frankivsk (21); Lutsk (22); Kropyvnytskyi (23); Rivne (24).

### US (Home, по crating) (мест в списке: 4714)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Yellowstone National Park | US | national_park | 117 | 9.1 | 10.0 | 0.93 | 71 |
| 2 | Denali | US | mountain | 100 | 8.9 | 10.0 | 0.86 | 79 |
| 3 | Yosemite National Park | US | national_park | 87 | 9.1 | 10.0 | 0.97 | 88 |
| 4 | Grand Canyon National Park | US | national_park | 63 | 8.9 | 10.0 | 0.93 | 110 |
| 5 | Olympic National Park | US | national_park | 57 | 9.0 | 10.0 | 0.97 | 123 |
| 6 | Great Smoky Mountains National Park | US | national_park | 51 | 8.9 | 10.0 | 0.97 | 143 |
| 7 | Glacier National Park | US | national_park | 58 | 8.8 | 9.9 | 0.95 | 119 |
| 8 | Death Valley National Park | US | national_park | 56 | 8.6 | 9.7 | 0.95 | 125 |
| 9 | Grand Teton National Park | US | national_park | 54 | 8.5 | 9.5 | 0.93 | 132 |
| 10 | Joshua Tree National Park | US | national_park | 44 | 8.5 | 9.5 | 0.95 | 173 |
| 11 | Hartsfield–Jackson Atlanta International Airport | US | airport | 71 | 9.3 | 9.4 | 0.93 | 101 |
| 12 | Everglades National Park | US | national_park | 72 | 8.4 | 9.3 | 0.93 | 99 |
| 13 | Zion National Park | US | national_park | 58 | 8.4 | 9.3 | 0.93 | 122 |
| 14 | Lake Ontario | CA,US | lake | 109 | 9.3 | 9.2 | 0.95 | 75 |
| 15 | Rocky Mountain National Park | US | national_park | 44 | 8.3 | 9.2 | 0.93 | 175 |
| 16 | Waterton-Glacier International Peace Park | CA,US | national_park | 39 | 8.3 | 9.2 | 0.82 | 215 |
| 17 | O'Hare International Airport | US | airport | 67 | 9.1 | 9.1 | 0.93 | 107 |
| 18 | Dallas/Fort Worth International Airport | US | airport | 55 | 9.1 | 9.1 | 0.93 | 126 |
| 19 | Los Angeles International Airport | US | airport | 68 | 9.0 | 8.9 | 0.93 | 105 |
| 20 | Denver International Airport | US | airport | 53 | 9.0 | 8.9 | 0.93 | 136 |
| 21 | Shenandoah National Park | US | national_park | 35 | 8.0 | 8.9 | 0.93 | 250 |
| 22 | Aspen | US | ski_resort | 81 | 8.8 | 8.8 | 0.81 | 92 |
| 23 | Smithsonian Institution | US | museum | 70 | 7.9 | 8.7 | 0.73 | 102 |
| 24 | Lake Tahoe | US | lake | 61 | 8.7 | 8.7 | 0.95 | 114 |
| 25 | Walt Disney World Resort | US | theme_park | 57 | 8.3 | 8.7 | 0.84 | 124 |
| 26 | Hawaiʻi Volcanoes National Park | US | national_park | 55 | 7.9 | 8.7 | 0.93 | 128 |
| 27 | Badlands National Park | US | national_park | 42 | 7.9 | 8.7 | 0.93 | 188 |
| 28 | Mount Rainier National Park | US | national_park | 40 | 7.9 | 8.7 | 0.89 | 206 |
| 29 | New York City | US | city | 326 | 7.6 | 8.6 | 0.87 | 1 |
| 30 | San Francisco International Airport | US | airport | 59 | 8.7 | 8.6 | 0.93 | 118 |

Общих мест в старом и новом топ-30: 1 из 30. Вышли из старого топ-30 (было): Washington, D.C. (2); Chicago (3); Los Angeles (4); San Francisco (5); Boston (6); Atlanta (7); Philadelphia (8); Miami (9); Las Vegas (10); Honolulu (11); Houston (12); Denver (13); Phoenix (14); Sacramento (15); Dallas (16).

### Landmarks (monument, tower, bridge, skyscraper, waterfall, landmark, tourist_attraction) (мест в списке: 633)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Stonehenge | GB | monument | 136 | 8.4 | 8.9 | 0.80 | 4 |
| 2 | Veliky Ustyug | RU | landmark | 61 | 8.0 | 8.8 | 0.71 | 60 |
| 3 | Eiffel Tower | FR | tower | 193 | 7.8 | 8.5 | 0.89 | 1 |
| 4 | Way of Saint James | ES | monument | 78 | 7.7 | 8.2 | 0.60 | 30 |
| 5 | Behistun inscription | IR | monument | 70 | 7.6 | 8.2 | 0.60 | 43 |
| 6 | Statue of Liberty | US | monument | 159 | 7.5 | 8.4 | 0.86 | 2 |
| 7 | Arlington National Cemetery | US | monument | 64 | 7.5 | 8.4 | 0.71 | 51 |
| 8 | Jog Falls | IN | waterfall | 42 | 7.5 | 8.2 | 0.71 | 172 |
| 9 | Stećak | BA,HR | monument | 49 | 7.4 | 7.0 | 0.60 | 97 |
| 10 | Victoria Falls | ZM,ZW | waterfall | 111 | 7.3 | 6.5 | 0.71 | 9 |
| 11 | Bubastis | EG | monument | 44 | 7.3 | 7.8 | 0.60 | 145 |
| 12 | Belfries of Belgium and France | BE,FR | tower | 43 | 7.3 | 7.3 | 0.60 | 156 |
| 13 | Tugela Falls | ZA | waterfall | 42 | 7.3 | 6.5 | 0.60 | 182 |
| 14 | Angel Falls | VE | waterfall | 93 | 7.2 | 6.1 | 0.71 | 16 |
| 15 | Ponte Vecchio | IT | bridge | 51 | 7.2 | 8.2 | 0.60 | 88 |
| 16 | Milad Tower | IR | tower | 51 | 7.2 | 7.9 | 0.60 | 86 |
| 17 | Maiden's Tower | TR | landmark | 45 | 7.2 | 7.9 | 0.60 | 129 |
| 18 | The Architectural Work of Le Corbusier | AR,BE | monument | 43 | 7.2 | 6.9 | 0.60 | 167 |
| 19 | Gateway Arch | US | landmark | 40 | 7.2 | 8.0 | 0.82 | 199 |
| 20 | Yosemite Falls | US | waterfall | 40 | 7.2 | 8.1 | 0.60 | 213 |
| 21 | Fujian Tulou sites | CN | monument | 39 | 7.2 | 8.2 | 0.60 | 219 |
| 22 | Iguazu Falls | AR,BR | waterfall | 99 | 7.1 | 6.3 | 0.71 | 11 |
| 23 | Chrysler Building | US | skyscraper | 77 | 7.1 | 7.8 | 0.71 | 31 |
| 24 | Ryugyong Hotel | KP | skyscraper | 58 | 7.1 | 7.2 | 0.60 | 65 |
| 25 | Meenakshi Temple | IN | tower | 46 | 7.1 | 7.6 | 0.60 | 120 |
| 26 | Mausoleum of Augustus | IT | monument | 40 | 7.1 | 8.0 | 0.60 | 204 |
| 27 | Arc de Triomphe | FR | monument | 86 | 7.0 | 7.7 | 0.80 | 19 |
| 28 | Umayyad Mosque | SY | landmark | 78 | 7.0 | 6.6 | 0.49 | 29 |
| 29 | The Shard | GB | skyscraper | 61 | 7.0 | 8.1 | 0.60 | 59 |
| 30 | Bridge of Sighs | IT | bridge | 51 | 7.0 | 7.8 | 0.60 | 81 |

Общих мест в старом и новом топ-30: 9 из 30. Вышли из старого топ-30 (было): Burj Khalifa (3); Niagara Falls (5); Empire State Building (6); Leaning Tower of Pisa (7); Golden Gate Bridge (8); Al-Masjid Al-Haram (10); Sydney Opera House (12); Willis Tower (13); Christ the Redeemer (14); Colossus of Rhodes (15); Petronas Towers (17); Big Ben (18); Prophet's Mosque (20); Tower Bridge (21); Taipei 101 (22).

### Historic sites (archaeological_site, castle, temple, mosque, cathedral, basilica, gate) (мест в списке: 942)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Byblos | LB | archaeological_site | 85 | 9.2 | 8.0 | 0.82 | 58 |
| 2 | Assur | IQ | archaeological_site | 81 | 9.2 | 8.6 | 0.82 | 67 |
| 3 | Mohenjo-daro | PK | archaeological_site | 99 | 8.9 | 8.5 | 0.71 | 28 |
| 4 | Samarra | IQ | archaeological_site | 94 | 8.9 | 8.1 | 0.71 | 33 |
| 5 | Baalbek | LB | archaeological_site | 88 | 8.9 | 7.2 | 0.71 | 45 |
| 6 | Great Zimbabwe | ZW | archaeological_site | 75 | 8.9 | 7.3 | 0.71 | 92 |
| 7 | Palenque | MX | archaeological_site | 67 | 8.9 | 8.9 | 0.82 | 127 |
| 8 | Rhodes | GR | archaeological_site | 117 | 8.8 | 9.0 | 0.71 | 15 |
| 9 | Petra | JO | archaeological_site | 117 | 8.8 | 8.2 | 0.89 | 14 |
| 10 | Tyre | LB | archaeological_site | 104 | 8.8 | 6.6 | 0.71 | 21 |
| 11 | Bagan | MM | archaeological_site | 81 | 8.8 | 7.3 | 0.71 | 68 |
| 12 | Anuradhapura | LK | archaeological_site | 81 | 8.8 | 7.5 | 0.71 | 66 |
| 13 | Ellora Caves | IN | temple | 77 | 8.8 | 8.9 | 0.82 | 80 |
| 14 | Taxila | PK | archaeological_site | 75 | 8.8 | 8.2 | 0.71 | 93 |
| 15 | Masada | IL | archaeological_site | 72 | 8.8 | 8.7 | 0.71 | 105 |
| 16 | Merv | TM | archaeological_site | 72 | 8.8 | 7.2 | 0.71 | 106 |
| 17 | Hampi | IN | archaeological_site | 71 | 8.8 | 8.9 | 0.71 | 110 |
| 18 | Tiwanaku | BO | archaeological_site | 70 | 8.8 | 7.5 | 0.71 | 114 |
| 19 | Chogha Zanbil | IR | archaeological_site | 68 | 8.8 | 8.6 | 0.71 | 121 |
| 20 | Kathmandu Valley | NP | temple | 68 | 8.8 | 6.9 | 0.71 | 122 |
| 21 | Pasargadae | IR | archaeological_site | 67 | 8.8 | 8.6 | 0.71 | 128 |
| 22 | Sigiriya | LK | castle | 66 | 8.8 | 7.5 | 0.71 | 136 |
| 23 | Bosra | SY | archaeological_site | 63 | 8.8 | 8.6 | 0.71 | 146 |
| 24 | Köneürgenç | TM | archaeological_site | 63 | 8.8 | 7.2 | 0.71 | 148 |
| 25 | Sarnath | IN | archaeological_site | 62 | 8.8 | 8.9 | 0.71 | 156 |
| 26 | Timgad | DZ | archaeological_site | 60 | 8.8 | 7.6 | 0.71 | 177 |
| 27 | Hegra | SA | archaeological_site | 59 | 8.8 | 7.9 | 0.71 | 181 |
| 28 | Bhimbetka rock shelters | IN | archaeological_site | 59 | 8.8 | 8.9 | 0.71 | 178 |
| 29 | Copán | HN | archaeological_site | 57 | 8.8 | 6.9 | 0.71 | 206 |
| 30 | Djemila | DZ | archaeological_site | 56 | 8.8 | 7.6 | 0.71 | 219 |

Общих мест в старом и новом топ-30: 4 из 30. Вышли из старого топ-30 (было): Taj Mahal (1); Colosseum (2); White House (3); Angkor Wat (4); Parthenon (5); St. Peter's Basilica (6); Trier (7); Great Pyramid of Giza (8); Taranto (9); Notre-Dame de Paris (10); Pompeii (11); Syracuse (12); Calais (13); Sagrada Família (16); Palace of Versailles (17).

### World Heritage (world_heritage) (мест в списке: 154)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Derbent | RU | world_heritage | 101 | 8.9 | 8.0 | 0.71 | 3 |
| 2 | Axum | ET | world_heritage | 89 | 8.9 | 6.9 | 0.71 | 4 |
| 3 | Santa Cruz de Mompós | CO | world_heritage | 46 | 8.9 | 7.0 | 0.82 | 14 |
| 4 | Djerba | TN | world_heritage | 70 | 8.8 | 6.9 | 0.71 | 5 |
| 5 | Bam | IR | world_heritage | 68 | 8.8 | 8.0 | 0.71 | 6 |
| 6 | Curonian Spit | LT,RU | world_heritage | 67 | 8.8 | 6.9 | 0.71 | 7 |
| 7 | Lake Neusiedl | AT,HU | world_heritage | 63 | 8.8 | 6.9 | 0.71 | 8 |
| 8 | Nesebar | BG | world_heritage | 62 | 8.8 | 6.9 | 0.71 | 9 |
| 9 | Solovetsky Islands | RU | world_heritage | 58 | 8.7 | 6.9 | 0.71 | 11 |
| 10 | Dengfeng | CN | world_heritage | 48 | 8.7 | 8.7 | 0.71 | 13 |
| 11 | Mount Kumgang | KP | world_heritage | 41 | 8.6 | 6.8 | 0.71 | 19 |
| 12 | Australian Convict Sites | AU | world_heritage | 39 | 8.6 | 7.4 | 0.71 | 21 |
| 13 | Le Morne Brabant | MU | world_heritage | 36 | 8.5 | 6.8 | 0.71 | 22 |
| 14 | Longobards in Italy: Places of Power | IT | world_heritage | 35 | 8.5 | 7.4 | 0.71 | 23 |
| 15 | Galapagos Islands | EC | world_heritage | 134 | 8.4 | 6.7 | 0.80 | 1 |
| 16 | Kyoto Prefecture | JP | world_heritage | 107 | 8.3 | 6.7 | 0.82 | 2 |
| 17 | Liberty Island | US | world_heritage | 58 | 8.3 | 6.7 | 0.60 | 10 |
| 18 | Kew Gardens | GB | world_heritage | 52 | 8.3 | 7.3 | 0.60 | 12 |
| 19 | Schokland | NL | world_heritage | 44 | 8.2 | 6.6 | 0.60 | 16 |
| 20 | Budj Bim | AU | world_heritage | 20 | 8.2 | 6.6 | 0.71 | 30 |
| 21 | Zendan-e Soleyman Lake | IR | world_heritage | 1 | 8.2 | 6.6 | 0.49 | 141 |
| 22 | Walls of Ávila, Puerta del Puente | ES | world_heritage | 1 | 8.2 | 7.1 | 0.49 | 140 |
| 23 | Walls of Ávila, Puerta de La Santa | ES | world_heritage | 1 | 8.2 | 7.1 | 0.49 | 137 |
| 24 | Walls of Ávila, Puerta del Mariscal | ES | world_heritage | 1 | 8.2 | 7.1 | 0.49 | 139 |
| 25 | Walls of Ávila, Puerta de la Mala Ventura | ES | world_heritage | 1 | 8.2 | 7.1 | 0.49 | 138 |
| 26 | Cité des Électriciens | FR | world_heritage | 1 | 8.2 | 7.8 | 0.49 | 136 |
| 27 | Agramonte Park (Camaguey) | CU | world_heritage | 0 | 8.2 | 7.0 | 0.49 | 142 |
| 28 | Hjemmeluft, Bergbukten 4B | NO | world_heritage | 0 | 8.2 | 6.9 | 0.49 | 146 |
| 29 | Hjemmeluft, Ole Pedersen 11A | NO | world_heritage | 0 | 8.2 | 6.9 | 0.49 | 147 |
| 30 | Hjemmeluft, Bergbukten 2 | NO | world_heritage | 0 | 8.2 | 6.9 | 0.49 | 145 |

Общих мест в старом и новом топ-30: 20 из 30. Вышли из старого топ-30 (было): Ayutthaya Historical Park (15); Skogskyrkogården (17); Santiniketan (18); Vegaøyan (20); Asante Traditional Buildings (24); Decorated Farmhouses of Hälsingland (25); Ruins of St. Paul's (26); Møns Klint (27); Matobo Hills (28); Sebastia (29).

### National parks (мест в списке: 3307)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Yellowstone National Park | US | national_park | 117 | 9.1 | 10.0 | 0.93 | 2 |
| 2 | Yosemite National Park | US | national_park | 87 | 9.1 | 10.0 | 0.97 | 4 |
| 3 | Banff National Park | CA | national_park | 71 | 9.0 | 10.0 | 0.93 | 9 |
| 4 | Olympic National Park | US | national_park | 57 | 9.0 | 10.0 | 0.97 | 36 |
| 5 | Grand Canyon National Park | US | national_park | 63 | 8.9 | 10.0 | 0.93 | 15 |
| 6 | Great Smoky Mountains National Park | US | national_park | 51 | 8.9 | 10.0 | 0.97 | 59 |
| 7 | Glacier National Park | US | national_park | 58 | 8.8 | 9.9 | 0.95 | 28 |
| 8 | Northeast Greenland National Park | GL | national_park | 62 | 8.7 | 7.8 | 0.82 | 17 |
| 9 | Virunga National Park | CD | national_park | 79 | 8.6 | 9.0 | 0.82 | 5 |
| 10 | Kruger National Park | ZA | national_park | 67 | 8.6 | 9.8 | 0.82 | 12 |
| 11 | Comoé National Park | CI | national_park | 60 | 8.6 | 9.1 | 0.82 | 23 |
| 12 | Niokolo-Koba National Park | SN | national_park | 60 | 8.6 | 8.9 | 0.82 | 25 |
| 13 | Salonga National Park | CD | national_park | 59 | 8.6 | 9.0 | 0.82 | 27 |
| 14 | Canaima National Park | VE | national_park | 57 | 8.6 | 10.0 | 0.82 | 32 |
| 15 | Death Valley National Park | US | national_park | 56 | 8.6 | 9.7 | 0.95 | 37 |
| 16 | Manovo-Gounda St. Floris National Park | CF | national_park | 56 | 8.6 | 8.8 | 0.82 | 38 |
| 17 | Wood Buffalo National Park | CA | national_park | 53 | 8.6 | 10.0 | 0.82 | 51 |
| 18 | Jaú National Park | BR | national_park | 52 | 8.6 | 10.0 | 0.82 | 54 |
| 19 | Komodo National Park | ID | national_park | 67 | 8.5 | 10.0 | 0.82 | 11 |
| 20 | Garamba National Park | CD | national_park | 60 | 8.5 | 8.2 | 0.82 | 24 |
| 21 | Kahuzi-Biéga National Park | CD | national_park | 57 | 8.5 | 8.1 | 0.82 | 34 |
| 22 | W National Park | BF,BJ | national_park | 55 | 8.5 | 9.0 | 0.82 | 44 |
| 23 | Grand Teton National Park | US | national_park | 54 | 8.5 | 9.5 | 0.93 | 46 |
| 24 | Jasper National Park | CA | national_park | 52 | 8.5 | 9.8 | 0.89 | 53 |
| 25 | Banc d'Arguin National Park | MR | national_park | 51 | 8.5 | 8.1 | 0.82 | 57 |
| 26 | Etosha National Park | NA | national_park | 49 | 8.5 | 8.9 | 0.82 | 67 |
| 27 | Vatnajökull National Park | IS | national_park | 48 | 8.5 | 8.4 | 0.82 | 79 |
| 28 | Manu National Park | PE | national_park | 48 | 8.5 | 9.5 | 0.82 | 74 |
| 29 | Nahanni National Park Reserve | CA | national_park | 48 | 8.5 | 9.8 | 0.82 | 75 |
| 30 | Three Parallel Rivers | CN | national_park | 44 | 8.5 | 9.7 | 0.82 | 100 |

Общих мест в старом и новом топ-30: 13 из 30. Вышли из старого топ-30 (было): Phong Nha–Kẻ Bàng National Park (1); Mount Olympus (3); Serengeti National Park (6); Kaziranga National Park (7); Everglades National Park (8); Plitvice Lakes National Park (10); Kakadu National Park (13); Lorentz National Park (14); Bryce Canyon National Park (16); Thingvellir National Park (18); Los Glaciares National Park (19); Mesa Verde National Park (20); Teide National Park (21); Chitwan National Park (22); Sagarmatha National Park (26).

### Airports (skey, затем rating) (мест в списке: 243)

| Новое | Место | Страна | Subtype | pop | skey, тыс. | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Hartsfield–Jackson Atlanta International Airport | US | airport | 71 | 108068 | 9.3 | 9.4 | 0.93 | 17 |
| 2 | Dubai International Airport | AE | airport | 78 | 92332 | 9.3 | 7.8 | 0.93 | 11 |
| 3 | Tokyo International Airport | JP | airport | 73 | 85901 | 9.2 | 8.6 | 0.93 | 16 |
| 4 | Dallas/Fort Worth International Airport | US | airport | 55 | 85660 | 9.1 | 9.1 | 0.93 | 58 |
| 5 | Shanghai Pudong International Airport | CN | airport | 66 | 84995 | 9.1 | 9.3 | 0.93 | 31 |
| 6 | Istanbul Airport | TR | airport | 63 | 84457 | 9.1 | 8.1 | 0.93 | 35 |
| 7 | London Heathrow Airport | GB | airport | 98 | 83885 | 9.3 | 8.4 | 0.93 | 4 |
| 8 | Denver International Airport | US | airport | 53 | 82428 | 9.0 | 8.9 | 0.93 | 66 |
| 9 | O'Hare International Airport | US | airport | 67 | 80072 | 9.1 | 9.1 | 0.93 | 27 |
| 10 | Indira Gandhi International Airport | IN | airport | 66 | 77821 | 9.0 | 8.0 | 0.93 | 29 |
| 11 | Guangzhou Baiyun International Airport | CN | airport | 56 | 76370 | 8.9 | 9.0 | 0.93 | 52 |
| 12 | Los Angeles International Airport | US | airport | 68 | 73710 | 9.0 | 8.9 | 0.93 | 23 |
| 13 | Paris-Charles de Gaulle Airport | FR | airport | 92 | 67421 | 8.8 | 7.9 | 0.88 | 6 |
| 14 | Amsterdam Schiphol Airport | NL | airport | 94 | 66828 | 9.0 | 7.0 | 0.93 | 5 |
| 15 | Shenzhen Bao'an International Airport | CN | airport | 43 | 66485 | 8.7 | 8.8 | 0.93 | 125 |
| 16 | Madrid-Barajas Airport | ES | airport | 74 | 66197 | 8.9 | 8.3 | 0.93 | 15 |
| 17 | Suvarnabhumi Airport | TH | airport | 67 | 62902 | 8.9 | 7.6 | 0.93 | 28 |
| 18 | John F. Kennedy International Airport | US | airport | 81 | 62440 | 8.6 | 8.4 | 0.88 | 10 |
| 19 | Frankfurt Airport | DE | airport | 89 | 61565 | 8.9 | 8.2 | 0.93 | 7 |
| 20 | Harry Reid International Airport | US | airport | 46 | 54989 | 8.6 | 8.4 | 0.93 | 97 |
| 21 | Chengdu Tianfu International Airport | CN | airport | 25 | 54906 | 8.1 | 8.2 | 0.93 | 231 |
| 22 | San Francisco International Airport | US | airport | 59 | 54533 | 8.7 | 8.6 | 0.93 | 45 |
| 23 | Charlotte Douglas International Airport | US | airport | 43 | 53574 | 8.4 | 8.1 | 0.93 | 117 |
| 24 | Beijing Capital International Airport | CN | airport | 76 | 52879 | 8.7 | 8.8 | 0.93 | 13 |
| 25 | Seattle–Tacoma International Airport | US | airport | 48 | 52715 | 8.5 | 8.2 | 0.93 | 89 |
| 26 | Phoenix Sky Harbor International Airport | US | airport | 48 | 51619 | 8.4 | 8.1 | 0.93 | 88 |
| 27 | Roma Fiumicino Airport | IT | airport | 66 | 51307 | 8.6 | 8.1 | 0.93 | 30 |
| 28 | Miami International Airport | US | airport | 49 | 50684 | 8.2 | 7.8 | 0.88 | 83 |
| 29 | Orlando International Airport | US | airport | 43 | 50178 | 8.0 | 7.4 | 0.88 | 121 |
| 30 | Shanghai Hongqiao International Airport | CN | airport | 47 | 50151 | 8.3 | 8.4 | 0.93 | 95 |

Общих мест в старом и новом топ-30: 15 из 30. Вышли из старого топ-30 (было): Tan Son Nhat International Airport (1); Da Nang International Airport (2); Cam Ranh International Airport (3); Ben Gurion Airport (8); Domodedovo International Airport (9); Sheremetyevo International Airport (12); Singapore Changi Airport (14); Kansai International Airport (18); London Gatwick Airport (19); Wien-Schwechat Airport (20); Brussels Airport (21); Hong Kong International Airport (22); Kuala Lumpur International Airport (24); Munich Airport (25); Narita International Airport (26).

### Mountains (мест в списке: 238)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Mount Everest | CN,NP | mountain | 238 | 9.5 | 10.0 | 0.95 | 1 |
| 2 | Mount Kilimanjaro | TZ | mountain | 188 | 9.3 | 8.0 | 0.95 | 2 |
| 3 | Aconcagua | AR | mountain | 113 | 9.3 | 9.8 | 0.95 | 7 |
| 4 | Kanchenjunga | IN,NP | mountain | 104 | 9.3 | 9.3 | 0.95 | 13 |
| 5 | Mont Blanc | FR,IT | mountain | 128 | 9.2 | 9.8 | 0.95 | 5 |
| 6 | Denali | US | mountain | 100 | 8.9 | 10.0 | 0.86 | 14 |
| 7 | Mount Elbrus | RU | mountain | 113 | 8.8 | 10.0 | 0.86 | 8 |
| 8 | Dhaulagiri | NP | mountain | 90 | 8.7 | 7.9 | 0.84 | 19 |
| 9 | Puncak Jaya | ID | mountain | 77 | 8.7 | 9.8 | 0.86 | 38 |
| 10 | Vinson Massif | AQ | mountain | 76 | 8.7 | 8.3 | 0.86 | 39 |
| 11 | Manaslu | NP | mountain | 82 | 8.6 | 7.5 | 0.84 | 29 |
| 12 | K2 | PK | mountain | 111 | 8.5 | 9.5 | 0.95 | 10 |
| 13 | Nanga Parbat | PK | mountain | 91 | 8.5 | 8.0 | 0.95 | 18 |
| 14 | Makalu | CN,NP | mountain | 89 | 8.5 | 8.4 | 0.84 | 21 |
| 15 | Chimborazo | EC | mountain | 84 | 8.5 | 9.1 | 0.95 | 27 |
| 16 | Shishapangma | CN | mountain | 78 | 8.5 | 8.4 | 0.84 | 35 |
| 17 | Mount Ararat | TR | mountain | 112 | 8.4 | 8.6 | 0.95 | 9 |
| 18 | Mount Kenya | KE | mountain | 89 | 8.4 | 8.6 | 0.95 | 22 |
| 19 | Cho Oyu | CN,NP | mountain | 84 | 8.4 | 8.1 | 0.84 | 28 |
| 20 | Terich Mir | PK | mountain | 59 | 8.4 | 7.4 | 0.81 | 78 |
| 21 | Gasherbrum | CN,PK | mountain | 71 | 8.3 | 7.8 | 0.84 | 47 |
| 22 | Mount Whitney | US | mountain | 62 | 8.3 | 8.2 | 0.95 | 70 |
| 23 | Teide | ES | mountain | 105 | 8.2 | 9.1 | 0.95 | 12 |
| 24 | Broad Peak | CN,PK | mountain | 77 | 8.2 | 7.6 | 0.84 | 36 |
| 25 | Cotopaxi | EC | mountain | 65 | 8.2 | 6.9 | 0.95 | 59 |
| 26 | Mount Cameroon | CM | mountain | 60 | 8.2 | 8.1 | 0.95 | 72 |
| 27 | Mauna Kea | US | mountain | 87 | 8.1 | 7.9 | 0.81 | 24 |
| 28 | Gasherbrum II | CN,PK | mountain | 70 | 8.1 | 7.2 | 0.84 | 50 |
| 29 | Nanda Devi | IN | mountain | 60 | 8.1 | 6.6 | 0.81 | 74 |
| 30 | Semeru | ID | mountain | 58 | 8.1 | 7.5 | 0.95 | 83 |

Общих мест в старом и новом топ-30: 18 из 30. Вышли из старого топ-30 (было): Mount Fuji (3); Mount Vesuvius (4); Mount Etna (6); Mount Bazardüzü (11); Uluru (15); Matterhorn (16); Mount Kailash (17); Mount Sinai (20); Lhotse (23); Mount Athos (25); Mount Kosciuszko (26); Mount St. Helens (30).

### Museums (мест в списке: 728)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Louvre Museum | FR | museum | 171 | 8.4 | 8.9 | 0.91 | 1 |
| 2 | British Museum | GB | museum | 110 | 8.4 | 8.9 | 0.76 | 3 |
| 3 | Rijksmuseum | NL | museum | 70 | 8.4 | 8.7 | 0.80 | 9 |
| 4 | Hermitage Museum | RU | museum | 87 | 8.2 | 8.3 | 0.76 | 6 |
| 5 | Vatican Museums | VA | museum | 65 | 8.2 | 6.6 | 0.76 | 14 |
| 6 | Smithsonian Institution | US | museum | 70 | 7.9 | 8.7 | 0.73 | 10 |
| 7 | Museo del Prado | ES | museum | 81 | 7.8 | 8.4 | 0.76 | 7 |
| 8 | American Museum of Natural History | US | museum | 60 | 7.8 | 8.5 | 0.76 | 23 |
| 9 | Metropolitan Museum of Art | US | museum | 92 | 7.7 | 8.4 | 0.91 | 4 |
| 10 | Tretyakov Gallery | RU | museum | 60 | 7.7 | 7.8 | 0.76 | 25 |
| 11 | National Museum in Prague | CZ | museum | 41 | 7.6 | 7.4 | 0.76 | 60 |
| 12 | Galleria dell'Accademia | IT | museum | 30 | 7.6 | 8.4 | 0.76 | 154 |
| 13 | National Portrait Gallery | GB | museum | 48 | 7.5 | 8.3 | 0.73 | 39 |
| 14 | Ashmolean Museum | GB | museum | 46 | 7.5 | 8.3 | 0.66 | 48 |
| 15 | National Gallery | GB | museum | 71 | 7.4 | 8.0 | 0.76 | 8 |
| 16 | Victoria and Albert Museum | GB | museum | 61 | 7.4 | 8.0 | 0.76 | 22 |
| 17 | Natural History Museum | GB | museum | 56 | 7.4 | 8.0 | 0.76 | 29 |
| 18 | Deutsches Museum | DE | museum | 55 | 7.4 | 8.4 | 0.80 | 30 |
| 19 | National Museum of Denmark | DK | museum | 34 | 7.4 | 7.6 | 0.73 | 119 |
| 20 | Russian Museum | RU | museum | 49 | 7.3 | 7.2 | 0.76 | 37 |
| 21 | Nationalmuseum | SE | museum | 39 | 7.3 | 8.1 | 0.66 | 74 |
| 22 | Museo Egizio | IT | museum | 38 | 7.3 | 8.1 | 0.76 | 80 |
| 23 | Kunstkamera | RU | museum | 36 | 7.3 | 7.2 | 0.66 | 98 |
| 24 | Tate Modern | GB | museum | 61 | 7.2 | 7.7 | 0.76 | 20 |
| 25 | Neues Museum | DE | museum | 47 | 7.1 | 8.1 | 0.73 | 47 |
| 26 | Egyptian Museum of Berlin | DE | museum | 42 | 7.1 | 8.1 | 0.66 | 56 |
| 27 | Naples National Archaeological Museum | IT | museum | 39 | 7.1 | 7.9 | 0.80 | 72 |
| 28 | Hungarian National Museum | HU | museum | 34 | 7.1 | 7.5 | 0.66 | 118 |
| 29 | Royal Museums of Fine Arts of Belgium | BE | museum | 32 | 7.1 | 7.6 | 0.66 | 138 |
| 30 | Kunstmuseum Basel | CH | museum | 27 | 7.1 | 7.5 | 0.66 | 210 |

Общих мест в старом и новом топ-30: 15 из 30. Вышли из старого топ-30 (было): Musée d'Orsay (2); Israel Museum (5); Guggenheim Museum Bilbao (11); Museum of Modern Art (12); São Paulo Museum of Art (13); Bible Lands Museum (15); Egyptian Museum (16); Rock and Roll Hall of Fame (17); Château de Montsoreau-Museum of Contemporary Art (18); Pergamon Museum (19); Van Gogh Museum (21); Solomon R. Guggenheim Museum (24); Derby Museum and Art Gallery (26); Museum Island (27); Museum of Philistine Culture (28).

### Lakes (мест в списке: 538)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Lake Baikal | RU | lake | 187 | 9.7 | 9.5 | 0.95 | 2 |
| 2 | Lake Tanganyika | BI,CD | lake | 151 | 9.7 | 7.7 | 0.95 | 5 |
| 3 | Titicaca | BO,PE | lake | 133 | 9.5 | 8.3 | 0.95 | 6 |
| 4 | Issyk-Kul | KG | lake | 88 | 9.5 | 7.9 | 0.95 | 23 |
| 5 | Lake Ontario | CA,US | lake | 109 | 9.3 | 9.2 | 0.95 | 8 |
| 6 | Lake Toba | ID | lake | 78 | 9.1 | 7.7 | 0.95 | 33 |
| 7 | Khövsgöl Lake | MN | lake | 63 | 9.0 | 8.2 | 0.95 | 54 |
| 8 | Lake Victoria | KE,TZ | lake | 164 | 8.9 | 8.3 | 0.95 | 3 |
| 9 | Dead Sea | IL,JO | lake | 163 | 8.9 | 7.3 | 0.95 | 4 |
| 10 | Lake Geneva | CH,FR | lake | 101 | 8.8 | 8.8 | 0.95 | 14 |
| 11 | Lake Turkana | ET,KE | lake | 85 | 8.8 | 8.3 | 0.95 | 26 |
| 12 | Lake Constance | AT,CH | lake | 100 | 8.7 | 8.6 | 0.95 | 15 |
| 13 | Lake Garda | IT | lake | 88 | 8.7 | 8.7 | 0.95 | 24 |
| 14 | Great Slave Lake | CA | lake | 75 | 8.7 | 8.8 | 0.81 | 37 |
| 15 | Lake Tahoe | US | lake | 61 | 8.7 | 8.7 | 0.95 | 60 |
| 16 | Lake Michigan | US | lake | 107 | 8.6 | 8.5 | 0.81 | 11 |
| 17 | Saimaa | FI | lake | 77 | 8.6 | 8.3 | 0.95 | 35 |
| 18 | Great Bear Lake | CA | lake | 74 | 8.6 | 8.6 | 0.81 | 40 |
| 19 | Pangong Tso | CN,IN | lake | 47 | 8.6 | 8.8 | 0.95 | 99 |
| 20 | Lake Huron | CA,US | lake | 100 | 8.5 | 8.4 | 0.81 | 16 |
| 21 | Lake Kivu | CD,RW | lake | 82 | 8.5 | 7.8 | 0.81 | 28 |
| 22 | Caspian Sea | AZ,IR | lake | 207 | 8.4 | 7.5 | 0.95 | 1 |
| 23 | Lake Maggiore | CH,IT | lake | 81 | 8.4 | 8.3 | 0.95 | 29 |
| 24 | Lake Superior | CA,US | lake | 113 | 8.3 | 8.0 | 0.95 | 7 |
| 25 | Lake Malawi | MW,MZ | lake | 107 | 8.3 | 7.3 | 0.95 | 10 |
| 26 | Lake Como | IT | lake | 87 | 8.3 | 8.1 | 0.95 | 25 |
| 27 | Lake Athabasca | CA | lake | 59 | 8.3 | 8.0 | 0.81 | 62 |
| 28 | Lake Biwa | JP | lake | 67 | 8.2 | 8.4 | 0.95 | 46 |
| 29 | Karakul | TJ | lake | 42 | 8.2 | 7.4 | 0.95 | 125 |
| 30 | Lake Van | TR | lake | 90 | 8.1 | 8.3 | 0.81 | 20 |

Общих мест в старом и новом топ-30: 20 из 30. Вышли из старого топ-30 (было): Laacher See (9); Lake Chad (12); Lake Erie (13); Lake Ladoga (17); Lake Balaton (18); Sea of Galilee (19); Lake Albert (21); Lake Balkhash (22); Lake Onega (27); Loch Ness (30).

### Cities layer (тег regionalCities) (мест в списке: 3716)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Chamonix-Mont-Blanc | FR | ski_resort | 104 | 8.9 | 9.2 | 0.81 | 406 |
| 2 | Petra | JO | archaeological_site | 117 | 8.8 | 8.2 | 0.89 | 289 |
| 3 | Anuradhapura | LK | archaeological_site | 81 | 8.8 | 7.5 | 0.71 | 808 |
| 4 | Banff | CA | ski_resort | 53 | 8.6 | 8.7 | 0.81 | 1569 |
| 5 | Queenstown | NZ | ski_resort | 50 | 8.5 | 7.1 | 0.81 | 1713 |
| 6 | Whistler | CA | ski_resort | 49 | 8.5 | 8.4 | 0.81 | 1764 |
| 7 | Kranjska Gora | SI | ski_resort | 35 | 8.2 | 7.0 | 0.81 | 2511 |
| 8 | Mecca | SA | sacred_site | 234 | 8.0 | 6.8 | 0.62 | 2 |
| 9 | İzmir | TR | city | 165 | 7.8 | 8.7 | 0.93 | 47 |
| 10 | Johannesburg | ZA | city | 188 | 7.7 | 7.8 | 0.90 | 15 |
| 11 | Jeddah | SA | city | 164 | 7.7 | 8.0 | 0.90 | 52 |
| 12 | Casablanca | MA | city | 153 | 7.7 | 7.9 | 0.93 | 85 |
| 13 | Kanpur | IN | city | 109 | 7.7 | 8.4 | 0.93 | 350 |
| 14 | Kumasi | GH | city | 95 | 7.7 | 8.0 | 0.93 | 550 |
| 15 | Osaka | JP | city | 198 | 7.6 | 8.5 | 0.90 | 4 |
| 16 | Montreal | CA | city | 195 | 7.6 | 8.0 | 0.93 | 6 |
| 17 | Almaty | KZ | city | 154 | 7.6 | 8.2 | 0.93 | 83 |
| 18 | Da Nang | VN | city | 142 | 7.6 | 7.8 | 0.93 | 132 |
| 19 | Manaus | BR | city | 129 | 7.6 | 8.0 | 0.93 | 203 |
| 20 | Fortaleza | BR | city | 125 | 7.6 | 8.0 | 0.93 | 223 |
| 21 | Incheon | KR | city | 121 | 7.6 | 8.1 | 0.93 | 258 |
| 22 | Shenyang | CN | city | 118 | 7.6 | 8.5 | 0.87 | 280 |
| 23 | Giza | EG | city | 115 | 7.6 | 8.1 | 0.90 | 299 |
| 24 | Prayagraj | IN | city | 114 | 7.6 | 8.2 | 0.90 | 311 |
| 25 | Kunming | CN | city | 110 | 7.6 | 8.5 | 0.87 | 336 |
| 26 | Qingdao | CN | city | 109 | 7.6 | 8.5 | 0.87 | 352 |
| 27 | Changsha | CN | city | 106 | 7.6 | 8.5 | 0.87 | 377 |
| 28 | Changchun | CN | city | 106 | 7.6 | 8.5 | 0.87 | 376 |
| 29 | Jinan | CN | city | 105 | 7.6 | 8.5 | 0.87 | 393 |
| 30 | Fuzhou | CN | city | 104 | 7.6 | 8.5 | 0.87 | 408 |

Общих мест в старом и новом топ-30: 4 из 30. Вышли из старого топ-30 (было): Edirne (1); Gibraltar (3); Lyon (5); Strasbourg (7); Veliko Tarnovo (8); Honolulu (9); Edinburgh (10); Houston (11); Marseille (12); Tel Aviv (13); Cologne (14); Denver (16); Bordeaux (17); Kraków (18); Dresden (19).

## 3. Контрольные пары (40)

В спецификации готового списка пар нет (есть примеры в `docs/catalog-algorithms-proposal.md`), поэтому 40 пар составлены здесь (`Scripts/rating/pairs.json`): известное место должно получить `rating` **строго выше** неизвестного. Часть пар (с пометкой «pop inverts») ломается в старом порядке по `pop`. Ничья считается провалом.

| № | Должно быть выше | Должно быть ниже | rating | conf | Порядок по pop верен | Итог |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Yosemite National Park (national_park) | Yoshkar-Ola (city) | 9.1 / 6.7 | 0.97 / 0.93 | нет | PASS |
| 2 | Yosemite National Park (national_park) | Wood Buffalo National Park (national_park) | 9.1 / 8.6 | 0.97 / 0.82 | да | PASS |
| 3 | Banff National Park (national_park) | Wood Buffalo National Park (national_park) | 9.0 / 8.6 | 0.93 / 0.82 | да | PASS |
| 4 | Yellowstone National Park (national_park) | Edirne (city) | 9.1 / 6.4 | 0.93 / 0.87 | нет | PASS |
| 5 | London Gatwick Airport (airport) | Nagoya Airfield (airport) | 8.0 / 2.1 | 0.88 / 0.82 | да | PASS |
| 6 | London Gatwick Airport (airport) | Da Nang International Airport (airport) | 8.0 / 5.7 | 0.88 / 0.82 | нет | PASS |
| 7 | London Heathrow Airport (airport) | London Gatwick Airport (airport) | 9.3 / 8.0 | 0.93 / 0.88 | да | PASS |
| 8 | Hartsfield–Jackson Atlanta International Airport (airport) | Tan Son Nhat International Airport (airport) | 9.3 / 8.0 | 0.93 / 0.88 | нет | PASS |
| 9 | O'Hare International Airport (airport) | Cam Ranh International Airport (airport) | 9.1 / 3.7 | 0.93 / 0.82 | нет | PASS |
| 10 | Dubai International Airport (airport) | Da Nang International Airport (airport) | 9.3 / 5.7 | 0.93 / 0.82 | нет | PASS |
| 11 | Osaka (city) | Edirne (city) | 7.6 / 6.4 | 0.90 / 0.87 | нет | PASS |
| 12 | Atlanta (city) | Yoshkar-Ola (city) | 6.9 / 6.7 | 0.87 / 0.93 | да | PASS |
| 13 | Edinburgh (city) | Gibraltar (city) | 6.9 / 5.4 | 0.87 / 0.87 | нет | PASS |
| 14 | Chicago (city) | Kherson (city) | 7.4 / 6.7 | 0.87 / 0.90 | да | PASS |
| 15 | Hoverla (mountain) | Henichesk (city) | 6.6 / 4.9 | 0.84 / 0.87 | нет | PASS |
| 16 | Hoverla (mountain) | Halych (city) | 6.6 / 3.8 | 0.84 / 0.90 | да | PASS |
| 17 | Kyiv Pechersk Lavra (sacred_site) | Henichesk (city) | 6.8 / 4.9 | 0.84 / 0.87 | да | PASS |
| 18 | Matterhorn (mountain) | Mount Bazardüzü (mountain) | 7.3 / 7.4 | 0.95 / 0.84 | нет | **FAIL** |
| 19 | Mont Blanc (mountain) | Mount Bazardüzü (mountain) | 9.2 / 7.4 | 0.95 / 0.84 | да | PASS |
| 20 | Mount Everest (mountain) | K2 (mountain) | 9.5 / 8.5 | 0.95 / 0.95 | да | PASS |
| 21 | Mount Fuji (mountain) | Mount Merapi (mountain) | 8.0 / 7.0 | 0.84 / 0.95 | да | PASS |
| 22 | Mount Kilimanjaro (mountain) | Mount Bazardüzü (mountain) | 9.3 / 7.4 | 0.95 / 0.84 | да | PASS |
| 23 | Stonehenge (monument) | Cahokia (state_park) | 8.4 / 7.0 | 0.80 / 0.84 | да | PASS |
| 24 | Statue of Liberty (monument) | Mode Gakuen Cocoon Tower (skyscraper) | 7.5 / 6.1 | 0.86 / 0.71 | да | PASS |
| 25 | Lake Bled (archaeological_site) | Laacher See (lake) | 6.4 / 5.4 | 0.71 / 0.81 | нет | PASS |
| 26 | Hallstatt (city) | Halych (city) | 4.4 / 3.8 | 0.93 / 0.90 | да | PASS |
| 27 | Lake Geneva (lake) | Laacher See (lake) | 8.8 / 5.4 | 0.95 / 0.81 | нет | PASS |
| 28 | Lake Baikal (lake) | Lake Ladoga (lake) | 9.7 / 8.0 | 0.95 / 0.95 | да | PASS |
| 29 | Loch Ness (lake) | Laacher See (lake) | 7.9 / 5.4 | 0.95 / 0.81 | нет | PASS |
| 30 | Eiffel Tower (tower) | Mode Gakuen Cocoon Tower (skyscraper) | 7.8 / 6.1 | 0.89 / 0.71 | да | PASS |
| 31 | Golden Gate Bridge (bridge) | Mirante do Vale (skyscraper) | 6.6 / 6.5 | 0.82 / 0.71 | да | PASS |
| 32 | Washington Monument (monument) | Mirante do Vale (skyscraper) | 5.9 / 6.5 | 0.81 / 0.71 | нет | **FAIL** |
| 33 | Colosseum (archaeological_site) | Fujian Tulou sites (monument) | 7.5 / 7.2 | 0.68 / 0.60 | да | PASS |
| 34 | Taj Mahal (archaeological_site) | Fujian Tulou sites (monument) | 8.3 / 7.2 | 0.89 / 0.60 | да | PASS |
| 35 | The Great Wall (castle) | Fujian Tulou sites (monument) | 8.2 / 7.2 | 0.49 / 0.60 | нет | PASS |
| 36 | Louvre Museum (museum) | Derby Museum and Art Gallery (museum) | 8.4 / 6.8 | 0.91 / 0.66 | да | PASS |
| 37 | Museo del Prado (museum) | Bible Lands Museum (museum) | 7.8 / 4.4 | 0.76 / 0.66 | да | PASS |
| 38 | British Museum (museum) | Derby Museum and Art Gallery (museum) | 8.4 / 6.8 | 0.76 / 0.66 | да | PASS |
| 39 | Zion National Park (national_park) | Cahokia (state_park) | 8.4 / 7.0 | 0.93 / 0.84 | да | PASS |
| 40 | Pompeii (archaeological_site) | Chersonesus (archaeological_site) | 8.6 / 6.9 | 0.71 / 0.82 | да | PASS |

**Итог: 38 из 40 пар пройдено (95%); по старому порядку `pop` верно 25 из 40.**

### Причины провалов

- **Пара 18** (Matterhorn > Mount Bazarduzu (pop inverts: 93 vs 107)): Matterhorn (R,T,S,U: R=9.47, S=4.24, T=10.00, U=?; raw 7.42; conf 0.95) против Mount Bazardüzü (R=9.69, S=7.07, T=?, U=7.00; raw 7.74; conf 0.84). Причины: известность R не выше (sitelinks: pop 93 против 107); компонент S ниже (4.2 против 7.1); у «известного» нет компонента U (нет данных), у второго есть.
- **Пара 32** (Washington Monument > Mirante do Vale (pop inverts: 70 vs 71)): Washington Monument (R,T,S,U: R=9.18, S=6.85, T=2.41, U=?; raw 6.15; conf 0.81) против Mirante do Vale (R=9.24, S=5.20, T=?, U=?; raw 7.22; conf 0.71). Причины: известность R не выше (sitelinks: pop 70 против 71).

## 4. Подробная разбивка (примеры)

### Hoverla (`wd:Q627508`)

subtype `mountain`, family `mountain`, профиль весов `mountains`, страны UA, pop 59. **rating 6.6, crating 7.3, confidence 0.84** (cov 0.8, indep 0.5, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 8.93 | 0.2651 |
| T | нет данных |  |
| S | 4.66 | 0.3373 |
| U | 7.00 | 0.3976 |

raw 6.72; после сжатия по confidence (prior класса 5.8569) 6.58; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'UA', 'flags': ['highPoint+1.5'], 'n': 1, 'p': 0.5, 'ps': 0.5}]. Нет данных по: wv. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 0.

Входные значения: `{'elevation': {'src': 'details', 'v': 2061.0, 'year': None}, 'prominence': {'src': 'wikidata P2660', 'v': 721.0, 'year': None}, 'sl': 57}`

### Gatwick (`wd:Q8703`)

subtype `airport`, family `airport`, профиль весов `airports`, страны GB, pop 71. **rating 8.0, crating 7.3, confidence 0.88** (cov 1.0, indep 0.25, fresh 0.75, match 1.0), источник `computed`, skey 40899 тыс. пассажиров.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.09 | 0.2927 |
| T | нет данных |  |
| S | 8.29 | 0.7073 |
| U | нет данных |  |

raw 8.52; после сжатия по confidence (prior класса 3.9954) 7.96; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 7, 'p': 0.7857, 'ps': 0.6667}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 7.

Входные значения: `{'passengers': {'src': 'wikidata P3872', 'v': 40899000.0, 'year': 2023}, 'sl': 63}`

### Heathrow (`wd:Q8691`)

subtype `airport`, family `airport`, профиль весов `airports`, страны GB, pop 98. **rating 9.3, crating 8.4, confidence 0.93** (cov 1.0, indep 0.25, fresh 1.0, match 1.0), источник `computed`, skey 83885 тыс. пассажиров.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.55 | 0.2927 |
| T | нет данных |  |
| S | 9.73 | 0.7073 |
| U | нет данных |  |

raw 9.68; после сжатия по confidence (prior класса 3.9954) 9.25; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 7, 'p': 0.9286, 'ps': 0.75}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 8.

Входные значения: `{'passengers': {'src': 'wikidata P3872', 'v': 83884572.0, 'year': 2024}, 'sl': 89}`

### Stonehenge (`wd:Q39671`)

subtype `monument`, family `attraction`, профиль весов `other`, страны GB, pop 136. **rating 8.4, crating 8.9, confidence 0.80** (cov 0.8, indep 0.333, fresh 0.875, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.75 | 0.3333 |
| T | 8.27 | 0.3333 |
| S | 9.88 | 0.3333 |
| U | нет данных |  |

raw 9.30; после сжатия по confidence (prior класса 4.6498) 8.36; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 43, 'p': 0.9884, 'ps': 0.9375}]. Нет данных по: height. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 11.

Входные значения: `{'age': {'src': 'wikidata P571', 'v': 3874.0, 'year': None}, 'sl': 118, 'visitors': {'src': 'wikidata P1174', 'v': 1327423.0, 'year': 2023}, 'wv': 1.0}`

### Statue of Liberty (`wd:Q9202`)

subtype `monument`, family `attraction`, профиль весов `other`, страны US, pop 159. **rating 7.5, crating 8.4, confidence 0.86** (cov 0.8, indep 0.667, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.88 | 0.3333 |
| T | 8.95 | 0.3333 |
| S | 5.01 | 0.3333 |
| U | нет данных |  |

raw 7.95; после сжатия по confidence (prior класса 4.6498) 7.48; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'US', 'flags': [], 'n': 44, 'p': 0.9773, 'ps': 0.9286}]. Нет данных по: wv. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 0.

Входные значения: `{'age': {'src': 'details', 'v': 140.0, 'year': None}, 'height': {'src': 'wikidata P2048', 'v': 47.0, 'year': None}, 'sl': 150, 'visitors': {'src': 'wikidata P1174', 'v': 3722029.0, 'year': 2024}}`

### Matterhorn (`wd:Q1374`)

subtype `mountain`, family `mountain`, профиль весов `mountains`, страны CH,IT, pop 93. **rating 7.3, crating 7.6, confidence 0.95** (cov 1.0, indep 0.5, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.47 | 0.3284 |
| T | 10.00 | 0.2537 |
| S | 4.24 | 0.4179 |
| U | нет данных |  |

raw 7.42; после сжатия по confidence (prior класса 5.8569) 7.34; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'CH', 'flags': [], 'n': 11, 'p': 0.9091, 'ps': 0.7812}, {'country': 'IT', 'flags': [], 'n': 7, 'p': 0.6429, 'ps': 0.5833}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 5.

Входные значения: `{'elevation': {'src': 'details', 'v': 4477.5, 'year': None}, 'prominence': {'src': 'wikidata P2660', 'v': 1043.0, 'year': None}, 'sl': 84, 'wv': 1.0}`

### Lake Bled (`wd:Q648902`)

subtype `archaeological_site`, family `historic`, профиль весов `historic`, страны SI, pop 55. **rating 6.4, crating 4.7, confidence 0.71** (cov 0.6, indep 0.333, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 8.77 | 0.2651 |
| T | 5.00 | 0.3373 |
| S | 6.00 | 0.3976 |
| U | нет данных |  |

raw 6.40; после сжатия по confidence (prior класса 6.4697) 6.42; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'SI', 'flags': [], 'n': 5, 'p': 0.1, 'ps': 0.3}]. Нет данных по: visitors, age. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 1.

Входные значения: `{'sl': 53, 'wv': 0.5}`

### Hallstatt (`wd:Q131633`)

subtype `city`, family `city`, профиль весов `cities`, страны AT, pop 84. **rating 4.4, crating 3.6, confidence 0.93** (cov 1.0, indep 0.333, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.32 | 0.3409 |
| T | 10.00 | 0.2045 |
| S | 0.33 | 0.4545 |
| U | нет данных |  |

raw 5.37; после сжатия по confidence (prior класса 5.3696) 4.41; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'AT', 'flags': [], 'n': 9, 'p': 0.1667, 'ps': 0.2857}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 8.

Входные значения: `{'population': {'src': 'wikidata P1082', 'v': 741.0, 'year': 2026}, 'sl': 74, 'wv': 1.0}`

### Hallstatt-Dachstein Salzkammergut (объект ЮНЕСКО) (`wd:Q1033019`)

subtype `cultural_landscape`, family `other:cultural_landscape`, профиль весов `other`, страны AT, pop 6. **rating 4.2, crating 4.6, confidence 0.58** (cov 0.333, indep 0.5, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 3.95 | 1.0 |
| T | нет данных |  |
| S | нет данных |  |
| U | нет данных |  |

raw 3.95; после сжатия по confidence (prior класса 4.6498) 4.24; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'AT', 'flags': [], 'n': 3, 'p': 0.5, 'ps': 0.5}]. Нет данных по: visitors, wv. Язык: распределение статей Википедии по 10 языкам набора Λ: 3 из 10, Wikivoyage языков: 0.

Входные значения: `{'sl': 6}`

## 5. Низкая достоверность

Распределение confidence среди мест с вычисленным рейтингом (19886): {'>=0.7': 10752, '0.5-0.7': 8832, '0.3-0.5': 302}; запасное значение (confidence 0): 47 мест. Среднее 0.71, медиана 0.71.

Список ручной проверки (raw >= 7 и conf < 0.4, вкладка Flagged): **0 мест**.


40 мест с самой низкой достоверностью (вычисленный рейтинг):

| Место | Subtype | Страна | pop | rating | conf | Чего нет |
| --- | --- | --- | --- | --- | --- | --- |
| Bluefields | city | NI | 0 | 3.9 | 0.37 | sl, wv |
| Bordj Badji Mokhtar | city | DZ | 0 | 3.4 | 0.37 | sl, wv |
| Timimoun | city | DZ | 0 | 3.5 | 0.37 | sl, wv |
| Thanon Khat | city | TH | 0 | 3.2 | 0.37 | sl, wv |
| Great Falls Discovery Center | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Oak Point State Park | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Jesse Owens State Park | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Puʻu ʻUalakaʻa State Wayside | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Harrington Beach State Park | state_park | AU | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Larabee State Park | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Domaine national de Meudon | state_park | FR | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Blomidon Lookoff Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Irish Cove Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Mickey Hill Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Port Shoreham Beach Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Tor Bay Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Fundy Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Herring Cove Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Mersey River Provincial Park | provincial_park | CA | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| State Capitol State Park | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Parque Florestal Estadual de Nonoai | state_park | BR | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Allatoona Pass Battlefield | state_park | US | 1 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Law Island State Park | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Living Desert State Park | state_park | AU | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Angel's Rest Trailhead | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Shepperd's Dell State Natural Area | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| North Bass Island State Park | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Mitchell Point Trailhead | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Seven Streams Staging Area | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Pete French Round Barn State Heritage Site | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Albany State Marine Reserve | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| World Shooting and Recreational Complex | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Tijuana Estuary NP Point of Interest | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Benbow State Recreation Area | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Butte City Project Park Property | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| San Timoteo Canyon Park Property | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Verdugo Mountains Park Property | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| El Presidio de Santa Barbara State Historic Park | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Caspar Headlands State Natural Reserve | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |
| Rancho San Andrés Castro Adobe Park Property | state_park | US | 0 | 3.9 | 0.47 | sl, visitors, wv, area, age |

Мест с conf < 0.4 по типам: {'city': 4}.

Места с запасным значением (все компоненты неизвестны): 47. Первые 15: Town of Bamberg (pop 1, rating 1.6); Asmara: A Modernist African City (pop 1, rating 1.6); Juigalpa (pop 0, rating 0.0); León (pop 0, rating 0.0); Sukur Kingdom (pop 0, rating 0.2); Dhal ni Pol (pop 0, rating 0.6); Granada (City) (pop 0, rating 0.0); Bugarula (pop 0, rating 0.0); Chinandega (city) (pop 0, rating 0.0); Estelí (pop 0, rating 0.0); Jinotepe (City) (pop 0, rating 0.0); Bobito (pop 0, rating 0.0); Kamende (pop 0, rating 0.0); Kibula (pop 0, rating 0.0); Gospić (pop 0, rating 0.0).

## 6. Распределение rating по типам

Корзины по 1.0 (последняя 9.0-10.0); столбец ≈ доля мест типа (каждый символ `#` около 2%).

```
ВСЕ: n=19933 mean=4.94 median=4.80 max=9.7; >=8.0: 701 (3.5%)
  0-1 |                                                    40
  1-2 |                                                    118
  2-3 | ####                                               1462
  3-4 | #############                                      5162
  4-5 | #########                                          3751
  5-6 | #########                                          3577
  6-7 | ########                                           3171
  7-8 | #####                                              1951
  8-9 | ##                                                 671
  9-10 |                                                    30
regional_park: n=5988 mean=3.55 median=3.50 max=7.0; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    6
  2-3 | ######                                             756
  3-4 | #################################                  3928
  4-5 | #########                                          1068
  5-6 | #                                                  153
  6-7 | #                                                  67
  7-8 |                                                    10
  8-9 |                                                    0
  9-10 |                                                    0
city: n=3772 mean=5.38 median=5.50 max=7.9; >=8.0: 0 (0.0%)
  0-1 |                                                    11
  1-2 |                                                    3
  2-3 | ##                                                 142
  3-4 | #######                                            525
  4-5 | ##########                                         759
  5-6 | ###########                                        824
  6-7 | #############                                      946
  7-8 | #######                                            562
  8-9 |                                                    0
  9-10 |                                                    0
national_park: n=3307 mean=6.02 median=5.80 max=9.1; >=8.0: 185 (5.6%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | ##########                                         685
  5-6 | #################                                  1151
  6-7 | ##########                                         648
  7-8 | ##########                                         638
  8-9 | ###                                                181
  9-10 |                                                    4
protected_other: n=1498 mean=3.75 median=3.40 max=8.5; >=8.0: 8 (0.5%)
  0-1 |                                                    0
  1-2 | ###                                                102
  2-3 | ################                                   479
  3-4 | ############                                       363
  4-5 | #######                                            212
  5-6 | ######                                             194
  6-7 | ###                                                95
  7-8 | ##                                                 45
  8-9 |                                                    8
  9-10 |                                                    0
historic: n=942 mean=7.23 median=7.30 max=9.2; >=8.0: 277 (29.4%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | #                                                  16
  5-6 | ####                                               71
  6-7 | ################                                   305
  7-8 | ##############                                     273
  8-9 | ###############                                    275
  9-10 |                                                    2
museum: n=728 mean=4.99 median=4.90 max=8.4; >=8.0: 5 (0.7%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | #                                                  16
  3-4 | ##########                                         150
  4-5 | ##############                                     200
  5-6 | #############                                      194
  6-7 | #########                                          124
  7-8 | ###                                                39
  8-9 |                                                    5
  9-10 |                                                    0
attraction: n=633 mean=5.77 median=5.80 max=8.4; >=8.0: 2 (0.3%)
  0-1 |                                                    2
  1-2 |                                                    0
  2-3 |                                                    5
  3-4 |                                                    2
  4-5 | ######                                             78
  5-6 | #######################                            290
  6-7 | #################                                  220
  7-8 | ###                                                34
  8-9 |                                                    2
  9-10 |                                                    0
lake: n=538 mean=5.74 median=5.60 max=9.7; >=8.0: 34 (6.3%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    1
  3-4 | #####                                              52
  4-5 | ###########                                        116
  5-6 | #############                                      138
  6-7 | ############                                       130
  7-8 | ######                                             67
  8-9 | ###                                                27
  9-10 | #                                                  7
other:beach: n=288 mean=4.92 median=4.50 max=8.0; >=8.0: 2 (0.7%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    2
  3-4 | ###                                                17
  4-5 | ##############################                     173
  5-6 | #######                                            42
  6-7 | ########                                           46
  7-8 | #                                                  6
  8-9 |                                                    2
  9-10 |                                                    0
other:ski_resort: n=244 mean=6.04 median=5.70 max=8.9; >=8.0: 47 (19.3%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | ####################                               98
  5-6 | #####                                              25
  6-7 | ###########                                        53
  7-8 | ####                                               21
  8-9 | ##########                                         47
  9-10 |                                                    0
airport: n=243 mean=5.68 median=5.80 max=9.3; >=8.0: 40 (16.5%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ####                                               20
  3-4 | #######                                            36
  4-5 | #########                                          43
  5-6 | #######                                            35
  6-7 | ########                                           37
  7-8 | #######                                            32
  8-9 | ######                                             28
  9-10 | ##                                                 12
mountain: n=238 mean=6.74 median=6.80 max=9.5; >=8.0: 39 (16.4%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | ####                                               21
  5-6 | #########                                          43
  6-7 | ##############                                     67
  7-8 | ##############                                     68
  8-9 | #######                                            34
  9-10 | #                                                  5
capital: n=203 mean=6.64 median=6.60 max=7.5; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 |                                                    0
  5-6 |                                                    0
  6-7 | #################################                  135
  7-8 | #################                                  68
  8-9 |                                                    0
  9-10 |                                                    0
other:historic_town: n=177 mean=4.19 median=4.20 max=8.6; >=8.0: 11 (6.2%)
  0-1 | ######                                             21
  1-2 | ##                                                 7
  2-3 | ########                                           28
  3-4 | ######                                             21
  4-5 | #########                                          32
  5-6 | ##########                                         35
  6-7 | ####                                               14
  7-8 | ##                                                 8
  8-9 | ###                                                11
  9-10 |                                                    0
other:cave: n=169 mean=5.41 median=5.20 max=7.2; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 | #                                                  3
  4-5 | ###                                                10
  5-6 | ######################################             127
  6-7 | #######                                            23
  7-8 | ##                                                 6
  8-9 |                                                    0
  9-10 |                                                    0
other:theme_park: n=154 mean=5.11 median=4.90 max=8.3; >=8.0: 1 (0.6%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    1
  3-4 | #######                                            22
  4-5 | ###################                                60
  5-6 | #############                                      40
  6-7 | #######                                            21
  7-8 | ###                                                9
  8-9 |                                                    1
  9-10 |                                                    0
world_heritage: n=154 mean=7.09 median=6.90 max=8.9; >=8.0: 42 (27.3%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 |                                                    0
  5-6 |                                                    0
  6-7 | #########################                          78
  7-8 | ###########                                        34
  8-9 | ##############                                     42
  9-10 |                                                    0
other:sacred_site: n=146 mean=6.12 median=6.10 max=8.4; >=8.0: 2 (1.4%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | ####                                               13
  5-6 | ###########                                        31
  6-7 | #############################                      84
  7-8 | #####                                              16
  8-9 | #                                                  2
  9-10 |                                                    0
other:zoo: n=141 mean=5.10 median=5.00 max=7.2; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 | ######                                             17
  4-5 | ################                                   45
  5-6 | ####################                               56
  6-7 | #######                                            20
  7-8 | #                                                  3
  8-9 |                                                    0
  9-10 |                                                    0
other:dive_site: n=100 mean=5.11 median=4.90 max=7.5; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | ##########################                         53
  5-6 | ####################                               41
  6-7 | ##                                                 5
  7-8 |                                                    1
  8-9 |                                                    0
  9-10 |                                                    0
other:garden: n=92 mean=5.06 median=5.10 max=6.9; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | #                                                  1
  3-4 | ####                                               7
  4-5 | ##################                                 34
  5-6 | #####################                              38
  6-7 | #######                                            12
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:cultural_landscape: n=77 mean=5.27 median=5.60 max=8.2; >=8.0: 4 (5.2%)
  0-1 | ###                                                4
  1-2 |                                                    0
  2-3 | ###                                                5
  3-4 | ###                                                5
  4-5 | ##########                                         15
  5-6 | ##########                                         16
  6-7 | #############                                      20
  7-8 | #####                                              8
  8-9 | ###                                                4
  9-10 |                                                    0
other:lighthouse: n=57 mean=4.91 median=5.00 max=6.8; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 | ##########                                         11
  4-5 | ###############                                    17
  5-6 | #####################                              24
  6-7 | ####                                               5
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:industrial_heritage: n=44 mean=5.29 median=5.90 max=8.4; >=8.0: 2 (4.5%)
  0-1 | ##                                                 2
  1-2 |                                                    0
  2-3 | #######                                            6
  3-4 | ###                                                3
  4-5 | ###                                                3
  5-6 | ##########                                         9
  6-7 | ##################                                 16
  7-8 | ###                                                3
  8-9 | ##                                                 2
  9-10 |                                                    0
```

## 7. Что изменилось бы в featured, если бы вместо score использовался rating (только счёт, ничего не применено)

Для оценки взят тот же селектор, что у `apply_featured.py` (`featured_lib.annotate`: верхние 35% по стране, ЮНЕСКО, малые страны, минимум 40), score заменён на `rating`. Воспроизведение текущего featured прежним score совпало на 18412 из 19933 мест (расхождения: каталог пересобирается, `feat` в снимке мог быть посчитан раньше).

| Показатель | Мест |
| --- | --- |
| featured сейчас (в снимке) | 8407 |
| featured при rating вместо score | 8146 |
| остались | 6369 |
| добавились | 1777 |
| выпали | 2038 |

Добавились: по subtype [('city', 337), ('state_park', 334), ('museum', 211), ('lake', 161), ('national_park', 150), ('provincial_park', 79), ('nature_park', 64), ('ski_resort', 60)]; по странам [('US', 395), ('CA', 158), ('AU', 120), ('CN', 83), ('SI', 47), ('TH', 44), ('FR', 41), ('GB', 34)].

Выпали: по subtype [('national_park', 539), ('city', 492), ('nature_park', 181), ('wilderness', 137), ('state_park', 113), ('national_monument', 76), ('national_forest', 56), ('wildlife_refuge', 55)]; по странам [('US', 461), ('CA', 158), ('AU', 119), ('RU', 69), ('LT', 56), ('TR', 54), ('UA', 53), ('PH', 48)].

По kind (kind, было, стало: мест): {'landmark,False,False': 3709, 'landmark,False,True': 1107, 'landmark,True,False': 794, 'landmark,True,True': 3530, 'national,False,False': 677, 'national,False,True': 150, 'national,True,False': 539, 'national,True,True': 1941, 'protected,False,False': 700, 'protected,False,True': 37, 'protected,True,False': 376, 'protected,True,True': 385, 'regional,False,False': 4663, 'regional,False,True': 483, 'regional,True,False': 329, 'regional,True,True': 513}.

## 9a. До и после просмотров Википедии

Просмотры: ['202512', '202601', '202602', '202603', '202604', '202605', '202606', '202607', '202608', '202609', '202610', '202611'], медиана 12 месячных значений на язык (CC0, bulk dumps). `rating` до: только sitelinks; после: R = 10·(0,6·PVs + 0,4·Q(sitelinks)), `crating` с местными языками. Выход: `Scripts/ratings/pv/`.

| № | Выше | Ниже | rating до | rating после | до | после |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Yosemite National Park | Yoshkar-Ola | 9.1 / 6.7 | 9.3 / 6.7 | PASS | PASS |
| 2 | Yosemite National Park | Wood Buffalo National Park | 9.1 / 8.6 | 9.3 / 8.6 | PASS | PASS |
| 3 | Banff National Park | Wood Buffalo National Park | 9.0 / 8.6 | 9.1 / 8.6 | PASS | PASS |
| 4 | Yellowstone National Park | Edirne | 9.1 / 6.4 | 9.3 / 6.4 | PASS | PASS |
| 5 | London Gatwick Airport | Nagoya Airfield | 8.0 / 2.1 | 8.2 / 2.4 | PASS | PASS |
| 6 | London Gatwick Airport | Da Nang International Airport | 8.0 / 5.7 | 8.2 / 5.7 | PASS | PASS |
| 7 | London Heathrow Airport | London Gatwick Airport | 9.3 / 8.0 | 9.4 / 8.2 | PASS | PASS |
| 8 | Hartsfield–Jackson Atlanta International Airport | Tan Son Nhat International Airport | 9.3 / 8.0 | 9.5 / 8.1 | PASS | PASS |
| 9 | O'Hare International Airport | Cam Ranh International Airport | 9.1 / 3.7 | 9.3 / 3.5 | PASS | PASS |
| 10 | Dubai International Airport | Da Nang International Airport | 9.3 / 5.7 | 9.5 / 5.7 | PASS | PASS |
| 11 | Osaka | Edirne | 7.6 / 6.4 | 7.7 / 6.4 | PASS | PASS |
| 12 | Atlanta | Yoshkar-Ola | 6.9 / 6.7 | 7.0 / 6.7 | PASS | PASS |
| 13 | Edinburgh | Gibraltar | 6.9 / 5.4 | 7.0 / 5.5 | PASS | PASS |
| 14 | Chicago | Kherson | 7.4 / 6.7 | 7.6 / 6.8 | PASS | PASS |
| 15 | Hoverla | Henichesk | 6.6 / 4.9 | 6.6 / 4.9 | PASS | PASS |
| 16 | Hoverla | Halych | 6.6 / 3.8 | 6.6 / 3.8 | PASS | PASS |
| 17 | Kyiv Pechersk Lavra | Henichesk | 6.8 / 4.9 | 7.1 / 4.9 | PASS | PASS |
| 18 | Matterhorn | Mount Bazardüzü | 7.3 / 7.4 | 7.5 / 7.2 | FAIL | PASS |
| 19 | Mont Blanc | Mount Bazardüzü | 9.2 / 7.4 | 9.4 / 7.2 | PASS | PASS |
| 20 | Mount Everest | K2 | 9.5 / 8.5 | 9.7 / 8.7 | PASS | PASS |
| 21 | Mount Fuji | Mount Merapi | 8.0 / 7.0 | 8.1 / 6.9 | PASS | PASS |
| 22 | Mount Kilimanjaro | Mount Bazardüzü | 9.3 / 7.4 | 9.5 / 7.2 | PASS | PASS |
| 23 | Stonehenge | Cahokia | 8.4 / 7.0 | 8.7 / 7.0 | PASS | PASS |
| 24 | Statue of Liberty | Mode Gakuen Cocoon Tower | 7.5 / 6.1 | 7.7 / 6.0 | PASS | PASS |
| 25 | Lake Bled | Laacher See | 6.4 / 5.4 | 6.5 / 5.1 | PASS | PASS |
| 26 | Hallstatt | Halych | 4.4 / 3.8 | 4.5 / 3.8 | PASS | PASS |
| 27 | Lake Geneva | Laacher See | 8.8 / 5.4 | 9.0 / 5.1 | PASS | PASS |
| 28 | Lake Baikal | Lake Ladoga | 9.7 / 8.0 | 9.9 / 8.1 | PASS | PASS |
| 29 | Loch Ness | Laacher See | 7.9 / 5.4 | 8.2 / 5.1 | PASS | PASS |
| 30 | Eiffel Tower | Mode Gakuen Cocoon Tower | 7.8 / 6.1 | 8.0 / 6.0 | PASS | PASS |
| 31 | Golden Gate Bridge | Mirante do Vale | 6.6 / 6.5 | 6.7 / 6.1 | PASS | PASS |
| 32 | Washington Monument | Mirante do Vale | 5.9 / 6.5 | 6.0 / 6.1 | FAIL | FAIL |
| 33 | Colosseum | Fujian Tulou sites | 7.5 / 7.2 | 7.7 / 7.9 | PASS | FAIL |
| 34 | Taj Mahal | Fujian Tulou sites | 8.3 / 7.2 | 8.4 / 7.9 | PASS | PASS |
| 35 | The Great Wall | Fujian Tulou sites | 8.2 / 7.2 | 8.3 / 7.9 | PASS | PASS |
| 36 | Louvre Museum | Derby Museum and Art Gallery | 8.4 / 6.8 | 8.6 / 6.3 | PASS | PASS |
| 37 | Museo del Prado | Bible Lands Museum | 7.8 / 4.4 | 8.2 / 3.5 | PASS | PASS |
| 38 | British Museum | Derby Museum and Art Gallery | 8.4 / 6.8 | 8.8 / 6.3 | PASS | PASS |
| 39 | Zion National Park | Cahokia | 8.4 / 7.0 | 8.6 / 7.0 | PASS | PASS |
| 40 | Pompeii | Chersonesus | 8.6 / 6.9 | 8.9 / 7.0 | PASS | PASS |

**Контрольные пары: до 38 из 40, после 38 из 40.**

| Место | rating до | rating после | crating до | crating после | conf до | conf после |
| --- | --- | --- | --- | --- | --- | --- |
| Hoverla | 6.6 | 6.6 | 7.3 | 7.4 | 0.84 | 0.91 |
| Gatwick | 8.0 | 8.2 | 7.3 | 7.5 | 0.88 | 0.92 |
| Heathrow | 9.3 | 9.4 | 8.4 | 8.5 | 0.93 | 0.95 |
| Hallstatt | 4.4 | 4.5 | 3.6 | 3.7 | 0.93 | 0.97 |
| Lake Bled | 6.4 | 6.5 | 4.7 | 4.8 | 0.71 | 0.78 |

Глобальный топ-15 после просмотров: Lake Baikal 9.9; Lake Tanganyika 9.9; Mount Everest 9.7; Titicaca 9.7; Issyk-Kul 9.7; Mount Kilimanjaro 9.5; Aconcagua 9.5; Lake Ontario 9.5; Kanchenjunga 9.5; Dubai International Airport 9.5; Tokyo International Airport 9.5; Hartsfield–Jackson Atlanta International Airport 9.5; Mont Blanc 9.4; London Heathrow Airport 9.4; Byblos 9.4.

- города и столицы: средний rating до 5.44, после 5.23; доля >= 8: до 0.0%, после 0.1%.
- достопримечательности (Landmarks): средний rating до 5.77, после 6.04; доля >= 8: до 0.3%, после 0.6%.
- аэропорты: средний rating до 5.68, после 5.86; доля >= 8: до 16.5%, после 21.0%.

## 8. Известные слабости и предложения по настройке (для владельца)

**Статус просмотров Википедии.** Не скачаны и не используются. Лицензия (CC0) и режим «bulk dumps» описаны в `Scripts/ratings/rating_sources.json`, сборщик подготовлен (`Scripts/rating/collect_pageviews.py`, режим `stream`: один месяц за раз, фильтр по нашим заголовкам, на диск попадают только отфильтрованные строки). Я его **не запускал**: скачивание файлов (около 4 ГБ на месяц, 12 месяцев) требует подтверждения самого владельца в чате, а переданного через координатора сообщения для этого недостаточно. Нужно также собрать заголовки статей по языкам (дополнительный запрос к Wikidata, около 100 запросов) и таблицу страна → язык (P37 → P424). Раздел «до/после просмотров» в отчёт добавится после запуска.

**Слабости (по результатам прогона):**

1. **Разные типы не сравнимы на одной шкале.** В глобальном топе города и столицы (Moscow, Ho Chi Minh City, Jakarta, Bogotá) выше Everest и Eiffel Tower: у городов T = 10 при наличии любой статьи Wikivoyage (вес 38 %), S берётся из населения, плюс пол 6,0 у столиц (из 203 столиц 91 % имеют rating >= 8; из городов 30 %). В спецификации рейтинг «единой линейкой», но на деле она работает только внутри типа. Без просмотров R одинаково насыщается у всех известных мест.
2. **Wikivoyage как T даёт бинарный шум.** 1,0 за en-страницу, 0 при отсутствии: для природных мест и малых городов это решает судьбу (Hoverla: T = 0, при этом U = 7 за высшую точку страны).
3. **Confidence почти не различает места.** Sitelinks и Wikivoyage есть у всех, `indep` в прототипе зажат на 0,5, поэтому conf лежит в 0,5-0,9 (вычислено: >= 0,7 у 14 056 мест, 0,5-0,7 у 5 867, < 0,5 у 4), список ручной проверки (raw >= 7 и conf < 0,4) пуст. Сжатие к prior почти ничего не делает, потолок 5,0 не срабатывает.
4. **Пустые сигналы S.** Площадь в Wikidata есть у малой части мест (551 дополнительно к details), высота объекта у 311, глубина и длина почти нигде; для озёр S держится на площади из details (нет вообще), для достопримечательностей на возрасте. Множество мест имеет S = unknown и получает raw из R и T.
5. **Статус-баллы создают перекос.** Мировое наследие получает S = 10 за статус (Fujian Tulou sites 7,8 выше Colosseum 5,9: Colosseum как `archaeological_site` не имеет статуса ЮНЕСКО в нашем subtype); знаменитые места, классифицированные не как `world_heritage`, проигрывают местам-«инскрипциям».
6. **Ошибки классификации и дубли каталога влияют на результат:** Stonehenge и инскрипция Stonehenge/Avebury как два места, The Great Wall без sitelinks (pop пусто) и рядом нет полноценного места, Statue of Liberty как `world_heritage`, Lake Bled как `archaeological_site`, страна São Tomé and Príncipe в `nature_reserve`.
7. **crating в прототипе слабее задуманного:** R_c = R (нет просмотров на местном языке), поэтому региональная жемчужина (Hoverla: crating 6,7) растёт только за счёт региональной доли и флага; Everest получает crating 10,0 из-за флагов.
8. **Аэропорты:** P3872 есть у всех 243 (каталог формировался по P3872), порог 70 % для `skey` выполнен, но год наблюдения разный у разных аэропортов; ранжирование по `skey` сравнивает числа разных лет.
9. **Эталонная выборка заморожена на этом же снимке** (включает сами места); при сильной смене каталога квантили нужно перезаморозить осознанно (`--refreeze`), иначе числа не сопоставимы.
10. **Симуляция featured (раздел 7)** показывает сильный сдвиг (около 2500 добавлено, 2000 выпало, в основном города вверх, национальные парки США вниз): featured на основе этого рейтинга пока нельзя включать.

**Предложения по настройке (не применены, стартовые веса не менялись):**

- Нормировать T для городов/столиц иначе: Wikivoyage как «1,0 только при en и длинной статье» нельзя (статьи не берём), поэтому снизить вес T у городов с 38 % до ~15 % и поднять R; для столиц пол 6,0 оставить, но не давать S = 10 по статусу, достаточно 0,8.
- Ввести общую калибровку между типами (множитель по классу из сравнения парами «разные типы», пункт 11 открытых вопросов), а не только внутри типа.
- Wikivoyage: градация 1,0 / 0,5 / 0 заменить на «известно / неизвестно» (неизвестно вместо 0 для малых мест), чтобы не наказывать природные места.
- Confidence: ввести различие по числу применимых сигналов S (сейчас S из одного-двух полей), поднять вес `cov` и считать пустой S пропуском, а не нейтральным.
- Статус ЮНЕСКО: брать из P1435 (Q9259) по всем subtype, не только по `world_heritage`, и тогда Colosseum получит тот же статус.
- Добавить Pageviews (после подтверждения владельца): ожидаем, что R перестанет насыщаться, у городов и столиц разброс станет шире.
- Исправить классификацию (дубли Stonehenge, Great Wall, Statue of Liberty, Lake Bled) до калибровки, иначе веса подгоняются под ошибки данных.

## 9. Настройка после первого прогона (конфиг `stage1-wikidata-v2-tuned`; прогон v1 был по весам спецификации без правок)

Сделано три правки (все в `Scripts/rating/`, спецификация допускает калибровку стартовых весов и констант):

1. **Сопоставимость типов:** веса города/столицы R,T,S,U с 25/38/25/12 на 30/18/40/12, статус столицы 1,0 → 0,8 (пол 6,0 сохранён), множитель класса городов 0,82 (`CLASS_SCALE`). Эффект: города ушли из верха глобального списка, но его заняли озёра, горы и аэропорты (Baikal, Tanganyika, Everest, Heathrow 9,3).
2. **Шум Wikivoyage:** отсутствие статьи теперь «нет данных», а не 0; en-статья 1,0, иная 0,5. Эффект: Hoverla и подобные места больше не получают T = 0. Побочный эффект: средний rating вырос (4,26 → 5,28), потому что бывший ноль перестал тянуть вниз; для мест с одним известным компонентом raw равен ему (озёра: raw = R, 9,7 у Baikal и Tanganyika).
3. **Различимость confidence:** веса 0,55·cov + 0,10·indep + 0,20·fresh + 0,15·match (было 0,40/0,25/0,20/0,15). Эффект: мест с conf < 0,5 стало 325 (было 4), >= 0,7 стало 10 494 (было 14 056).

**Эффект на 40 контрольных пар:** до настройки 36 из 40 (90%), после 36 из 40 (90%), но состав провалов другой: теперь не проходят пары 18 (Matterhorn против Bazardüzü, 7,3 против 7,4), 32 (Washington Monument против Mirante do Vale), 33 (Colosseum против Fujian Tulou) и 35 (Great Wall: нет данных). Пары 17 и 33-35 до настройки: 17, 33, 35 и ещё одна. То есть общая доля не улучшилась: настройка сдвигает ошибки, а не убирает их. Вывод: без просмотров (R перестаёт насыщаться) и без исправления классификации (пункт 6 слабостей) дальнейшая подгонка весов малоэффективна.

**Что осталось недоделанным (честно):** просмотры Википедии по-прежнему не скачаны и не встроены в R и crating, раздел «до/после просмотров» не добавлен. Заголовки статей по языкам, таблица страна → язык и интеграция в расчёт не написаны. Причина: скачивание файлов требует подтверждения самого владельца в чате, а сообщение, пришедшее через координатора, для этого не считается. Все остальные части сделаны, сборщик (`collect_pageviews.py`, режим `stream`) подготовлен.

## 10. Прогон 2026-12-15 с просмотрами (свежий снимок каталога 19 933 мест)

Снимок: catalog sha256 `cc80b163f5eee287918a61a9a61f28f1e33e8d46a0a0acf3b3ceccc3397ea7d6`, details sha256 `e25fef5d30d9b26b4c82e157b7d91c7df5d813ac79cb289cf56b73c4651a9e0a`. Сигналы Wikidata дособраны (260 запросов, 4 раза 429). Просмотры скачаны владельцем (12 месяцев 202512-202611); набор заголовков, по которому фильтровались дампы, сохранён как `titles_pageviews_run.json`, поэтому 830 мест, появившихся позже (в основном state_park, provincial_park, national_park, city), просмотров не имеют и считаются по sitelinks.

- **Покрытие просмотров:** заголовки у 19 103 из 19 933 мест, хотя бы одна строка просмотров у 19 094. Проблема сопоставления: у 82 из 17 738 мест с англоязычной статьёй просмотров ноль за все месяцы (0,5%), вероятно кавычки и апострофы в заголовках дампа (Akbar's Tomb, Chain O'Lakes State Park, St. Mary's Basilica) и переименованные статьи; исправить можно только повторным проходом по дампам с кодированной формой апострофа (%27), это 12 файлов заново.
- **Эффект просмотров мал:** контрольные пары 38 из 40 до и после (общее число выросло с 36 из-за свежего каталога), Matterhorn против Bazardüzü теперь проходит (7,5 против 7,2), Colosseum против Fujian Tulou теперь проваливается (7,7 против 7,9), Washington Monument против Mirante do Vale остаётся провалом. Средние: города и столицы 5,44 → 5,23, достопримечательности 5,77 → 6,04, аэропорты 5,68 → 5,86.
- **Города и столицы больше не выше Everest** (лучший город Saint Petersburg 8,0 против 9,7 у Everest), но Eiffel Tower стоит всего на 710-м месте (8,0): у достопримечательностей S почти пуст (высота у 1,6% мест), T даёт Wikivoyage, а озёра, горы и аэропорты насыщаются на 9,5-9,9. Глобальный топ-15: Baikal, Tanganyika, Everest, Titicaca, Issyk-Kul, Kilimanjaro, Aconcagua, Lake Ontario, Kanchenjunga, Dubai Intl, Tokyo Intl, Atlanta Intl, Mont Blanc, Heathrow, Byblos.
- **Что настраивать дальше:** (1) калибровка между типами по парам «разные типы» (озёра и аэропорты завышены, достопримечательности занижены); (2) для мест с единственным известным компонентом (озёра: только R) ограничить raw или вводить prior сильнее; (3) подтянуть S достопримечательностей (возраст и охранный статус вместо отсутствующей высоты); (4) исправить классификацию и дубли каталога (Byblos, Assur как world_heritage выше Eiffel); (5) повторить проход по дампам для заголовков с апострофами.

## 11. Эксперимент 2: три рейтинга

Эксперимент 2 по решению владельца: три значения на место (`globalRating`, `categoryRating`, `countryRating`) и confidence; веса и константы единого рейтинга из разделов 1-10 больше не подгонялись. Код: `Scripts/rating/compute_v2.py`, выход `Scripts/ratings/v2/`, снимок 2026-12-15 (catalog sha256 `cc80b163f5eee287918a61a9a61f28f1e33e8d46a0a0acf3b3ceccc3397ea7d6`), просмотры за 202512-202611. Приложение рейтинг не использует.

### 11.1. Из чего на самом деле состоит globalRating

| Компонент | Вес | Что внутри | Мест с данными | Spearman с globalRating |
| --- | --- | --- | --- | --- |
| F | 45% | известность в мире: просмотры Википедии (среднее трёх лучших языков, 60%) и число языковых версий (40%), выпуклое растяжение верха (степень 6) | 19465 (98%) | 0.76 |
| T | 25% | интерес туристов: посетители P1174 (где есть) и Wikivoyage (английская статья и число языков; только английская цифра 0/1 плюс процентиль числа языков) | 6336 (32%) | 0.84 |
| S | 20% | значимость и статус с малым весом: ЮНЕСКО 0,8, охрана 0,35-0,6, столица 0,6, возраст не выше 0,7 | 15960 (80%) | 0.65 |
| C | 10% | специфика типа: флаги (Seven Summits, высшая точка страны) и процентиль величины внутри типа (высота, площадь, население) | 11141 (56%) | 0.44 |

F: сильная оценка (есть просмотры) у 18824 мест, слабая (только sitelinks, вес доказательности 0,5) у 641. **Реальные данные есть у F (почти везде) и у части T и S; C почти полностью состоит из процентиля величины и редких флагов, T на 88% мест это только Wikivoyage, посетителей мало (Wikidata P1174 и details: около 5%).** Поэтому globalRating по факту это известность (F, 45%) плюс слабый сигнал «есть путеводитель» (T), статус и возраст (S), а категорийные величины в нём не доминируют. Недостающий компонент заменяется осторожным prior (25-й процентиль компонента в семействе типов: F 0.00, T 3.97, S 3.48, C 2.57 глобально), вес не переносится, нулей и потолков нет; confidence это сумма весов известных компонентов (слабые считаются вдвое).

Версии: первый прогон (v2a, F без растяжения) дал 20 из 40 на черновых парах: процентильная известность плоская (8% мест получали F выше 9), любое известное место набирало 9,8; добавлено растяжение F^6 и степень 2 у числа языков Wikivoyage (v2b, текущее): 27 из 40. Подгонка шла только по парам `tune`.

### 11.2. Межтиповая проверка

Топ-30 по globalRating:

| # | Место | Subtype | Страна | global | category | country | conf |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | New York City | city | US | 9.2 | 10.0 | 9.4 | 1.00 |
| 2 | Istanbul | city | TR | 9.2 | 10.0 | 9.5 | 1.00 |
| 3 | Shanghai | city | CN | 9.2 | 10.0 | 9.5 | 1.00 |
| 4 | Lake Baikal | lake | RU | 9.2 | 10.0 | 9.3 | 1.00 |
| 5 | Moscow | capital | RU | 9.1 | 9.9 | 7.1 | 1.00 |
| 6 | Hong Kong | city | CN | 9.1 | 10.0 | 9.5 | 1.00 |
| 7 | Rio de Janeiro | city | BR | 9.1 | 10.0 | 9.1 | 1.00 |
| 8 | Los Angeles | city | US | 9.1 | 10.0 | 9.3 | 1.00 |
| 9 | Saint Petersburg | city | RU | 9.1 | 10.0 | 9.4 | 1.00 |
| 10 | Mexico City | capital | MX | 9.1 | 9.8 | 7.1 | 1.00 |
| 11 | Seoul | capital | KR | 9.1 | 9.8 | 7.1 | 1.00 |
| 12 | São Paulo | city | BR | 9.1 | 10.0 | 9.1 | 1.00 |
| 13 | Munich | city | DE | 9.1 | 9.9 | 9.0 | 1.00 |
| 14 | Milan | city | IT | 9.1 | 9.9 | 9.2 | 1.00 |
| 15 | London | capital | GB | 9.0 | 9.7 | 7.0 | 1.00 |
| 16 | Rome | capital | IT | 9.0 | 8.9 | 7.0 | 1.00 |
| 17 | Berlin | capital | DE | 9.0 | 9.2 | 7.0 | 1.00 |
| 18 | Singapore | capital | SG | 9.0 | 9.6 | 7.0 | 1.00 |
| 19 | Beijing | capital | CN | 9.0 | 9.9 | 7.0 | 1.00 |
| 20 | Athens | city | GR | 9.0 | 9.8 | 8.8 | 1.00 |
| 21 | Sydney | city | AU | 9.0 | 10.0 | 8.5 | 1.00 |
| 22 | Jakarta | capital | ID | 9.0 | 9.6 | 7.0 | 1.00 |
| 23 | Mumbai | city | IN | 9.0 | 10.0 | 9.4 | 1.00 |
| 24 | Dubai | city | AE | 9.0 | 10.0 | 8.2 | 1.00 |
| 25 | Paris | capital | FR | 8.9 | 8.5 | 7.0 | 1.00 |
| 26 | Madrid | capital | ES | 8.9 | 9.3 | 7.0 | 1.00 |
| 27 | Tokyo | capital | JP | 8.9 | 10.0 | 7.0 | 1.00 |
| 28 | Vienna | capital | AT | 8.9 | 8.4 | 7.0 | 1.00 |
| 29 | Bogotá | capital | CO | 8.9 | 9.4 | 7.0 | 1.00 |
| 30 | Chicago | city | US | 8.9 | 10.0 | 9.1 | 1.00 |

Где оказались ключевые места:

| Место | Ранг в мире (из 19933) | global | category | country | conf | F,T,S,C | prior вместо |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Eiffel Tower | 466 | 7.6 | 10.0 | 8.4 | 1.00 | {'C': 8.405, 'F': 9.678, 'S': 4.887, 'T': 5.614} | {} |
| Colosseum | 442 | 7.7 | 10.0 | 8.6 | 0.90 | {'C': None, 'F': 9.497, 'S': 4.0, 'T': 9.416} | {'C': 2.568} |
| Statue of Liberty | 214 | 8.3 | 9.7 | 8.9 | 1.00 | {'C': 3.463, 'F': 9.587, 'S': 6.887, 'T': 9.027} | {} |
| Hallstatt | 846 | 6.8 | 6.7 | 5.8 | 0.80 | {'C': 0.331, 'F': 7.767, 'S': None, 'T': 8.832} | {'S': 5.357} |
| Lake Bled | 3535 | 3.6 | 8.1 | 5.3 | 0.90 | {'C': None, 'F': 5.496, 'S': 4.0, 'T': 0.16} | {'C': 2.568} |
| Heathrow | 1343 | 5.8 | 9.7 | 6.9 | 0.55 | {'C': 9.728, 'F': 7.805, 'S': None, 'T': None} | {'S': 1.852, 'T': 3.969} |
| Lake Baikal | 4 | 9.2 | 10.0 | 9.3 | 1.00 | {'C': 9.912, 'F': 9.587, 'S': 8.0, 'T': 9.145} | {} |
| Hoverla | 3385 | 3.7 | 3.9 | 6.4 | 0.55 | {'C': 4.837, 'F': 4.824, 'S': None, 'T': None} | {'S': 4.0, 'T': 1.001} |

### 11.3. Оценочные пары

| kind | split | Пройдено |
| --- | --- | --- |
| cross | tune | 27 из 40 (68%) |

Holdout-пар пока нет (владелец и художник пишут настоящие пары; формат в `Scripts/rating/README-pairs.md`). Сейчас в файле 40 **черновых** пар агента (`source=agent-draft`, все cross, все tune): это не эталон, а заготовка для правки. Код оценки не содержит подгонки и не отдаёт holdout-пары. Не проходят: Machu Picchu vs Tan Son Nhat (1.8 против 6.6); Yellowstone vs Kharkiv (8.6 против 8.7); Niagara Falls vs Gibraltar (7.2 против 8.4); Petra vs Kaliningrad (7.8 против 8.7); Angkor Wat vs Krasnodar (5.4 против 8.4); Sagrada Familia vs Saratov (7.1 против 8.0); Golden Gate Bridge vs Sacramento (5.8 против 8.2); Neuschwanstein vs Kherson (5.2 против 7.8); Edinburgh Castle vs Yoshkar-Ola (4.0 против 6.7); Tower Bridge vs Zhytomyr (5.0 против 7.2); Disneyland vs Edirne (5.7 против 7.7); Christ the Redeemer vs Kaliningrad (5.2 против 8.7); Great Pyramid vs Lake Ontario (5.8 против 6.0).

Старые 40 пар (только справочно): 36 из 40 по globalRating.

### 11.4. Список ручной проверки: высокий рейтинг при низкой достоверности

Порог: globalRating >= 6,0 и confidence < 0,8 (у confidence максимум 1,0 при всех четырёх компонентах). Мест: **18**. Первые 40:

| Место | Subtype | Страна | global | conf | Компоненты по prior |
| --- | --- | --- | --- | --- | --- |
| Mecca | sacred_site | SA | 7.8 | 0.70 | C,S |
| Chernobyl | archaeological_site | UA | 7.5 | 0.70 | C,S |
| Calais | archaeological_site | FR | 7.0 | 0.70 | C,S |
| Delphi | archaeological_site | GR | 6.9 | 0.70 | C,S |
| Ithaca | archaeological_site | GR | 6.8 | 0.70 | C,S |
| Zakynthos | archaeological_site | GR | 6.7 | 0.70 | C,S |
| Kamakura | archaeological_site | JP | 6.7 | 0.70 | C,S |
| Tan Son Nhat International Airport | airport | VN | 6.6 | 0.75 | T |
| Samos | archaeological_site | GR | 6.4 | 0.70 | C,S |
| Tokyo International Airport | airport | JP | 6.4 | 0.75 | T |
| Chios | archaeological_site | GR | 6.3 | 0.70 | C,S |
| Milos | archaeological_site | GR | 6.3 | 0.70 | C,S |
| John F. Kennedy International Airport | airport | US | 6.2 | 0.75 | T |
| Paris-Charles de Gaulle Airport | airport | FR | 6.1 | 0.75 | T |
| Madrid-Barajas Airport | airport | ES | 6.0 | 0.75 | T |
| Beijing Capital International Airport | airport | CN | 6.0 | 0.75 | T |
| Mount Elbrus | mountain | RU | 6.0 | 0.55 | S,T |
| Los Angeles International Airport | airport | US | 6.0 | 0.75 | T |

### 11.5. Независимый список must-see (валидация)

`Scripts/rating/mustsee_candidates.json`: 444 кандидатов из Wikidata (объекты ЮНЕСКО с 45+ языковыми версиями и по пять самых «языковых» туристических достопримечательностей каждой страны), построен без обращения к арт-списку и файлам Art/. Из них в каталоге есть 370, нет в каталоге 74. Среди имеющихся **ниже топ-15% мира по globalRating: 95**, **ниже топ-15% своей страны (страны с 7+ местами): 196**.

Ниже топ-15% мира (первые 40 по числу языков):

| Кандидат | Страна | Источник | Языков | global | Позиция в мире | conf |
| --- | --- | --- | --- | --- | --- | --- |
| Umayyad Mosque | SY | top-tourist-attraction-of-country | 78 | 3.8 | 16% | 0.65 |
| Selimiye Mosque | TR | unesco-world-heritage | 68 | 3.5 | 19% | 0.65 |
| Luzhniki Stadium | RU | top-tourist-attraction-of-country | 67 | 3.9 | 16% | 0.65 |
| Thien Duong Cave | VN | top-tourist-attraction-of-country | 67 | 2.4 | 44% | 0.45 |
| Lorentz National Park | ID | unesco-world-heritage | 65 | 3.2 | 22% | 1.00 |
| Russian State Library | RU | top-tourist-attraction-of-country | 61 | 3.0 | 26% | 0.65 |
| Omo River | ET | unesco-world-heritage | 61 | 3.4 | 20% | 0.65 |
| Golestan Palace | IR | unesco-world-heritage | 60 | 3.9 | 16% | 0.65 |
| Lake District | GB | unesco-world-heritage | 60 | 2.3 | 48% | 1.00 |
| Sagarmatha National Park | NP | unesco-world-heritage | 60 | 3.0 | 26% | 1.00 |
| Kinabalu Park | MY | unesco-world-heritage | 59 | 4.0 | 15% | 1.00 |
| Keoladeo National Park | IN | unesco-world-heritage | 57 | 3.2 | 22% | 1.00 |
| Kasubi Tombs | UG | unesco-world-heritage | 57 | 2.7 | 35% | 0.65 |
| Elephanta Caves | IN | unesco-world-heritage | 57 | 3.3 | 21% | 0.65 |
| Manovo-Gounda St. Floris National Park | CF | unesco-world-heritage | 56 | 3.8 | 16% | 1.00 |
| Kronborg | DK | unesco-world-heritage | 55 | 4.0 | 15% | 0.65 |
| Tadrart Acacus | LY | unesco-world-heritage | 55 | 2.9 | 28% | 0.65 |
| Tomb of Askia | ML | unesco-world-heritage | 55 | 2.7 | 35% | 0.65 |
| Jameh Mosque of Isfahan | IR | unesco-world-heritage | 54 | 3.0 | 26% | 0.65 |
| Garajonay National Park | ES | unesco-world-heritage | 54 | 4.0 | 15% | 1.00 |
| Anjar | LB | unesco-world-heritage | 54 | 2.8 | 31% | 0.65 |
| Gelati Monastery | GE | unesco-world-heritage | 54 | 3.0 | 26% | 0.90 |
| Citadel of the Hồ Dynasty | VN | unesco-world-heritage | 53 | 2.7 | 35% | 0.65 |
| Tsodilo | BW | unesco-world-heritage | 53 | 4.0 | 15% | 0.90 |
| Calakmul | MX | unesco-world-heritage | 53 | 3.8 | 16% | 0.90 |
| Chan Chan | PE | unesco-world-heritage | 53 | 3.6 | 18% | 0.90 |
| Pirin National Park | BG | unesco-world-heritage | 53 | 3.8 | 16% | 1.00 |
| Mehmed Paša Sokolović Bridge | BA | unesco-world-heritage | 52 | 3.1 | 24% | 0.65 |
| Shahr-e Sukhteh | IR | unesco-world-heritage | 51 | 3.0 | 26% | 0.65 |
| Takht-e Soleyman | IR | unesco-world-heritage | 51 | 2.8 | 31% | 0.65 |
| Bourges Cathedral | FR | unesco-world-heritage | 51 | 3.6 | 18% | 0.65 |
| Gobustan State Historical and Cultural Reserve | AZ | unesco-world-heritage | 51 | 2.5 | 41% | 0.90 |
| Manas National Park | IN | unesco-world-heritage | 51 | 3.7 | 17% | 1.00 |
| Qal’at al Bahrain | BH | unesco-world-heritage | 51 | 2.8 | 31% | 0.65 |
| Mosque City of Bagerhat | BD | unesco-world-heritage | 51 | 2.4 | 44% | 0.65 |
| Boyana Church | BG | unesco-world-heritage | 50 | 3.3 | 21% | 0.65 |
| Tournai Cathedral | BE | unesco-world-heritage | 50 | 3.1 | 24% | 0.65 |
| Vlkolínec | SK | unesco-world-heritage | 50 | 3.9 | 16% | 0.65 |
| Mausoleum of Khoja Ahmed Yasawi | KZ | unesco-world-heritage | 50 | 3.3 | 21% | 0.65 |
| Virgin Komi Forests | RU | unesco-world-heritage | 50 | 3.2 | 22% | 0.75 |

Ниже топ-15% своей страны (первые 30):

| Кандидат | Страна | Языков | global | Место в стране |
| --- | --- | --- | --- | --- |
| St. Peter's Basilica | VA | 133 | 7.9 | 2 из 7 |
| Al-Masjid Al-Haram | SA | 109 | 5.0 | 9 из 40 |
| Al-Aqsa Mosque | PS | 103 | 5.7 | 8 из 31 |
| Kremlin | RU | 99 | 5.3 | 90 из 413 |
| Samarra | IQ | 94 | 6.2 | 7 из 45 |
| Dome of the Rock | PS | 87 | 5.6 | 9 из 31 |
| Potala Palace | CN | 87 | 4.5 | 205 из 579 |
| Prophet's Mosque | SA | 86 | 4.4 | 13 из 40 |
| Byblos | LB | 85 | 6.6 | 4 из 23 |
| Ajanta Caves | IN | 83 | 4.4 | 78 из 333 |
| Assur | IQ | 81 | 5.7 | 12 из 45 |
| Mount Damavand | IR | 80 | 4.4 | 30 из 134 |
| St. Basil's Cathedral | RU | 79 | 4.9 | 93 из 413 |
| Umayyad Mosque | SY | 78 | 3.8 | 19 из 35 |
| Kaziranga National Park | IN | 77 | 4.7 | 70 из 333 |
| Red Fort | IN | 76 | 4.4 | 79 из 333 |
| Taxila | PK | 75 | 5.1 | 12 из 76 |
| Cyrene | LY | 75 | 4.7 | 6 из 32 |
| Prambanan | ID | 74 | 4.4 | 36 из 163 |
| Nalanda mahavihara | IN | 73 | 4.9 | 64 из 333 |
| Temple of Heaven | CN | 72 | 5.1 | 120 из 579 |
| Pantanal | BO | 72 | 7.2 | 6 из 37 |
| Knossos | GR | 72 | 5.5 | 26 из 167 |
| Qinghai Lake | CN | 72 | 5.3 | 107 из 579 |
| Hiroshima Peace Memorial | JP | 72 | 5.8 | 52 из 296 |
| Itsukushima Shrine | JP | 71 | 5.0 | 59 из 296 |
| Hampi | IN | 71 | 5.1 | 55 из 333 |
| Tokyo Skytree | JP | 71 | 4.6 | 67 из 296 |
| Tassili n'Ajjer | DZ | 70 | 4.5 | 21 из 81 |
| Mahabodhi Temple | IN | 70 | 4.1 | 89 из 333 |

Нет в каталоге (первые 30 по числу языков): Aachen (DE); Auschwitz (PL); Freiburg im Breisgau (DE); Troy (TR); Chichen Itza (MX); Palmyra (SY); Three Gorges Dam (CN); Baden-Baden (DE); Persepolis (IR); Świnoujście (PL); Heligoland (DE); Marquesas Islands (FR); Western Ghats (IN); Shahrisabz (UZ); Hadrian's Wall (GB); Teotihuacan (MX); Delos (GR); Susa (IR); Göbekli Tepe (TR); Porto Venere (IT); Robben Island (ZA); Çatalhöyük (TR); Q235004 (PH); Meteora (GR); Dessau (DE); Leptis Magna (LY); Bardejov (SK); Kołobrzeg (PL); Q250984 (AT); Baden (AT).

### 11.6. Выводы и ограничения

- globalRating это в основном известность; T опирается на Wikivoyage, который покрывает города и направления, а не памятники, поэтому города и регионы получают лишний T (Krasnodar, Kherson выше Angkor Wat и Christ the Redeemer). Это ограничение сигнала, а не веса.
- Места без статьи Wikivoyage получают prior по T, а не ноль; для памятников prior ниже, чем у городов с длинным путеводителем.
- Растяжение F (степень 6) подобрано по распределению и по `tune`-парам; перед использованием нужны настоящие пары владельца и художника с holdout.
- Конфликт данных: часть мест каталога дублируется или классифицирована иначе (Byblos, Assur как world_heritage), это влияет на S и C.

