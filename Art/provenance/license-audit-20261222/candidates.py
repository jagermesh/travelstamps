"""List current place masters associated with external context or selected for independent architecture redraws."""
import csv
import json
import re
from collections import defaultdict
from pathlib import Path
from urllib.parse import urlsplit

HERE = Path(__file__).resolve().parent
LOGS = HERE.parent / "records"
APPROVED = {"en.wikipedia.org", "www.wikidata.org", "www.nps.gov"}
ARCHITECTURE = {"Q45178", "Q12495", "Q179199", "Q201469", "Q5317", "Q19675"}
URL = re.compile(r"https?://[^\s<>\"]+")


def external(text):
    return {u.rstrip(";,") for u in URL.findall(text) if urlsplit(u).hostname not in APPROVED}


def ids(obj, key=""):
    if isinstance(obj, dict):
        match = re.search(r"Q[0-9]+", str(obj.get("id", key)))
        if match:
            for k, v in obj.items():
                values = v if isinstance(v, list) else [v]
                for field in values:
                    if isinstance(field, str) and external(field):
                        yield match.group(), external(field)
        for k, v in obj.items():
            yield from ids(v, k)
    elif isinstance(obj, list):
        for v in obj:
            yield from ids(v)


def generate():
    raw = defaultdict(set)
    for f in sorted(LOGS.rglob("*.json")):
        for qid, links in ids(json.loads(f.read_text())):
            raw[qid].update(links)
    notes = {}
    for line in (LOGS / "analyze-2026-12-21/review-notes.md").read_text().splitlines():
        names = re.findall(r"wd:(Q[0-9]+)", line)
        links = re.findall(r"\((https?://[^)]+)\)", line)
        if names and links:
            assert len(names) == len(links)
            notes.update(zip(names, links))
    rights = (LOGS / "rating-7-5-2026-12-22/rights-review.md").read_text()
    canada = json.loads(Path("Art/canada-parks-plan.json").read_text())
    canada_paths = set()
    with (HERE / "canada-plan.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["id", "name", "path", "plan_level_only"])
        for entry in canada["entries"]:
            path = Path("Art/places") / entry["file"]
            if path.is_file():
                canada_paths.add(str(path))
                writer.writerow([entry["id"], entry["name"], path, canada["parkSystemSource"]])
    with (HERE / "inventory.csv").open() as stream:
        entries = list(csv.DictReader(stream))
    completed = {}
    for line in (LOGS / "license-2026-12-22/generation.jsonl").read_text().splitlines():
        event = json.loads(line)
        completed[event["target_path"]] = event["master"]["sha256"]
    rows, designs = [], []
    for item in entries:
        if item["role"] != "places":
            continue
        _, qid, *season = Path(item["path"]).stem.split("_")
        if qid in ARCHITECTURE:
            current = completed.get(item["path"], item["sha256"])
            designs.append([qid, item["name"], item["path"], current, "Architectural depiction review"])
        if item["path"] in completed:
            continue
        linked = external(item["context_urls"])
        urls = linked | raw[qid]
        reasons = []
        if linked:
            reasons.append("hash-linked metadata" if external(item["hash_metadata_urls"]) else "associated metadata")
        if raw[qid] - linked:
            reasons.append("historical ID association")
        if item["path"] in canada_paths:
            reasons.append("Canada plan-wide association")
            urls.add(canada["parkSystemSource"])
        if qid in notes:
            reasons.append("review note")
            urls.add(notes[qid])
        if qid in re.findall(r"Q[0-9]+", rights):
            reasons.append("rights review only")
            urls.update(external(rights))
        if qid in ARCHITECTURE:
            reasons.append("independent architecture redraw")
        if reasons:
            rows.append(dict(id=qid, name=item["name"], path=item["path"], season="".join(season),
                             reason=" | ".join(reasons), sha256=item["sha256"], urls=" | ".join(sorted(urls))))
    with (HERE / "modern-design-review.csv").open("w", newline="") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        writer.writerow(["id", "name", "path", "sha256", "reason"])
        writer.writerows(designs)
    with (HERE / "candidates.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=["id", "name", "path", "season", "reason", "sha256", "urls"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(len(rows), "remaining masters")
    active = {item["path"]: item for item in entries if item["role"] == "places"}
    queue = {r["path"] for r in rows}
    with (HERE / "prompt-attribution.csv").open() as stream:
        credits = list(csv.DictReader(stream))
    for credit in credits:
        item = active.get("Art/places/" + Path(credit["target"]).name, {})
        matches = bool(item and item["sha256"] == credit["sha256"])
        credit.update(current_master=matches, current_name=item.get("name", ""),
                      current_path=item.get("path", ""), current_sha256=item.get("sha256", ""),
                      independently_queued=matches and credit["target"] in queue)
    with (HERE / "wikipedia-review.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=credits[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(credits)
    print(sum(x["current_master"] for x in credits), "matching active master events,",
          sum(x["independently_queued"] for x in credits), "also queued for independent reasons")


if __name__ == "__main__":
    generate()
