"""Drops fields that must never be bundled from a details dict (id -> record), in place; returns the number of fields removed.
Call it just before details_store.save().
1. Explicit list: Scripts/details_blocklist.json, {"drop": {"<place id>": ["<field>", ...]}} (owner decisions).
2. Safeguard (conservative): a `website` whose host is under an occupation-authority domain (OCCUPATION_DOMAINS) is dropped for places whose
   countryCodes is exactly ["UA"] and whose region (or one of `regions`) is Crimea, Sevastopol, Donetsk, Luhansk, Zaporizhzhia or Kherson.
   Ukrainian .gov.ua / .ua sites are never touched.
3. Orphans: a record whose id is not an active (present, not retired) catalog place is dropped (aliases and retired places).
4. Tiny areas: `areaSquareKm` under MIN_AREA_KM2 (0.05) is dropped for every record, whatever step wrote it (serial parts brought in by
   details_for_new.py carry building-sized areas; apply_facts.py applies the same rule to older records)."""
import json
import os
from urllib.parse import urlparse

import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import catalog_io

HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "details_blocklist.json")
CATALOG = os.path.join(HERE, "..", "Roampass", "Resources", "catalog.json")
OCCUPATION_DOMAINS = ("rk.gov.ru", "sevastopol.gov.ru", "crimea.ru", "dnronline.su", "gov-lnr.ru", "lnr.gov.ru", "dnr.gov.ru", "donetsk.ru", "zaporizhzhia.gov.ru", "kherson.gov.ru")
MIN_AREA_KM2 = 0.05
OCCUPIED_REGION_WORDS = ("crimea", "sevastopol", "donetsk", "luhansk", "zaporizhzhia", "kherson")


def _occupied_ua(p):
    names = [p.get("region") or ""] + list(p.get("regions") or [])
    return p.get("countryCodes") == ["UA"] and any(w in n.lower() for n in names for w in OCCUPIED_REGION_WORDS)


def _bad_host(url):
    host = (urlparse(url).hostname or "").lower()
    return any(host == d or host.endswith("." + d) for d in OCCUPATION_DOMAINS)


def apply(records, places=None):
    n = 0
    for pid, fields in json.load(open(PATH, encoding="utf-8"))["drop"].items():
        rec = records.get(pid)
        for f in fields:
            if rec is not None and f in rec:
                del rec[f]
                n += 1
    for rec in records.values():
        a = rec.get("areaSquareKm")
        if isinstance(a, (int, float)) and a < MIN_AREA_KM2:
            del rec["areaSquareKm"]
            n += 1
    if places is None:
        places = catalog_io.load_places()
    active = {p["id"] for p in places if not p.get("retired")}
    for pid in [k for k in records if k not in active]:   # aliased-away or retired places keep no details record
        del records[pid]
        n += 1
    for p in places:
        rec = records.get(p["id"])
        if rec and isinstance(rec.get("website"), str) and _occupied_ua(p) and _bad_host(rec["website"]):
            del rec["website"]
            n += 1
    return n
