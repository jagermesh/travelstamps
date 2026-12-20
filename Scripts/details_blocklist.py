"""Drops fields that must never be bundled from a details dict (id -> record), in place; returns the number of fields removed.
Call it just before details_store.save().
1. Explicit list: Scripts/details_blocklist.json, {"drop": {"<place id>": ["<field>", ...]}} (owner decisions).
2. Safeguard (conservative): a `website` whose host is under an occupation-authority domain (OCCUPATION_DOMAINS) is dropped for places whose
   countryCodes is exactly ["UA"] and whose region (or one of `regions`) is Crimea, Sevastopol, Donetsk, Luhansk, Zaporizhzhia or Kherson.
   Ukrainian .gov.ua / .ua sites are never touched."""
import json
import os
from urllib.parse import urlparse

HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "details_blocklist.json")
CATALOG = os.path.join(HERE, "..", "Roampass", "Resources", "catalog.json")
OCCUPATION_DOMAINS = ("rk.gov.ru", "sevastopol.gov.ru", "crimea.ru", "dnronline.su", "gov-lnr.ru", "lnr.gov.ru", "dnr.gov.ru", "donetsk.ru", "zaporizhzhia.gov.ru", "kherson.gov.ru")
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
    if places is None:
        places = json.load(open(CATALOG, encoding="utf-8"))["places"]
    for p in places:
        rec = records.get(p["id"])
        if rec and isinstance(rec.get("website"), str) and _occupied_ua(p) and _bad_host(rec["website"]):
            del rec["website"]
            n += 1
    return n
