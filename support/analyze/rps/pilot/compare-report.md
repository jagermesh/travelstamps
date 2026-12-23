# RPS pilot: Claude vs GPT comparison (250 places, 1,420 contexts)

| Context | n both known | Claude mean | GPT mean | bias (C-G) | MAE | Spearman | within 1.0 | diff >= 1.5 | GPT null |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| global | 241 | 5.46 | 7.29 | -1.83 | 1.87 | 0.930 | 30% | 147 | 9/250 |
| country | 284 | 6.41 | 7.96 | -1.55 | 1.59 | 0.919 | 41% | 132 | 9/293 |
| interest | 380 | 5.85 | 7.86 | -2.01 | 2.07 | 0.914 | 25% | 239 | 18/398 |
| ci | 461 | 6.68 | 8.50 | -1.81 | 1.87 | 0.885 | 35% | 251 | 18/479 |
| all | 1366 | 6.18 | 7.99 | -1.81 | 1.87 | 0.905 | 33% | 769 | 54/1420 |

Global pairwise order agreement (pairs differing by >=1.0 in both models): 18287/18661 = 98.0%

- Global top-10 overlap: 8/10
- Global top-20 overlap: 17/20
- Global top-50 overlap: 43/50

Confidence distribution (known pairs): Claude {1: 59, 2: 589, 3: 718}; GPT {1: 132, 2: 381, 3: 853}

Bias by GPT score band (Claude - GPT):

- GPT 0-4: n=39, mean diff -0.30
- GPT 4-6: n=121, mean diff -2.30
- GPT 6-8: n=400, mean diff -2.71
- GPT 8-10.1: n=806, mean diff -1.37

## 30 largest disagreements

| Place | Context | Claude | GPT | diff |
|---|---|---:|---:|---:|
| Kmeťov | ci/SK/waterfalls | 2.5 (1) | 8.8 (1) | -6.3 |
| Pripyat amusement park | ci/UA/entertainmentParks | 9.5 (3) | 3.8 (3) | +5.7 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/BE/natureReserves | 2.7 (2) | 8.3 (2) | -5.6 |
| Pripyat amusement park | interest/entertainmentParks | 9.0 (3) | 3.4 (3) | +5.6 |
| Birougou National Park | ci/GA/nationalParks | 2.5 (1) | 8.0 (1) | -5.5 |
| Birougou National Park | country/GA | 2.5 (1) | 7.9 (1) | -5.4 |
| Nishi-Chugoku Sanchi Quasi-National Park | interest/stateAndRegionalParks | 2.0 (1) | 7.3 (1) | -5.3 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/MK/natureReserves | 2.7 (2) | 8.0 (1) | -5.3 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/BA/natureReserves | 3.2 (2) | 8.4 (1) | -5.2 |
| Nouakchott | ci/MR/capitals | 3.5 (2) | 8.7 (2) | -5.2 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/AT/natureReserves | 3.2 (2) | 8.3 (2) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/IT/natureReserves | 3.2 (2) | 8.3 (2) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/RO/natureReserves | 3.7 (2) | 8.8 (2) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/SI/natureReserves | 3.2 (2) | 8.3 (2) | -5.1 |
| Nilgiri Biosphere Reserve | interest/natureReserves | 4.0 (2) | 9.1 (3) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/CH/natureReserves | 2.7 (2) | 7.8 (1) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/ES/natureReserves | 2.7 (2) | 7.8 (1) | -5.1 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/FR/natureReserves | 2.7 (2) | 7.8 (1) | -5.1 |
| Birougou National Park | interest/nationalParks | 2.0 (1) | 7.0 (1) | -5.0 |
| Nishi-Chugoku Sanchi Quasi-National Park | ci/JP/stateAndRegionalParks | 2.5 (1) | 7.5 (1) | -5.0 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/BG/natureReserves | 3.2 (2) | 8.2 (2) | -5.0 |
| Lions' Gate | ci/JO/historicSites | 1.5 (2) | 6.4 (1) | -4.9 |
| Palace of Versailles | interest/filmLocations | 4.5 (2) | 9.3 (3) | -4.8 |
| Lions' Gate | country/JO | 1.5 (2) | 6.3 (1) | -4.8 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/AL/natureReserves | 3.2 (2) | 8.0 (1) | -4.8 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/CZ/natureReserves | 2.7 (2) | 7.5 (1) | -4.8 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/DE/natureReserves | 3.7 (2) | 8.5 (3) | -4.8 |
| Lake Sev | ci/AM/lakes | 2.0 (1) | 6.8 (1) | -4.8 |
| Kmeťov | country/SK | 2.5 (1) | 7.2 (1) | -4.7 |
| Ancient and Primeval Beech Forests of the Carpathians and Other Regions of Europe | ci/MK/unesco | 3.3 (2) | 7.9 (1) | -4.6 |

## Contexts where GPT said null (unknown) and Claude gave a score

54 contexts; Claude score mean 2.76, Claude confidence mean 1.59

- Iceberg Island State Marine Park / global: Claude 2.5 (conf 2)
- Iceberg Island State Marine Park / country/US: Claude 2.5 (conf 2)
- Iceberg Island State Marine Park / interest/stateAndRegionalParks: Claude 2.5 (conf 2)
- Iceberg Island State Marine Park / ci/US/stateAndRegionalParks: Claude 2.5 (conf 2)
- Pichogen River Mixed Forest Provincial Park / global: Claude 1.5 (conf 2)
- Pichogen River Mixed Forest Provincial Park / country/CA: Claude 1.5 (conf 2)
- Pichogen River Mixed Forest Provincial Park / interest/stateAndRegionalParks: Claude 1.5 (conf 2)
- Pichogen River Mixed Forest Provincial Park / ci/CA/stateAndRegionalParks: Claude 1.5 (conf 2)
- Freetown / global: Claude 2.5 (conf 1)
- Freetown / country/AG: Claude 3.0 (conf 1)
- Freetown / interest/regionalCities: Claude 2.5 (conf 1)
- Freetown / ci/AG/regionalCities: Claude 3.0 (conf 1)
- The Battery / interest/filmLocations: Claude 3.5 (conf 2)
- The Battery / ci/US/filmLocations: Claude 3.5 (conf 2)
- Cirišs Lake Nature Park / global: Claude 2.0 (conf 1)
- Cirišs Lake Nature Park / country/LV: Claude 2.5 (conf 1)
- Cirišs Lake Nature Park / interest/stateAndRegionalParks: Claude 2.0 (conf 1)
- Cirišs Lake Nature Park / ci/LV/stateAndRegionalParks: Claude 2.5 (conf 1)
- Hôtel Matignon / interest/filmLocations: Claude 2.5 (conf 1)
- Hôtel Matignon / ci/FR/filmLocations: Claude 2.5 (conf 1)
- Forêt de Dreux / global: Claude 2.5 (conf 2)
- Forêt de Dreux / country/FR: Claude 2.5 (conf 2)
- Forêt de Dreux / interest/natureReserves: Claude 2.5 (conf 2)
- Forêt de Dreux / ci/FR/natureReserves: Claude 2.5 (conf 2)
- Anderson Flats Provincial Park / global: Claude 1.5 (conf 2)

Scores that are multiples of 0.5: Claude 79%, GPT 24%
