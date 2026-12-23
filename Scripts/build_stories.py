#!/usr/bin/env python3
"""Travel stories: validates Scripts/stories.json and writes Roampass/Resources/stories.json (offline, standard library only).

Source (edited by hand or in the admin tool): {"version": 1, "stories": {"wd:Q123": [{"title", "author", "url", "lang"}]}}.
Rules: the place id exists in Roampass/Resources/catalog.json and is not retired; an alias id (a dropped duplicate) is mapped to its
canonical id and reported as a warning; https URLs only; non-empty title and author; lang is a short language code (default "en");
no duplicate URL per place; at most 5 stories per place (ordered lists keep their order). Errors list every problem and exit 1 without
writing anything. The output has the same shape, ids sorted, stories in the given order. We only link out: no text or image of the
linked pages is copied.
Usage: python3 Scripts/build_stories.py"""
import json
import os
import re
import sys
import tempfile
from urllib.parse import urlsplit

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import catalog_io
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "Scripts", "stories.json")
CATALOG = os.path.join(ROOT, "Roampass", "Resources", "catalog.json")
OUT = os.path.join(ROOT, "Roampass", "Resources", "stories.json")
MAX_PER_PLACE = 5
ID_RE = re.compile(r"^wd:Q\d+$")
LANG_RE = re.compile(r"^[a-z]{2,3}(-[A-Za-z0-9]{2,8})?$")


def validate(source, catalog):
    """Returns (output dict, errors, warnings)."""
    errors, warnings = [], []
    if not isinstance(source, dict) or source.get("version") != 1 or not isinstance(source.get("stories"), dict):
        return None, ['stories.json must be {"version": 1, "stories": {...}}'], warnings
    places = {p["id"]: p for p in catalog["places"]}
    aliases = catalog.get("aliases", {})
    out = {}
    for pid, items in source["stories"].items():
        where = f"{pid}"
        if not isinstance(pid, str) or not ID_RE.match(pid):
            errors.append(f"{where}: not a place id (expected wd:Q<digits>)")
            continue
        target = pid
        seen = set()
        while target in aliases and target not in seen:
            seen.add(target)
            target = aliases[target]
        if target != pid:
            warnings.append(f"{pid}: is an alias of {target}; stored under {target}")
        p = places.get(target)
        if p is None:
            errors.append(f"{where}: not a place in the catalog")
            continue
        if p.get("retired"):
            errors.append(f"{where} ({p['name']}): the place is retired")
            continue
        if not isinstance(items, list):
            errors.append(f"{where} ({p['name']}): must be a list of stories")
            continue
        bucket = out.setdefault(target, [])
        urls = {s["url"] for s in bucket}
        for n, s in enumerate(items, 1):
            tag = f"{where} ({p['name']}) story {n}"
            if not isinstance(s, dict):
                errors.append(f"{tag}: must be an object")
                continue
            title = s.get("title"); author = s.get("author"); url = s.get("url"); lang = s.get("lang") or "en"
            bad = False
            if not isinstance(title, str) or not title.strip():
                errors.append(f"{tag}: empty title"); bad = True
            if not isinstance(author, str) or not author.strip():
                errors.append(f"{tag}: empty author"); bad = True
            if not isinstance(url, str) or urlsplit(url.strip()).scheme != "https" or not urlsplit(url.strip()).hostname:
                errors.append(f"{tag}: the url must be an https link ({url!r})"); bad = True
            if not isinstance(lang, str) or not LANG_RE.match(lang):
                errors.append(f"{tag}: lang must be a language code like en, de, fr ({lang!r})"); bad = True
            if bad:
                continue
            url = url.strip()
            if url in urls:
                errors.append(f"{tag}: duplicate url {url}")
                continue
            urls.add(url)
            bucket.append({"title": title.strip(), "author": author.strip(), "url": url, "lang": lang})
        if len(bucket) > MAX_PER_PLACE:
            errors.append(f"{where} ({p['name']}): {len(bucket)} stories, at most {MAX_PER_PLACE} allowed")
    out = {k: v for k, v in out.items() if v}
    return {"version": 1, "stories": {k: out[k] for k in sorted(out, key=lambda x: int(x[4:]))}}, errors, warnings


def main():
    source = json.load(open(SOURCE, encoding="utf-8")) if os.path.exists(SOURCE) else {"version": 1, "stories": {}}
    catalog = catalog_io.load_catalog()
    result, errors, warnings = validate(source, catalog)
    for w in warnings:
        print("warning:", w, file=sys.stderr)
    if errors:
        print(f"stories.json has {len(errors)} problem(s); nothing written:", file=sys.stderr)
        for e in errors:
            print("  -", e, file=sys.stderr)
        return 1
    data = (json.dumps(result, ensure_ascii=False, indent=1) + "\n").encode("utf-8")
    changed = False
    if not os.path.exists(OUT) or Path(OUT).read_bytes() != data:
        changed = True
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(OUT), prefix=".stories.", suffix=".tmp")
        with os.fdopen(fd, "wb") as f:
            f.write(data)
        os.replace(tmp, OUT)
    n = sum(len(v) for v in result["stories"].values())
    print(f"stories: {n} stories on {len(result['stories'])} places -> Roampass/Resources/stories.json")
    catalog_io.refresh_after("stories.json", changed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
