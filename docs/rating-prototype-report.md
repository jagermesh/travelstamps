# Прототип рейтинга (этап 1): отчёт для ревью владельца

Статус: **офлайн-прототип, ничего не применено**. `catalog.json`, `details.json`, `geo.json`, приложение и существующие скрипты не изменены. Спецификация: `docs/catalog-algorithms-final.md` (разделы 3-5, 7, ревизия 2). Все числа ниже посчитаны скриптами `Scripts/rating/` по снимку входов.

## Снимок входов

| Параметр | Значение |
| --- | --- |
| catalog.json sha256 | `4d4ebcc7b838576d27880135048123867f35cfca32f08e687b76391543dda0a4` |
| details.json sha256 | `de90f785dba69228c46b5c7b55ecf6bda484454aaf1351f1b368b45f1213b765` |
| мест в снимке | 19938 |
| дата входных сигналов (Wikidata) | 2026-12-14 |
| версия конфига / референса | stage1-wikidata-v1 / v1 (заморожен на том же снимке) |
| источники | только Wikidata (CC0, SPARQL) плюс поля catalog/details; просмотры Википедии не используются |
| сигналы собраны полностью | да |
| overrides.json применён | нет (файла нет) |

## 1. Покрытие данных

Покрытие по сигналам (из 19938 мест):

| Сигнал | Мест | Доля |
| --- | --- | --- |
| Seven Summits / восьмитысячники | 23 | 0.1% |
| sitelinks получены | 19938 | 100.0% |
| высота (details) | 2687 | 13.5% |
| высота над уровнем моря P2044 | 235 | 1.2% |
| высота объекта P2048 | 311 | 1.6% |
| высшая точка страны P610 | 82 | 0.4% |
| глубина P4511 | 450 | 2.3% |
| год основания (details) | 9265 | 46.5% |
| год основания P571 (Wikidata) | 148 | 0.7% |
| длина P2043 | 100 | 0.5% |
| заметность P2660 | 186 | 0.9% |
| население P1082 | 3606 | 18.1% |
| официальный сайт (details) | 8244 | 41.3% |
| охранный статус P1435 | 3890 | 19.5% |
| пассажиры P3872 | 248 | 1.2% |
| площадь (details) | 7341 | 36.8% |
| площадь P2046 (Wikidata) | 551 | 2.8% |
| посетители (details.annualVisitors) | 466 | 2.3% |
| посетители P1174 (Wikidata) | 765 | 3.8% |
| статья в Wikivoyage (en) | 4557 | 22.9% |
| статья в Wikivoyage (любой язык) | 5953 | 29.9% |
| статья в Википедии (>=1) | 19461 | 97.6% |

Сверка: число статей Википедии из Wikidata совпадает с `pop` каталога у 4949 из 19938 мест (расхождения: каталог собран раньше, слияния и удаления sitelinks, исключена abstract.wikipedia).

**Аэропорты: пассажиры P3872 есть у 243 из 243 (100.0%).** Порог покрытия для `skey` по спецификации 70%: выполнен.


Покрытие по типам (доля мест, где сигнал присутствует; `sl`: R; `wv`: Wikivoyage известен; остальные: сигналы S и T). Сигнал, неприменимый к типу, не показан; «status/summit/highpoint» это флаги, не измерения.

| Тип (family) | Мест | Средняя достоверность | Запасное значение | Покрытие сигналов |
| --- | --- | --- | --- | --- |
| regional_park | 5987 | 0.70 | 0 | age 64%, area 39%, sl 96%, visitors 0%, wv 96% |
| city | 3772 | 0.78 | 11 | population 90%, sl 100%, wv 100% |
| national_park | 3291 | 0.74 | 0 | area 81%, sl 98%, visitors 3%, wv 98% |
| protected_other | 1395 | 0.70 | 0 | area 58%, sl 100%, visitors 8%, wv 100% |
| world_heritage | 1085 | 0.67 | 0 | age 17%, sl 90%, visitors 4%, wv 90% |
| museum | 724 | 0.66 | 0 | age 1%, sl 100%, visitors 41%, wv 100% |
| attraction | 584 | 0.69 | 0 | age 67%, height 46%, sl 100%, visitors 4%, wv 100% |
| lake | 538 | 0.86 | 0 | area 97%, depth 84%, sl 100%, wv 100% |
| historic | 493 | 0.70 | 0 | age 55%, sl 100%, visitors 10%, wv 100% |
| other:beach | 288 | 0.70 | 0 | length 24%, sl 100%, visitors 0%, wv 100% |
| other:ski_resort | 244 | 0.75 | 0 | sl 100%, visitors 0%, wv 100% |
| airport | 243 | 0.77 | 0 | passengers 100%, sl 100% |
| mountain | 237 | 0.85 | 0 | elevation 99%, prominence 78%, sl 100%, wv 100% |
| capital | 203 | 0.81 | 0 | population 99%, sl 100%, wv 100% |
| other:cave | 167 | 0.69 | 0 | length 18%, sl 100%, visitors 2%, wv 100% |
| other:theme_park | 154 | 0.73 | 0 | age 64%, area 23%, sl 100%, visitors 40%, wv 100% |
| other:sacred_site | 146 | 0.74 | 0 | age 55%, sl 100%, visitors 3%, wv 100% |
| other:zoo | 141 | 0.76 | 0 | age 94%, area 43%, sl 100%, visitors 26%, wv 100% |
| other:dive_site | 100 | 0.74 | 0 | sl 100%, visitors 0%, wv 100% |
| other:garden | 92 | 0.75 | 0 | age 87%, area 52%, sl 100%, visitors 7%, wv 100% |
| other:lighthouse | 54 | 0.78 | 0 | age 93%, height 81%, sl 100%, visitors 2%, wv 100% |

## 2. Старый порядок (`pop`) и новый (`rating`)

Старый порядок: `pop` по убыванию, затем имя и id. Новый: `rating` по убыванию, затем `pop`, затем id (спецификация 3.4). Списки стран (GB, UA, US) упорядочены по `crating` для этой страны (Home scope). Airports: `skey` (пассажиры), затем `rating`. В списки входят все места (featured и нет). Колонка «Было» это место в этом же списке по `pop`.

### Global (все места) (мест в списке: 19938)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Moscow | RU | capital | 339 | 9.2 | 7.1 | 0.83 | 5 |
| 2 | Ho Chi Minh City | VN | city | 258 | 9.2 | 8.9 | 0.83 | 44 |
| 3 | Jakarta | ID | capital | 252 | 9.2 | 7.1 | 0.83 | 47 |
| 4 | Bogotá | CO | capital | 285 | 9.1 | 7.1 | 0.83 | 23 |
| 5 | Saint Petersburg | RU | city | 273 | 9.1 | 9.4 | 0.83 | 33 |
| 6 | Mount Everest | CN,NP | mountain | 238 | 9.1 | 10.0 | 0.88 | 63 |
| 7 | Dubai | AE | city | 219 | 9.1 | 8.2 | 0.83 | 90 |
| 8 | Kuala Lumpur | MY | capital | 214 | 9.1 | 7.4 | 0.83 | 99 |
| 9 | Melbourne | AU | city | 211 | 9.1 | 8.6 | 0.83 | 103 |
| 10 | Hanoi | VN | capital | 203 | 9.1 | 7.1 | 0.83 | 117 |
| 11 | Addis Ababa | ET | capital | 200 | 9.1 | 7.0 | 0.83 | 122 |
| 12 | Lake Baikal | RU | lake | 187 | 9.1 | 9.2 | 0.88 | 162 |
| 13 | İzmir | TR | city | 165 | 9.1 | 9.4 | 0.83 | 235 |
| 14 | Chennai | IN | city | 163 | 9.1 | 9.3 | 0.83 | 249 |
| 15 | Lake Tanganyika | BI,CD | lake | 151 | 9.1 | 7.4 | 0.88 | 318 |
| 16 | Hyderabad | IN | city | 149 | 9.1 | 9.3 | 0.83 | 335 |
| 17 | London | GB | capital | 357 | 9.0 | 7.0 | 0.81 | 2 |
| 18 | Rome | IT | capital | 344 | 9.0 | 7.0 | 0.83 | 4 |
| 19 | Berlin | DE | capital | 334 | 9.0 | 7.0 | 0.83 | 6 |
| 20 | Singapore | SG | capital | 333 | 9.0 | 7.0 | 0.81 | 7 |
| 21 | Madrid | ES | capital | 307 | 9.0 | 7.0 | 0.83 | 11 |
| 22 | Tokyo | JP | capital | 305 | 9.0 | 7.0 | 0.81 | 12 |
| 23 | Hong Kong | CN | city | 304 | 9.0 | 9.4 | 0.80 | 13 |
| 24 | Rio de Janeiro | BR | city | 303 | 9.0 | 9.0 | 0.80 | 14 |
| 25 | Istanbul | TR | city | 290 | 9.0 | 9.3 | 0.80 | 19 |
| 26 | Sydney | AU | city | 267 | 9.0 | 8.1 | 0.80 | 36 |
| 27 | Cairo | EG | city | 262 | 9.0 | 9.1 | 0.80 | 38 |
| 28 | São Paulo | BR | city | 256 | 9.0 | 9.0 | 0.80 | 45 |
| 29 | Ankara | TR | capital | 245 | 9.0 | 7.0 | 0.81 | 52 |
| 30 | Damascus | SY | city | 243 | 9.0 | 8.7 | 0.83 | 54 |

Общих мест в старом и новом топ-30: 11 из 30. Вышли из старого топ-30 (было): Paris (1); Vatican City (3); New York City (8); Monaco (9); Beijing (10); Jerusalem (15); Washington, D.C. (16); Vienna (17); Helsinki (18); Athens (20); Warsaw (21); Amsterdam (22); Edirne (24); Chicago (25); Los Angeles (26).

### GB (Home, по crating) (мест в списке: 308)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Cairngorms National Park | GB | national_park | 32 | 7.4 | 9.0 | 0.75 | 131 |
| 2 | Loch Lomond and The Trossachs National Park | GB | national_park | 28 | 7.2 | 8.7 | 0.75 | 150 |
| 3 | Birmingham | GB | city | 164 | 8.5 | 8.6 | 0.77 | 5 |
| 4 | Giant's Causeway | GB | world_heritage | 75 | 8.1 | 8.6 | 0.67 | 26 |
| 5 | Stonehenge | GB | monument | 136 | 7.6 | 8.5 | 0.73 | 9 |
| 6 | Bannau Brycheiniog National Park | GB | national_park | 26 | 7.1 | 8.4 | 0.75 | 162 |
| 7 | Cardiff | GB | city | 164 | 8.4 | 8.3 | 0.80 | 6 |
| 8 | Jurassic Coast | GB | world_heritage | 44 | 7.8 | 8.3 | 0.67 | 77 |
| 9 | New Lanark | GB | world_heritage | 42 | 7.8 | 8.3 | 0.67 | 82 |
| 10 | Belfast | GB | city | 164 | 8.4 | 8.2 | 0.80 | 4 |
| 11 | Ben Nevis | GB | mountain | 78 | 7.1 | 8.2 | 0.88 | 21 |
| 12 | London Heathrow Airport | GB | airport | 98 | 8.6 | 8.1 | 0.81 | 13 |
| 13 | Saltaire | GB | world_heritage | 37 | 7.7 | 8.1 | 0.67 | 100 |
| 14 | Pembrokeshire Coast National Park | GB | national_park | 25 | 7.0 | 8.0 | 0.75 | 170 |
| 15 | Northumberland National Park | GB | national_park | 25 | 7.0 | 8.0 | 0.75 | 168 |
| 16 | Edinburgh | GB | city | 192 | 8.3 | 7.9 | 0.77 | 3 |
| 17 | Loch Ness | GB | lake | 80 | 7.5 | 7.9 | 0.88 | 20 |
| 18 | Grytviken | AR,GB | city | 59 | 8.2 | 7.7 | 0.70 | 39 |
| 19 | Eryri National Park | GB | national_park | 18 | 6.9 | 7.6 | 0.75 | 211 |
| 20 | Lake District | GB | world_heritage | 60 | 7.3 | 7.5 | 0.75 | 36 |
| 21 | Loch Lomond | GB | lake | 55 | 7.3 | 7.5 | 0.88 | 45 |
| 22 | Old and New Towns of Edinburgh | GB | world_heritage | 0 | 7.3 | 7.5 | 0.51 | 307 |
| 23 | Canterbury Cathedral, St Augustine's Abbey, and St Martin's Church | GB | world_heritage | 0 | 7.3 | 7.5 | 0.51 | 304 |
| 24 | Studley Royal Park including the Ruins of Fountains Abbey | GB | world_heritage | 0 | 7.3 | 7.5 | 0.51 | 308 |
| 25 | Maritime Greenwich | GB | world_heritage | 0 | 7.3 | 7.5 | 0.51 | 306 |
| 26 | British Museum | GB | museum | 110 | 5.5 | 7.4 | 0.70 | 12 |
| 27 | Antonine Wall | GB | archaeological_site | 52 | 5.7 | 7.4 | 0.67 | 53 |
| 28 | York | GB | city | 129 | 8.0 | 7.3 | 0.77 | 10 |
| 29 | New Forest | GB | national_park | 33 | 6.8 | 7.2 | 0.67 | 124 |
| 30 | The Broads | GB | national_park | 25 | 6.8 | 7.2 | 0.75 | 173 |

Общих мест в старом и новом топ-30: 11 из 30. Вышли из старого топ-30 (было): London (1); Gibraltar (2); Oxford (7); Cambridge (8); Bath (11); Buckingham Palace (14); Westminster Abbey (15); Big Ben (16); Tower of London (17); Tower Bridge (18); Windsor Castle (19); London Bridge (22); London Eye (23); Adamstown (24); Cockburn Town (25).

### UA (Home, по crating) (мест в списке: 169)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Kharkiv | UA | city | 172 | 8.7 | 9.0 | 0.80 | 4 |
| 2 | Odesa | UA | city | 177 | 8.6 | 8.7 | 0.80 | 3 |
| 3 | Dnipro | UA | city | 146 | 8.6 | 8.7 | 0.80 | 6 |
| 4 | Lviv | UA | city | 178 | 8.6 | 8.6 | 0.80 | 2 |
| 5 | Donetsk | UA | city | 149 | 8.6 | 8.6 | 0.80 | 5 |
| 6 | Uzhanskyi National Nature Park | UA | national_park | 26 | 5.5 | 8.5 | 0.75 | 78 |
| 7 | Zaporizhzhia | UA | city | 125 | 8.5 | 8.3 | 0.80 | 9 |
| 8 | Simferopol | UA | city | 125 | 8.5 | 8.2 | 0.83 | 8 |
| 9 | Mykolaiv | UA | city | 100 | 8.4 | 8.0 | 0.80 | 18 |
| 10 | Synevyr National Nature Park | UA | national_park | 19 | 5.0 | 8.0 | 0.75 | 98 |
| 11 | Chernobyl | UA | archaeological_site | 106 | 7.6 | 7.9 | 0.59 | 12 |
| 12 | National Nature Park Skole Beskids | UA | national_park | 15 | 4.9 | 7.9 | 0.75 | 117 |
| 13 | Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | AL,AT | world_heritage | 57 | 8.0 | 7.8 | 0.67 | 41 |
| 14 | Hutsulshchyna National Nature Park | UA | national_park | 12 | 4.8 | 7.8 | 0.75 | 131 |
| 15 | Luhansk | RU,UA | city | 125 | 8.3 | 7.7 | 0.77 | 7 |
| 16 | Kherson | UA | city | 120 | 8.3 | 7.7 | 0.80 | 10 |
| 17 | Vinnytsia | UA | city | 103 | 8.3 | 7.7 | 0.80 | 16 |
| 18 | Yavoriv National Nature Park | UA | national_park | 18 | 4.6 | 7.6 | 0.75 | 104 |
| 19 | Cheremosh National Nature Park | UA | national_park | 14 | 4.6 | 7.6 | 0.75 | 120 |
| 20 | National Nature Park Charming Harbor | UA | national_park | 14 | 4.6 | 7.6 | 0.75 | 123 |
| 21 | Wooden Tserkvas of the Carpathian Region in Poland and Ukraine | PL,UA | world_heritage | 46 | 7.9 | 7.4 | 0.67 | 45 |
| 22 | Zhytomyr | UA | city | 105 | 8.2 | 7.1 | 0.80 | 15 |
| 23 | Poltava | UA | city | 105 | 8.2 | 7.1 | 0.80 | 14 |
| 24 | Chernivtsi | UA | city | 105 | 8.2 | 7.1 | 0.80 | 13 |
| 25 | Ivano-Frankivsk | UA | city | 98 | 8.2 | 7.1 | 0.80 | 21 |
| 26 | Cherkasy | UA | city | 98 | 8.2 | 7.1 | 0.80 | 20 |
| 27 | Rivne | UA | city | 96 | 8.2 | 7.1 | 0.80 | 24 |
| 28 | Khmelnytskyi | UA | city | 94 | 8.2 | 7.1 | 0.80 | 26 |
| 29 | Chersonesus | UA | archaeological_site | 65 | 6.4 | 7.0 | 0.75 | 37 |
| 30 | Arabat Spit | UA | beach | 41 | 6.5 | 7.0 | 0.78 | 50 |

Общих мест в старом и новом топ-30: 19 из 30. Вышли из старого топ-30 (было): Kyiv (1); Chernihiv (11); Uzhhorod (17); Ternopil (19); Lutsk (22); Kropyvnytskyi (23); Sumy (25); Feodosiia (27); Pripyat (28); Bakhchysarai (29); Yevpatoriya (30).

### US (Home, по crating) (мест в списке: 4714)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Yellowstone National Park | US | national_park | 117 | 8.6 | 10.0 | 0.88 | 71 |
| 2 | Yosemite National Park | US | national_park | 87 | 8.7 | 10.0 | 0.92 | 88 |
| 3 | Olympic National Park | US | national_park | 57 | 8.6 | 10.0 | 0.92 | 123 |
| 4 | Great Smoky Mountains National Park | US | national_park | 51 | 8.5 | 9.8 | 0.92 | 143 |
| 5 | Grand Canyon National Park | US | national_park | 63 | 8.4 | 9.7 | 0.88 | 110 |
| 6 | Glacier National Park | US | national_park | 58 | 8.4 | 9.7 | 0.90 | 119 |
| 7 | Death Valley National Park | US | national_park | 56 | 8.1 | 9.4 | 0.90 | 125 |
| 8 | Joshua Tree National Park | US | national_park | 44 | 8.1 | 9.4 | 0.90 | 173 |
| 9 | Denali | US | mountain | 100 | 7.4 | 9.3 | 0.88 | 79 |
| 10 | New York City | US | city | 326 | 8.8 | 9.2 | 0.77 | 1 |
| 11 | Los Angeles | US | city | 280 | 8.8 | 9.2 | 0.77 | 4 |
| 12 | Grand Teton National Park | US | national_park | 54 | 8.0 | 9.2 | 0.88 | 132 |
| 13 | Hartsfield–Jackson Atlanta International Airport | US | airport | 71 | 8.7 | 9.1 | 0.81 | 101 |
| 14 | Chicago | US | city | 280 | 8.7 | 9.0 | 0.77 | 3 |
| 15 | Houston | US | city | 192 | 8.7 | 9.0 | 0.77 | 12 |
| 16 | Everglades National Park | US | national_park | 72 | 7.9 | 9.0 | 0.88 | 99 |
| 17 | Zion National Park | US | national_park | 58 | 7.9 | 9.0 | 0.88 | 122 |
| 18 | Rocky Mountain National Park | US | national_park | 44 | 7.9 | 9.0 | 0.88 | 175 |
| 19 | Lake Ontario | CA,US | lake | 109 | 8.8 | 8.9 | 0.88 | 75 |
| 20 | O'Hare International Airport | US | airport | 67 | 8.5 | 8.8 | 0.81 | 107 |
| 21 | Dallas/Fort Worth International Airport | US | airport | 55 | 8.5 | 8.8 | 0.81 | 126 |
| 22 | Shenandoah National Park | US | national_park | 35 | 7.6 | 8.7 | 0.88 | 250 |
| 23 | Philadelphia | US | city | 206 | 8.6 | 8.6 | 0.77 | 8 |
| 24 | Phoenix | US | city | 181 | 8.6 | 8.6 | 0.77 | 14 |
| 25 | Dallas | US | city | 177 | 8.6 | 8.6 | 0.77 | 16 |
| 26 | San Diego | US | city | 164 | 8.6 | 8.6 | 0.77 | 20 |
| 27 | San Antonio | US | city | 151 | 8.6 | 8.6 | 0.77 | 26 |
| 28 | Manhattan | US | city | 139 | 8.6 | 8.6 | 0.77 | 35 |
| 29 | Raleigh | US | city | 137 | 8.6 | 8.6 | 0.83 | 39 |
| 30 | Queens | US | city | 107 | 8.6 | 8.6 | 0.77 | 77 |

Общих мест в старом и новом топ-30: 9 из 30. Вышли из старого топ-30 (было): Washington, D.C. (2); San Francisco (5); Boston (6); Atlanta (7); Miami (9); Las Vegas (10); Honolulu (11); Denver (13); Sacramento (15); New Orleans (17); Austin (18); Indianapolis (19); Columbus (21); Salt Lake City (22); Statue of Liberty (23).

### Landmarks (monument, tower, bridge, skyscraper, waterfall, landmark, tourist_attraction) (мест в списке: 584)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Stonehenge | GB | monument | 136 | 7.6 | 8.5 | 0.73 | 3 |
| 2 | Veliky Ustyug | RU | landmark | 61 | 7.2 | 8.4 | 0.67 | 57 |
| 3 | Eiffel Tower | FR | tower | 193 | 7.1 | 8.1 | 0.79 | 1 |
| 4 | Way of Saint James | ES | monument | 78 | 6.8 | 7.6 | 0.59 | 28 |
| 5 | Arlington National Cemetery | US | monument | 64 | 6.8 | 8.1 | 0.67 | 48 |
| 6 | Jog Falls | IN | waterfall | 42 | 6.7 | 7.6 | 0.67 | 158 |
| 7 | Stećak | BA,HR | monument | 49 | 6.6 | 6.4 | 0.59 | 92 |
| 8 | Victoria Falls | ZM,ZW | waterfall | 111 | 6.5 | 6.1 | 0.67 | 8 |
| 9 | Bubastis | EG | monument | 44 | 6.5 | 7.4 | 0.59 | 133 |
| 10 | Gateway Arch | US | landmark | 40 | 6.5 | 7.8 | 0.75 | 184 |
| 11 | Iguazu Falls | AR,BR | waterfall | 99 | 6.4 | 6.0 | 0.67 | 10 |
| 12 | Angel Falls | VE | waterfall | 93 | 6.4 | 5.7 | 0.67 | 14 |
| 13 | Niagara Falls | CA,US | waterfall | 135 | 6.2 | 6.4 | 0.67 | 4 |
| 14 | Empire State Building | US | skyscraper | 125 | 6.2 | 7.5 | 0.75 | 5 |
| 15 | Helsinki Central Railway Station | FI | landmark | 36 | 6.2 | 6.2 | 0.67 | 245 |
| 16 | Prora | DE | monument | 33 | 6.2 | 7.5 | 0.59 | 307 |
| 17 | Masuleh | IR | landmark | 33 | 6.2 | 7.5 | 0.59 | 301 |
| 18 | Golden Gate Bridge | US | bridge | 111 | 5.9 | 7.2 | 0.75 | 7 |
| 19 | CN Tower | CA | tower | 80 | 5.8 | 5.7 | 0.81 | 24 |
| 20 | Arc de Triomphe | FR | monument | 86 | 5.7 | 7.3 | 0.81 | 17 |
| 21 | Lincoln Memorial | US | monument | 53 | 5.5 | 6.9 | 0.79 | 70 |
| 22 | Leaning Tower of Pisa | IT | tower | 119 | 5.4 | 7.3 | 0.81 | 6 |
| 23 | Walhalla memorial | DE | monument | 39 | 5.4 | 6.9 | 0.67 | 209 |
| 24 | Qutb Minar | IN | tower | 73 | 5.3 | 6.7 | 0.75 | 33 |
| 25 | Øresund Bridge | DK,SE | bridge | 72 | 5.3 | 6.2 | 0.75 | 35 |
| 26 | Washington Monument | US | monument | 70 | 5.3 | 6.7 | 0.88 | 41 |
| 27 | Behistun inscription | IR | monument | 70 | 5.2 | 6.8 | 0.67 | 40 |
| 28 | Yasnaya Polyana | RU | monument | 46 | 5.2 | 7.4 | 0.67 | 114 |
| 29 | Hollywood Walk of Fame | US | monument | 76 | 5.1 | 6.5 | 0.70 | 30 |
| 30 | Yad Vashem | IL | monument | 63 | 5.0 | 6.3 | 0.67 | 49 |

Общих мест в старом и новом топ-30: 13 из 30. Вышли из старого топ-30 (было): Burj Khalifa (2); Al-Masjid Al-Haram (9); Willis Tower (11); Christ the Redeemer (12); Colossus of Rhodes (13); Petronas Towers (15); Big Ben (16); Prophet's Mosque (18); Tower Bridge (19); Taipei 101 (20); Brooklyn Bridge (21); Mode Gakuen Cocoon Tower (22); David (23); London Bridge (25); London Eye (26).

### Historic sites (archaeological_site, castle, temple, mosque, cathedral, basilica, gate) (мест в списке: 493)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Petra | JO | archaeological_site | 117 | 8.1 | 7.2 | 0.79 | 13 |
| 2 | Tyre | LB | archaeological_site | 104 | 8.1 | 6.5 | 0.67 | 20 |
| 3 | Mohenjo-daro | PK | archaeological_site | 99 | 8.1 | 7.7 | 0.67 | 27 |
| 4 | Anuradhapura | LK | archaeological_site | 81 | 8.1 | 6.5 | 0.67 | 56 |
| 5 | Great Zimbabwe | ZW | archaeological_site | 75 | 8.1 | 6.5 | 0.67 | 77 |
| 6 | Rhodes | GR | archaeological_site | 117 | 8.0 | 8.5 | 0.67 | 14 |
| 7 | Bagan | MM | archaeological_site | 81 | 8.0 | 6.9 | 0.67 | 57 |
| 8 | Merv | TM | archaeological_site | 72 | 8.0 | 6.8 | 0.67 | 86 |
| 9 | Köneürgenç | TM | archaeological_site | 63 | 8.0 | 6.8 | 0.67 | 113 |
| 10 | Hegra | SA | archaeological_site | 59 | 8.0 | 6.9 | 0.67 | 139 |
| 11 | Taranto | IT | archaeological_site | 126 | 7.9 | 8.6 | 0.67 | 8 |
| 12 | Pompeii | IT | archaeological_site | 122 | 7.9 | 8.6 | 0.67 | 10 |
| 13 | Syracuse | IT | archaeological_site | 120 | 7.9 | 8.6 | 0.67 | 11 |
| 14 | Nisa | TM | archaeological_site | 50 | 7.9 | 5.8 | 0.67 | 238 |
| 15 | M'zab | DZ | archaeological_site | 47 | 7.9 | 6.8 | 0.67 | 283 |
| 16 | Gela | IT | archaeological_site | 102 | 7.8 | 8.4 | 0.67 | 23 |
| 17 | Ephesus | TR | archaeological_site | 99 | 7.8 | 8.3 | 0.75 | 25 |
| 18 | Abu Simbel | EG | archaeological_site | 94 | 7.8 | 8.4 | 0.75 | 30 |
| 19 | Amarna | EG | archaeological_site | 58 | 7.8 | 8.3 | 0.67 | 145 |
| 20 | Trier | DE | archaeological_site | 130 | 7.7 | 8.3 | 0.67 | 6 |
| 21 | Calais | FR | archaeological_site | 119 | 7.7 | 8.4 | 0.59 | 12 |
| 22 | Tikal | GT | archaeological_site | 75 | 7.7 | 6.3 | 0.67 | 78 |
| 23 | Dahshur | EG | archaeological_site | 49 | 7.7 | 8.0 | 0.75 | 246 |
| 24 | Lothal | IN | archaeological_site | 49 | 7.7 | 7.9 | 0.75 | 250 |
| 25 | Chernobyl | UA | archaeological_site | 106 | 7.6 | 7.9 | 0.59 | 18 |
| 26 | Delphi | GR | archaeological_site | 88 | 7.6 | 7.9 | 0.59 | 41 |
| 27 | Samos | GR | archaeological_site | 82 | 7.6 | 7.9 | 0.59 | 54 |
| 28 | Chios | GR | archaeological_site | 81 | 7.6 | 7.9 | 0.59 | 58 |
| 29 | Ujjain | IN | archaeological_site | 81 | 7.6 | 7.6 | 0.59 | 60 |
| 30 | Krak des Chevaliers | SY | castle | 78 | 7.6 | 7.6 | 0.75 | 65 |

Общих мест в старом и новом топ-30: 13 из 30. Вышли из старого топ-30 (было): Colosseum (1); White House (2); Angkor Wat (3); Parthenon (4); St. Peter's Basilica (5); Great Pyramid of Giza (7); Notre-Dame de Paris (9); Sagrada Família (15); Palace of Versailles (16); Forbidden City (17); Borobudur (19); Al-Aqsa Mosque (21); Eilat (22); Château de Montsoreau (24); Kremlin (26).

### World Heritage (world_heritage) (мест в списке: 1085)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Acre | IL | world_heritage | 103 | 8.5 | 8.1 | 0.75 | 6 |
| 2 | Byblos | LB | world_heritage | 85 | 8.5 | 7.8 | 0.75 | 20 |
| 3 | Assur | IQ | world_heritage | 81 | 8.5 | 7.7 | 0.75 | 22 |
| 4 | Palenque | MX | world_heritage | 67 | 8.3 | 8.7 | 0.75 | 56 |
| 5 | Taj Mahal | IN | world_heritage | 188 | 8.2 | 8.7 | 0.79 | 1 |
| 6 | Great Barrier Reef | AU | world_heritage | 158 | 8.2 | 8.4 | 0.67 | 3 |
| 7 | San Cristóbal de La Laguna | ES | world_heritage | 87 | 8.2 | 8.8 | 0.75 | 17 |
| 8 | Chavin de Huantar | PE | world_heritage | 44 | 8.2 | 8.9 | 0.75 | 202 |
| 9 | Derbent | RU | world_heritage | 101 | 8.1 | 8.5 | 0.67 | 7 |
| 10 | Heard Island and McDonald Islands | AU | world_heritage | 97 | 8.1 | 8.1 | 0.67 | 10 |
| 11 | Samarra | IQ | world_heritage | 94 | 8.1 | 7.1 | 0.67 | 11 |
| 12 | Axum | ET | world_heritage | 89 | 8.1 | 8.1 | 0.67 | 13 |
| 13 | Baalbek | LB | world_heritage | 88 | 8.1 | 7.0 | 0.67 | 14 |
| 14 | Hạ Long Bay | VN | world_heritage | 87 | 8.1 | 7.4 | 0.67 | 16 |
| 15 | Ellora Caves | IN | world_heritage | 77 | 8.1 | 8.6 | 0.75 | 24 |
| 16 | Giant's Causeway | GB | world_heritage | 75 | 8.1 | 8.6 | 0.67 | 28 |
| 17 | Taxila | PK | world_heritage | 75 | 8.1 | 7.5 | 0.67 | 29 |
| 18 | Acropolis of Athens | GR | world_heritage | 97 | 8.0 | 8.3 | 0.83 | 9 |
| 19 | Fatehpur Sikri | IN | world_heritage | 86 | 8.0 | 8.2 | 0.75 | 19 |
| 20 | Pantanal | BO,BR | world_heritage | 72 | 8.0 | 7.3 | 0.67 | 35 |
| 21 | Masada | IL | world_heritage | 72 | 8.0 | 7.5 | 0.67 | 34 |
| 22 | Hampi | IN | world_heritage | 71 | 8.0 | 8.2 | 0.67 | 37 |
| 23 | Djerba | TN | world_heritage | 70 | 8.0 | 7.8 | 0.67 | 38 |
| 24 | Shibam | YE | world_heritage | 70 | 8.0 | 7.1 | 0.67 | 42 |
| 25 | Grand Canal | CN | world_heritage | 70 | 8.0 | 8.8 | 0.67 | 39 |
| 26 | Tiwanaku | BO | world_heritage | 70 | 8.0 | 7.3 | 0.67 | 43 |
| 27 | Bam | IR | world_heritage | 68 | 8.0 | 8.4 | 0.67 | 45 |
| 28 | Aït Benhaddou | MA | world_heritage | 68 | 8.0 | 7.9 | 0.67 | 44 |
| 29 | Chogha Zanbil | IR | world_heritage | 68 | 8.0 | 8.4 | 0.67 | 46 |
| 30 | Kathmandu Valley | NP | world_heritage | 68 | 8.0 | 6.5 | 0.67 | 48 |

Общих мест в старом и новом топ-30: 17 из 30. Вышли из старого топ-30 (было): Statue of Liberty (2); Galapagos Islands (4); Kyoto Prefecture (5); Sydney Opera House (8); Olympia (12); Tower of London (15); Cologne Cathedral (18); Ajanta Caves (21); Agra Fort (23); Red Fort (25); Aeolian Islands (26); Cyrene (27); Prambanan (30).

### National parks (мест в списке: 3291)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Yosemite National Park | US | national_park | 87 | 8.7 | 10.0 | 0.92 | 4 |
| 2 | Yellowstone National Park | US | national_park | 117 | 8.6 | 10.0 | 0.88 | 2 |
| 3 | Olympic National Park | US | national_park | 57 | 8.6 | 10.0 | 0.92 | 36 |
| 4 | Great Smoky Mountains National Park | US | national_park | 51 | 8.5 | 9.8 | 0.92 | 58 |
| 5 | Grand Canyon National Park | US | national_park | 63 | 8.4 | 9.7 | 0.88 | 15 |
| 6 | Glacier National Park | US | national_park | 58 | 8.4 | 9.7 | 0.90 | 28 |
| 7 | Banff National Park | CA | national_park | 71 | 8.2 | 9.8 | 0.83 | 9 |
| 8 | Death Valley National Park | US | national_park | 56 | 8.1 | 9.4 | 0.90 | 37 |
| 9 | Joshua Tree National Park | US | national_park | 44 | 8.1 | 9.4 | 0.90 | 94 |
| 10 | Grand Teton National Park | US | national_park | 54 | 8.0 | 9.2 | 0.88 | 46 |
| 11 | Everglades National Park | US | national_park | 72 | 7.9 | 9.0 | 0.88 | 8 |
| 12 | Zion National Park | US | national_park | 58 | 7.9 | 9.0 | 0.88 | 31 |
| 13 | Rocky Mountain National Park | US | national_park | 44 | 7.9 | 9.0 | 0.88 | 96 |
| 14 | Virunga National Park | CD | national_park | 79 | 7.8 | 8.5 | 0.75 | 5 |
| 15 | Kruger National Park | ZA | national_park | 67 | 7.8 | 9.3 | 0.75 | 12 |
| 16 | Northeast Greenland National Park | GL | national_park | 62 | 7.8 | 7.4 | 0.75 | 17 |
| 17 | Salonga National Park | CD | national_park | 59 | 7.8 | 8.5 | 0.75 | 27 |
| 18 | Garamba National Park | CD | national_park | 60 | 7.7 | 7.7 | 0.75 | 24 |
| 19 | Comoé National Park | CI | national_park | 60 | 7.7 | 8.7 | 0.75 | 23 |
| 20 | Niokolo-Koba National Park | SN | national_park | 60 | 7.7 | 8.5 | 0.75 | 25 |
| 21 | Canaima National Park | VE | national_park | 57 | 7.7 | 9.6 | 0.75 | 32 |
| 22 | Kahuzi-Biéga National Park | CD | national_park | 57 | 7.7 | 7.7 | 0.75 | 34 |
| 23 | Manovo-Gounda St. Floris National Park | CF | national_park | 56 | 7.7 | 8.4 | 0.75 | 38 |
| 24 | W National Park | BF,BJ | national_park | 55 | 7.7 | 8.5 | 0.75 | 44 |
| 25 | Wood Buffalo National Park | CA | national_park | 53 | 7.7 | 9.4 | 0.75 | 50 |
| 26 | Jaú National Park | BR | national_park | 52 | 7.7 | 9.7 | 0.75 | 53 |
| 27 | Jasper National Park | CA | national_park | 52 | 7.7 | 9.4 | 0.79 | 52 |
| 28 | Banc d'Arguin National Park | MR | national_park | 51 | 7.7 | 7.7 | 0.75 | 56 |
| 29 | Etosha National Park | NA | national_park | 49 | 7.7 | 8.5 | 0.75 | 66 |
| 30 | Vatnajökull National Park | IS | national_park | 48 | 7.7 | 8.0 | 0.75 | 78 |

Общих мест в старом и новом топ-30: 13 из 30. Вышли из старого топ-30 (было): Phong Nha–Kẻ Bàng National Park (1); Mount Olympus (3); Serengeti National Park (6); Kaziranga National Park (7); Plitvice Lakes National Park (10); Komodo National Park (11); Kakadu National Park (13); Lorentz National Park (14); Bryce Canyon National Park (16); Thingvellir National Park (18); Los Glaciares National Park (19); Mesa Verde National Park (20); Teide National Park (21); Chitwan National Park (22); Sagarmatha National Park (26).

### Airports (skey, затем rating) (мест в списке: 243)

| Новое | Место | Страна | Subtype | pop | skey, тыс. | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Hartsfield–Jackson Atlanta International Airport | US | airport | 71 | 108068 | 8.7 | 9.1 | 0.81 | 17 |
| 2 | Dubai International Airport | AE | airport | 78 | 92332 | 8.7 | 7.5 | 0.81 | 11 |
| 3 | Tokyo International Airport | JP | airport | 73 | 85901 | 8.6 | 8.2 | 0.81 | 16 |
| 4 | Dallas/Fort Worth International Airport | US | airport | 55 | 85660 | 8.5 | 8.8 | 0.81 | 58 |
| 5 | Shanghai Pudong International Airport | CN | airport | 66 | 84995 | 8.5 | 8.9 | 0.81 | 31 |
| 6 | Istanbul Airport | TR | airport | 63 | 84457 | 8.5 | 7.7 | 0.81 | 35 |
| 7 | London Heathrow Airport | GB | airport | 98 | 83885 | 8.6 | 8.1 | 0.81 | 4 |
| 8 | Denver International Airport | US | airport | 53 | 82428 | 8.4 | 8.6 | 0.81 | 66 |
| 9 | O'Hare International Airport | US | airport | 67 | 80072 | 8.5 | 8.8 | 0.81 | 27 |
| 10 | Indira Gandhi International Airport | IN | airport | 66 | 77821 | 8.4 | 7.7 | 0.81 | 29 |
| 11 | Guangzhou Baiyun International Airport | CN | airport | 56 | 76370 | 8.3 | 8.7 | 0.81 | 52 |
| 12 | Los Angeles International Airport | US | airport | 68 | 73710 | 8.4 | 8.6 | 0.81 | 23 |
| 13 | Paris-Charles de Gaulle Airport | FR | airport | 92 | 67421 | 8.2 | 7.6 | 0.76 | 6 |
| 14 | Amsterdam Schiphol Airport | NL | airport | 94 | 66828 | 8.4 | 6.7 | 0.81 | 5 |
| 15 | Shenzhen Bao'an International Airport | CN | airport | 43 | 66485 | 8.1 | 8.5 | 0.81 | 125 |
| 16 | Madrid-Barajas Airport | ES | airport | 74 | 66197 | 8.3 | 8.0 | 0.81 | 15 |
| 17 | Suvarnabhumi Airport | TH | airport | 67 | 62902 | 8.3 | 7.3 | 0.81 | 28 |
| 18 | John F. Kennedy International Airport | US | airport | 81 | 62440 | 8.0 | 8.2 | 0.76 | 10 |
| 19 | Frankfurt Airport | DE | airport | 89 | 61565 | 8.3 | 7.9 | 0.81 | 7 |
| 20 | Harry Reid International Airport | US | airport | 46 | 54989 | 8.0 | 8.1 | 0.81 | 97 |
| 21 | Chengdu Tianfu International Airport | CN | airport | 25 | 54906 | 7.6 | 7.9 | 0.81 | 231 |
| 22 | San Francisco International Airport | US | airport | 59 | 54533 | 8.1 | 8.3 | 0.81 | 45 |
| 23 | Charlotte Douglas International Airport | US | airport | 43 | 53574 | 7.9 | 7.9 | 0.81 | 117 |
| 24 | Beijing Capital International Airport | CN | airport | 76 | 52879 | 8.1 | 8.5 | 0.81 | 13 |
| 25 | Seattle–Tacoma International Airport | US | airport | 48 | 52715 | 7.9 | 7.9 | 0.81 | 89 |
| 26 | Phoenix Sky Harbor International Airport | US | airport | 48 | 51619 | 7.9 | 7.9 | 0.81 | 88 |
| 27 | Roma Fiumicino Airport | IT | airport | 66 | 51307 | 8.0 | 7.9 | 0.81 | 30 |
| 28 | Miami International Airport | US | airport | 49 | 50684 | 7.6 | 7.4 | 0.76 | 83 |
| 29 | Orlando International Airport | US | airport | 43 | 50178 | 7.5 | 7.2 | 0.76 | 121 |
| 30 | Shanghai Hongqiao International Airport | CN | airport | 47 | 50151 | 7.8 | 8.2 | 0.81 | 95 |

Общих мест в старом и новом топ-30: 15 из 30. Вышли из старого топ-30 (было): Tan Son Nhat International Airport (1); Da Nang International Airport (2); Cam Ranh International Airport (3); Ben Gurion Airport (8); Domodedovo International Airport (9); Sheremetyevo International Airport (12); Singapore Changi Airport (14); Kansai International Airport (18); London Gatwick Airport (19); Wien-Schwechat Airport (20); Brussels Airport (21); Hong Kong International Airport (22); Kuala Lumpur International Airport (24); Munich Airport (25); Narita International Airport (26).

### Mountains (мест в списке: 237)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Mount Everest | CN,NP | mountain | 238 | 9.1 | 10.0 | 0.88 | 1 |
| 2 | Mount Kilimanjaro | TZ | mountain | 188 | 8.9 | 7.8 | 0.88 | 2 |
| 3 | Aconcagua | AR | mountain | 113 | 8.9 | 9.6 | 0.88 | 7 |
| 4 | Kanchenjunga | IN,NP | mountain | 104 | 8.9 | 9.1 | 0.88 | 13 |
| 5 | Mont Blanc | FR,IT | mountain | 128 | 8.8 | 9.7 | 0.88 | 5 |
| 6 | K2 | PK | mountain | 111 | 8.2 | 9.5 | 0.88 | 10 |
| 7 | Chimborazo | EC | mountain | 84 | 8.2 | 8.9 | 0.88 | 27 |
| 8 | Mount Ararat | TR | mountain | 112 | 8.1 | 8.4 | 0.88 | 9 |
| 9 | Nanga Parbat | PK | mountain | 91 | 8.1 | 7.6 | 0.88 | 18 |
| 10 | Mount Kenya | KE | mountain | 89 | 8.1 | 8.4 | 0.88 | 22 |
| 11 | Mount Whitney | US | mountain | 62 | 8.0 | 8.3 | 0.88 | 70 |
| 12 | Teide | ES | mountain | 105 | 7.9 | 9.0 | 0.88 | 12 |
| 13 | Cotopaxi | EC | mountain | 65 | 7.9 | 6.7 | 0.88 | 59 |
| 14 | Mount Cameroon | CM | mountain | 60 | 7.9 | 7.9 | 0.88 | 72 |
| 15 | Semeru | ID | mountain | 58 | 7.8 | 7.7 | 0.88 | 83 |
| 16 | Jbel Toubkal | MA | mountain | 53 | 7.8 | 7.9 | 0.88 | 103 |
| 17 | Yushan Main Peak | TW | mountain | 52 | 7.8 | 7.9 | 0.88 | 112 |
| 18 | Mount Aso | JP | mountain | 50 | 7.8 | 7.5 | 0.68 | 119 |
| 19 | Rinjani | ID | mountain | 47 | 7.8 | 7.6 | 0.88 | 151 |
| 20 | Mount Fuji | JP | mountain | 147 | 7.6 | 8.5 | 0.80 | 3 |
| 21 | Mount Agung | ID | mountain | 58 | 7.6 | 7.0 | 0.88 | 81 |
| 22 | Mount Apo | PH | mountain | 57 | 7.6 | 8.6 | 0.88 | 85 |
| 23 | Nevado del Huila | CO | mountain | 40 | 7.6 | 7.1 | 0.88 | 227 |
| 24 | Mount Kailash | CN | mountain | 92 | 7.5 | 7.9 | 0.88 | 17 |
| 25 | Mount Paektu | CN,KP | mountain | 77 | 7.5 | 7.9 | 0.88 | 37 |
| 26 | Mount Elbrus | RU | mountain | 113 | 7.4 | 9.3 | 0.88 | 8 |
| 27 | Denali | US | mountain | 100 | 7.4 | 9.3 | 0.88 | 14 |
| 28 | Mount Roraima | BR,GY | mountain | 60 | 7.4 | 7.0 | 0.88 | 73 |
| 29 | Dhaulagiri | NP | mountain | 90 | 7.3 | 7.2 | 0.88 | 19 |
| 30 | Puncak Jaya | ID | mountain | 77 | 7.3 | 7.8 | 0.88 | 38 |

Общих мест в старом и новом топ-30: 16 из 30. Вышли из старого топ-30 (было): Mount Vesuvius (4); Mount Etna (6); Mount Bazardüzü (11); Uluru (15); Matterhorn (16); Mount Sinai (20); Makalu (21); Lhotse (23); Mauna Kea (24); Mount Athos (25); Mount Kosciuszko (26); Cho Oyu (28); Manaslu (29); Mount St. Helens (30).

### Museums (мест в списке: 724)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Louvre Museum | FR | museum | 171 | 6.5 | 8.0 | 0.70 | 1 |
| 2 | Metropolitan Museum of Art | US | museum | 92 | 6.4 | 7.9 | 0.70 | 4 |
| 3 | Tretyakov Gallery | RU | museum | 60 | 6.4 | 7.4 | 0.81 | 25 |
| 4 | National Museum of China | CN | museum | 47 | 6.0 | 7.2 | 0.67 | 44 |
| 5 | Pushkin Museum of Fine Arts | RU | museum | 48 | 5.9 | 6.9 | 0.81 | 39 |
| 6 | British Museum | GB | museum | 110 | 5.5 | 7.4 | 0.70 | 3 |
| 7 | Rijksmuseum | NL | museum | 70 | 5.4 | 7.2 | 0.73 | 9 |
| 8 | Hermitage Museum | RU | museum | 87 | 5.3 | 6.3 | 0.70 | 6 |
| 9 | American Museum of Natural History | US | museum | 60 | 5.3 | 7.2 | 0.70 | 23 |
| 10 | Deutsches Museum | DE | museum | 55 | 5.3 | 7.3 | 0.73 | 29 |
| 11 | Musée d'Orsay | FR | museum | 122 | 5.2 | 7.2 | 0.70 | 2 |
| 12 | Smithsonian Institution | US | museum | 70 | 5.2 | 7.1 | 0.67 | 10 |
| 13 | Vatican Museums | VA | museum | 65 | 5.2 | 5.1 | 0.70 | 14 |
| 14 | Museo del Prado | ES | museum | 81 | 5.1 | 7.1 | 0.70 | 7 |
| 15 | Natural History Museum | GB | museum | 56 | 5.1 | 7.1 | 0.70 | 28 |
| 16 | Russian Museum | RU | museum | 49 | 5.1 | 6.0 | 0.70 | 36 |
| 17 | Museum of Modern Art | US | museum | 67 | 5.0 | 6.9 | 0.70 | 12 |
| 18 | Egyptian Museum | EG | museum | 64 | 5.0 | 6.4 | 0.63 | 16 |
| 19 | Tate Modern | GB | museum | 61 | 5.0 | 6.9 | 0.70 | 20 |
| 20 | Science Museum | GB | museum | 48 | 5.0 | 6.9 | 0.67 | 40 |
| 21 | National Museum of Natural History | US | museum | 47 | 5.0 | 6.9 | 0.67 | 45 |
| 22 | National Museum of Anthropology | MX | museum | 41 | 5.0 | 5.6 | 0.70 | 60 |
| 23 | Hong Kong Museum of Art | CN | museum | 25 | 5.0 | 6.4 | 0.70 | 247 |
| 24 | Victoria and Albert Museum | GB | museum | 61 | 4.9 | 6.7 | 0.70 | 22 |
| 25 | National Portrait Gallery | GB | museum | 48 | 4.9 | 6.7 | 0.67 | 38 |
| 26 | Grand Egyptian Museum | EG | museum | 47 | 4.9 | 5.9 | 0.63 | 43 |
| 27 | National Gallery Singapore | SG | museum | 19 | 4.9 | 6.0 | 0.70 | 463 |
| 28 | Israel Museum | IL,PS | museum | 90 | 4.8 | 6.6 | 0.67 | 5 |
| 29 | National Gallery | GB | museum | 71 | 4.8 | 6.5 | 0.70 | 8 |
| 30 | Solomon R. Guggenheim Museum | US | museum | 60 | 4.8 | 6.5 | 0.67 | 24 |

Общих мест в старом и новом топ-30: 20 из 30. Вышли из старого топ-30 (было): Guggenheim Museum Bilbao (11); São Paulo Museum of Art (13); Bible Lands Museum (15); Rock and Roll Hall of Fame (17); Château de Montsoreau-Museum of Contemporary Art (18); Pergamon Museum (19); Van Gogh Museum (21); Derby Museum and Art Gallery (26); Museum of Philistine Culture (27); National Palace Museum (30).

### Lakes (мест в списке: 538)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Lake Baikal | RU | lake | 187 | 9.1 | 9.2 | 0.88 | 2 |
| 2 | Lake Tanganyika | BI,CD | lake | 151 | 9.1 | 7.4 | 0.88 | 5 |
| 3 | Titicaca | BO,PE | lake | 133 | 9.0 | 8.0 | 0.88 | 6 |
| 4 | Issyk-Kul | KG | lake | 88 | 8.9 | 7.6 | 0.88 | 23 |
| 5 | Lake Ontario | CA,US | lake | 109 | 8.8 | 9.0 | 0.88 | 8 |
| 6 | Lake Toba | ID | lake | 78 | 8.6 | 7.4 | 0.88 | 33 |
| 7 | Dead Sea | IL,JO | lake | 163 | 8.5 | 7.1 | 0.88 | 4 |
| 8 | Khövsgöl Lake | MN | lake | 63 | 8.5 | 8.0 | 0.88 | 54 |
| 9 | Lake Victoria | KE,TZ | lake | 164 | 8.4 | 8.1 | 0.88 | 3 |
| 10 | Lake Geneva | CH,FR | lake | 101 | 8.3 | 8.6 | 0.88 | 14 |
| 11 | Lake Turkana | ET,KE | lake | 85 | 8.3 | 8.1 | 0.88 | 26 |
| 12 | Lake Tahoe | US | lake | 61 | 8.3 | 8.5 | 0.88 | 60 |
| 13 | Lake Constance | AT,CH | lake | 100 | 8.2 | 8.3 | 0.88 | 15 |
| 14 | Lake Garda | IT | lake | 88 | 8.2 | 8.4 | 0.88 | 24 |
| 15 | Saimaa | FI | lake | 77 | 8.1 | 8.1 | 0.88 | 35 |
| 16 | Pangong Tso | CN,IN | lake | 47 | 8.1 | 8.6 | 0.88 | 99 |
| 17 | Caspian Sea | AZ,IR | lake | 207 | 8.0 | 7.3 | 0.88 | 1 |
| 18 | Lake Maggiore | CH,IT | lake | 81 | 8.0 | 8.1 | 0.88 | 29 |
| 19 | Lake Malawi | MW,MZ | lake | 107 | 7.9 | 7.1 | 0.88 | 10 |
| 20 | Lake Como | IT | lake | 87 | 7.9 | 7.9 | 0.88 | 25 |
| 21 | Lake Superior | CA,US | lake | 113 | 7.8 | 8.3 | 0.88 | 7 |
| 22 | Lake Biwa | JP | lake | 67 | 7.8 | 8.2 | 0.88 | 46 |
| 23 | Karakul | TJ | lake | 42 | 7.8 | 7.2 | 0.88 | 125 |
| 24 | Lake Ladoga | RU | lake | 99 | 7.6 | 8.2 | 0.88 | 17 |
| 25 | Golden Horn | TR | lake | 63 | 7.6 | 8.0 | 0.68 | 53 |
| 26 | Lake of the Woods | CA,US | lake | 40 | 7.6 | 8.1 | 0.88 | 147 |
| 27 | Loch Ness | GB | lake | 80 | 7.5 | 7.9 | 0.88 | 30 |
| 28 | Qinghai Lake | CN | lake | 72 | 7.5 | 8.2 | 0.88 | 42 |
| 29 | Lake Atitlán | GT | lake | 41 | 7.5 | 7.1 | 0.88 | 133 |
| 30 | Kainji Lake | NG | lake | 24 | 7.4 | 6.6 | 0.88 | 432 |

Общих мест в старом и новом топ-30: 18 из 30. Вышли из старого топ-30 (было): Laacher See (9); Lake Michigan (11); Lake Chad (12); Lake Erie (13); Lake Huron (16); Lake Balaton (18); Sea of Galilee (19); Lake Van (20); Lake Albert (21); Lake Balkhash (22); Lake Onega (27); Lake Kivu (28).

### Cities layer (тег regionalCities) (мест в списке: 3716)

| Новое | Место | Страна | Subtype | pop | rating | crating | conf | Было |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | İzmir | TR | city | 165 | 9.1 | 9.4 | 0.83 | 47 |
| 2 | Casablanca | MA | city | 153 | 9.0 | 8.6 | 0.83 | 85 |
| 3 | Da Nang | VN | city | 142 | 9.0 | 8.6 | 0.83 | 132 |
| 4 | Incheon | KR | city | 121 | 9.0 | 8.8 | 0.83 | 258 |
| 5 | Kanpur | IN | city | 109 | 9.0 | 9.2 | 0.83 | 350 |
| 6 | Kumasi | GH | city | 95 | 9.0 | 8.7 | 0.83 | 550 |
| 7 | Montreal | CA | city | 195 | 8.9 | 8.8 | 0.83 | 6 |
| 8 | Johannesburg | ZA | city | 188 | 8.9 | 8.4 | 0.80 | 15 |
| 9 | Jeddah | SA | city | 164 | 8.9 | 8.6 | 0.80 | 52 |
| 10 | Novosibirsk | RU | city | 159 | 8.9 | 9.2 | 0.83 | 71 |
| 11 | Almaty | KZ | city | 154 | 8.9 | 8.8 | 0.83 | 83 |
| 12 | Manaus | BR | city | 129 | 8.9 | 8.7 | 0.83 | 203 |
| 13 | Fortaleza | BR | city | 125 | 8.9 | 8.7 | 0.83 | 223 |
| 14 | Giza | EG | city | 115 | 8.9 | 8.8 | 0.80 | 299 |
| 15 | Prayagraj | IN | city | 114 | 8.9 | 8.9 | 0.80 | 311 |
| 16 | Quezon City | PH | city | 99 | 8.9 | 9.3 | 0.83 | 483 |
| 17 | Santa Cruz de la Sierra | BO | city | 91 | 8.9 | 8.2 | 0.83 | 619 |
| 18 | Cần Thơ | VN | city | 83 | 8.9 | 8.4 | 0.83 | 771 |
| 19 | Ibadan | NG | city | 79 | 8.9 | 9.0 | 0.83 | 852 |
| 20 | New Taipei City | TW | city | 77 | 8.9 | 8.8 | 0.83 | 895 |
| 21 | Osaka | JP | city | 198 | 8.8 | 9.1 | 0.80 | 4 |
| 22 | Cologne | DE | city | 190 | 8.8 | 8.4 | 0.83 | 14 |
| 23 | Perth | AU | city | 178 | 8.8 | 7.6 | 0.80 | 28 |
| 24 | Brisbane | AU | city | 168 | 8.8 | 7.6 | 0.80 | 44 |
| 25 | Kazan | RU | city | 164 | 8.8 | 8.9 | 0.83 | 53 |
| 26 | Nagoya | JP | city | 162 | 8.8 | 9.0 | 0.80 | 60 |
| 27 | Volgograd | RU | city | 159 | 8.8 | 8.9 | 0.83 | 73 |
| 28 | Aleppo | SY | city | 151 | 8.8 | 8.3 | 0.80 | 88 |
| 29 | Nizhny Novgorod | RU | city | 146 | 8.8 | 8.9 | 0.83 | 116 |
| 30 | Rostov-on-Don | RU | city | 143 | 8.8 | 8.9 | 0.83 | 131 |

Общих мест в старом и новом топ-30: 5 из 30. Вышли из старого топ-30 (было): Edirne (1); Mecca (2); Gibraltar (3); Lyon (5); Strasbourg (7); Veliko Tarnovo (8); Honolulu (9); Edinburgh (10); Houston (11); Marseille (12); Tel Aviv (13); Denver (16); Bordeaux (17); Kraków (18); Dresden (19).

## 3. Контрольные пары (40)

В спецификации готового списка пар нет (есть примеры в `docs/catalog-algorithms-proposal.md`), поэтому 40 пар составлены здесь (`Scripts/rating/pairs.json`): известное место должно получить `rating` **строго выше** неизвестного. Часть пар (с пометкой «pop inverts») ломается в старом порядке по `pop`. Ничья считается провалом.

| № | Должно быть выше | Должно быть ниже | rating | conf | Порядок по pop верен | Итог |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Yosemite National Park (national_park) | Yoshkar-Ola (city) | 8.7 / 8.3 | 0.92 / 0.83 | нет | PASS |
| 2 | Yosemite National Park (national_park) | Wood Buffalo National Park (national_park) | 8.7 / 7.7 | 0.92 / 0.75 | да | PASS |
| 3 | Banff National Park (national_park) | Wood Buffalo National Park (national_park) | 8.2 / 7.7 | 0.83 / 0.75 | да | PASS |
| 4 | Yellowstone National Park (national_park) | Edirne (city) | 8.6 / 8.0 | 0.88 / 0.77 | нет | PASS |
| 5 | London Gatwick Airport (airport) | Nagoya Airfield (airport) | 7.4 / 2.3 | 0.76 / 0.71 | да | PASS |
| 6 | London Gatwick Airport (airport) | Da Nang International Airport (airport) | 7.4 / 5.5 | 0.76 / 0.71 | нет | PASS |
| 7 | London Heathrow Airport (airport) | London Gatwick Airport (airport) | 8.6 / 7.4 | 0.81 / 0.76 | да | PASS |
| 8 | Hartsfield–Jackson Atlanta International Airport (airport) | Tan Son Nhat International Airport (airport) | 8.7 / 7.5 | 0.81 / 0.76 | нет | PASS |
| 9 | O'Hare International Airport (airport) | Cam Ranh International Airport (airport) | 8.5 / 3.7 | 0.81 / 0.71 | нет | PASS |
| 10 | Dubai International Airport (airport) | Da Nang International Airport (airport) | 8.7 / 5.5 | 0.81 / 0.71 | нет | PASS |
| 11 | Osaka (city) | Edirne (city) | 8.8 / 8.0 | 0.80 / 0.77 | нет | PASS |
| 12 | Atlanta (city) | Yoshkar-Ola (city) | 8.4 / 8.3 | 0.77 / 0.83 | да | PASS |
| 13 | Edinburgh (city) | Gibraltar (city) | 8.3 / 7.4 | 0.77 / 0.77 | нет | PASS |
| 14 | Chicago (city) | Kherson (city) | 8.7 / 8.3 | 0.77 / 0.80 | да | PASS |
| 15 | Hoverla (mountain) | Henichesk (city) | 5.5 / 6.9 | 0.88 / 0.77 | нет | **FAIL** |
| 16 | Hoverla (mountain) | Halych (city) | 5.5 / 5.0 | 0.88 / 0.80 | да | PASS |
| 17 | Kyiv Pechersk Lavra (sacred_site) | Henichesk (city) | 6.3 / 6.9 | 0.80 / 0.77 | да | **FAIL** |
| 18 | Matterhorn (mountain) | Mount Bazardüzü (mountain) | 7.1 / 6.2 | 0.88 / 0.88 | нет | PASS |
| 19 | Mont Blanc (mountain) | Mount Bazardüzü (mountain) | 8.8 / 6.2 | 0.88 / 0.88 | да | PASS |
| 20 | Mount Everest (mountain) | K2 (mountain) | 9.1 / 8.2 | 0.88 / 0.88 | да | PASS |
| 21 | Mount Fuji (mountain) | Mount Merapi (mountain) | 7.6 / 6.8 | 0.80 / 0.88 | да | PASS |
| 22 | Mount Kilimanjaro (mountain) | Mount Bazardüzü (mountain) | 8.9 / 6.2 | 0.88 / 0.88 | да | PASS |
| 23 | Stonehenge (monument) | Cahokia (state_park) | 7.6 / 6.9 | 0.73 / 0.77 | да | PASS |
| 24 | Statue of Liberty (world_heritage) | Mode Gakuen Cocoon Tower (skyscraper) | 6.6 / 4.1 | 0.92 / 0.75 | да | PASS |
| 25 | Lake Bled (archaeological_site) | Laacher See (lake) | 5.8 / 4.0 | 0.67 / 0.88 | нет | PASS |
| 26 | Hallstatt (city) | Halych (city) | 6.7 / 5.0 | 0.83 / 0.80 | да | PASS |
| 27 | Lake Geneva (lake) | Laacher See (lake) | 8.3 / 4.0 | 0.88 / 0.88 | нет | PASS |
| 28 | Lake Baikal (lake) | Lake Ladoga (lake) | 9.1 / 7.6 | 0.88 / 0.88 | да | PASS |
| 29 | Loch Ness (lake) | Laacher See (lake) | 7.5 / 4.0 | 0.88 / 0.88 | нет | PASS |
| 30 | Eiffel Tower (tower) | Mode Gakuen Cocoon Tower (skyscraper) | 7.1 / 4.1 | 0.79 / 0.75 | да | PASS |
| 31 | Golden Gate Bridge (bridge) | Mirante do Vale (skyscraper) | 5.9 / 4.3 | 0.75 / 0.75 | да | PASS |
| 32 | Washington Monument (monument) | Mirante do Vale (skyscraper) | 5.3 / 4.3 | 0.88 / 0.75 | нет | PASS |
| 33 | Colosseum (archaeological_site) | Fujian Tulou sites (world_heritage) | 5.9 / 7.8 | 0.73 / 0.67 | да | **FAIL** |
| 34 | Taj Mahal (world_heritage) | Fujian Tulou sites (world_heritage) | 8.2 / 7.8 | 0.79 / 0.67 | да | PASS |
| 35 | The Great Wall (world_heritage) | Fujian Tulou sites (world_heritage) | 7.3 / 7.8 | 0.51 / 0.67 | нет | **FAIL** |
| 36 | Louvre Museum (museum) | Derby Museum and Art Gallery (museum) | 6.5 / 3.1 | 0.70 / 0.63 | да | PASS |
| 37 | Museo del Prado (museum) | Bible Lands Museum (museum) | 5.1 / 3.1 | 0.70 / 0.63 | да | PASS |
| 38 | British Museum (museum) | Derby Museum and Art Gallery (museum) | 5.5 / 3.1 | 0.70 / 0.63 | да | PASS |
| 39 | Zion National Park (national_park) | Cahokia (state_park) | 7.9 / 6.9 | 0.88 / 0.77 | да | PASS |
| 40 | Pompeii (archaeological_site) | Chersonesus (archaeological_site) | 7.9 / 6.4 | 0.67 / 0.75 | да | PASS |

**Итог: 36 из 40 пар пройдено (90%); по старому порядку `pop` верно 25 из 40.**

### Причины провалов

- **Пара 15** (Hoverla > Henichesk (UA, pop 59 vs 60)): Hoverla (R,T,S,U: R=8.93, S=4.66, T=0.00, U=7.00; raw 5.58; conf 0.88) против Henichesk (R=8.81, S=2.33, T=10.00, U=?; raw 7.49; conf 0.77). Причины: компонент T ниже (0.0 против 10.0).
- **Пара 17** (Kyiv Pechersk Lavra > Henichesk): Kyiv Pechersk Lavra (R,T,S,U: R=9.12, S=7.67, T=5.00, U=?; raw 7.26; conf 0.80) против Henichesk (R=8.81, S=2.33, T=10.00, U=?; raw 7.49; conf 0.77). Причины: компонент T ниже (5.0 против 10.0).
- **Пара 33** (Colosseum > Fujian Tulou): Colosseum (R,T,S,U: R=9.84, S=6.00, T=4.24, U=?; raw 6.43; conf 0.73) против Fujian Tulou sites (R=7.82, S=10.00, T=10.00, U=?; raw 9.42; conf 0.67). Причины: компонент T ниже (4.2 против 10.0); компонент S ниже (6.0 против 10.0).
- **Пара 35** (Great Wall (no sitelinks in catalog) > Fujian Tulou (data gap test)): The Great Wall (R,T,S,U: R=?, S=10.00, T=?, U=?; raw 10.00; conf 0.51) против Fujian Tulou sites (R=7.82, S=10.00, T=10.00, U=?; raw 9.42; conf 0.67). Причины: у «известного» ниже достоверность (0.51 против 0.67), сжатие тянет его вниз; у «известного» нет компонента T (нет данных), у второго есть.

## 4. Подробная разбивка (примеры)

### Hoverla (`wd:Q627508`)

subtype `mountain`, family `mountain`, профиль весов `mountains`, страны UA, pop 59. **rating 5.5, crating 6.7, confidence 0.88** (cov 1.0, indep 0.5, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 8.93 | 0.22 |
| T | 0.00 | 0.17 |
| S | 4.66 | 0.28 |
| U | 7.00 | 0.33 |

raw 5.58; после сжатия по confidence (prior класса 4.8446) 5.49; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'UA', 'flags': ['highPoint+1.5'], 'n': 1, 'p': 0.5, 'ps': 0.5}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 0.

Входные значения: `{'elevation': {'src': 'details', 'v': 2061.0, 'year': None}, 'prominence': {'src': 'wikidata P2660', 'v': 721.0, 'year': None}, 'sl': 57, 'wv': 0.0}`

### Gatwick (`wd:Q8703`)

subtype `airport`, family `airport`, профиль весов `airports`, страны GB, pop 71. **rating 7.4, crating 7.1, confidence 0.76** (cov 1.0, indep 0.25, fresh 0.75, match 1.0), источник `computed`, skey 40899 тыс. пассажиров.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.09 | 0.2927 |
| T | нет данных |  |
| S | 8.29 | 0.7073 |
| U | нет данных |  |

raw 8.52; после сжатия по confidence (prior класса 3.9954) 7.45; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 7, 'p': 0.7857, 'ps': 0.6667}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 7.

Входные значения: `{'passengers': {'src': 'wikidata P3872', 'v': 40899000.0, 'year': 2023}, 'sl': 63}`

### Heathrow (`wd:Q8691`)

subtype `airport`, family `airport`, профиль весов `airports`, страны GB, pop 98. **rating 8.6, crating 8.1, confidence 0.81** (cov 1.0, indep 0.25, fresh 1.0, match 1.0), источник `computed`, skey 83885 тыс. пассажиров.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.55 | 0.2927 |
| T | нет данных |  |
| S | 9.73 | 0.7073 |
| U | нет данных |  |

raw 9.68; после сжатия по confidence (prior класса 3.9954) 8.61; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 7, 'p': 0.9286, 'ps': 0.75}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 8.

Входные значения: `{'passengers': {'src': 'wikidata P3872', 'v': 83884572.0, 'year': 2024}, 'sl': 89}`

### Stonehenge (`wd:Q39671`)

subtype `monument`, family `attraction`, профиль весов `other`, страны GB, pop 136. **rating 7.6, crating 8.5, confidence 0.73** (cov 0.8, indep 0.333, fresh 0.875, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.75 | 0.3333 |
| T | 8.77 | 0.3333 |
| S | 9.88 | 0.3333 |
| U | нет данных |  |

raw 9.47; после сжатия по confidence (prior класса 2.7529) 7.64; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'GB', 'flags': [], 'n': 40, 'p': 0.9875, 'ps': 0.9333}]. Нет данных по: height. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 11.

Входные значения: `{'age': {'src': 'wikidata P571', 'v': 3874.0, 'year': None}, 'sl': 118, 'visitors': {'src': 'wikidata P1174', 'v': 1327423.0, 'year': 2023}, 'wv': 1.0}`

### Statue of Liberty (`wd:Q9202`)

subtype `world_heritage`, family `world_heritage`, профиль весов `historic`, страны US, pop 159. **rating 6.6, crating 6.5, confidence 0.92** (cov 1.0, indep 0.667, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.88 | 0.2651 |
| T | 4.11 | 0.3373 |
| S | 7.02 | 0.3976 |
| U | нет данных |  |

raw 6.80; после сжатия по confidence (prior класса 4.4581) 6.60; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'US', 'flags': [], 'n': 14, 'p': 0.6786, 'ps': 0.6316}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 0.

Входные значения: `{'age': {'src': 'details', 'v': 140.0, 'year': None}, 'sl': 150, 'visitors': {'src': 'wikidata P1174', 'v': 3722029.0, 'year': 2024}, 'wv': 0.0}`

### Matterhorn (`wd:Q1374`)

subtype `mountain`, family `mountain`, профиль весов `mountains`, страны CH,IT, pop 93. **rating 7.1, crating 7.6, confidence 0.88** (cov 1.0, indep 0.5, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.47 | 0.3284 |
| T | 10.00 | 0.2537 |
| S | 4.24 | 0.4179 |
| U | нет данных |  |

raw 7.42; после сжатия по confidence (prior класса 4.8446) 7.10; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'CH', 'flags': [], 'n': 11, 'p': 0.9545, 'ps': 0.8125}, {'country': 'IT', 'flags': [], 'n': 7, 'p': 0.6429, 'ps': 0.5833}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 5.

Входные значения: `{'elevation': {'src': 'details', 'v': 4477.5, 'year': None}, 'prominence': {'src': 'wikidata P2660', 'v': 1043.0, 'year': None}, 'sl': 84, 'wv': 1.0}`

### Lake Bled (`wd:Q648902`)

subtype `archaeological_site`, family `historic`, профиль весов `historic`, страны SI, pop 55. **rating 5.8, crating 6.2, confidence 0.67** (cov 0.6, indep 0.333, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 8.77 | 0.2651 |
| T | 5.00 | 0.3373 |
| S | 6.00 | 0.3976 |
| U | нет данных |  |

raw 6.40; после сжатия по confidence (prior класса 4.4581) 5.76; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'SI', 'flags': [], 'n': 4, 'p': 0.875, 'ps': 0.6667}]. Нет данных по: visitors, age. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 1.

Входные значения: `{'sl': 53, 'wv': 0.5}`

### Hallstatt (`wd:Q131633`)

subtype `city`, family `city`, профиль весов `cities`, страны AT, pop 84. **rating 6.7, crating 4.8, confidence 0.83** (cov 1.0, indep 0.333, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 9.32 | 0.2841 |
| T | 10.00 | 0.4318 |
| S | 0.33 | 0.2841 |
| U | нет данных |  |

raw 7.06; после сжатия по confidence (prior класса 5.1769) 6.75; потолки/полы/правила: не сработали. Региональная часть crating: [{'country': 'AT', 'flags': [], 'n': 9, 'p': 0.1667, 'ps': 0.2857}]. Нет данных по: ничего. Язык: распределение статей Википедии по 10 языкам набора Λ: 10 из 10, Wikivoyage языков: 8.

Входные значения: `{'population': {'src': 'wikidata P1082', 'v': 741.0, 'year': 2026}, 'sl': 74, 'wv': 1.0}`

### Hallstatt-Dachstein Salzkammergut (объект ЮНЕСКО) (`wd:Q1033019`)

subtype `world_heritage`, family `world_heritage`, профиль весов `historic`, страны AT, pop 6. **rating 6.0, crating 6.0, confidence 0.67** (cov 0.6, indep 0.333, fresh 1.0, match 1.0), источник `computed`.

| Компонент | Значение 0..10 | Вес после перераспределения |
| --- | --- | --- |
| R | 3.95 | 0.2651 |
| T | 0.00 | 0.3373 |
| S | 10.00 | 0.3976 |
| U | нет данных |  |

raw 5.02; после сжатия по confidence (prior класса 4.4581) 4.84; потолки/полы/правила: [{'from': 4.8, 'step': 'floor', 'to': 6.0}]. Региональная часть crating: [{'country': 'AT', 'flags': [], 'n': 10, 'p': 0.15, 'ps': 0.2667}]. Нет данных по: visitors, age. Язык: распределение статей Википедии по 10 языкам набора Λ: 3 из 10, Wikivoyage языков: 0.

Входные значения: `{'sl': 6, 'wv': 0.0}`

## 5. Низкая достоверность

Распределение confidence среди мест с вычисленным рейтингом (19927): {'>=0.7': 14056, '0.5-0.7': 5867, '0.3-0.5': 4}; запасное значение (confidence 0): 11 мест. Среднее 0.73, медиана 0.75.

Список ручной проверки (raw >= 7 и conf < 0.4, вкладка Flagged): **0 мест**.


40 мест с самой низкой достоверностью (вычисленный рейтинг):

| Место | Subtype | Страна | pop | rating | conf | Чего нет |
| --- | --- | --- | --- | --- | --- | --- |
| Bluefields | city | NI | 0 | 4.6 | 0.37 | sl, wv |
| Bordj Badji Mokhtar | city | DZ | 0 | 4.1 | 0.37 | sl, wv |
| Timimoun | city | DZ | 0 | 4.2 | 0.37 | sl, wv |
| Thanon Khat | city | TH | 0 | 3.8 | 0.37 | sl, wv |
| Great Falls Discovery Center | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Oak Point State Park | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Jesse Owens State Park | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Puʻu ʻUalakaʻa State Wayside | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Harrington Beach State Park | state_park | AU | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Larabee State Park | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Domaine national de Meudon | state_park | FR | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Blomidon Lookoff Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Irish Cove Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Mickey Hill Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Port Shoreham Beach Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Tor Bay Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Fundy Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Herring Cove Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Mersey River Provincial Park | provincial_park | CA | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| State Capitol State Park | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Parque Florestal Estadual de Nonoai | state_park | BR | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Allatoona Pass Battlefield | state_park | US | 1 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Law Island State Park | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Living Desert State Park | state_park | AU | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Angel's Rest Trailhead | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Shepperd's Dell State Natural Area | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| North Bass Island State Park | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Mitchell Point Trailhead | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Seven Streams Staging Area | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Pete French Round Barn State Heritage Site | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Albany State Marine Reserve | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| World Shooting and Recreational Complex | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Tijuana Estuary NP Point of Interest | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Benbow State Recreation Area | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Butte City Project Park Property | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| San Timoteo Canyon Park Property | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Verdugo Mountains Park Property | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| El Presidio de Santa Barbara State Historic Park | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Caspar Headlands State Natural Reserve | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |
| Rancho San Andrés Castro Adobe Park Property | state_park | US | 0 | 3.5 | 0.50 | sl, visitors, wv, area, age |

Мест с conf < 0.4 по типам: {'city': 4}.

Места с запасным значением (все компоненты неизвестны): 11. Первые 15: Juigalpa (pop 0, rating 0.0); León (pop 0, rating 0.0); Granada (City) (pop 0, rating 0.0); Bugarula (pop 0, rating 0.0); Chinandega (city) (pop 0, rating 0.0); Estelí (pop 0, rating 0.0); Jinotepe (City) (pop 0, rating 0.0); Bobito (pop 0, rating 0.0); Kamende (pop 0, rating 0.0); Kibula (pop 0, rating 0.0); Gospić (pop 0, rating 0.0).

## 6. Распределение rating по типам

Корзины по 1.0 (последняя 9.0-10.0); столбец ≈ доля мест типа (каждый символ `#` около 2%).

```
ВСЕ: n=19938 mean=4.26 median=4.00 max=9.2; >=8.0: 1459 (7.3%)
  0-1 |                                                    89
  1-2 | #####                                              1963
  2-3 | ###############                                    5812
  3-4 | #####                                              2084
  4-5 | #########                                          3555
  5-6 | ###                                                1039
  6-7 | ######                                             2212
  7-8 | ####                                               1725
  8-9 | ####                                               1418
  9-10 |                                                    41
regional_park: n=5987 mean=2.40 median=2.30 max=6.9; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 | ###########                                        1328
  2-3 | #################################                  3967
  3-4 | ####                                               450
  4-5 | #                                                  115
  5-6 | #                                                  104
  6-7 |                                                    23
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
city: n=3772 mean=6.43 median=7.20 max=9.2; >=8.0: 1122 (29.7%)
  0-1 |                                                    11
  1-2 |                                                    21
  2-3 | #####                                              372
  3-4 | #####                                              363
  4-5 | ##                                                 168
  5-6 | ###                                                259
  6-7 | #######                                            491
  7-8 | #############                                      965
  8-9 | ###############                                    1102
  9-10 |                                                    20
national_park: n=3291 mean=5.18 median=4.50 max=8.7; >=8.0: 10 (0.3%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 | #################################                  2204
  5-6 | ###                                                179
  6-7 | #########                                          583
  7-8 | #####                                              315
  8-9 |                                                    10
  9-10 |                                                    0
protected_other: n=1395 mean=2.46 median=2.00 max=7.6; >=8.0: 0 (0.0%)
  0-1 | ###                                                78
  1-2 | ######################                             604
  2-3 | ##########                                         291
  3-4 | ########                                           228
  4-5 | ###                                                73
  5-6 | ##                                                 69
  6-7 | ##                                                 42
  7-8 |                                                    10
  8-9 |                                                    0
  9-10 |                                                    0
world_heritage: n=1085 mean=6.45 median=6.00 max=8.5; >=8.0: 55 (5.1%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 |                                                    0
  5-6 |                                                    0
  6-7 | #####################################              807
  7-8 | ##########                                         223
  8-9 | ###                                                55
  9-10 |                                                    0
museum: n=724 mean=2.97 median=2.60 max=6.5; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | #################################                  472
  3-4 | ########                                           120
  4-5 | ########                                           109
  5-6 | #                                                  19
  6-7 |                                                    4
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
attraction: n=584 mean=3.86 median=3.80 max=7.6; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ###                                                31
  3-4 | ############################                       332
  4-5 | ################                                   189
  5-6 | #                                                  15
  6-7 | #                                                  14
  7-8 |                                                    3
  8-9 |                                                    0
  9-10 |                                                    0
lake: n=538 mean=4.65 median=4.50 max=9.1; >=8.0: 18 (3.3%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | #####                                              54
  3-4 | #############                                      135
  4-5 | ##############                                     154
  5-6 | ##########                                         109
  6-7 | ####                                               44
  7-8 | ##                                                 24
  8-9 | #                                                  15
  9-10 |                                                    3
historic: n=493 mean=5.08 median=4.60 max=8.1; >=8.0: 10 (2.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    2
  3-4 | ######                                             62
  4-5 | #########################                          243
  5-6 | #########                                          88
  6-7 | ###                                                34
  7-8 | #####                                              54
  8-9 | #                                                  10
  9-10 |                                                    0
other:beach: n=288 mean=3.25 median=2.50 max=7.4; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 | #                                                  8
  2-3 | ###############################                    181
  3-4 | #####                                              29
  4-5 | ###                                                17
  5-6 | #####                                              28
  6-7 | ####                                               21
  7-8 | #                                                  4
  8-9 |                                                    0
  9-10 |                                                    0
other:ski_resort: n=244 mean=4.59 median=3.80 max=8.2; >=8.0: 25 (10.2%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ####################                               98
  3-4 | ######                                             27
  4-5 | ####                                               21
  5-6 | ###                                                15
  6-7 | ######                                             29
  7-8 | ######                                             29
  8-9 | #####                                              25
  9-10 |                                                    0
airport: n=243 mean=5.47 median=5.50 max=8.7; >=8.0: 23 (9.5%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ####                                               19
  3-4 | ########                                           37
  4-5 | #########                                          46
  5-6 | #########                                          43
  6-7 | ########                                           40
  7-8 | #######                                            35
  8-9 | #####                                              23
  9-10 |                                                    0
mountain: n=237 mean=5.76 median=5.70 max=9.1; >=8.0: 11 (4.6%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 | #####                                              26
  4-5 | ########                                           38
  5-6 | ###############                                    71
  6-7 | ###########                                        50
  7-8 | #########                                          41
  8-9 | ##                                                 10
  9-10 |                                                    1
capital: n=203 mean=8.41 median=8.50 max=9.2; >=8.0: 185 (91.1%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 |                                                    0
  3-4 |                                                    0
  4-5 |                                                    0
  5-6 |                                                    0
  6-7 | #                                                  5
  7-8 | ###                                                13
  8-9 | #########################################          168
  9-10 | ####                                               17
other:cave: n=167 mean=3.23 median=2.90 max=6.6; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ###########################                        90
  3-4 | ################                                   55
  4-5 | ####                                               15
  5-6 |                                                    1
  6-7 | ##                                                 6
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:theme_park: n=154 mean=3.72 median=3.45 max=7.7; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 | #                                                  2
  2-3 | ####################                               63
  3-4 | ############                                       36
  4-5 | ########                                           25
  5-6 | ####                                               12
  6-7 | ###                                                9
  7-8 | ##                                                 7
  8-9 |                                                    0
  9-10 |                                                    0
other:sacred_site: n=146 mean=4.27 median=4.10 max=7.8; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ###                                                8
  3-4 | ############                                       34
  4-5 | ###########################                        80
  5-6 | #####                                              14
  6-7 | ###                                                8
  7-8 | #                                                  2
  8-9 |                                                    0
  9-10 |                                                    0
other:zoo: n=141 mean=3.61 median=3.60 max=6.1; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ############                                       35
  3-4 | ######################                             61
  4-5 | ############                                       34
  5-6 | ####                                               10
  6-7 |                                                    1
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:dive_site: n=100 mean=2.80 median=2.60 max=6.9; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ########################################           80
  3-4 | ########                                           17
  4-5 |                                                    1
  5-6 |                                                    1
  6-7 |                                                    1
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:garden: n=92 mean=3.39 median=3.40 max=5.7; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ################                                   30
  3-4 | ########################                           44
  4-5 | #########                                          17
  5-6 | #                                                  1
  6-7 |                                                    0
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
other:lighthouse: n=54 mean=3.24 median=3.35 max=5.0; >=8.0: 0 (0.0%)
  0-1 |                                                    0
  1-2 |                                                    0
  2-3 | ##################                                 19
  3-4 | ##########################                         28
  4-5 | ######                                             6
  5-6 | #                                                  1
  6-7 |                                                    0
  7-8 |                                                    0
  8-9 |                                                    0
  9-10 |                                                    0
```

## 7. Что изменилось бы в featured, если бы вместо score использовался rating (только счёт, ничего не применено)

Для оценки взят тот же селектор, что у `apply_featured.py` (`featured_lib.annotate`: верхние 35% по стране, ЮНЕСКО, малые страны, минимум 40), score заменён на `rating`. Воспроизведение текущего featured прежним score совпало на 18336 из 19938 мест (расхождения: каталог пересобирается, `feat` в снимке мог быть посчитан раньше).

| Показатель | Мест |
| --- | --- |
| featured сейчас (в снимке) | 7788 |
| featured при rating вместо score | 8328 |
| остались | 5821 |
| добавились | 2507 |
| выпали | 1967 |

Добавились: по subtype [('city', 1372), ('state_park', 354), ('lake', 151), ('provincial_park', 113), ('museum', 84), ('national_park', 70), ('nature_park', 61), ('capital', 43)]; по странам [('US', 409), ('CA', 195), ('CN', 164), ('TH', 71), ('AU', 70), ('IN', 69), ('SI', 47), ('ID', 46)].

Выпали: по subtype [('national_park', 574), ('nature_park', 211), ('wilderness', 128), ('state_park', 124), ('castle', 90), ('monument', 73), ('national_monument', 67), ('sacred_site', 65)]; по странам [('US', 476), ('CA', 198), ('AU', 73), ('RU', 59), ('UA', 54), ('LT', 53), ('FR', 51), ('IT', 51)].

По kind (kind, было, стало: мест): {'landmark,False,False': 3568, 'landmark,False,True': 1867, 'landmark,True,False': 659, 'landmark,True,True': 3171, 'national,False,False': 755, 'national,False,True': 70, 'national,True,False': 574, 'national,True,True': 1892, 'protected,False,False': 718, 'protected,False,True': 26, 'protected,True,False': 359, 'protected,True,True': 292, 'regional,False,False': 4602, 'regional,False,True': 544, 'regional,True,False': 375, 'regional,True,True': 466}.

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

