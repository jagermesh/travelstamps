"""Minimal pure-Python reader for ESRI shapefiles (polygon type 5) and dBASE III tables; standard library only."""
import struct


def read_dbf(path):
    data = open(path, 'rb').read()
    n, hlen, rlen = struct.unpack('<xxxxIHH', data[:12])
    fields, off = [], 32
    while data[off] != 0x0D:
        name = data[off:off + 11].split(b'\0')[0].decode('ascii'); ftype = chr(data[off + 11]); flen = data[off + 16]
        fields.append((name, ftype, flen)); off += 32
    rows = []
    for i in range(n):
        rec = data[hlen + i * rlen: hlen + (i + 1) * rlen]
        pos, row = 1, {}
        for name, t, ln in fields:
            raw = rec[pos:pos + ln]; pos += ln
            v = raw.decode('utf-8', 'replace').replace(chr(0), '').strip()
            row[name] = (float(v) if v and t in 'NF' and v.lstrip('-').replace('.', '', 1).isdigit() else v)
        rows.append(row)
    return rows


def read_shp(path):
    """-> list of polygons per record: [ [ring, ring, ...], ...] where ring = [(lon, lat), ...]; shell/hole by ring orientation."""
    data = open(path, 'rb').read()
    pos, out = 100, []
    while pos + 8 <= len(data):
        ln = struct.unpack('>I', data[pos + 4:pos + 8])[0] * 2
        rec = data[pos + 8: pos + 8 + ln]
        pos += 8 + ln
        st = struct.unpack('<i', rec[:4])[0]
        if st == 0:
            out.append([]); continue
        nparts, npts = struct.unpack('<ii', rec[36:44])
        parts = list(struct.unpack('<%di' % nparts, rec[44:44 + 4 * nparts])) + [npts]
        pts = struct.unpack('<%dd' % (2 * npts), rec[44 + 4 * nparts: 44 + 4 * nparts + 16 * npts])
        rings = []
        for a, b in zip(parts, parts[1:]):
            rings.append([(pts[2 * k], pts[2 * k + 1]) for k in range(a, b)])
        out.append(rings)
    return out


def area(ring):
    return sum(x1 * y2 - x2 * y1 for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1])) / 2
