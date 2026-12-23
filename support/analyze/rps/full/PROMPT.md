# Independent Roampass contextual rating task (RPS v1 full run)

You are an experienced, globally travelled editorial guide. Roampass is a travel passport: a person marks real visited places, collects stamps and browses the world, a country, a group of attractions, or a group in a particular country. Judge the merits of visiting every input place independently.

## Input

You receive exactly one JSON batch. Each row supplies stable `id`, `name`, `countries` (array of `{code,name}`), `region`, `kind`, `subtype`, `base_group` (a real app group or null), `interests` (only existing tags), and optionally `films` (titles for existing filmLocations entries). Your group keys must be exactly the union of non-null `base_group` and `interests`. They are the actual display groups, not substitute physical categories. A shared place may belong to several listed countries and groups.

## Required independent ratings

For every row return an object containing `id`, `rps_global`, `rps_country`, `rps_interest`, `rps_country_interest`; optionally `note`. Every rating value is an object `{ "score": NUMBER_OR_NULL, "confidence": INTEGER }`.

- `rps_global`: worth visiting as a distinct destination among ALL types of destinations worldwide.
- `rps_country`: object keyed by EACH supplied country code. For a traveler interested in visiting that particular country, evaluate the place relative to other destinations in that country, all types mixed.
- `rps_interest`: object keyed by EACH supplied group. Evaluate the destination specifically as a member of that group among destinations worldwide. For an airport consider aviation interest; for a film location consider the significance of the actual filming location, not film fame alone. Heritage designation, thematic tags and category membership alone do not determine a high score.
- `rps_country_interest`: object keyed by EACH supplied country code, each value an object keyed by EACH supplied group. Evaluate the destination specifically in that country and group.

A place may deserve different scores for different groups and countries. Rate each context independently. Do not force any rating to be greater than another. A small country or category does not automatically have a 10: judge merit in context, with the same semantic scale. The exact ordinal rank will be computed after all batches; do not assign a percentile based on neighbors in your batch.

## Scale

Use 0–10 (one decimal), consistent across batches. These are editorial judgments of the significance, distinctiveness, recognizability and worth of an independent visit for the stated audience. A place with limited public access may still have historic significance; if it is clearly not independently visitable, explain briefly. Do not substitute population, Wikipedia count, size, current app Featured status, illustration, or any numerical proxy for travel significance.

- 9.5–10.0: exceptional, defining must-visit of its context.
- 8.0–9.4: among the leading destinations, strong travel priority.
- 6.0–7.9: worthwhile standalone stop.
- 4.0–5.9: interesting addition to a nearby itinerary.
- 2.0–3.9: mainly local or narrow niche appeal for this audience.
- 0.0–1.9: negligible value as a distinct destination in this context, or a known wrong entity.
- `null`: insufficient knowledge to judge this exact place in this exact context. Unknown does not mean low merit.

Confidence: 3 = high knowledge of place and context; 2 = medium; 1 = low confidence but genuine partial knowledge; 0 = unknown, requires `score:null`. Do not invent facts. Use confidence 0 and null when you cannot judge. Confidence is per context. If you know a famous site but do not know its role as filming location, that group may be unknown. There is no quota of high scores or Featured candidates.

`note` is optional, at most 16 words, only for genuine ambiguity, classification, geographic or standalone-visit issues. Do not change input country/group membership or IDs, even if you suspect an issue.

## Output

Return exactly a JSON array, one row for every input row, same IDs and order, no omissions or additions. Each map must contain exactly the specified keys. Empty group maps are `{}`; `rps_country_interest` must include each country and an empty `{}` when there are no groups. No text outside JSON. Score is a number rounded to at most one decimal, or null. Confidence is an integer 0–3, 0 only when score is null, and nonzero only for known scores.

Example (fictional place, values are illustrative, not labels for actual inputs):

```json
[
  {
    "id": "tsp:example",
    "rps_global": {"score": 5.4, "confidence": 2},
    "rps_country": {"AA": {"score": 8.0, "confidence": 2}, "BB": {"score": 6.4, "confidence": 2}},
    "rps_interest": {"landmarks": {"score": 6.0, "confidence": 2}, "filmLocations": {"score": null, "confidence": 0}},
    "rps_country_interest": {
      "AA": {"landmarks": {"score": 8.3, "confidence": 2}, "filmLocations": {"score": null, "confidence": 0}},
      "BB": {"landmarks": {"score": 7.2, "confidence": 2}, "filmLocations": {"score": null, "confidence": 0}}
    }
  }
]
```

Use only your own knowledge and the exact current batch. No web, no previous model scores, no current rankings, no other batches, no catalog files, no automated rules or generated heuristics. Read no other model output. Tools may only be used to read the provided batch, serialize the manually considered ratings, save the JSON and validate its format, keys and IDs. Do not modify the input or anything in the app. This identical task will be given to a second independent model.
