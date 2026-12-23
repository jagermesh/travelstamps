# RPS v2 pilot 01 • Comparative task

Read RUBRIC.md and exactly one comparison packet. Judge only context.axis, context.country and context.group. Null country means worldwide, null group means all types. Compare the actual alternatives here. Treat input order as arbitrary. Rank by independent visit merit for that audience, then assign fresh absolute scores on the shared scale. Check near ties and easily overlooked local specialists. No forced spread, exact quotas or relative rescaling. Unseen alternatives may be stronger. Never assume the packet is a complete population.

Return a JSON object with packet matching the input, ranked, unknown and contrasts. List every input ID exactly once across ranked and unknown. Each ranked entry has id, score, confidence (1–3), rank. Sort descending by score. Identical scores share a competition rank (1,1,3), ordered within ties by ascending ID. Rank equals one plus the number strictly better. Unknown entries have id, score null and confidence 0, no rank. Both types may include issues, an array of objects with kind (identity, geography, group, access, series or evidence) and note up to 24 English words. Use [] for any empty list. In contrasts give up to three short reasons for close or easily confused alternatives when possible. Use two distinct ranked IDs, a and b in output order, and reason up to 28 English words. Do not invent facts to break ties.

Fictional format example:

{"packet":"example","ranked":[{"id":"tsp:a","score":7.2,"confidence":3,"rank":1},{"id":"tsp:b","score":7.2,"confidence":2,"rank":1}],"unknown":[{"id":"tsp:c","score":null,"confidence":0}],"contrasts":[{"a":"tsp:a","b":"tsp:b","reason":"Different routes offer equally distinctive views."}]}
