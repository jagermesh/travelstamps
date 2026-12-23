#!/usr/bin/env python3
"""Owner rule: a place with named art (Art/places/wd_Q<digits>.png) is featured. The score leaves some of them out, so each needs a
`feat: true` entry in Scripts/overrides.json. This offline script (no network) lists every numeric named-art place that is NOT
ai_featured in catalog.json and has no feat override, and with --write adds the missing overrides (same note as the earlier ones).
Seasonal variants (wd_Q169962_fall.png ...) are ignored. Ids that are not in the catalog (aliases, typos) are reported, never added.
Usage: python3 Scripts/sync_art_overrides.py [--write]      exit 1 when something is out of sync (check mode).
apply_featured.py calls check() after the catalog is written, so the build fails loudly when a new art batch is not covered."""
import datetime
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OVERRIDES = os.path.join(ROOT, "Scripts", "overrides.json")
CATALOG = os.path.join(ROOT, "Roampass", "Resources", "catalog.json")
ART = os.path.join(ROOT, "Art", "places")
EXCEPTIONS = os.path.join(ROOT, "Scripts", "art_not_featured.json")   # owner exceptions: art but not featured
NOTE = "named art (owner's artist, %s): places with named art are featured" % datetime.date.today().isoformat()


def find():
    """(missing overrides [(id, name)], ids with art but not in the catalog)"""
    cat = {p["id"]: p for p in json.load(open(CATALOG, encoding="utf-8"))["places"]}
    ov = json.load(open(OVERRIDES, encoding="utf-8")).get("places", {})
    skip = set(json.load(open(EXCEPTIONS, encoding="utf-8"))["ids"]) if os.path.exists(EXCEPTIONS) else set()
    missing, unknown = [], []
    for f in sorted(os.listdir(ART)):
        m = re.fullmatch(r"wd_(Q\d+)\.png", f)
        if not m:
            continue
        i = "wd:" + m.group(1)
        p = cat.get(i)
        if p is None:
            unknown.append(i)
        elif i in skip:
            continue
        elif not p.get("ai_featured") and not (i in ov and ov[i].get("feat") is True):
            missing.append((i, p["name"]))
    return missing, unknown


def check():
    """Returns True when in sync; prints a clear message otherwise."""
    missing, unknown = find()
    aliases = json.load(open(OVERRIDES, encoding="utf-8")).get("aliases", {})
    merged = [i for i in unknown if i in aliases]   # owner-approved duplicate merges: the art stays under the alias id (the app is not changed here)
    unknown = [i for i in unknown if i not in aliases]
    if merged:
        print("sync_art_overrides: named art kept under merged alias ids (info):", ", ".join(f"{i}->{aliases[i]}" for i in merged), file=sys.stderr)
    if unknown:
        print("sync_art_overrides: named art for ids that are not catalog places (alias? rename the file):", ", ".join(unknown), file=sys.stderr)
    if missing:
        print(f"sync_art_overrides: {len(missing)} named-art places are not featured and have no feat override:", file=sys.stderr)
        for i, n in missing:
            print(f"  {i} {n}", file=sys.stderr)
        print("Run: python3 Scripts/sync_art_overrides.py --write   then python3 Scripts/apply_featured.py", file=sys.stderr)
    return not missing and not unknown


def main():
    missing, unknown = find()
    for i, n in missing:
        print("missing override:", i, n)
    for i in unknown:
        print("not in catalog:", i)
    if "--write" in sys.argv and missing:
        d = json.load(open(OVERRIDES, encoding="utf-8"))
        raw = open(OVERRIDES, encoding="utf-8").read()
        d.setdefault("places", {})
        for i, _ in missing:
            d["places"].setdefault(i, {"feat": True, "note": NOTE})
        with open(OVERRIDES, "w", encoding="utf-8") as fh:   # same indent, and the file keeps its trailing newline if it had one
            json.dump(d, fh, ensure_ascii=False, indent=1)
            if raw.endswith("\n"):
                fh.write("\n")
        print(f"added {len(missing)} overrides to Scripts/overrides.json; now run Scripts/apply_featured.py")
        return 0
    return 0 if not missing and not unknown else 1


if __name__ == "__main__":
    sys.exit(main())
