# RPS v2 pilot 01 • Individual task

Read RUBRIC.md and one individual packet. Apply all four questions independently to every place. Ignore batch neighbours. Use the supplied countries and groups exactly. The groups list already combines base group and assigned interests. Read films and facts as evidence only. Do not add or remove group or country keys.

Return one JSON array in input order. Exactly one object per ID with the five required fields below. Every score object must contain only score and confidence. Use each country code once in each country map, each group once in each thematic map, and the entire country × group product. If groups is empty return {} and a separate empty group map per country. The sole optional field is issues, an array of objects with path (JSON Pointer to the affected score object, or "" for the whole place), kind (identity, geography, group, access, series or evidence), note (up to 24 English words). Never omit an uncertain score object. Keep ID strings unchanged. Do not produce positions.

Format example for one fictional country and one group, unrelated to actual candidates:

[{"id":"tsp:example","rps":{"score":5.2,"confidence":2},"rps_country":{"AA":{"score":7.3,"confidence":2}},"rps_interest":{"caves":{"score":null,"confidence":0}},"rps_country_interest":{"AA":{"caves":{"score":6.9,"confidence":1}}},"issues":[{"path":"/rps_interest/caves","kind":"evidence","note":"Insufficient knowledge of international cave comparisons."}]}]
