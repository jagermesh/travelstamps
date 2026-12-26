"""Generate the same blind editorial packets for both readers. Offline only."""
import csv
import hashlib
import io
import json
import re
import sqlite3
import sys
import zipfile
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
FULL = HERE.parents[1]
ROOT = FULL.parents[2]
LOCAL = HERE.parent / "01R-local"
ARCHIVE = FULL / "deliver/01R-evidence-input.zip"
SEED = "RPS-2.1-01R-evidence-1"
HOLD = {"wd:Q387771", "wd:Q692174", "wd:Q5137614"}
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "Scripts"))
from rps_import import base_group  # noqa: E402

REPORTS = {
    "review212": "3cdaa75864f747c44bf6ba2c2b4849b6599acc6b2316eb02ad311fbdd615216c",
    "review885": "b3e072e27470462f5138764239ff9ebeca117e1118c2089297d1965c8c9b492c",
}
FACTS = set(
    """shortDescription inceptionYear areaSquareKm elevationMeters managedBy namedAfter
openedYear architect unescoYear lengthMeters heightMeters architecturalStyle floors highestPoint""".split()
)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def checked(file, digest):
    data = file.read_bytes()
    require(sha(data) == digest, f"SHA mismatch: {file}")
    return data


def reviewed():
    selected = defaultdict(dict)
    for name, digest in REPORTS.items():
        folder = LOCAL / "review1160" / name / "report"
        sums = {
            f: h
            for h, f in (
                line.split(maxsplit=1)
                for line in checked(folder / "SHA256SUMS", digest).decode().splitlines()
            )
        }

        def rows(f):
            data = checked(folder / f, sums[f])
            return csv.DictReader(io.StringIO(data.decode("utf-8-sig")))

        ready = [
            {k: r[k] for k in ("id", "name", "path", "fact")}
            for r in rows("paths.csv")
            if r["action"] == "ready"
        ]
        eligible = list(rows("eligible.csv"))
        require(eligible == ready, name)
        for r in eligible:
            key, path = r["id"], r["path"]
            require(path not in selected[key] and r["fact"].strip(), r)
            selected[key][path] = (name, r["name"], r["fact"])
    require(
        len(selected) == 803
        and sum(map(len, selected.values())) == 1140
        and HOLD <= selected.keys(),
        "unexpected selection",
    )
    return selected


def snapshot(folder, manifest, digest, prefix, ids):
    meta = json.loads(checked(folder / manifest, digest))
    found = {}
    for packet, info in meta["packets"].items():
        require(re.fullmatch(prefix + r"\d{3}", packet), packet)
        data = json.loads(
            checked(folder / "input" / (packet + ".json"), info["sha256"])
        )
        require(
            data["packet"] == packet and len(data["places"]) == info["places"], packet
        )
        for p in data["places"]:
            key = p["id"]
            if key in ids:
                require(key not in found, key)
                found[key] = packet, p
    require(found.keys() == ids.keys(), "incomplete snapshot")
    return meta, found


def verify(key, paths, local, individual, place, details, app):
    if key in HOLD:
        return "scope25"
    if not place or place.get("retired") or place.get("umbrella"):
        return "missing or inactive"
    row = app.execute(
        """SELECT name, kind, subtype, lat, lon, city_region,
        json_extract(extra,'$.regions'), json_extract(extra,'$.films')
        FROM places WHERE id=? AND NOT coalesce(retired,0) AND NOT coalesce(umbrella,0)""",
        (key,),
    ).fetchone()
    if not row:
        return "inactive app record"
    for n, field in enumerate(("name", "kind", "subtype")):
        if not (local[field] == individual[field] == place[field] == row[n]):
            return field
    if any(name != local["name"] for _, name, _ in paths.values()):
        return "review name"
    geo = [place["latitude"], place["longitude"]]
    if list(row[3:5]) != geo or local["coordinates"] != [round(x, 4) for x in geo]:
        return "coordinates"
    if individual.get("coordinates", local["coordinates"]) != local["coordinates"]:
        return "individual coordinates"
    for field, val in [
        ("region", row[5]),
        ("regions", json.loads(row[6] or "null")),
        ("films", json.loads(row[7] or "[]")),
    ]:
        if not (
            individual.get(field)
            == val
            == place.get(field, [] if field == "films" else None)
        ):
            return field
    countries = [
        dict(code=c, name=n)
        for c, n in app.execute(
            """SELECT country,name
        FROM place_country JOIN countries ON code=country WHERE place_id=? ORDER BY ord""",
            (key,),
        )
    ]
    if countries != individual["countries"] or not (
        [c["code"] for c in countries] == local["countries"] == place["countryCodes"]
    ):
        return "countries"
    tags = [
        r[0]
        for r in app.execute(
            "SELECT interest FROM place_interest WHERE place_id=? ORDER BY ord", (key,)
        )
    ]
    groups = sorted(set(tags + [base_group(row[1], row[2])]) - {None})
    if (
        tags != place.get("interests", [])
        or not groups == individual["groups"] == local["groups"]
    ):
        return "groups"
    valid = {"/rps"} | {"/rps_interest/" + g for g in groups}
    for c in local["countries"]:
        valid.add("/rps_country/" + c)
        valid.update(f"/rps_country_interest/{c}/{g}" for g in groups)
    if not paths.keys() <= set(local["paths"]) <= valid:
        return "paths"
    url = "https://www.wikidata.org/wiki/" + key[3:]
    facts = local["facts"]
    if not re.fullmatch(r"wd:Q[1-9]\d*", key) or individual.get("factsSource") != (
        url if individual["facts"] else None
    ):
        return "QID"
    if not facts.keys() <= FACTS or any(
        facts.get(k) != v for k, v in individual["facts"].items()
    ):
        return "snapshot facts"
    for db, col in [(details, "id"), (app, "place_id")]:
        fields = ",".join(
            "json_extract(json,'$." + k + "')" for k in ["sources", *facts]
        )
        values = db.execute(
            f"SELECT {fields} FROM details WHERE {col}=?", (key,)
        ).fetchone()
        if not values or not any(
            s.get("name") == "Wikidata"
            and s.get("license") == "CC0 1.0"
            and s.get("url") == url
            for s in json.loads(values[0] or "[]")
        ):
            return "CC0 source"
        if list(values[1:]) != list(facts.values()):
            return "structured facts"
    return ""


def prepare():
    chosen = reviewed()
    im, original = snapshot(
        FULL,
        "private/manifest.json",
        "26467ace4650fa5ba2add3f59423cf938bccca4d2808b3cc3b8f8f84b3c81267",
        "I",
        chosen,
    )
    lm, local = snapshot(
        LOCAL,
        "manifest.json",
        "ecad7d3fcae1f583a855bdd00f3eedb16e6b569c0f5ab12709746dad37cc37b6",
        "L",
        chosen,
    )
    require(
        all(im[k + "_sha256"] == lm[k] for k in ("catalog", "details")),
        "snapshot mismatch",
    )
    rubric = checked(FULL / "RUBRIC.md", im["rubric"])
    require((HERE / "RUBRIC.md").read_bytes() == rubric, "rubric drift")
    files = {"RUBRIC.md": rubric, "TASK.md": (HERE / "TASK.md").read_bytes()}
    catalog = json.loads((ROOT / "Scripts/data/catalog.json").read_bytes())["places"]
    places = {p["id"]: p for p in catalog}
    require(len(places) == len(catalog), "duplicate catalog id")
    details, app = [
        sqlite3.connect((ROOT / f).as_uri() + "?mode=ro", uri=True)
        for f in ("Scripts/data/details.sqlite", "Roampass/Resources/roampass.sqlite")
    ]
    batches, count, mapping, deferred = [], 0, [], []
    for key in sorted(chosen, key=lambda k: sha((SEED + k).encode())):
        lp, local_card = local[key]
        ip, i = original[key]
        paths = chosen[key]
        reason = verify(key, paths, local_card, i, places.get(key), details, app)
        packet = ""
        if not reason:
            if not batches or len(batches[-1]) >= 16 or count + len(paths) > 24:
                batches.append([])
                count = 0
            packet = f"E{len(batches):03}"
            count += len(paths)
            require(count <= 24, key)
            card = {
                k: i[k]
                for k in (
                    "id",
                    "name",
                    "countries",
                    "groups",
                    "kind",
                    "subtype",
                    "region",
                    "regions",
                    "films",
                )
                if k in i
            }
            card.update(
                coordinates=local_card["coordinates"],
                facts=local_card["facts"],
                paths=sorted(paths),
                additional_facts={p: paths[p][2] for p in sorted(paths)},
            )
            require(not re.search(r"https?://|www\.", json.dumps(card), re.I), key)
            batches[-1].append(card)
        for p in sorted(paths):
            mapping.append([key, p, paths[p][0], ip, lp, packet, reason])
            if reason:
                deferred.append([key, p, reason])
    app.close()
    details.close()
    for n, batch in enumerate(batches, 1):
        packet = f"E{n:03}"
        files[f"input/{packet}.json"] = encode(dict(packet=packet, places=batch))
    return files, mapping, deferred


def encode(data):
    return (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode()


def table(header, rows):
    output = io.StringIO()
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(header.split())
    writer.writerows(rows)
    return output.getvalue().encode()


def publish(folder, archive, files, private, seed):
    for name, data in {**files, **private}.items():
        dest = folder / name
        dest.parent.mkdir(exist_ok=True)
        dest.write_bytes(data)
    with zipfile.ZipFile(archive, "w") as z:
        for name, data in files.items():
            z.writestr(zipfile.ZipInfo(name), data)
    manifest = dict(
        seed=seed,
        archive=sha(archive.read_bytes()),
        hashes={k: sha(v) for k, v in {**files, **private}.items()},
    )
    (folder / "private/manifest.json").write_bytes(encode(manifest))


def contents():
    files, mapping, deferred = prepare()
    private = {
        "private/mapping.csv": table(
            "id path review original local packet reason", mapping
        ),
        "deferred.csv": table("id path reason", deferred),
    }
    return files, private


if __name__ == "__main__":
    publish(HERE, ARCHIVE, *contents(), SEED)
