"""Prepare current catalog contexts absent from the first blind input or requiring reassessment."""
import csv
import io
import json
import runpy
import sqlite3
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
# Load the adjacent generator under a distinct name even if this module is imported.
common = runpy.run_path(str(HERE.parent / "01R-evidence/generate.py"))
FULL, ROOT, LOCAL = (common[k] for k in ("FULL", "ROOT", "LOCAL"))
checked, require, sha = (common[k] for k in ("checked", "require", "sha"))
ARCHIVE = FULL / "deliver/01-new-input.zip"
SEED = "RPS-2.1-01-new-1"
sha = common["sha"]
CATALOG_ONLY = {"wd:Q1374774", "wd:Q4735998"}


def rows(path, digest):
    return csv.DictReader(io.StringIO(checked(path, digest).decode("utf-8-sig")))


def contexts(p):
    groups, countries = p["groups"], p["countryCodes"]
    return (
        {"/rps"}
        | {"/rps_country/" + c for c in countries}
        | {"/rps_interest/" + g for g in groups}
        | {f"/rps_country_interest/{c}/{g}" for g in groups for c in countries}
    )


def baseline():
    manifest = json.loads(
        checked(
            FULL / "private/manifest.json",
            "26467ace4650fa5ba2add3f59423cf938bccca4d2808b3cc3b8f8f84b3c81267",
        )
    )
    old = {}
    for packet, info in manifest["packets"].items():
        data = json.loads(checked(FULL / "input" / (packet + ".json"), info["sha256"]))
        for p in data["places"]:
            require(p["id"] not in old, p["id"])
            old[p["id"]] = p
    checked(HERE / "RUBRIC.md", manifest["rubric"])
    return old


def select(active, old):
    matched = {
        r["id"]
        for r in rows(
            FULL / "deliver/catalog-third-20261223/previous30.csv",
            "a3eeaf5656f37d7b5eebb4c6e6343084e3f43cdda84d16076e0cebcfc36ce31e",
        )
        if r["status"] == "matches_target"
    }
    new = active.keys() - old.keys()
    added = {
        k
        for k in active.keys() & old.keys()
        if "skiResorts" in active[k]["groups"] and "skiResorts" not in old[k]["groups"]
    }
    require(len(new) == 327 and len(added) == 11 and not (added & matched), "ski delta")
    tasks = defaultdict(dict)
    reviewed = common["reviewed"]()
    for k in new | added:
        p = active[k]
        require(
            p["groups"] == ["landmarks", "skiResorts"] and p["subtype"] == "ski_resort",
            k,
        )
        if k in new:
            require(k not in reviewed, k)
            tasks[k] = {path: "new resort" for path in contexts(p)}
        else:
            require(
                old[k]["groups"] == ["landmarks"]
                and old[k]["name"] == p["name"]
                and [c["code"] for c in old[k]["countries"]] == p["countryCodes"],
                k,
            )
            tasks[k] = {
                path: "added category"
                for path in contexts(p)
                if path.endswith("/skiResorts")
            }
            for path, (review, name, _) in reviewed.get(k, {}).items():
                require(
                    k not in common["HOLD"]
                    and name == p["name"]
                    and path in contexts(p),
                    k,
                )
                tasks[k][path] = review + " transferred after category change"
    delta = rows(
        LOCAL / "catalog-reconciliation/catalog-delta.csv",
        "69f1255f3ed46f2e0477f21f6161ff0bcbd62047accdc38de2163fb2d87f731d",
    )
    for r in delta:
        if r["status"] not in ("new", "recheck"):
            continue
        k, path = r["id"], r["path"]
        require(
            k in matched
            and k not in reviewed
            and k not in new | added
            and r["current_name"] == active[k]["name"]
            and path in contexts(active[k])
            and path not in tasks[k],
            k,
        )
        tasks[k][path] = "assignment " + r["assignment"] + " " + r["status"]
    return tasks, new, added, reviewed


def make_card(k, p, paths, reviewed, app, details):
    fields = ("id", "name", "kind", "subtype", "groups", "region", "regions", "films")
    card = {a: p[a] for a in fields if a in p}
    card.setdefault("films", [])
    card["countries"] = [
        dict(
            code=c,
            name=app.execute(
                "SELECT name FROM countries WHERE code=?", (c,)
            ).fetchone()[0],
        )
        for c in p["countryCodes"]
    ]
    card["coordinates"] = [round(p[a], 4) for a in ("latitude", "longitude")]
    facts = {}
    if k not in CATALOG_ONLY:
        names = sorted(common["FACTS"])
        cols = ",".join("json_extract(json,'$." + a + "')" for a in names)
        row = details.execute(
            "SELECT " + cols + " FROM details WHERE id=?", (k,)
        ).fetchone()
        require(row, k)
        facts = {a: v for a, v in zip(names, row) if v is not None}
    card.update(
        facts=facts,
        paths=sorted(paths),
        additional_facts={
            path: reviewed[k][path][2]
            for path in sorted(paths)
            if path in reviewed.get(k, {})
        },
    )
    individual = dict(card)
    if facts:
        individual["factsSource"] = "https://www.wikidata.org/wiki/" + k[3:]
    local = dict(card, countries=p["countryCodes"])
    problem = common["verify"](
        k, reviewed.get(k, {}), local, individual, p, details, app
    )
    require(problem == ("CC0 source" if k in CATALOG_ONLY else ""), (k, problem))
    require("https://" not in str(card) and "http://" not in str(card), k)
    return card


def contents():
    old = baseline()
    active = {}
    for p in json.loads((ROOT / "Scripts/data/catalog.json").read_bytes())["places"]:
        if not p.get("retired") and not p.get("umbrella"):
            p["groups"] = sorted(
                (
                    set(p.get("interests", []))
                    | {common["base_group"](p["kind"], p["subtype"])}
                )
                - {None}
            )
            active[p["id"]] = p
    tasks, new, added, reviewed = select(active, old)
    details, app = [
        sqlite3.connect((ROOT / f).as_uri() + "?mode=ro", uri=True)
        for f in ("Scripts/data/details.sqlite", "Roampass/Resources/roampass.sqlite")
    ]
    require(
        not new.intersection(
            r[0] for r in app.execute("SELECT DISTINCT place_id FROM rps")
        ),
        "new resorts already rated",
    )
    batches, mapping = [], []
    for cohort in (new | added, tasks.keys() - new - added):
        count = 24
        for k in sorted(cohort, key=lambda x: sha((SEED + x).encode())):
            paths = tasks[k]
            if count + len(paths) > 24 or len(batches[-1]) >= 16:
                batches.append([])
                count = 0
            card = make_card(k, active[k], paths, reviewed, app, details)
            batches[-1].append(card)
            count += len(paths)
            require(count <= 24, k)
            for path in card["paths"]:
                mapping.append(
                    [
                        k,
                        path,
                        paths[path],
                        f"N{len(batches):03}",
                        "catalog only"
                        if k in CATALOG_ONLY
                        else "catalog + CC0 source verified",
                    ]
                )
    details.close()
    app.close()
    files = {f: (HERE / f).read_bytes() for f in ("TASK.md", "RUBRIC.md")}
    for n, places in enumerate(batches, 1):
        packet = f"N{n:03}"
        files[f"input/{packet}.json"] = common["encode"](
            dict(packet=packet, places=places)
        )
    return files, {
        "private/mapping.csv": common["table"]("id path reason packet source", mapping)
    }


if __name__ == "__main__":
    common["publish"](HERE, ARCHIVE, *contents(), SEED)
