"""Offline artwork evidence inventory. Run from the project root with Python 3."""
import csv
import hashlib
import json
import re
import sqlite3
from collections import Counter
from functools import lru_cache
from pathlib import Path

SIGN_HASH = "6d8d00e080bc0c3d38cfb1c14adc953b2f6830e65863b06bbffba1cbaa594169"
BASE = Path("Art/provenance")
OUT = BASE / "license-audit-20261222"
LOGS = BASE / "records"
DRAFT = Path("support/analyze/new-place-art")
ICONS = Path("Roampass/Resources/Assets.xcassets")
IMAGE = {".pdf", ".png", ".jpg", ".jpeg", ".svg", ".webp"}
URL = re.compile(r"https?://[^\s\"<>]+")
REMOTE_IMAGE = re.compile(r"\.(?:jpe?g|png|webp|svg|gif|heic|tiff?)(?:[?#]|$)", re.I)


def read(path):
    with path.open() as stream:
        yield from map(json.loads, stream)


def write(name, rows):
    with (OUT / name).open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


@lru_cache(None)
def digest(path):
    if not path.is_file():
        return ""
    return hashlib.sha256(path.read_bytes()).hexdigest()


def inventory():
    for root in (Path("Art"), DRAFT, ICONS):
        for path in sorted(root.rglob("*")):
            if BASE not in path.parents and path.suffix.lower() in IMAGE:
                yield path


@lru_cache(64)
def raw(path):
    return json.loads((BASE / path).read_text())


def context(record):
    item = raw(record["record"])
    pointer = record["json_pointer"]
    if pointer != "/":
        for part in pointer[1:].split("/"):
            key = part.replace("~1", "/").replace("~0", "~")
            item = item[int(key)] if isinstance(item, list) else item[key]
    return item


def fields(obj, key=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from fields(v, k)
    elif isinstance(obj, list):
        for v in obj:
            yield from fields(v, key)
    elif isinstance(obj, str):
        yield key, obj


def role(path):
    if "blocked-drafts-20261222" in path.parts:
        return "blocked"
    if "superseded-20261222" in path.parts:
        return "superseded"
    if DRAFT in path.parents:
        return "staged"
    if ICONS in path.parents:
        return "bundle asset"
    group = path.parts[1]
    if group in ("places", "generic", "tips"):
        return group
    if group in ("badges", "ranks") and len(path.parts) == 4:
        return group
    if group == "postcards" and path.suffix != ".png":
        return "wordmark source"
    return "outside bundle"


def location(file, line):
    return f"{file}:{line}"


def later_records():
    moves = {(r["original_path"], r["sha256"]): r["current_path"]
             for f in LOGS.glob("*/relocations.jsonl") for r in read(f)}
    for r in read(OUT / "blocked-moves.jsonl"):
        moves[r["original_path"], r["sha256"]] = r["current_path"]
    blocked_paths = {r["original_path"]: r["current_path"] for r in read(OUT / "blocked-moves.jsonl")}
    for f in LOGS.glob("*/generation.jsonl"):
        for r in read(f):
            if "replaced_sha256" in r:
                moves[r["target_path"], r["replaced_sha256"]] = r["prior_master_archived_at"]
    reviewed = {(r.get("file", r.get("master_path")), r["sha256"])
                for f in LOGS.glob("*/visual-review.jsonl") for r in read(f)
                if "pass" in r.get("review", r.get("verdict", "")).lower()}
    db = sqlite3.connect("file:Roampass/Resources/details.sqlite?mode=ro", uri=True)
    later, credits = {}, []
    for file in sorted(LOGS.glob("*/alternatives.jsonl")):
        for line, r in enumerate(read(file), 1):
            key = r["target_path"], r["master"]["sha256"]
            path = moves.get(key, key[0])
            later[path, key[1]] = r, location(file, line), r["status"] == "accepted_visual_review"
    for file in sorted(LOGS.glob("*/generation.jsonl")):
        for line, r in enumerate(read(file), 1):
            key = r["target_path"], r["master"]["sha256"]
            path = moves.get(key, key[0])
            path = blocked_paths.get(path, moves.get((path, key[1]), path))
            label = location(file, line)
            later[path, key[1]] = r, label, key in reviewed
            result = db.execute("SELECT json FROM details WHERE id=?", (r.get("place_id"),)).fetchone()
            if result:
                details = json.loads(result[0])
                summary = details.get("summary", "")
                if summary and summary[:55] in r["prompt"]:
                    start = r["prompt"].index(summary[:55])
                    length = 0
                    for a, b in zip(summary, r["prompt"][start:]):
                        if a != b:
                            break
                        length += 1
                    credits.append(dict(record=label, target=path, sha256=key[1], matched_characters=length,
                                        attribution="Text from Wikipedia, CC BY-SA 4.0",
                                        article=details.get("wikipediaURL", ""),
                                        license="https://creativecommons.org/licenses/by-sa/4.0/",
                                        use="Summary excerpt in historical generation prompt"))
    db.close()
    write("prompt-attribution.csv", credits)
    return later


def main():
    legacy = {a["path"]: a for a in read(BASE / "assets.jsonl")}
    records = {r["record_index"]: r for r in read(BASE / "generation-records.jsonl")}
    later = later_records()
    queue = {(a["target"], a["sha256"]): a["source_links"]
             for a in json.loads(Path("support/analyze/art-production.json").read_text())}
    for f in LOGS.glob("*/prior-queue.jsonl"):
        for previous in read(f):
            r = previous["queue"]
            queue["Art/rights-review/superseded-20261222/" + Path(r["target"]).name, r["sha256"]] = r["source_links"]
    replaced = {r["target_path"]: r["prior_master_archived_at"] for file in LOGS.glob("*/generation.jsonl")
                for r in read(file) if "replaced_sha256" in r
                and legacy.get(r["target_path"], {}).get("sha256") == r["replaced_sha256"]}
    for name, old in replaced.items():
        if name in legacy:
            legacy[old] = legacy.pop(name)
    catalog = {p["id"].replace(":", "_"): p for p in
               json.loads(Path("Roampass/Resources/catalog.json").read_text())["places"]}
    files = {str(p): digest(p) for p in inventory()}
    origins = {}
    for r in read(BASE / "originals.jsonl"):
        h = r["sha256"]
        for p in (Path(replaced.get(r["preserved_at"], r["preserved_at"])), BASE / "originals" / (h + ".png")):
            if digest(p) == h:
                origins[h] = str(p)
                break
    rows = []
    for name in sorted(files.keys() | legacy.keys() | {k[0] for k in later}):
        path = Path(name)
        h = files.get(name, "")
        asset = legacy.get(name, {})
        current = later.get((name, h))
        group = role(path)
        place = catalog.get("_".join(path.stem.split("_")[:2]), {}) if group == "places" else {}
        urls, refs, prompt_urls, hash_urls = set(), set(), set(), set()
        linked_indexes = []
        brief = ""
        evidence, prompt, source, review = "unmatched", "missing", "", ""
        links = queue.get((name, h), [])
        if current:
            r, evidence, passed = current
            prompt = "hash-linked" if r.get("prompt") else "missing"
            brief = r["prompt"]
            prompt_urls.update(URL.findall(brief))
            review = "pass recorded" if passed else "no pass found"
            source_hash = r["source"]["sha256"]
            if source_hash == h:
                source = "identical"
            elif digest(BASE / "originals" / (source_hash + ".png")) == source_hash:
                source = "archived source"
            elif digest(Path(r["source_path"])) == source_hash:
                source = "local source"
            else:
                source = "missing source"
            if r.get("reference_images"):
                refs.update(map(str, r["reference_images"]))
        elif asset.get("sha256") == h and h:
            evidence = "assets.jsonl"
            indexes = asset["hash_linked_prompt_record_indexes"]
            linked_indexes = indexes
            brief = " ".join(str(records[i]["prompts"]) for i in indexes)
            if indexes:
                prompt = "hash-linked"
            if h in origins:
                source = "identical"
            elif asset["verified_transformation_records"]:
                source = "recorded exact replay"
            else:
                source = "inventory only"
            for i in asset["record_indexes"]:
                rec = records[i]
                for k, v in fields(context(rec)):
                    urls.update(URL.findall(v))
                    if i in asset["matched_hash_record_indexes"]:
                        hash_urls.update(URL.findall(v))
                    if re.search("reference|input|attach", k, re.I) and REMOTE_IMAGE.search(v):
                        refs.add(v.split("trailstamp/")[-1])
                if i in indexes:
                    prompt_urls.update(URL.findall(json.dumps(rec["prompts"])))
                if source == "inventory only" and any(s in origins for s in rec["source_hashes"].values()):
                    source = "associated source"
        urls.update(links)
        urls.update(prompt_urls)
        flags = []
        if evidence == "unmatched":
            flags.append("missing file" if not h else "unmatched hash")
        if source == "missing source":
            flags.append(source)
        if prompt_urls:
            flags.append("prompt URL")
        if any(REMOTE_IMAGE.search(u) for u in urls):
            flags.append("remote image URL")
        if any(not re.search(r"https?://(?:[^/]+\.)?(?:wikipedia\.org|wikidata\.org|nps\.gov)/", u)
               for u in links):
            flags.append("queue external context")
        external = {u for u in urls if not re.match(
            r"https?://(?:[^/]+\.)?(?:wikipedia\.org|wikidata\.org|nps\.gov)/", u)}
        if external and evidence == "assets.jsonl":
            flags.append("legacy external metadata" if external & hash_urls else "associated external metadata")
        if group == "places" and not place:
            flags.append("no catalog entry")
        if group == "places" and place.get("subtype") in (
                "monument", "theme_park", "museum", "skyscraper", "tower", "bridge"):
            flags.append("subject screening")
        if group == "places" and re.search(
                r"disney|universal studios|legoland|merlion|crazy horse|guggenheim|louvre|burj khalifa|"
                r"opera house|space needle|hollywood sign|eiffel tower|gardens by the bay|statue of unity|"
                r"atomium|little mermaid|cloud gate|olympic|harry potter|hard rock|warner bros|coca.cola|"
                r"paramount|ferrari|sea ?world|marvel|pixar|star wars|lego land|six flags|madame tussauds",
                place.get("name", ""), re.I):
            flags.append("recognizable subject")
        if path.stem in {"wd_Q19675", "wd_Q45178", "wd_Q12495", "wd_Q179199", "wd_Q201469", "wd_Q5317"}:
            flags.append("visible modern design")
        if h == SIGN_HASH:
            flags.append("visible HOLLYWOOD lettering")
        if group in ("blocked", "superseded") or path.parent.name == "rights-review":
            flags.append("exclude from use")
        rows.append(dict(path=name, role=group, name=place.get("name", ""), subtype=place.get("subtype", ""),
                         sha256=h, evidence=evidence, prompt=prompt, source=source, visual_review=review,
                         record_indexes=" ".join(map(str, linked_indexes)),
                         edit_language=bool(re.search(r"\b(edit the|from the reference|provided style|attached image|reference image|supplied circular)\b", brief, re.I)),
                         hash_metadata_urls=" | ".join(sorted(hash_urls)),
                         flags=" | ".join(flags), references=" | ".join(sorted(refs)),
                         context_urls=" | ".join(sorted(urls)), prompt_urls=" | ".join(sorted(prompt_urls))))
    write("inventory.csv", rows)
    for key in ("role", "prompt", "source", "flags"):
        print(key, Counter(row[key] for row in rows))
    print("verified legacy source hashes", len(origins))
    verify_queue(files, later)


def verify_queue(files, later):
    def load_csv(name):
        with (Path("support/analyze") / name).open(encoding="utf-8-sig") as stream:
            return list(csv.DictReader(stream))

    progress = {x["key"]: x for x in load_csv("art-progress.csv")}
    manifest = {x["current_path"]: x for x in load_csv("new-place-art/manifest.csv")}
    queue = json.loads(Path("support/analyze/art-production.json").read_text())
    assert len(progress) == len(queue) == 749 and len(manifest) == 80
    for x in queue:
        path, h = x["target"], x["sha256"]
        assert files[path] == h, path
        assert x["prompt"] == later[path, h][0]["prompt"], path
        for k in ("target", "sha256", "status", "visual_review", "source"):
            assert progress[x["key"]][k] == x[k], (path, k)
        if x["key"].startswith("candidate:"):
            m = manifest[path]
            assert m["sha256"] == h and m["stable_place_id"] == (x["place_id"] or ""), path
            assert m["visual_review"] == x["visual_review"], path
            if x["status"] == "blocked_rights_review":
                assert not x["place_id"] and m["rights_status"] == x["status"] and role(Path(path)) == "blocked"
    print("Cross-checked current queue, progress and candidate manifest.")


if __name__ == "__main__":
    main()
