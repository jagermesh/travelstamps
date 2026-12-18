import json
import re
import struct
import sys
import zlib
from collections import Counter
from pathlib import Path

root = Path('/tmp/roampass-generic-final-section')
final = Path('Art/generic')
drafts = Path('Art/generic-drafts')
records = {}
invalid = []
missing = []
for plan in sorted(root.glob('[1-5].tsv')):
    for line in plan.read_text().splitlines():
        name, category, climate = line.split('\t')
        path = (final if plan.stem == '5' else drafts) / name
        if not path.is_file():
            missing.append(name)
            continue
        data = path.read_bytes()
        if len(data) < 32 or data[:8] != b'\x89PNG\r\n\x1a\n' or struct.unpack('>II', data[16:24]) != (1672, 941):
            invalid.append(name)
            continue
        cursor = 8
        while cursor + 12 <= len(data):
            length = int.from_bytes(data[cursor:cursor+4], 'big')
            end = cursor + 12 + length
            if end > len(data) or zlib.crc32(data[cursor+4:end-4]) != int.from_bytes(data[end-4:end], 'big'):
                break
            if not length and data[cursor+4:cursor+8] == b'IEND' and end == len(data):
                records[name] = (path, category, climate)
                break
            cursor = end
        if name not in records:
            invalid.append(name)

counts = Counter(item[1] for item in records.values())
print(f'{len(records)} valid ({sum(path.parent == final for path, _, _ in records.values())} existing category, {sum(path.parent == drafts for path, _, _ in records.values())} drafts); {len(missing)} missing; {len(invalid)} invalid')
print('Completed by category:', dict(counts))
if invalid:
    print('Invalid:', ', '.join(invalid))
if missing and '--full' in sys.argv:
    print('Missing:', ', '.join(missing))
if '--write' not in sys.argv:
    sys.exit(bool(invalid))
if invalid:
    sys.exit(1)
registry_path = final / 'generic.json'
before = registry_path.read_text(encoding='utf-8')
entries = json.loads(before)
known = {item['file']:item for item in entries}
for name,(path,category,climate) in records.items():
    if path.parent != final:
        continue
    item = {'biome':category,'climate':climate,'file':name}
    if name in known:
        assert known[name] == item
    else:
        entries.append(item)
        known[name] = item
assert len(known) == len(entries)
intended = json.dumps(sorted(entries,key=lambda x:x['file']),ensure_ascii=False,indent=2)+'\n'
if json.loads(before) != json.loads(intended):
    temp = registry_path.with_name('.generic-update.tmp')
    temp.write_text(intended,encoding='utf-8')
    temp.replace(registry_path)

checklist = Path('support/cities-art-missing.md')
text = checklist.read_text(encoding='utf-8')
section = '## Общие картинки по категориям (не именные)'
prefix, block = text.split(section, 1)
rules = [
    ('`national_monument`', ('nationalmonument','nationalforest','wildliferefuge','nationalseashore','nationalpreserve','nationalrecreationarea'), 4),
    ('`wilderness`', ('wilderness',), 4),
    ('`marine_protected_area`', ('marineprotectedarea',), 4),
    ('`nature_park`', ('naturepark','naturereserve'), None),
    ('`basilica`', ('basilica',), 4),
    ('Малые категории', ('gate','mosque','volcano','glacier','cathedral'), 2),
]
for check, categories, required in rules:
    complete = all(counts[k] == required for k in categories) if required else (counts['naturepark']==8 and counts['naturereserve']==10)
    if complete:
        block = block.replace('- [ ] '+check,'- [x] '+check,1)
new = prefix + section + block
if new != text:
    temp = checklist.with_name('.cities-art-missing.update.tmp')
    temp.write_text(new,encoding='utf-8')
    temp.replace(checklist)
