#!/usr/bin/env python3
"""Which stored categories a place belongs to, decided by what it is and never by popularity (2026-12-26). Stdlib only, no network.

Rules: Scripts/category_rules.json (subtype, confirming Wikidata classes, conflicting classes). Reviewed single places:
Scripts/category_decisions.json. Facts: the P31 classes by stable id in Scripts/category_facts.json (Wikidata CC0).
`apply(places)` runs after catalog_fixes and before landmarks_exclusions, in build_catalog.build() and
Scripts/apply_catalog_fixes.py. It only adds: an existing category is never removed. An explicit `interests` decision
(catalog_fixes table, overrides.json) stops the rule for that place. A candidate that is not confirmed keeps its categories and is
reported. skiResorts, diveSites, cities, capitals, unesco and filmLocations have no class rule: editorial or role sets."""
import json
import sys
from pathlib import Path

import catalog_fixes as cf

HERE = Path(__file__).resolve().parent
RULES = HERE / "category_rules.json"
DECISIONS = HERE / "category_decisions.json"
FACTS = HERE / "category_facts.json"
ICONIC = HERE / "iconic_cities.json"
CITY_TAGS = {"capitals", "cities", "regionalCities"}
GENERIC_SUBTYPES = {"landmark", "tourist_attraction"}


def load_rules():
    return json.loads(RULES.read_text(encoding="utf-8"))["rules"]


def load_decisions():
    return json.loads(DECISIONS.read_text(encoding="utf-8"))["places"]


def iconic_ids():
    return set(json.loads(ICONIC.read_text(encoding="utf-8"))["ids"])


def load_facts():
    return json.loads(FACTS.read_text(encoding="utf-8"))["types"]


def facts_with(fetched, refresh=False):
    """The snapshot completed with `fetched` ({id: classes}, the builder's details() by id). The snapshot wins unless `refresh`,
    so a rebuild gives the same result; the file is rewritten only when it changes."""
    old = FACTS.read_text(encoding="utf-8")
    doc = json.loads(old)
    types = doc["types"]
    for pid, classes in fetched.items():
        if classes and (refresh or pid not in types):
            types[pid] = sorted(classes, key=lambda q: int(q[1:]))
    doc["types"] = dict(sorted(types.items(), key=lambda kv: int(kv[0][4:])))
    text = json.dumps(doc, ensure_ascii=False, separators=(",", ":"))
    if text != old:
        FACTS.write_text(text, encoding="utf-8")
    return doc["types"]


def confirms(rule, classes):
    classes, listed = set(classes), set(rule["classes"])
    if not classes & listed or classes & set(rule.get("conflicts", [])):
        return False
    return not (rule.get("onlyListedClasses") and classes - listed)


def profile_subtype(classes):
    """Subtype for a NEW generic landmark whose classes confirm a category (None = keep the generic one)."""
    for rule in load_rules().values():
        if rule["subtypes"] and confirms(rule, classes):
            return rule["subtypes"][0]
    return None


def _explicit():
    """Ids whose stored categories are fixed by an earlier explicit decision."""
    ids = {pid for pid, e in cf.load_table()["places"].items() if "interests" in e["fields"]}
    overrides = HERE / "overrides.json"
    if overrides.exists():
        ids |= {pid for pid, o in json.loads(overrides.read_text(encoding="utf-8")).get("places", {}).items()
                if o.get("interests") is not None}
    return ids


def apply(places, facts=None):
    """Mutates `places`; returns ({id: [added categories]}, [(id, category)] not confirmed by the classes)."""
    rules, decisions = load_rules(), load_decisions()
    facts = load_facts() if facts is None else facts
    explicit = _explicit()
    added, held = {}, []
    for p in places:
        pid = p["id"]
        if p.get("retired"):
            continue
        have = set(p.get("interests", []))
        decision = decisions.get(pid, {})
        keep = set(decision.get("keep", []))
        new = set(decision.get("add", [])) - have
        if pid not in explicit:
            for category, rule in rules.items():
                if category in have | new | keep:
                    continue
                if rule["subtypes"] is None:   # any type: the class alone decides (an airport typed as a generic landmark)
                    if confirms(rule, facts.get(pid, [])):
                        new.add(category)
                elif p["kind"] == "landmark" and p["subtype"] in rule["subtypes"]:
                    if confirms(rule, facts.get(pid, [])):
                        new.add(category)
                    else:
                        held.append((pid, category))
            if p["kind"] == "landmark" and p["subtype"] == "city" and not (have | new) & CITY_TAGS:
                new.add("regionalCities")   # every ordinary city, whatever its population
        if new:
            cf._set(p, "interests", [i for i in cf.INTEREST_ORDER if i in have | new])
            added[pid] = sorted(new)
    for pid, category in held:
        print(f"  category rules: {pid} {category}: class not confirmed, categories kept", file=sys.stderr)
    return added, held
