# Проба городов: каких крупных городов нет в каталоге

Дата: 2026-12-17. Только подсчёт, каталог не менялся. Источник: Wikidata (CC0), класс city (и подклассы), население P1082 не меньше 150 000, без исторических (P576). Скрипты: `Scripts/probe_cities_pop.py` (сеть, кэш, около минуты) и `Scripts/probe_cities_report.py` (офлайн, печатает эти таблицы).

## Коротко (по-русски)

- Всего городов с населением от 150 тысяч: 2 956. Из них уже в каталоге 1 525. Нет в каталоге 1 404 (после отсева административных единиц вроде "Greater Mexico City", "Konya Province", "City of Tshwane Metropolitan Municipality", Staten Island остался как город-район: таких отсеяно 24 по имени).
- Buffalo не попал по причине правил: ни одно из правил не про него. Iconic требует не менее 200 sitelinks и население от 200 тысяч (у Buffalo 122 sitelinks, 278 тысяч), либо население от 5 млн. Слой Cities берёт только центры первого уровня, города от миллиона и ручной список TOURISM_CITIES. Buffalo, Rochester и Richmond VA с населением 278k, 211k и 227k не подходят ни под одно. Сейчас они в каталоге только потому, что добавлены вручную (как и Sedona).
- Если добавить правило по населению, число новых городов такое: население от 200 тысяч: 959 (США 84, Европа около 107, остальной мир около 770); от 300 тысяч: 510; от 500 тысяч: 228 без отсева, 209 после.
- Рассмотренные правила (все цифры только для новых городов, которых ещё нет в каталоге):
  - A. США, население от 200k: 84 города. Прогноз featured по правилу страны/оценкам: около 36 (43%).
  - B. Весь мир, население от 300k и sitelinks от 20: 477 городов, около 177 пройдут в featured (37%). Больше всего Индия 69, Бразилия 65, США 43, Япония 37, Филиппины 34, Китай 33.
  - C. Весь мир, население от 500k: 209 городов, около 75 в featured (36%). Перекос в Индию, Китай и Бразилию.
- Прогноз featured основан на доле featured среди уже имеющихся в каталоге городов с тем же числом sitelinks (таблица ниже): до 40 sitelinks доля 5 до 15%, от 40 и выше 44%. Это оценка, настоящие оценки модели появятся только после батча мнений.
- Разбавление списка: правило A добавляет 84 города, из них примерно 36 попадут в featured, остальные 48 только в слой Cities. Правило B добавило бы почти 500 городов, из них примерно 180 featured, в основном Индия, Бразилия, Китай. Если цель крупные города США без перекоса, правило A (США от 200k) самое чистое.
- Примечание: в выборке есть элементы без английской метки (в списке видно как Q1636); их надо разбирать вручную перед любым импортом. Города, которые уже стоят в aliases каталога (например Cali), из подсчёта убраны.

## Таблицы (English)

Left out as administrative areas, not cities (metro areas, provinces, municipalities, districts, boroughs; by name): 24 of 1428; e.g. Greater Mexico City; New York metropolitan area; Metro Manila; Greater Buenos Aires; Greater Rio de Janeiro; Pudong New Area; City of Johannesburg Metropolitan Municipality; eThekwini Metropolitan Municipality; City of Ekurhuleni Metropolitan Municipality; City of Tshwane Metropolitan Municipality; Konya Province; Binhai New Area; Kocaeli Province; Nelson Mandela Bay Metropolitan Municipality; Tao

cities with population >= 150k (Wikidata, living): 2956; already in the catalog: 1525; NEW: 1404

### New cities: all (rows = population >=, columns = sitelinks >=)

| pop \ sl | >=0 | >=10 | >=20 | >=30 | >=40 |
|---|---|---|---|---|---|
| 150,000 | 1404 | 1353 | 1288 | 1169 | 909 |
| 200,000 | 959 | 929 | 890 | 816 | 660 |
| 250,000 | 688 | 665 | 640 | 597 | 508 |
| 300,000 | 510 | 495 | 477 | 447 | 389 |
| 400,000 | 317 | 306 | 297 | 277 | 248 |
| 500,000 | 209 | 200 | 192 | 181 | 162 |

### New cities: US (rows = population >=, columns = sitelinks >=)

| pop \ sl | >=0 | >=10 | >=20 | >=30 | >=40 |
|---|---|---|---|---|---|
| 150,000 | 138 | 138 | 137 | 137 | 136 |
| 200,000 | 84 | 84 | 83 | 83 | 82 |
| 250,000 | 56 | 56 | 56 | 56 | 56 |
| 300,000 | 43 | 43 | 43 | 43 | 43 |
| 400,000 | 24 | 24 | 24 | 24 | 24 |
| 500,000 | 15 | 15 | 15 | 15 | 15 |

### New cities: Europe (rows = population >=, columns = sitelinks >=)

| pop \ sl | >=0 | >=10 | >=20 | >=30 | >=40 |
|---|---|---|---|---|---|
| 150,000 | 172 | 156 | 155 | 155 | 155 |
| 200,000 | 105 | 96 | 95 | 95 | 95 |
| 250,000 | 71 | 62 | 61 | 61 | 61 |
| 300,000 | 41 | 36 | 35 | 35 | 35 |
| 400,000 | 23 | 19 | 18 | 18 | 18 |
| 500,000 | 19 | 15 | 14 | 14 | 14 |

### New cities: rest (rows = population >=, columns = sitelinks >=)

| pop \ sl | >=0 | >=10 | >=20 | >=30 | >=40 |
|---|---|---|---|---|---|
| 150,000 | 1094 | 1059 | 996 | 877 | 618 |
| 200,000 | 770 | 749 | 712 | 638 | 483 |
| 250,000 | 561 | 547 | 523 | 480 | 391 |
| 300,000 | 426 | 416 | 399 | 369 | 311 |
| 400,000 | 270 | 263 | 255 | 235 | 206 |
| 500,000 | 175 | 170 | 163 | 152 | 133 |

### Featured rate of cities already in the catalog by sitelinks (estimate for the new ones)

| sitelinks | catalog cities | ai_featured share |
|---|---|---|
| 0-9 | 138 | 15% |
| 10-19 | 304 | 5% |
| 20-29 | 486 | 5% |
| 30-39 | 565 | 7% |
| 40-+ | 2529 | 44% |

### Rule A: US, population >= 200k

New cities: **84**; estimated to pass the featured rule: about **36** (43%).

Top 10 countries: US 84

25 samples (largest first): Charlotte (US, 965k, sl 127); Jacksonville (US, 950k, sl 139); Fort Worth (US, 919k, sl 130); Seattle (US, 737k, sl 191); El Paso (US, 679k, sl 122); Portland (US, 653k, sl 141); Detroit (US, 639k, sl 175); Memphis (US, 633k, sl 141); Baltimore (US, 586k, sl 159); Milwaukee (US, 577k, sl 141); Albuquerque (US, 565k, sl 138); Tucson (US, 543k, sl 124); Fresno (US, 542k, sl 120); Kansas City (US, 508k, sl 123); Mesa (US, 504k, sl 97); Staten Island (US, 496k, sl 101); Omaha (US, 486k, sl 126); Colorado Springs (US, 479k, sl 115); Long Beach (US, 467k, sl 113); Virginia Beach (US, 459k, sl 105); Oakland (US, 441k, sl 131); Minneapolis (US, 430k, sl 147); Tulsa (US, 413k, sl 110); Bakersfield (US, 403k, sl 103); Wichita (US, 398k, sl 112)

Marked: Buffalo NY: already in catalog, Rochester NY: already in catalog, Sedona: already in catalog, Richmond VA: already in catalog

### Rule B: worldwide, population >= 300k and sitelinks >= 20

New cities: **477**; estimated to pass the featured rule: about **177** (37%).

Top 10 countries: IN 69, BR 65, US 43, JP 37, PH 34, CN 33, KR 19, PK 17, DE 13, MX 13

25 samples (largest first): Bogor (ID, 982k, sl 76); Ruzhou (CN, 975k, sl 28); Narayanganj (BD, 968k, sl 49); Charlotte (US, 965k, sl 127); Coimbatore (IN, 960k, sl 92); Danzhou (CN, 954k, sl 42); Solapur (IN, 952k, sl 70); Jacksonville (US, 950k, sl 139); Seongnam (KR, 949k, sl 62); Salé (MA, 945k, sl 70); Yingde (CN, 941k, sl 30); Luoding (CN, 937k, sl 31); Khartoum North (SD, 936k, sl 45); Kitakyūshū (JP, 935k, sl 92); Mysore (IN, 921k, sl 97); Qitaihe (CN, 920k, sl 41); Fort Worth (US, 919k, sl 130); Tiruchirappalli (IN, 917k, sl 79); Q1636 (PH, 914k, sl 47); São Gonçalo (BR, 897k, sl 58); Moradabad (IN, 888k, sl 59); Duque de Caxias (BR, 887k, sl 56); El Alto (BO, 885k, sl 51); Klang (MY, 878k, sl 56); Jamnagar (IN, 877k, sl 67)

Marked: Buffalo NY: already in catalog, Rochester NY: already in catalog, Sedona: already in catalog, Richmond VA: already in catalog

### Rule C: worldwide, population >= 500k

New cities: **209**; estimated to pass the featured rule: about **75** (36%).

Top 10 countries: IN 33, CN 23, BR 19, US 15, PH 13, KR 10, MX 9, EG 8, ID 7, JP 7

25 samples (largest first): Bogor (ID, 982k, sl 76); Ruzhou (CN, 975k, sl 28); Narayanganj (BD, 968k, sl 49); Charlotte (US, 965k, sl 127); Coimbatore (IN, 960k, sl 92); Danzhou (CN, 954k, sl 42); Solapur (IN, 952k, sl 70); Jacksonville (US, 950k, sl 139); Seongnam (KR, 949k, sl 62); Salé (MA, 945k, sl 70); Yingde (CN, 941k, sl 30); Luoding (CN, 937k, sl 31); Khartoum North (SD, 936k, sl 45); Kitakyūshū (JP, 935k, sl 92); Mysore (IN, 921k, sl 97); Qitaihe (CN, 920k, sl 41); Fort Worth (US, 919k, sl 130); Tiruchirappalli (IN, 917k, sl 79); Q1636 (PH, 914k, sl 47); São Gonçalo (BR, 897k, sl 58); Moradabad (IN, 888k, sl 59); Duque de Caxias (BR, 887k, sl 56); El Alto (BO, 885k, sl 51); Klang (MY, 878k, sl 56); Jamnagar (IN, 877k, sl 67)

Marked: Buffalo NY: already in catalog, Rochester NY: already in catalog, Sedona: already in catalog, Richmond VA: already in catalog

### The marked cities

| city | in catalog | population | sitelinks |
|---|---|---|---|
| Buffalo NY (Q40435) | yes | 278,349 | 122 |
| Rochester NY (Q49218) | yes | 211,328 | 104 |
| Sedona (Q80041) | yes | below 150k or no P1082 | - |
| Richmond VA (Q43421) | yes | 226,610 | 135 |
