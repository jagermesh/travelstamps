"""Install reviewed text-only generation inputs. Run from root with a JSON array of id/file/prompt."""
import csv
import hashlib
import json
import re
import struct
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

HERE = Path("Art/provenance/license-audit-20261222")
LOG = HERE.parent / "records/license-2026-12-22"
ARCHIVE = Path("Art/rights-review/superseded-20261222")
QUEUE = Path("support/analyze/art-production.json")
PROGRESS = QUEUE.parent / "art-progress.csv"
MANIFEST = QUEUE.parent / "new-place-art/manifest.csv"


def read_csv(path):
    with path.open(encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def write_csv(path, rows):
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)


def metadata(data):
    if not data.startswith(b"\x89PNG\r\n\x1a\n") or data[25] != 2 or b"IEND" not in data:
        raise ValueError("Expected a complete, opaque RGB PNG")
    return dict(sha256=hashlib.sha256(data).hexdigest(), dimensions=list(struct.unpack(">II", data[16:24])),
                bytes=len(data), c2pa_chunk_present=b"caBX" in data, c2pa_openai_marker=b"OpenAI" in data)


def append(path, row):
    with (LOG / path).open("a") as stream:
        stream.write(json.dumps(row, ensure_ascii=False) + "\n")


def preserve(path, data):
    if not path.exists():
        with path.open("xb") as f:
            f.write(data)
    if path.read_bytes() != data:
        raise ValueError(f"Archive conflict at {path}")


def main(batch):
    queue = json.loads(QUEUE.read_text())
    progress, manifest = read_csv(PROGRESS), read_csv(MANIFEST)
    catalog = {r["id"]: r for r in json.loads(Path("Roampass/Resources/catalog.json").read_text())["places"]}
    candidates = {r["path"]: r for r in read_csv(HERE / "candidates.csv")}
    used = {json.loads(line)["source"]["sha256"] for line in (LOG / "generation.jsonl").read_text().splitlines()}
    for x in batch:
        if not re.fullmatch(r"Q[0-9]+", x["id"]) or not x["prompt"].strip() or re.search(r"https?://", x["prompt"], re.I):
            raise ValueError("Expected a QID and nonempty, URL-free text prompt")
        pid = "wd:" + x["id"]
        p = catalog[pid]
        target = Path("Art/places") / ("wd_" + x["id"] + ".png")
        candidate = candidates[str(target)]
        prior = ARCHIVE / target.name
        old = target.read_bytes()
        if prior.exists() or hashlib.sha256(old).hexdigest() != candidate["sha256"]:
            raise ValueError(f"Already replaced or changed {target}")
        source = Path(x["file"])
        raw = source.read_bytes()
        meta = metadata(raw)
        if not meta["c2pa_chunk_present"] or not meta["c2pa_openai_marker"] or meta["sha256"] in used:
            raise ValueError(f"Missing provenance marker or repeat output at {source}")
        original = HERE.parent / "originals" / (meta["sha256"] + ".png")
        preserve(original, raw)
        data, transform = raw, "byte-identical copy"
        if meta["dimensions"] != [1672, 941]:
            if sum(abs(a - b) for a, b in zip(meta["dimensions"], (1672, 941))) != 1:
                raise ValueError(f"Unexpected dimensions at {source}")
            with tempfile.TemporaryDirectory() as folder:
                png = Path(folder) / "master.png"
                subprocess.run(["sips", "-z", "941", "1672", str(original), "--out", str(png)], check=True)
                data = png.read_bytes()
                transform = "sips -z 941 1672 SOURCE --out MASTER"
        master = metadata(data)
        if master["dimensions"] != [1672, 941]:
            raise ValueError(f"Master dimension mismatch for {pid}")
        entry = dict(key=pid, place_id=pid, name=p["name"], country_code=p["countryCodes"][0],
                     source_path=str(original), output_filename=source.name, target_path=str(target),
                     prompt=x["prompt"], tool="OpenAI built-in image_gen", reference_images=[],
                     brief_sources=["Local catalog", "Wikidata CC0 " + pid], source=meta, master=master,
                     transformation=transform, timestamp=datetime.now(timezone.utc).isoformat(),
                     status="generated_pending_visual_review", replaced_sha256=candidate["sha256"],
                     prior_master_archived_at=str(prior))
        previous = [r for r in queue if r["target"] == str(target)]
        if previous:
            row, = previous
            state, = [r for r in progress if r["target"] == str(target)]
            draft = next((r for r in manifest if r["current_path"] == str(target)), None)
            if row["sha256"] != state["sha256"] or row["sha256"] != candidate["sha256"]:
                raise ValueError(f"Queue mismatch for {pid}")
            append("prior-queue.jsonl", dict(queue=row, progress=state, manifest=draft))
            link = "https://www.wikidata.org/wiki/" + x["id"]
            row.update(prompt=x["prompt"], source_links=[link], source=str(original), sha256=master["sha256"],
                       visual_review="pending", status="pending_visual_review",
                       note="New text-only brief. See the license-2026-12-22 generation record.")
            state.update({k: row[k] for k in ("source", "sha256", "visual_review", "status")})
            if draft:
                draft.update(sha256=master["sha256"], source_urls=link, visual_review="pending")
        preserve(prior, old)
        with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as temp:
            temp.write(data)
        Path(temp.name).chmod(0o644)
        Path(temp.name).replace(target)
        if target.read_bytes() != data:
            raise ValueError(f"Installation mismatch for {target}")
        append("generation.jsonl", entry)
        if previous:
            QUEUE.write_text(json.dumps(queue, indent=2, ensure_ascii=False) + "\n")
            write_csv(PROGRESS, progress)
            write_csv(MANIFEST, manifest)
        used.add(meta["sha256"])
        print(pid, master["sha256"])


if __name__ == "__main__":
    main(json.loads(Path(sys.argv[1]).read_text()))
