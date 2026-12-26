"""Verify inputs against source manifests, then validate complete model output."""
import argparse
import json
import re
import sys
import zipfile
from decimal import Decimal
from pathlib import Path

sys.dont_write_bytecode = True
import generate  # noqa: E402


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique(pairs):
    obj = {}
    for k, v in pairs:
        require(k not in obj, f"duplicate field {k!r}")
        obj[k] = v
    return obj


def invalid(value):
    raise ValueError(f"invalid number {value}")


def load(data):
    return json.loads(
        data.decode("utf-8"),
        object_pairs_hook=unique,
        parse_float=Decimal,
        parse_constant=invalid,
    )


def check_packet(data, expected):
    result = load(data)
    require(
        isinstance(result, list) and len(result) == len(expected), "wrong place count"
    )
    for row, place in zip(result, expected):
        key, paths = place["id"], place["paths"]
        require(
            isinstance(row, dict)
            and set(row) == {"id", "ratings"}
            and row["id"] == key,
            f"expected id {key} and ratings",
        )
        ratings = row["ratings"]
        require(
            isinstance(ratings, list) and len(ratings) == len(paths),
            key + " wrong path count",
        )
        for item, path in zip(ratings, paths):
            label = key + " " + path
            require(
                isinstance(item, dict)
                and set(item) == {"path", "score", "confidence", "note"}
                and item["path"] == path,
                label + " wrong path/order/fields",
            )
            score, confidence, note = (item[k] for k in ("score", "confidence", "note"))
            require(
                isinstance(confidence, int)
                and not isinstance(confidence, bool)
                and 0 <= confidence <= 3,
                label + " confidence",
            )
            require((score is None) == (confidence == 0), label + " null rule")
            if score is not None:
                require(
                    type(score) in (int, Decimal)
                    and 0 <= score <= 10
                    and (isinstance(score, int) or score.as_tuple().exponent >= -1),
                    label + " score",
                )
            require(
                isinstance(note, str)
                and note.isprintable()
                and 1 <= len(note.split()) <= 24
                and re.search("[a-zA-Z]", note)
                and not re.search(r"https?://|www\.", note, re.I),
                label + " note",
            )


def run(source, model, digest):
    folder, archive = source.HERE, source.ARCHIVE
    files, private = source.contents()
    manifest = load((folder / "private/manifest.json").read_bytes())
    hashes = {k: generate.sha(v) for k, v in {**files, **private}.items()}
    require(
        manifest == dict(seed=source.SEED, archive=digest, hashes=hashes),
        "manifest mismatch",
    )
    generate.checked(archive, digest)
    with zipfile.ZipFile(archive) as z:
        require(z.namelist() == list(files), "archive membership")
        for name, data in files.items():
            require(z.read(name) == data, "archive mismatch " + name)
    for name, data in {**files, **private}.items():
        require((folder / name).read_bytes() == data, "file drift " + name)
    packets = {
        Path(k).name: load(v)["places"]
        for k, v in files.items()
        if k.startswith("input/")
    }
    require(
        {p.name for p in (folder / "input").iterdir()} == packets.keys(),
        "input membership",
    )
    ids, keys = set(), 0
    for places in packets.values():
        require(
            1 <= len(places) <= 16 and sum(len(p["paths"]) for p in places) <= 24,
            "packet size",
        )
        for p in places:
            paths = p["paths"]
            require(
                p["id"] not in ids
                and paths
                and len(paths) == len(set(paths))
                and p["additional_facts"].keys() <= set(paths),
                p["id"],
            )
            ids.add(p["id"])
            keys += len(paths)
    print(f"Verified {len(packets)} packets, {len(ids)} IDs, {keys} paths.")
    if model == "inputs":
        return
    output = folder / model
    require(output.is_dir(), "missing directory " + str(output))
    actual = {p.name for p in output.iterdir()}
    require(
        actual == packets.keys(),
        f"missing {sorted(packets.keys()-actual)}, extra {sorted(actual-packets.keys())}",
    )
    for name, places in packets.items():
        path = output / name
        require(
            path.is_file() and not path.is_symlink(), "expected regular file " + name
        )
        try:
            check_packet(path.read_bytes(), places)
        except ValueError as error:
            raise ValueError(f"{name}: {error}") from error
    print(
        model
        + " output structure complete. Review note language and substance separately."
    )


def main(source, digest):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", choices=("inputs", "gpt", "claude"))
    try:
        run(source, parser.parse_args().model, digest)
    except (KeyError, ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main(generate, "597000956d04501d1836c38e776fcdb192e3ba176c82548a7874ed79d231058b")
