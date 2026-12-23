# Редакционный разбор 01R · 22 декабря 2026

[Все решения CSV](decisions.csv) · [Уточнить 22 ключа](pending.csv) · [Результаты двух моделей](JOINT.md) · [Каталог](../../../../catalog-review/README.md)

Разобраны все 125 пар с уверенным повтором и разрывом от 1,5 у 54 мест. У первых 11 мест проверены все 46 спорных ключей, включая 34 с разрывом от 3. Для этих 34 есть ориентиры по каждому ключу. Из остальных 12 в этой группе два требуют уточнения по морскому резервату.

| Выбор исходного балла для сравнения | Первые 11 мест | Все 54 места |
|---|---:|---:|
| GPT | 42 | 99 |
| Claude | 2 | 4 |
| Нужны сведения или решение по группе | 2 | 22 |

У 40 мест выбран ориентир для каждого спорного ключа. У 14 остались открытые вопросы. Отдельные 70 слабых пар и 35 отложенных ключей остаются в исходном реестре. У The Gully есть и слабые, и спорные пары.

## Правила чтения

В таблицах указаны исходные баллы 01R. Разрыв рассчитан на шкалах 01N до округления. Он отбирает пары для проверки и может быть больше разницы исходных баллов. Спор по фактам разрешён по карточке и свидетельствам. При близкой трактовке сохранён базовый ориентир GPT согласно §5 METHOD. Доли выбора моделей не измеряют их точность. Выбор Claude помечает редакционную рекомендацию при расхождении с базовым ориентиром.

Статус compare означает кандидат для сравнения с соседями. Окончательный балл не утверждён. Для review оставить значение пустым до ответа на вопрос в обосновании. При смене фактов проверить зависимые оси по §5. Никаких изменений видимости, прогресса или категорий. Ссылки включают материалы предыдущего исследования 01R, повторная внешняя сверка сосредоточена на первой группе. Источники служат только для внутренней проверки. Точные аргументы моделей доступны в [R](joint.csv) и [H](../01R-11/joint.csv) по id и path.

## Первая группа с разрывами от 3

### 1. Lascaux · wd:Q172125

Копия даёт самостоятельный опыт. Для закрытого оригинала не учитываем экспозицию Lascaux IV ни на одной оси.

[www.culture.gouv.fr](https://www.culture.gouv.fr/regions/drac-nouvelle-aquitaine/patrimoines-et-architecture-a-la-drac-nouvelle-aquitaine/l-archeologie-a-la-drac-nouvelle-aquitaine/immersion-inedite-a-lascaux-l-exposition-internationale-debute-a-bordeaux) · [archeologie.culture.gouv.fr](https://archeologie.culture.gouv.fr/lascaux/en/practical-information) · [archeologie.culture.gouv.fr](https://archeologie.culture.gouv.fr/lascaux/fr/informations-pratiques?language_content_entity=de) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.7 | 6.5 | 7.03 | GPT 0.7 |
| /rps_country/FR | 0.9 | 7.0 | 6.90 | GPT 0.9 |
| /rps_interest/caves | 1 | 7.0 | 6.98 | GPT 1 |
| /rps_interest/historicSites | 1.2 | 7.0 | 6.88 | GPT 1.2 |
| /rps_country_interest/FR/caves | 1.1 | 6.5 | 6.60 | GPT 1.1 |
| /rps_country_interest/FR/historicSites | 1.3 | 7.0 | 6.75 | GPT 1.3 |

### 2. Chauvet Cave · wd:Q374096

Публика видит реконструкцию. Статус UNESCO не открывает доступ к росписям оригинала, даже в тематическом списке.

[archeologie.culture.gouv.fr](https://archeologie.culture.gouv.fr/fr/archeologie-fiche-site/la-grotte-chauvet-pont-darc) · [www.masdelafontenette.com](https://www.masdelafontenette.com/en/the-chauvet-cave/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.7 | 5.5 | 6.28 | GPT 0.7 |
| /rps_country/FR | 0.8 | 6.0 | 6.15 | GPT 0.8 |
| /rps_interest/caves | 1 | 6.5 | 6.63 | GPT 1 |
| /rps_interest/historicSites | 1.1 | 6.5 | 6.60 | GPT 1.1 |
| /rps_interest/unesco | 1.1 | 5.5 | 5.85 | GPT 1.1 |
| /rps_country_interest/FR/caves | 1.1 | 6.0 | 6.25 | GPT 1.1 |
| /rps_country_interest/FR/historicSites | 1.2 | 6.5 | 6.55 | GPT 1.2 |
| /rps_country_interest/FR/unesco | 1.2 | 5.5 | 5.80 | GPT 1.2 |

### 3. Epidaurus · wd:Q233576

У Q233576 координаты 37.6333, 23.1601 и описание древнего города. Прибрежные руины и малый театр оправдывают остановку. Большой театр святилища исключён на всех осях.

[www.visitgreece.gr](https://www.visitgreece.gr/en/mainland/peloponnese/epidaurus) · [www.visitpeloponnese.com](https://www.visitpeloponnese.com/en/prdct/old-palea-epidaurus) · [whc.unesco.org](https://whc.unesco.org/en/list/491) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 5.1 | 8.3 | 5.35 | GPT 5.1 |
| /rps_country/GR | 5.6 | 8.8 | 4.85 | GPT 5.6 |
| /rps_interest/historicSites | 5.8 | 8.3 | 4.50 | GPT 5.8 |
| /rps_country_interest/GR/historicSites | 6.3 | 8.8 | 4.35 | GPT 6.3 |

### 4. Cosquer Cave · wd:Q747992

Посетитель реконструкции в Марселе не посещает затопленный оригинал. Запрет публичного входа подтверждён, самостоятельная ценность визита минимальна.

[archeologie.culture.gouv.fr](https://archeologie.culture.gouv.fr/archeo-sous-marine/fr/grotte-cosquer) · [archeologie.culture.gouv.fr](https://archeologie.culture.gouv.fr/cosquer/fr/valorisation-cosquer) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.3 | 4.0 | 5.30 | GPT 0.3 |
| /rps_country/FR | 0.4 | 4.5 | 5.13 | GPT 0.4 |
| /rps_interest/landmarks | 0.5 | 2.5 | 3.15 | GPT 0.5 |
| /rps_country_interest/FR/landmarks | 0.6 | 3.0 | 3.55 | GPT 0.6 |

### 5. Ekain cave · wd:Q1414019

Экскурсия Ekainberri проходит по копии. Для оригинала проверить на сравнении, оправдывает ли внешний опыт даже 2,2 в Испании.

[www.ekainberri.eus](https://www.ekainberri.eus/en/plan-your-visit/) · [tourisme.euskadi.eus](https://tourisme.euskadi.eus/contenidos/recurso_tecnico/aa30_folletos/en_def/folletos/Geopark.pdf#page=1) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 1.5 | 4 | 4.55 | GPT 1.5 |
| /rps_country/ES | 1.9 | 5 | 4.70 | GPT 1.9 |
| /rps_interest/landmarks | 1.8 | 3.5 | 3.70 | GPT 1.8 |
| /rps_country_interest/ES/landmarks | 2.2 | 4 | 3.70 | GPT 2.2 |

### 6. Hira · wd:Q850602

Подход и панорама подкрепляют ценность для допущенной аудитории в стране и среди достопримечательностей. Для caves выбираю более низкую оценку за скромный объём пещеры. Сакральная история сохраняет значение, особенно для сравнения внутри страны.

[hiradistrict.com](https://hiradistrict.com/en/experience/path-to-the-cave-of-hira/) · [travel.state.gov](https://travel.state.gov/en/international-travel/travel-advisories/saudi-arabia.html?os=fpn4c7ikwkinaag) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/SA | 8.5 | 2.5 | 3.85 | GPT 8.5 |
| /rps_interest/caves | 7.5 | 3.0 | 1.50 | Claude 3.0 |
| /rps_interest/landmarks | 8.3 | 3.5 | 1.80 | GPT 8.3 |
| /rps_country_interest/SA/caves | 8.7 | 3.0 | 3.00 | Claude 3.0 |
| /rps_country_interest/SA/landmarks | 8.8 | 4.0 | 2.15 | GPT 8.8 |

### 7. Garden of Ninfa · wd:Q1071076

Сезонное открытие подтверждено. Сад с руинами интересен, но для natureReserves важен наблюдаемый природный ландшафт. Нет основания переносить достоинства всего оазиса на сад.

[frcaetani.it](https://frcaetani.it/ninfa-calendario-aperture-2026/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/natureReserves | 5.2 | 6.0 | 3.45 | GPT 5.2 |
| /rps_country_interest/IT/natureReserves | 6 | 7.5 | 3.75 | GPT 6 |

### 8. Mongefossen · wd:Q2662478

Обе модели учитывают регулирование. Высота особенно интересна любителям водопадов, в Норвегии сильны альтернативы. Не обещать определённый сезон полноводья без данных о расходе воды.

[snl.no](https://snl.no/Mongefossen) · [www.rauma.kommune.no](https://www.rauma.kommune.no/_f/p1/i5a356567-6fdb-4660-b72e-304d3f0241e3/nv15e136fm-yml-r-0008_temarapport-landskapsbilde.pdf#page=48) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 3.7 | 3.0 | 2.20 | GPT 3.7 |
| /rps_country/NO | 3.5 | 4.0 | 2.65 | GPT 3.5 |
| /rps_interest/waterfalls | 4.8 | 4.0 | 2.20 | GPT 4.8 |
| /rps_country_interest/NO/landmarks | 3.7 | 3.5 | 2.35 | GPT 3.7 |
| /rps_country_interest/NO/waterfalls | 4.4 | 5.0 | 3.25 | GPT 4.4 |

### 9. Papahānaumokuākea Marine National Monument · wd:Q787425

Для обычной поездки нет регулярной программы на Мидуэе. Для natureReserves выяснить, какой наблюдательный маршрут реально разрешён посетителю со специальным интересом. Наличие разрешительной процедуры этого не доказывает.

[www.papahanaumokuakea.gov](https://www.papahanaumokuakea.gov/access/public_access.html) · [www.papahanaumokuakea.gov](https://www.papahanaumokuakea.gov/new-access/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 2.3 | 3.0 | 3.10 | GPT 2.3 |
| /rps_country/US | 2.7 | 2.5 | 1.55 | GPT 2.7 |
| /rps_interest/natureReserves | 4.6 | 4.5 | 2.75 | уточнить |
| /rps_country_interest/US/natureReserves | 4.9 | 4.0 | 1.80 | уточнить |

### 10. Lyon–Saint-Exupéry Airport · wd:Q1547

Вокзал Калатравы составляет часть впечатления от пересадки, но архитектура станции не характеризует сам терминал. Небольшой исходный разрыв не требует переоценки.

[calatrava.com](https://calatrava.com/index.php/projects/lyon-saint-exupery-airport-railway-station-colombier-saugnieu.html) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/airports | 3.5 | 4.0 | 3.10 | GPT 3.5 |
| /rps_country_interest/FR/airports | 4.2 | 4.5 | 2.90 | GPT 4.2 |

### 11. Puy du Fou · wd:Q3411109

Впечатление создают постановки и декорации. Внутри Франции это отдельная остановка. Для landmarks не переносить полный балл тематического парка. Проверку второго тега вести в CAT-032.

[w4.puydufou.com](https://w4.puydufou.com/hubfs/G%C3%A9n%C3%A9ral/Brochures%202026/Brochures%20unifi%C3%A9es%202026/Puy%20du%20Fou%20Guide%20Professionnels%20du%20Tourisme%202026%20EN.pdf#page=4) · [www.puydufou.com](https://www.puydufou.com/france/files/s3fs-public/Plan_Puy_du_Fou_2026.pdf#page=1) CAT-032

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/landmarks | 5.8 | 5.5 | 2.50 | GPT 5.8 |
| /rps_country_interest/FR/landmarks | 6.5 | 7.0 | 3.05 | GPT 6.5 |

## Остальные 43 места

### 12. AHS Centaur · wd:Q686392

ID обозначает судно. Claude обосновывает балл береговым мемориалом. Для места крушения учитывать глубину и охранную зону.

[placesofpride.awm.gov.au](https://placesofpride.awm.gov.au/stories/118086/198101) · [www.nepeannavalmuseum.org](https://www.nepeannavalmuseum.org/post/ahs-centaur) CAT-019

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.3 | 1.5 | 2.43 | GPT 0.3 |
| /rps_country/AU | 0.4 | 1.8 | 2.05 | GPT 0.4 |
| /rps_interest/landmarks | 0.5 | 2.0 | 2.55 | GPT 0.5 |
| /rps_country_interest/AU/landmarks | 0.7 | 2.5 | 2.90 | GPT 0.7 |

### 13. Lechuguilla Cave · wd:Q387771

Исследовательская работа не заменяет экскурсию. Для любителя достопримечательностей научный интерес возможен, но обычного входа нет.

[www.nps.gov](https://www.nps.gov/cave/learn/nature/lechuguilla_cave.htm) · [www.nps.gov](https://www.nps.gov/cave/planyourvisit/researchpermits.htm) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 1.8 | 2.5 | 2.85 | GPT 1.8 |
| /rps_country/US | 1.9 | 2.5 | 2.10 | GPT 1.9 |
| /rps_interest/landmarks | 2.5 | 2.5 | 2.05 | GPT 2.5 |
| /rps_country_interest/US/landmarks | 2.5 | 3.0 | 2.35 | GPT 2.5 |

### 14. Cave of the Crystals · wd:Q1190524

Описаны условия в руднике и работа исследователей. Требуется подтверждение режима посещения самой полости или документированного отсутствия такого доступа.

[oem.com.mx](https://oem.com.mx/elheraldodechihuahua/ciencia-y-salud/por-que-nadie-puede-entrar-a-la-cueva-de-los-cristales-de-naica-28064086) · [www.nationalgeographic.com](https://www.nationalgeographic.com/science/article/giant-crystal-cave-mexico-mystery-solved) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 1.2 | 1.5 | 1.85 | уточнить |
| /rps_country/MX | 1.3 | 2.0 | 1.90 | уточнить |
| /rps_interest/caves | 2.3 | 3.0 | 2.80 | уточнить |
| /rps_country_interest/MX/caves | 2.4 | 2.5 | 1.80 | уточнить |

### 15. Sounio National Park · wd:Q26046204

Древние выработки и ландшафт оправдывают выезд по Аттике. Храм не включён в основания.

[www.hh.gr](https://www.hh.gr/en/destinations/souriza-lavreotiki/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 5.1 | 4.5 | 2.55 | GPT 5.1 |
| /rps_country/GR | 6 | 6.5 | 2.75 | GPT 6 |

### 16. Rubin Museum of Art · wd:Q63751

Прежние залы закрыты. Для точки на карте не засчитываем выездную деятельность музея.

[rubinmuseum.org](https://rubinmuseum.org/about-us/faq/) CAT-010

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.5 | 1.5 | 2.35 | GPT 0.5 |
| /rps_country/US | 0.6 | 1.5 | 1.50 | GPT 0.6 |
| /rps_interest/museums | 0.4 | 2.0 | 2.70 | GPT 0.4 |
| /rps_country_interest/US/museums | 0.4 | 2.0 | 2.40 | GPT 0.4 |

### 17. Faxi · wd:Q2757091

Широкий невысокий каскад подходит для остановки по маршруту. В числе исландских водопадов много более сильных альтернатив.

[icelandfalls.com](https://icelandfalls.com/faxi/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/IS | 5.4 | 5.0 | 2.05 | GPT 5.4 |
| /rps_country_interest/IS/landmarks | 4.8 | 4.0 | 1.85 | GPT 4.8 |
| /rps_country_interest/IS/waterfalls | 5.1 | 5.0 | 2.65 | GPT 5.1 |

### 18. Wupatki National Monument · wd:Q639000

Доступный обзор пустынного ландшафта имеет собственную ценность. Археология остаётся главным впечатлением и не повышает природный балл.

[www.nps.gov](https://www.nps.gov/thingstodo/visit-wupatki-pueblo.htm) CAT-030

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/natureReserves | 3.9 | 3.0 | 1.80 | GPT 3.9 |
| /rps_country_interest/US/natureReserves | 4.5 | 4.5 | 2.65 | GPT 4.5 |

### 19. Northeast Greenland National Park · wd:Q309276

Разрешительный экспедиционный формат ограничивает обычный маршрут по Гренландии. Для целевого посетителя национальных парков арктическая экспедиция сама может быть целью. Верхнюю оценку проверить среди профильных альтернатив.

[expeditionsgreenland.gl](https://expeditionsgreenland.gl/en/rules-and-regulations/national-park-in-north-and-east-greenland) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/GL | 8.5 | 3.5 | 2.65 | Claude 3.5 |
| /rps_country_interest/GL/nationalParks | 9.3 | 5.0 | 1.95 | GPT 9.3 |

### 20. Flattery Rocks National Wildlife Refuge · wd:Q5457990

Официально описано наблюдение с берега. Claude обнуляет вклад закрытых для высадки островов, упуская вид на птиц с расстояния.

[www.fws.gov](https://www.fws.gov/locations/flattery-rocks-national-wildlife-refuge) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/US | 4.2 | 0.8 | 2.60 | GPT 4.2 |
| /rps_country_interest/US/natureReserves | 5.7 | 1.5 | 1.95 | GPT 5.7 |

### 21. Osmangazi Bridge · wd:Q25338950

Впечатление при пересечении залива сильнее для любителей сооружений. Обычному путешественнику мост служит преимущественно переправой.

[www.kgm.gov.tr](https://www.kgm.gov.tr/Sayfalar/KGM/SiteEng/Projeler/ProjelerDetay.aspx?q=20) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 3.9 | 3.5 | 2.50 | GPT 3.9 |
| /rps_country/TR | 4.7 | 4.5 | 2.15 | GPT 4.7 |
| /rps_interest/landmarks | 5.3 | 4.5 | 2.15 | GPT 5.3 |
| /rps_country_interest/TR/landmarks | 6.1 | 5.0 | 1.80 | GPT 6.1 |

### 22. The Gully Marine Protected Area · wd:Q742353

Проверить, есть ли разрешённые выходы именно в границы каньона. Утверждение о регулярных турах в резерв таком подтверждении нуждается.

[www.dfo-mpo.gc.ca](https://www.dfo-mpo.gc.ca/oceans/mpa-zpm/gully/index-eng.html) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 2.7 | 2.0 | 1.75 | уточнить |
| /rps_country/CA | 3.2 | 3.5 | 2.50 | уточнить |

### 23. Sacred Cenote · wd:Q2597058

С берега видна сама воронка. Ритуальная история усиливает впечатление внутри Чичен-Ицы. Оценка не подтверждает дайвинг.

[lugares.inah.gob.mx](https://lugares.inah.gob.mx/images/exposiciones/catalogos/Catalogo_928.pdf#page=184) · [cenotesmexico.org](https://cenotesmexico.org/cenote-sagrado/) CAT-020

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 5.8 | 5.0 | 2.35 | GPT 5.8 |

### 24. Mecca · wd:Q5806

Для допущенных посетителей паломничество формирует саму городскую среду. На сравнении проверить верхний диапазон по городскому опыту отдельно от значимости главной святыни.

[travel.state.gov](https://travel.state.gov/en/international-travel/travel-advisories/saudi-arabia.html?os=fpn4c7ikwkinaag) · [www.gov.uk](https://www.gov.uk/foreign-travel-advice/saudi-arabia/pilgrimage?googsrc=ai-uk) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/regionalCities | 8.9 | 4.5 | 1.65 | GPT 8.9 |
| /rps_country_interest/SA/regionalCities | 9.5 | 5.0 | 2.30 | GPT 9.5 |

### 25. Heard Island and McDonald Islands Marine Reserve · wd:Q1592370

Для общего путешественника удалённость и разрешительный порядок ограничивают роль в маршруте. Для профильного балла нужен пример согласованного наблюдения в морском резервате.

[www.antarctica.gov.au](https://www.antarctica.gov.au/antarctic-operations/stations-and-field-locations/heard-island/protection-and-management/permits/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 2.8 | 2 | 1.70 | GPT 2.8 |
| /rps_country/AU | 2.5 | 3 | 2.25 | GPT 2.5 |
| /rps_interest/natureReserves | 5.7 | 5 | 2.25 | уточнить |
| /rps_country_interest/AU/natureReserves | 5.9 | 5 | 2.00 | уточнить |

### 26. Ordino · wd:Q3885480

Историческая усадьба и центр поселения дают самостоятельный маршрут в масштабе Андорры. Не учитывать всю территорию прихода.

[visitandorra.com](https://visitandorra.com/en/points-of-interest/casa-d-areny-plandolit-museum/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/AD | 8.1 | 3.5 | 2.20 | GPT 8.1 |
| /rps_country_interest/AD/regionalCities | 8.6 | 4.0 | 1.80 | GPT 8.6 |

### 27. Patara Beach · wd:Q6978175

Длинный песчаный берег имеет самостоятельную пейзажную ценность. Руины рядом исключены из оценки пляжа.

[goturkiye.com](https://goturkiye.com/patara/see) · [gturkiye.com](https://gturkiye.com/regions/mediterranean/antalya/patara/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/landmarks | 4.8 | 4.0 | 2.20 | GPT 4.8 |
| /rps_country_interest/TR/landmarks | 6.2 | 5.5 | 2.05 | GPT 6.2 |

### 28. Kormoran · wd:Q708046

Глубина исключает обычное посещение. Подводная съёмка в музее относится к отдельному опыту.

[museum.wa.gov.au](https://museum.wa.gov.au/museums/museum-of-geraldton/great-depths/index.html) CAT-018

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.8 | 1.5 | 2.15 | GPT 0.8 |
| /rps_country/AU | 1.2 | 2.0 | 1.95 | GPT 1.2 |

### 29. Dry Falls · wd:Q38402

Древний уступ хорошо виден, действующего падения воды нет. Сначала решить применимость waterfalls к палеоводопадам. Обе оценки опираются на геологию.

[parks.wa.gov](https://parks.wa.gov/dry-falls-visitor-center) CAT-027

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/US/waterfalls | 7 | 6.5 | 2.15 | уточнить |

### 30. Sutter Buttes State Park · wd:Q49568202

Открытого входа в парк нет. Панорама вулканических холмов снаружи оставляет ограниченную ценность.

[www.parks.ca.gov](https://www.parks.ca.gov/?page_id=23452&pubDate=20260317) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 2.2 | 2.0 | 2.10 | GPT 2.2 |

### 31. Pripyat amusement park · wd:Q4345340

Проверить применимость entertainmentParks к неработающим аттракционам и доступ к месту. Историческую ценность не переносить на работающие развлечения.

[kyivregiontours.gov.ua](https://kyivregiontours.gov.ua/places/pripat) · [www.atlasobscura.com](https://www.atlasobscura.com/places/pripyat-amusement-park/) CAT-008

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/UA/entertainmentParks | 3.2 | 3.0 | 2.00 | уточнить |

### 32. Kryptos · wd:Q1345100

Обычные экскурсии по комплексу не предусмотрены. Известность скульптуры не даёт возможности её осмотреть.

[www.cia.gov](https://www.cia.gov/legacy/headquarters/kryptos-sculpture/) · [www.cia.gov](https://www.cia.gov/stories/story/ask-molly-june-13-2019/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/landmarks | 1.6 | 2.0 | 2.00 | GPT 1.6 |

### 33. Terem Palace · wd:Q2548788

Для внешнего вида куполов и крыши достаточно короткой остановки. Посещение интерьера не предполагается.

[www.lonelyplanet.com](https://www.lonelyplanet.com/points-of-interest/terem-palace/1483649) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 4.8 | 3.5 | 1.90 | GPT 4.8 |
| /rps_country/RU | 5.5 | 5.0 | 2.00 | GPT 5.5 |

### 34. Cueva de La Pasiega · wd:Q3776436

Требуются условия одобрения заявок для посетителей. Возможность обратиться и общая закрытость не определяют доступность профильной экскурсии.

[www.spain.info](https://www.spain.info/es/lugares-interes/cueva-pasiega/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 3.4 | 2.5 | 1.85 | уточнить |
| /rps_country/ES | 3.8 | 3.5 | 1.95 | уточнить |

### 35. Veliki slap · wd:Q53890063

Доступная тропа ведёт к конкретному крупному водопаду. Он заслуживает плановой остановки независимо от остальных озёр.

[np-plitvicka-jezera.hr](https://np-plitvicka-jezera.hr/wp-content/uploads/2023/04/Vodic-za-vodice.pdf#page=116) · [commons.wikimedia.org](https://commons.wikimedia.org/wiki/Category%3AVeliki_slap) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 7.1 | 6.0 | 1.95 | GPT 7.1 |
| /rps_interest/waterfalls | 7.7 | 6.5 | 1.55 | GPT 7.7 |

### 36. Soekarno Hatta International Airport · wd:Q749497

Система павильонов в первых терминалах создаёт характерное архитектурное впечатление. Для airports это самостоятельный критерий. Не переносить особенности на все терминалы.

[www.archnet.org](https://www.archnet.org/sites/2168) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/airports | 7.6 | 3.0 | 1.55 | GPT 7.6 |
| /rps_country_interest/ID/airports | 8.3 | 3.5 | 1.95 | GPT 8.3 |

### 37. Hierve el Agua · wd:Q155246

До решения о включении минеральных образований в waterfalls не приравнивать их к текущим каскадам. Сохранить интерес к самому ландшафту отдельно.

[visitmexico.com](https://visitmexico.com/es/destino/2184/hierve-el-agua-oaxaca) · [www.oaxaca.travel](https://www.oaxaca.travel/index.php/en-us/all-destinations/hierve-el-agua-en) CAT-025

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/waterfalls | 7.5 | 6.8 | 1.90 | уточнить |
| /rps_country_interest/MX/waterfalls | 8.2 | 8.0 | 1.85 | уточнить |

### 38. Giza · wd:Q81788

Город годится для самостоятельной остановки поблизости. Два ID пирамид уже представлены отдельно.

[egymonuments.gov.eg](https://egymonuments.gov.eg/archaeological-sites/giza-plateau/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 4.3 | 3.0 | 1.85 | GPT 4.3 |

### 39. New Chitose Airport · wd:Q908296

Кинотеатр и купальни внутри комплекса дают самостоятельную программу при пересадке. Для airports это прямое достоинство.

[www.hokkaido-airports.com](https://www.hokkaido-airports.com/rd_newchitose/tw/tmap/) · [www.hokkaido-airports.com](https://www.hokkaido-airports.com/en/new-chitose/spend/shop/148/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/airports | 7.8 | 7.0 | 1.85 | GPT 7.8 |
| /rps_country_interest/JP/airports | 8.2 | 7.5 | 1.50 | GPT 8.2 |

### 40. HMS Vanguard · wd:Q1565641

Статус контролируемого захоронения резко ограничивает обычный опыт у самого судна.

[www.orkney.gov.uk](https://www.orkney.gov.uk/latest-news/remembering-those-who-died-when-hms-vanguard-went-down) · [www.orkney.gov.uk](https://www.orkney.gov.uk/media/ygnbejja/item-7-proposed_scapa_flow_historic_marine_protected_area_report.pdf#page=3) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 1.3 | 1.5 | 1.80 | GPT 1.3 |

### 41. Gao · wd:Q188904

Уточнить современный маршрут по городу и его доступные остановки помимо гробницы. Одной истории Сонгай недостаточно для выбора между оценками.

[whc.unesco.org](https://whc.unesco.org/en/Mali_AFR/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/ML/regionalCities | 8.6 | 4.0 | 1.80 | уточнить |

### 42. HMHS Britannic · wd:Q215692

Для общего путешественника исключительная сложность профильного погружения резко ограничивает ценность. Не считать это подтверждением текущего допуска.

[euaculture.gr](https://euaculture.gr/en/the-hmhs-britannic-wreck-results-of-the-2025-research-expedition/) · [www.xpatathens.com](https://www.xpatathens.com/living-in-athens/what-s-new/local-news/item/9066-11-shipwrecks-now-accessible-to-divers) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 4.5 | 3.0 | 1.75 | Claude 3.0 |

### 43. Sauta Cave National Wildlife Refuge · wd:Q7427612

Сезонный вылет мышей можно наблюдать с оборудованной площадки. Закрытие входа в пещеру сохраняет главную возможность визита.

[www.fws.gov](https://www.fws.gov/refuge/sauta-cave) · [www.fws.gov](https://www.fws.gov/locations/sauta-cave-national-wildlife-refuge/law-enforcement) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/US | 6.1 | 2.0 | 1.75 | GPT 6.1 |

### 44. Upper Sioux Agency State Park · wd:Q3364014

Прежний парк официально закрыт. До решения по его текущему статусу не ранжировать как действующий парк штата.

[www.dnr.state.mn.us](https://www.dnr.state.mn.us/state-parks/park.html?id=spk00277) CAT-016

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/US/stateAndRegionalParks | 1.5 | 2.0 | 1.75 | уточнить |

### 45. Phoenix Islands Protected Area · wd:Q863815

Подтвердить доступный способ наблюдения рифов именно в резервате. Масштаб охраны и процедура выдачи разрешений недостаточны для высокого балла.

[whc.unesco.org](https://whc.unesco.org/en/list/1325) · [www.melad.gov.ki](https://www.melad.gov.ki/images/pipa/Permit_and_Guidelines/PIPA_Visitors_Guidelines.pdf#page=2) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/natureReserves | 8.4 | 8.0 | 1.75 | уточнить |

### 46. Innoko Wilderness · wd:Q6036112

Установить, какой водный или воздушный маршрут достигает конкретно Wilderness внутри более крупного резервата.

[www.fws.gov](https://www.fws.gov/locations/innoko-national-wildlife-refuge) · [wilderness.net](https://wilderness.net/visit-wilderness/?ID=262) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/US/natureReserves | 7.5 | 3.0 | 1.65 | уточнить |

### 47. Messel Pit · wd:Q639217

Организованный спуск в карьер делает ископаемые и геологическую историю частью реального визита. Природная ценность включает геологию.

[grube-messel.de](https://grube-messel.de/en/visit/) · [grube-messel.de](https://grube-messel.de/en/home/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/natureReserves | 7.3 | 6.0 | 1.65 | GPT 7.3 |
| /rps_country_interest/DE/natureReserves | 7.7 | 6.8 | 1.65 | GPT 7.7 |

### 48. Freetown · wd:Q3780

Маршрут по истории страны раскрывает становление столицы. Это сильное основание для национального списка без добавления соседних пляжей.

[tourismsierraleone.com](https://tourismsierraleone.com/where-to-go/freetown/) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/SL | 8.8 | 5 | 1.65 | GPT 8.8 |

### 49. Seokguram · wd:Q489820

Сначала решить, включать ли искусственные гроты в caves. Одна модель оценивает скульптурный ансамбль, другая геологию. Не переносить сюда балл храма.

[whc.unesco.org](https://whc.unesco.org/en/list/736) CAT-028

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/caves | 7.7 | 3.0 | 1.60 | уточнить |

### 50. Chiniot · wd:Q1017651

Самостоятельный архитектурный объект оправдывает поездку. При сравнении проверить место среди городов Пакистана без предположения о доступных мастерских.

[chiniot.punjab.gov.pk](https://chiniot.punjab.gov.pk/church) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country/PK | 7.1 | 3 | 1.55 | GPT 7.1 |

### 51. Mekedaatu · wd:Q37415

Уточнить, есть ли самостоятельный перепад воды, соответствующий waterfalls. Документированное ущелье и пороги сами по себе этого не устанавливают.

[old.karnatakatourism.org](https://old.karnatakatourism.org/tour-item/mekedatu/) · [www.prod.incredibleindia.gov.in](https://www.prod.incredibleindia.gov.in/content/incredible-india-v2/en/destinations/bengaluru/mekedatu.html) CAT-026

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/IN/waterfalls | 4.6 | 3.5 | 1.55 | уточнить |

### 52. Hamat Tiberias · wd:Q2916538

Термальные источники дают собственную природную тему. Не переносить художественную значимость мозаики на natureReserves.

[en.parks.org.il](https://en.parks.org.il/new/hammat-tiberias-national-park/) CAT-031

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_country_interest/IL/natureReserves | 5.9 | 4.5 | 1.55 | GPT 5.9 |

### 53. Holy Land Experience · wd:Q1625335

Снос основных сооружений устранил прежний повод для поездки. История парка не заменяет посещения.

[www.clickorlando.com](https://www.clickorlando.com/news/local/2023/06/12/holy-land-experiences-coliseum-now-gone-as-demolition-continues/) · [www.clickorlando.com](https://www.clickorlando.com/news/local/2023/04/28/miracle-makeover-crews-begin-tearing-down-holy-land-experience/) CAT-011

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps | 0.5 | 1.0 | 1.50 | GPT 0.5 |

### 54. London Heathrow Airport · wd:Q8691

Для авиационного интереса сочетание разнообразного движения и предусмотренных точек наблюдения оправдывает остановку. Доступность зависит от терминала.

[www.heathrow.com](https://www.heathrow.com/company/heathrow-fan-zone/tips-for-photographing-and-spotting) 

| Контекст | GPT | Claude | Разрыв 01N | Ориентир |
|---|---:|---:|---:|---|
| /rps_interest/airports | 6.5 | 5.0 | 1.50 | GPT 6.5 |

[Продолжение разбора и проверка категорий](../01R-followup/README.md)
