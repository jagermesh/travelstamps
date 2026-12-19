#!/usr/bin/env python3
"""Build the app's compressed illustration copies from the print masters.

Art/places/*.png, Art/generic/**/*.png and Art/tips/*.png (masters, never edited here) are written as HEIC
(max width 1600 px, quality 80) to Roampass/Resources/PlaceArt/, mirroring the structure.
Idempotent: outputs newer than their source are skipped; orphaned outputs are removed.
Art/badges/<style>/<key>.png (540 x 540 RGBA badge faces, masters) are written as HEIC with alpha (quality 85, same size) to
Roampass/Resources/BadgeArt/<style>/<key>.heic, and Art/badges/styles.json is copied verbatim to Roampass/Resources/BadgeArt/styles.json.
Art/ranks is handled the same way into Roampass/Resources/RankArt (rank_NN.heic and the styles.json copy).
Uses only the stdlib and macOS `sips`.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'Roampass/Resources/PlaceArt'
SOURCES = [ROOT / 'Art/places', ROOT / 'Art/generic', ROOT / 'Art/tips']
MAX_WIDTH, QUALITY = 1600, 80
BADGE_SRC = ROOT / 'Art/badges'
BADGE_OUT = ROOT / 'Roampass/Resources/BadgeArt'
BADGE_QUALITY = 85
BADGE_STYLES = ('enamel', 'postcard', 'fieldpatch')
RANK_SRC = ROOT / 'Art/ranks'
RANK_OUT = ROOT / 'Roampass/Resources/RankArt'


def max_width_for(src):
    return MAX_WIDTH


def sips(*args):
    return subprocess.run(['sips', *map(str, args)], capture_output=True, text=True)


def width(path):
    result = sips('-g', 'pixelWidth', path)
    match = re.search(r'pixelWidth:\s*(\d+)', result.stdout)
    return int(match.group(1)) if result.returncode == 0 and match else None


def optimize_badges(src_root=None, out_root=None, label='badge faces'):
    """Badge faces keep their size and their alpha channel (HEIC with alpha decodes on iOS 17). Returns the failures."""
    src_root, out_root = src_root or BADGE_SRC, out_root or BADGE_OUT
    pairs = {}
    for style in BADGE_STYLES:
        for src in sorted((src_root / style).glob('*.png')):
            pairs[out_root / style / (src.stem + '.heic')] = src
    failures, converted = [], 0
    for dst, src in pairs.items():
        if dst.exists() and dst.stat().st_mtime >= src.stat().st_mtime:
            continue
        dst.parent.mkdir(parents=True, exist_ok=True)
        tmp = dst.with_name(dst.stem + '.tmp.heic')
        result = sips('-s', 'format', 'heic', '-s', 'formatOptions', BADGE_QUALITY, src, '--out', tmp)
        if result.returncode != 0 or not tmp.exists():
            failures.append(f'{src}: {result.stderr.strip() or result.stdout.strip()}')
            tmp.unlink(missing_ok=True)
            continue
        tmp.replace(dst)
        converted += 1
    registry = src_root / 'styles.json'
    if registry.is_file():
        out_root.mkdir(parents=True, exist_ok=True)
        copy = out_root / 'styles.json'
        if not copy.exists() or copy.read_bytes() != registry.read_bytes():
            copy.write_bytes(registry.read_bytes())
        keep = set(pairs) | {copy}
    else:
        keep = set(pairs)
    if out_root.exists():
        for stale in sorted(out_root.rglob('*')):
            if stale.is_file() and stale not in keep:
                stale.unlink()
        for directory in sorted((p for p in out_root.rglob('*') if p.is_dir()), reverse=True):
            if not any(directory.iterdir()):
                directory.rmdir()
    for dst in pairs:
        if dst.exists() and (width(dst) or 0) <= 0:
            failures.append(f'{dst}: output does not decode')
    before = sum(s.stat().st_size for s in pairs.values())
    after = sum(d.stat().st_size for d in pairs if d.exists())
    print(f'optimize_art: {len(pairs)} {label} ({converted} converted); {before / 1e6:.1f} MB -> {after / 1e6:.1f} MB')
    return failures


def main():
    pairs = {}
    for base in SOURCES:
        if base.is_dir():
            for src in sorted(base.rglob('*.png')):
                pairs[OUT / src.relative_to(ROOT / 'Art').with_suffix('.heic')] = src
    # Layout in the bundle: PlaceArt/places/, PlaceArt/generic/ and PlaceArt/tips/ mirror Art/.
    failures, converted, skipped = [], 0, 0
    for dst, src in pairs.items():
        if dst.exists() and dst.stat().st_mtime >= src.stat().st_mtime:
            skipped += 1
            continue
        dst.parent.mkdir(parents=True, exist_ok=True)
        tmp = dst.with_name(dst.stem + '.tmp.heic')
        src_width = width(src)
        args = ['-s', 'format', 'heic', '-s', 'formatOptions', QUALITY]
        limit = max_width_for(src)
        if src_width and src_width > limit:
            args += ['--resampleWidth', limit]
        result = sips(*args, src, '--out', tmp)
        if result.returncode != 0 or not tmp.exists():
            failures.append(f'{src}: {result.stderr.strip() or result.stdout.strip()}')
            tmp.unlink(missing_ok=True)
            continue
        tmp.replace(dst)
        converted += 1
    removed = 0
    if OUT.exists():
        for stale in sorted(OUT.rglob('*')):
            if stale.is_file() and stale not in pairs:
                stale.unlink()
                removed += 1
        for directory in sorted((p for p in OUT.rglob('*') if p.is_dir()), reverse=True):
            if not any(directory.iterdir()):
                directory.rmdir()
    for dst in pairs:
        if dst.exists() and (width(dst) or 0) <= 0:
            failures.append(f'{dst}: output does not decode')
    before = sum(s.stat().st_size for s in pairs.values())
    after = sum(d.stat().st_size for d in pairs if d.exists())
    print(f'optimize_art: {len(pairs)} images ({converted} converted, {skipped} up to date, {removed} removed); '
          f'{before / 1e6:.1f} MB -> {after / 1e6:.1f} MB')
    failures += optimize_badges()
    failures += optimize_badges(RANK_SRC, RANK_OUT, 'rank emblems')
    for failure in failures:
        print('FAILED', failure, file=sys.stderr)
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
