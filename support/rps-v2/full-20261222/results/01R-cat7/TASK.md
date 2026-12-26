# RPS v2.1 • Individual judgments

Read RUBRIC.md and exactly one assigned packet. Judge each requested path independently using the rubric and your own knowledge. Ignore packet composition, ordering and the number of paths. Compare against real alternatives beyond this packet and catalog. A path names the audience, with country code and/or group where applicable.

When provided, the short editorial facts in additional_facts (in Russian) apply only to their matching paths. Use them as partial evidence alongside the catalog fields. No fact implies a direction, score, confidence level or permission to visit. For a ski resort, assess only that resort, never a settlement or census area sharing its name. Assess what ordinary visitors can lawfully experience. Distinguish features of the wider area from what this exact site offers. Do not assume access or invent details. If knowledge is insufficient or identity materially conflicts, give null with confidence 0. Otherwise give an independent score from 0 to 10 with at most one decimal and integer confidence 1 to 3.

Return only a UTF-8 JSON array in places order. Each object must contain exactly id (unchanged) and ratings (array). Include exactly one object per requested path in paths order with exactly these fields:

- path — unchanged string
- score — JSON number or null as above
- confidence — integer 0 to 3 as above
- note — one line of 1 to 24 English words separated by spaces explaining the judgment or the specific gap, including material concerns. No links.

No duplicate fields, extra keys, surrounding prose or markdown.

A category is a requested audience, not proof of visitor access. The subtype may be historical or refer to another role. Judge each requested role for this exact ID. Never give credit for an adjacent attraction, replica or separate resort. Treat a former ski area as a present-day site, not an operating resort.

This is an evidence review. A country code defines the comparison audience, not travel advice or a territorial claim. Use only the supplied paths. Where exact current access matters and the evidence is insufficient, return null, not a penalty. A past closure does not on its own establish permanent closure. Assess a former or limited-use site only for the existing visitor experience, never for a hypothetical reopening.
