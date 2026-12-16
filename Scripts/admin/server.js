'use strict';
// Roampass catalog admin: LOCAL dev tool. Binds to 127.0.0.1 only. Never part of the app target.
// Reads Roampass/Resources/catalog.json and details.sqlite (read-only). The ONLY thing it writes
// besides its own out/ and backups/ folders is Scripts/overrides.json.

const express = require('express');
const fs = require('fs');
const path = require('path');
const { execFile } = require('child_process');

const ROOT = path.resolve(__dirname, '..', '..');
const CATALOG_PATH = path.join(ROOT, 'Roampass', 'Resources', 'catalog.json');
const DETAILS_PATH = path.join(ROOT, 'Roampass', 'Resources', 'details.sqlite');
const OVERRIDES_PATH = process.env.OVERRIDES_FILE ? path.resolve(process.env.OVERRIDES_FILE) : path.join(ROOT, 'Scripts', 'overrides.json'); // env override is for tests only
const ART_DIR = path.join(ROOT, 'Art', 'places');
const STAMP_SWIFT = path.join(ROOT, 'Roampass', 'UI', 'PassportStampView.swift');
// Duplicates probe: inside the repo by default (written by Scripts/probe_duplicates.py); DUPLICATES_PROBE overrides it.
const DUP_PROBE = process.env.DUPLICATES_PROBE ? path.resolve(process.env.DUPLICATES_PROBE) : path.join(__dirname, 'data', 'duplicates-probe.md');
const DUP_PROBE_LABEL = (() => { const r = path.relative(ROOT, DUP_PROBE); return r.startsWith('..') ? '(custom path from DUPLICATES_PROBE)' : r; })();
const DUP_REGEN = 'python3 Scripts/probe_duplicates.py';
const RULE_HELP = {
  A: 'Rule A: same normalised name, same primary country and less than 3 km apart.',
  B: 'Rule B: a World Heritage inscription item and a physical place within 2 km whose names overlap.',
};
const OUT_DIR = path.join(__dirname, 'out');
const BACKUP_DIR = process.env.OVERRIDES_FILE ? path.join(path.dirname(OVERRIDES_PATH), 'backups') : path.join(__dirname, 'backups');
const IMPORT_DIR = path.join(__dirname, 'imports');
const THUMB_DIR = path.join(OUT_DIR, 'thumbs');
const HOST = '127.0.0.1';
const PORT = Number(process.env.PORT || 4780);

const INTERESTS = ['lighthouses', 'castles', 'mountains', 'diveSites', 'caves', 'capitals', 'cities',
  'beaches', 'skiResorts', 'sacredPlaces', 'airports', 'entertainmentParks', 'zoosAndGardens', 'museums', 'lakes', 'waterfalls', 'unesco',
  'regionalCities'];
const ID_RE = /^wd:Q\d{1,12}$/;
const MAX_BACKUPS = 20;

// ---------- data loading (cached, reloaded when the files change) ----------
let cat = { mtime: 0, places: [], byId: new Map(), countries: {}, generatedAt: '', subtypes: [], kinds: [] };
let det = { mtime: 0, map: {} };

function loadCatalog() {
  const st = fs.statSync(CATALOG_PATH);
  if (st.mtimeMs !== cat.mtime) {
    const j = JSON.parse(fs.readFileSync(CATALOG_PATH, 'utf8'));
    const byId = new Map();
    for (const p of j.places) { p._lname = p.name.toLowerCase(); byId.set(p.id, p); }
    const countries = {};
    for (const c of j.countries || []) countries[c.countryCode] = c.name;
    cat = {
      mtime: st.mtimeMs, places: j.places, byId, countries, generatedAt: j.generatedAt || '',
      subtypes: [...new Set(j.places.map((p) => p.subtype))].sort(),
      kinds: [...new Set(j.places.map((p) => p.kind))].sort(),
    };
  }
  return cat;
}
function loadDetails() {
  const st = fs.statSync(DETAILS_PATH);
  if (st.mtimeMs !== det.mtime) {
    const { DatabaseSync } = require('node:sqlite');   // details.sqlite is the single details store (read-only here)
    const db = new DatabaseSync(DETAILS_PATH, { readOnly: true });
    const map = {};
    try { for (const row of db.prepare('SELECT id, json FROM details').all()) map[row.id] = JSON.parse(row.json); } finally { db.close(); }
    det = { mtime: st.mtimeMs, map };
  }
  return det.map;
}

function artFile(id) { return 'wd_' + id.slice(3) + '.png'; }
function artSet() {
  try { return new Set(fs.readdirSync(ART_DIR)); } catch { return new Set(); }
}


const columns = require('./columns');
try { columns.loadStatic(); } catch (e) { console.error('columns load failed: ' + e.message); }

// ---------- overrides ----------
function emptyOverrides() { return { version: 1, places: {}, aliases: {}, ignoredDuplicateGroups: [] }; }
function loadOverrides() {
  try {
    const j = JSON.parse(fs.readFileSync(OVERRIDES_PATH, 'utf8'));
    return {
      version: 1,
      places: j.places && typeof j.places === 'object' ? j.places : {},
      aliases: j.aliases && typeof j.aliases === 'object' ? j.aliases : {},
      ignoredDuplicateGroups: Array.isArray(j.ignoredDuplicateGroups) ? j.ignoredDuplicateGroups : [],
    };
  } catch (e) {
    if (e.code === 'ENOENT') return emptyOverrides();
    throw e;
  }
}
function saveOverrides(o) {
  const text = JSON.stringify(o, null, 2) + '\n';
  fs.mkdirSync(BACKUP_DIR, { recursive: true });
  if (fs.existsSync(OVERRIDES_PATH)) {
    const ts = new Date().toISOString().replace(/[:.]/g, '-');
    fs.copyFileSync(OVERRIDES_PATH, path.join(BACKUP_DIR, `overrides-${ts}.json`));
    const olds = fs.readdirSync(BACKUP_DIR).filter((f) => /^overrides-.*\.json$/.test(f)).sort();
    for (const f of olds.slice(0, Math.max(0, olds.length - MAX_BACKUPS))) fs.unlinkSync(path.join(BACKUP_DIR, f));
  }
  const tmp = OVERRIDES_PATH + '.tmp-' + process.pid;
  fs.writeFileSync(tmp, text);
  fs.renameSync(tmp, OVERRIDES_PATH);
}

const FIELDS = ['name', 'subtype', 'interests', 'region', 'feat', 'retired', 'note'];
function effective(p, ov) {
  const o = ov || {};
  const catFeat = columns.aiFinal(p); // AI featured flag (ai_featured / preview); an override still wins
  return {
    name: o.name != null ? o.name : p.name,
    subtype: o.subtype != null ? o.subtype : p.subtype,
    interests: Array.isArray(o.interests) ? o.interests : (p.interests || []),
    region: o.region != null ? o.region : (p.region || ''),
    feat: typeof o.feat === 'boolean' ? o.feat : catFeat,
    retired: o.retired === true,
  };
}

// Validate and normalise an override entry; returns {value} or {error}. Empty entry -> value null.
function cleanOverride(b) {
  if (!b || typeof b !== 'object' || Array.isArray(b)) return { error: 'body must be an object' };
  const out = {};
  const str = (k, max) => {
    if (b[k] == null || b[k] === '') return true;
    if (typeof b[k] !== 'string' || b[k].length > max || /[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(b[k])) return false;
    out[k] = b[k].trim();
    if (!out[k]) delete out[k];
    return true;
  };
  if (!str('name', 200)) return { error: 'invalid name' };
  if (!str('subtype', 60)) return { error: 'invalid subtype' };
  if (out.subtype && !/^[A-Za-z0-9_]+$/.test(out.subtype)) return { error: 'subtype must be [A-Za-z0-9_]' };
  if (!str('region', 200)) return { error: 'invalid region' };
  if (!str('note', 4000)) return { error: 'invalid note' };
  if (b.interests != null) {
    if (!Array.isArray(b.interests) || b.interests.some((x) => !INTERESTS.includes(x))) return { error: 'invalid interests' };
    out.interests = INTERESTS.filter((x) => b.interests.includes(x));
  }
  if (b.feat === true || b.feat === false) out.feat = b.feat;
  else if (b.feat != null) return { error: 'feat must be true, false or null' };
  if (b.retired === true) out.retired = true;
  else if (b.retired != null && b.retired !== false) return { error: 'retired must be true or null' };
  return { value: Object.keys(out).length ? out : null };
}
// Stored shape: unset fields are null so the documented shape is stable.
function storedShape(v) {
  return {
    name: v.name ?? null, subtype: v.subtype ?? null,
    interests: v.interests ?? null, region: v.region ?? null,
    feat: v.feat ?? null, retired: v.retired ?? null, note: v.note ?? null,
  };
}

// ---------- diff ----------
function buildDiff(ov) {
  const c = loadCatalog();
  const rows = [];
  for (const [id, o] of Object.entries(ov.places)) {
    const p = c.byId.get(id);
    if (!p) { rows.push({ id, name: '(not in catalog)', field: 'place', before: id, after: 'unknown id' }); continue; }
    const e = effective(p, o);
    const add = (field, before, after) => rows.push({ id, name: p.name, field, before, after });
    if (o.name != null && e.name !== p.name) add('name', p.name, e.name);
    if (o.subtype != null && e.subtype !== p.subtype) add('subtype', p.subtype, e.subtype);
    if (Array.isArray(o.interests) && o.interests.join(',') !== (p.interests || []).join(',')) {
      add('interests', (p.interests || []).join(', ') || '(none)', o.interests.join(', ') || '(none)');
    }
    if (o.region != null && e.region !== (p.region || '')) add('region', p.region || '(none)', e.region);
    if (typeof o.feat === 'boolean' && o.feat !== columns.aiFinal(p)) add('feat (AI featured)', String(columns.aiFinal(p)), String(o.feat));
    if (o.retired === true) add('retired', 'false', 'true (removed from catalog)');
    if (o.note) add('note', '', o.note);
  }
  for (const [drop, keep] of Object.entries(ov.aliases)) {
    const d = c.byId.get(drop), k = c.byId.get(keep);
    rows.push({
      id: drop, name: d ? d.name : '(not in catalog)', field: 'alias',
      before: `${drop} is a separate place`, after: `merged into ${keep}${k ? ' (' + k.name + ')' : ''}`,
    });
  }
  return rows;
}

// ---------- duplicates probe ----------
function parseProbe() {
  let text;
  try { text = fs.readFileSync(DUP_PROBE, 'utf8'); } catch { return { available: false, groups: [] }; }
  const groups = [];
  let rule = '', review = false, cur = null;
  const lineRe = /^\s*(?:- )?(KEEP|drop) (wd:Q\d+) (?:'([^']*)'|"([^"]*)") \[([^\]]*)\]/;
  for (const line of text.split('\n')) {
    if (/^## /.test(line)) { rule = line.slice(3).trim(); cur = null; review = false; continue; }
    if (/^Rule B-strict/.test(line)) break;
    if (/^- REVIEW/.test(line)) { review = true; continue; }
    const m = lineRe.exec(line);
    if (!m) continue;
    const slm = /\bsl (\d+)/.exec(m[5]);
    const item = { id: m[2], name: m[3] != null ? m[3] : m[4], meta: m[5], sl: slm ? Number(slm[1]) : undefined };
    if (m[1] === 'KEEP') {
      cur = { key: item.id, rule, review, keep: item, drops: [] };
      groups.push(cur);
      review = false;
    } else if (cur) cur.drops.push(item);
  }
  return { available: true, groups };
}

// ---------- stamps ----------
function parseStamps() {
  let text;
  try { text = fs.readFileSync(STAMP_SWIFT, 'utf8'); } catch { return { available: false, rows: [] }; }
  const rows = [];
  for (const line of text.split('\n')) {
    if (!/^\s*case\s+"wd:Q/.test(line)) continue;
    const ids = line.match(/"wd:Q\d+"/g) || [];
    const ret = /return\s+\.(\w+)/.exec(line);
    for (const q of ids) rows.push({ id: q.slice(1, -1), stamp: ret ? ret[1] : '' });
  }
  return { available: true, rows };
}

// ---------- app ----------
const app = express();
app.disable('x-powered-by');

// DNS-rebinding / cross-site guard: only our own host name, JSON-only writes.
app.use((req, res, next) => {
  const host = (req.headers.host || '').toLowerCase();
  if (host !== `127.0.0.1:${PORT}` && host !== `localhost:${PORT}`) return res.status(403).json({ error: 'bad host' });
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    if (!/^application\/json/i.test(req.headers['content-type'] || '')) return res.status(415).json({ error: 'JSON only' });
    const origin = req.headers.origin;
    if (origin && origin !== `http://${host}`) return res.status(403).json({ error: 'bad origin' });
  }
  next();
});
app.use((req, res, next) => {
  res.set({
    'Content-Security-Policy': "default-src 'self'; img-src 'self' data:; style-src 'self'; script-src 'self'; frame-ancestors 'none'",
    'X-Content-Type-Options': 'nosniff',
    'Cache-Control': 'no-store',
  });
  next();
});
app.use('/api/flags/import', express.json({ limit: '5mb' }));
app.use(express.json({ limit: '64kb' }));
app.use(express.static(path.join(__dirname, 'public')));

const wrap = (fn) => (req, res) => {
  try { fn(req, res); } catch (e) { console.error(e); res.status(500).json({ error: String(e.message || e) }); }
};
const checkId = (id) => typeof id === 'string' && ID_RE.test(id);

function ctxOf(p, ov, arts, details, alias) {
  return { p, det: details[p.id], eff: effective(p, ov), o: ov, alias, hasArt: arts.has(artFile(p.id)) };
}
function summary(p, ov, arts, details, alias) {
  const ctx = ctxOf(p, ov, arts, details, alias);
  const e = ctx.eff;
  const r = {};
  for (const c of columns.COLS) { const v = columns.value(c.key, ctx); if (v !== undefined && v !== null) r[c.key] = v; }
  return {
    id: p.id, name: e.name, catalogName: p.name, countryCodes: p.countryCodes, kind: p.kind, subtype: e.subtype,
    interests: e.interests, region: e.region, pop: p.pop || 0, feat: e.feat, retired: e.retired,
    hasArt: ctx.hasArt, hasDetails: !!(details[p.id] && details[p.id].summary),
    edited: !!ov, aliased: !!alias, featOverride: ov && typeof ov.feat === 'boolean' ? ov.feat : null, r,
  };
}

app.get('/api/meta', wrap((req, res) => {
  const c = loadCatalog();
  const ov = loadOverrides();
  res.json({
    generatedAt: c.generatedAt, total: c.places.length, interests: INTERESTS, kinds: c.kinds, subtypes: c.subtypes,
    countries: Object.entries(c.countries).map(([code, name]) => ({ code, name })).sort((a, b) => a.name.localeCompare(b.name)),
    editedCount: Object.keys(ov.places).length, aliasCount: Object.keys(ov.aliases).length,
    builderIntegration: false, cols: columns.COLS, colsInfo: columns.status(),
  });
}));

app.get('/api/places', wrap((req, res) => {
  const c = loadCatalog();
  const details = loadDetails();
  const ov = loadOverrides();
  const arts = artSet();
  const q = String(req.query.q || '').trim().toLowerCase();
  const { country, kind, subtype, interest, feat, art, details: hasDet, edited } = req.query;
  const yn = (v, actual) => v !== 'yes' && v !== 'no' ? true : (v === 'yes') === actual;
  let list = [];
  for (const p of c.places) {
    const o = ov.places[p.id];
    if (q && !(p._lname.includes(q) || p.id.toLowerCase().includes(q) || (o && o.name && o.name.toLowerCase().includes(q)))) continue;
    if (country && !p.countryCodes.includes(country)) continue;
    if (kind && p.kind !== kind) continue;
    const e = effective(p, o);
    if (subtype && e.subtype !== subtype) continue;
    if (interest === 'none' ? e.interests.length > 0 : (interest && !e.interests.includes(interest))) continue;
    if (!yn(feat, e.feat)) continue;
    if (!yn(art, arts.has(artFile(p.id)))) continue;
    if (!yn(hasDet, !!(details[p.id] && details[p.id].summary))) continue;
    if (!yn(edited, !!o)) continue;
    if (req.query.aiClaude === 'yes' || req.query.aiClaude === 'no') { const x = columns.opinionFor('Claude', p.id); if (!x || (x.f === 1) !== (req.query.aiClaude === 'yes')) continue; }
    if (req.query.aiGpt === 'yes' || req.query.aiGpt === 'no') { const x = columns.opinionFor('Gpt', p.id); if (!x || (x.f === 1) !== (req.query.aiGpt === 'yes')) continue; }
    if (req.query.aiReview === 'yes' || req.query.aiReview === 'no') { const i = columns.aiInfo(p); if (i.review !== (req.query.aiReview === 'yes')) continue; }
    if (req.query.aiReason && columns.aiInfo(p).reason !== req.query.aiReason) continue;
    if (req.query.aiDiffers === 'yes' || req.query.aiDiffers === 'no') { const dv = columns.value('aiDiffers', { p, eff: e }); if ((dv === true) !== (req.query.aiDiffers === 'yes')) continue; }
    if (req.query.aiAgree) { const ag = columns.agree(p.id); if (ag !== ({ yes: 'both yes', no: 'both no', split: 'split' })[req.query.aiAgree]) continue; }
    list.push(p);
  }
  const dir = req.query.dir === 'asc' ? 1 : -1;
  const sortKey = columns.COL_KEYS.has(req.query.sort) ? req.query.sort : 'pop';
  const col = columns.COL_BY_KEY.get(sortKey);
  const keyed = list.map((p) => {
    const o = ov.places[p.id];
    const v = columns.value(sortKey, ctxOf(p, o, arts, details, ov.aliases[p.id]));
    return { p, v: col.type === 'text' ? (v === undefined ? undefined : String(v).toLowerCase()) : col.type === 'bool' ? (v ? 1 : undefined) : col.type === 'tri' ? (v === undefined ? undefined : v ? 1 : 0) : v };
  });
  keyed.sort((a, b) => {
    if (a.v === undefined || b.v === undefined) {
      if (a.v === b.v) return (b.p.pop || 0) - (a.p.pop || 0);
      return a.v === undefined ? 1 : -1; // empty last, either direction
    }
    const c = col.type === 'text' ? (a.v < b.v ? -1 : a.v > b.v ? 1 : 0) : a.v - b.v;
    return c ? dir * c : (b.p.pop || 0) - (a.p.pop || 0);
  });
  list = keyed.map((x) => x.p);
  const pageSize = Math.min(200, Math.max(10, parseInt(req.query.pageSize, 10) || 50));
  const pages = Math.max(1, Math.ceil(list.length / pageSize));
  const page = Math.min(pages, Math.max(1, parseInt(req.query.page, 10) || 1));
  const withNotes = req.query.withNotes === '1';
  const rows = list.slice((page - 1) * pageSize, page * pageSize).map((p) => summary(p, ov.places[p.id], arts, details, ov.aliases[p.id]));
  if (withNotes) for (const r of rows) { const op = columns.opinionsFor(r.id); r.notes = { claude: op.claude ? op.claude.n || '' : '', gpt: op.gpt ? op.gpt.n || '' : '' }; }
  res.json({ total: list.length, page, pages, pageSize, rows });
}));

app.get('/api/places/:id', wrap((req, res) => {
  const id = req.params.id;
  if (!checkId(id)) return res.status(400).json({ error: 'bad id' });
  const c = loadCatalog();
  const p = c.byId.get(id);
  if (!p) return res.status(404).json({ error: 'unknown id' });
  const d = loadDetails()[id] || null;
  const ov = loadOverrides();
  const { _lname, ...rec } = p;
  res.json({
    catalog: rec,
    details: d && { summary: d.summary || '', shortDescription: d.shortDescription || '', sources: d.sources || [] },
    override: ov.places[id] || null,
    alias: ov.aliases[id] || null,
    aliasedFrom: Object.keys(ov.aliases).filter((k) => ov.aliases[k] === id),
    hasArt: artSet().has(artFile(id)),
    opinions: columns.opinionsFor(id),
    countryNames: p.countryCodes.map((cc) => c.countries[cc] || cc),
  });
}));

app.put('/api/places/:id', wrap((req, res) => {
  const id = req.params.id;
  if (!checkId(id)) return res.status(400).json({ error: 'bad id' });
  if (!loadCatalog().byId.has(id)) return res.status(404).json({ error: 'unknown id' });
  const r = cleanOverride(req.body);
  if (r.error) return res.status(400).json({ error: r.error });
  const ov = loadOverrides();
  if (r.value === null) delete ov.places[id]; else ov.places[id] = storedShape(r.value);
  saveOverrides(ov);
  res.json({ ok: true, override: ov.places[id] || null });
}));

app.patch('/api/places/:id', wrap((req, res) => {
  const id = req.params.id;
  if (!checkId(id)) return res.status(400).json({ error: 'bad id' });
  if (!loadCatalog().byId.has(id)) return res.status(404).json({ error: 'unknown id' });
  const b = req.body;
  if (!b || typeof b !== 'object' || Array.isArray(b)) return res.status(400).json({ error: 'body must be an object' });
  const ov = loadOverrides();
  const merged = { ...(ov.places[id] || {}) };
  for (const k of FIELDS) if (k in b) merged[k] = b[k];
  const r = cleanOverride(merged);
  if (r.error) return res.status(400).json({ error: r.error });
  if (r.value === null) delete ov.places[id]; else ov.places[id] = storedShape(r.value);
  saveOverrides(ov);
  res.json({ ok: true, override: ov.places[id] || null });
}));

app.delete('/api/places/:id', wrap((req, res) => {
  const id = req.params.id;
  if (!checkId(id)) return res.status(400).json({ error: 'bad id' });
  const ov = loadOverrides();
  delete ov.places[id];
  saveOverrides(ov);
  res.json({ ok: true });
}));

app.get('/api/overrides', wrap((req, res) => res.json(loadOverrides())));

app.get('/api/diff', wrap((req, res) => {
  const rows = buildDiff(loadOverrides());
  if (req.query.download === '1') res.set('Content-Disposition', 'attachment; filename="overrides-diff.json"');
  res.json({ generatedAt: new Date().toISOString(), catalogGeneratedAt: loadCatalog().generatedAt, rows });
}));

// Duplicates
function haversineKm(a, b) {
  const R = 6371, rad = Math.PI / 180;
  const dLat = (b.latitude - a.latitude) * rad, dLon = (b.longitude - a.longitude) * rad;
  const x = Math.sin(dLat / 2) ** 2 + Math.cos(a.latitude * rad) * Math.cos(b.latitude * rad) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(x));
}
const normName = (n) => String(n || '').toLowerCase().normalize('NFKD').replace(/[̀-ͯ]/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
// Everything the compare cards show about one place of a probe group.
function dupCard(it, c, ov, arts, details) {
  const p = c.byId.get(it.id);
  const out = { id: it.id, name: it.name, probeMeta: it.meta, sl: it.sl, inCatalog: !!p, hasArt: arts.has(artFile(it.id)), mergedInto: ov.aliases[it.id] || null,
    wikidataUrl: 'https://www.wikidata.org/wiki/' + it.id.slice(3) };
  if (!p) return out;
  const e = effective(p, ov.places[it.id]);
  const d = details[it.id] || {};
  const ai = columns.aiInfo(p);
  Object.assign(out, {
    name: p.name, kind: p.kind, subtype: e.subtype, biome: p.biome, countryCodes: p.countryCodes, region: e.region || p.region || '', regions: p.regions || [],
    latitude: p.latitude, longitude: p.longitude, interests: e.interests, pop: p.pop || 0, aiFeat: e.feat, oldFeat: p.feat !== false, aiRating: ai.rating, aiConf: ai.conf, aiReview: ai.review,
    wikipediaUrl: d.wikipediaURL || '', shortDescription: d.shortDescription || '', summary: d.summary ? d.summary.slice(0, 300) : '',
    mapUrl: `https://www.google.com/maps/search/?api=1&query=${p.latitude},${p.longitude}`,
  });
  return out;
}
function dupSummary(a, b) {
  if (!a.inCatalog || !b.inCatalog) return { text: 'one of the two ids is not a live catalog place; merging it away only records an alias, no live place changes', flags: ['notlive'] };
  const parts = [], flags = [];
  const nameSame = normName(a.name) === normName(b.name);
  parts.push(nameSame ? 'same name' : 'name differs'); if (!nameSame) flags.push('name');
  const kindSame = a.kind === b.kind && a.subtype === b.subtype;
  parts.push(kindSame ? 'same kind' : `different kind (${a.kind}/${a.subtype} vs ${b.kind}/${b.subtype})`); if (!kindSame) flags.push('kind');
  if (a.region && b.region && a.region !== b.region) { parts.push('different region'); flags.push('region'); }
  const km = haversineKm(a, b);
  parts.push(`${km < 10 ? km.toFixed(1) : Math.round(km)} km apart`); if (km >= 3) flags.push('distance');
  return { text: parts.join(', '), flags, km };
}

app.get('/api/duplicates', wrap((req, res) => {
  const c = loadCatalog();
  const ov = loadOverrides();
  const probe = parseProbe();
  const arts = artSet();
  const details = loadDetails();
  const groups = probe.groups.map((g) => {
    const keep = dupCard(g.keep, c, ov, arts, details);
    const drops = g.drops.map((d) => { const card = dupCard(d, c, ov, arts, details); card.summary2 = dupSummary(keep, card); return card; });
    const members = [keep, ...drops];
    const target = members.find((m) => members.every((o) => o.id === m.id || ov.aliases[o.id] === m.id)); // the place everyone else was merged into
    const merged = !!target;
    const sugg = [];
    { // why the probe suggests the first member as keeper (probe rule: art > interest tags > most sitelinks > lowest QID)
      const o = drops[0];
      if (keep.inCatalog && !o.inCatalog) sugg.push('is live in the catalog');
      if (keep.hasArt && !o.hasArt) sugg.push('has named art');
      if (keep.inCatalog && o.inCatalog && (keep.interests || []).length > (o.interests || []).length) sugg.push('carries interest tags');
      if ((keep.sl ?? keep.pop ?? 0) > (o.sl ?? o.pop ?? 0)) sugg.push('more sitelinks');
      if (!sugg.length) sugg.push('lowest id');
    }
    const ignored = ov.ignoredDuplicateGroups.includes(g.key);
    const ruleKey = (/^Rule ([A-Z])/.exec(g.rule) || [])[1] || '?';
    return { key: g.key, rule: g.rule, ruleKey, ruleHelp: RULE_HELP[ruleKey] || g.rule, review: g.review, keep, drops,
      bothLive: keep.inCatalog && drops.every((d) => d.inCatalog),
      status: ignored ? 'ignored' : merged ? 'merged' : members.some((d) => ov.aliases[d.id]) ? 'partial' : 'open',
      mergedInto: target ? target.id : null, suggestedKeeper: keep.id, suggestedReason: sugg.join(', ') };
  });
  res.json({ available: probe.available, source: DUP_PROBE_LABEL, regenerate: DUP_REGEN, groups });
}));

app.post('/api/duplicates/decide', wrap((req, res) => {
  const b = req.body || {};
  const c = loadCatalog();
  const ov = loadOverrides();
  const keep = b.keep;
  if (!checkId(keep) || !c.byId.has(keep)) return res.status(400).json({ error: 'unknown keep id' });
  const drops = Array.isArray(b.drops) ? b.drops : [];
  if (drops.length > 50 || drops.some((d) => !checkId(d) || !c.byId.has(d) || d === keep)) return res.status(400).json({ error: 'bad drops' });
  switch (b.action) {
    case 'merge':
      if (ov.aliases[keep]) return res.status(400).json({ error: 'kept id is itself an alias' });
      for (const d of drops) {
        if (Object.values(ov.aliases).includes(d)) return res.status(400).json({ error: d + ' is already a merge target' });
        ov.aliases[d] = keep;
      }
      ov.ignoredDuplicateGroups = ov.ignoredDuplicateGroups.filter((k) => k !== keep);
      break;
    case 'ignore':
      if (!ov.ignoredDuplicateGroups.includes(keep)) ov.ignoredDuplicateGroups.push(keep);
      for (const d of drops) if (ov.aliases[d] === keep) delete ov.aliases[d];
      break;
    case 'reset': { // undo in either direction: the group may have been merged into any of its members
      const ids = new Set([keep, ...drops]);
      ov.ignoredDuplicateGroups = ov.ignoredDuplicateGroups.filter((k) => !ids.has(k));
      for (const m of ids) if (ov.aliases[m] && ids.has(ov.aliases[m])) delete ov.aliases[m];
      break;
    }
    default: return res.status(400).json({ error: 'bad action' });
  }
  saveOverrides(ov);
  res.json({ ok: true });
}));

// Missing art
function missingArt() {
  const c = loadCatalog();
  const ov = loadOverrides();
  const arts = artSet();
  const rows = [];
  for (const p of c.places) {
    const o = ov.places[p.id];
    const e = effective(p, o);
    if (e.retired || ov.aliases[p.id]) continue;
    if (!(e.feat || e.interests.length)) continue;
    if (arts.has(artFile(p.id))) continue;
    rows.push({ id: p.id, name: e.name, countryCodes: p.countryCodes, kind: p.kind, subtype: e.subtype, interests: e.interests, pop: p.pop || 0 });
  }
  rows.sort((a, b) => b.pop - a.pop || a.name.localeCompare(b.name));
  return rows;
}
app.get('/api/missing-art', wrap((req, res) => {
  const rows = missingArt();
  const limit = Math.min(1000, parseInt(req.query.limit, 10) || 200);
  res.json({ total: rows.length, rows: rows.slice(0, limit) });
}));
app.post('/api/missing-art/export', wrap((req, res) => {
  const rows = missingArt();
  const mdEsc = (s) => String(s).replace(/[|\\`*_{}[\]<>#]/g, (m) => '\\' + m);
  const lines = [
    '# Art wanted', '',
    `Generated ${new Date().toISOString()} from catalog ${loadCatalog().generatedAt}. ${rows.length} places (featured or with interests, no Art/places PNG), most popular first.`,
    '', '| # | id | name | country |', '|---|----|------|---------|',
  ];
  rows.forEach((r, i) => lines.push(`| ${i + 1} | ${r.id} | ${mdEsc(r.name)} | ${r.countryCodes.join(', ')} |`));
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const file = path.join(OUT_DIR, 'art-wanted.md');
  fs.writeFileSync(file, lines.join('\n') + '\n');
  res.json({ ok: true, file: path.relative(ROOT, file), count: rows.length });
}));

// Stamps (read-only)
app.get('/api/stamps', wrap((req, res) => {
  const c = loadCatalog();
  const ov = loadOverrides();
  const s = parseStamps();
  const rows = s.rows.map((r) => {
    const p = c.byId.get(r.id);
    return {
      ...r, inCatalog: !!p, name: p ? p.name : '', retired: !!(ov.places[r.id] && ov.places[r.id].retired),
      aliasedTo: ov.aliases[r.id] || null,
    };
  });
  res.json({ available: s.available, source: path.relative(ROOT, STAMP_SWIFT), missing: rows.filter((r) => !r.inCatalog).length, rows });
}));

// ---------- review flags (from the phone app's reviewer mode) ----------
const REASONS = ['art', 'category', 'region', 'name', 'duplicate', 'remove', 'other'];
const IMPORT_FILES = { 'review-flags.json': 'review-flags.json', 'sample-review-flags.json': 'sample-review-flags.json' };
let flagsImport = null; // { source, importedAt, exportedAt, app, flags }

function validateFlags(j) {
  if (!j || typeof j !== 'object' || Array.isArray(j)) return 'file must be a JSON object';
  if (j.version !== 1) return 'unsupported version (expected 1)';
  if (!Array.isArray(j.flags)) return 'flags must be an array';
  if (j.flags.length > 20000) return 'too many flags';
  const isStr = (v, max) => typeof v === 'string' && v.length <= max;
  for (let i = 0; i < j.flags.length; i++) {
    const f = j.flags[i], at = `flags[${i}]: `;
    if (!f || typeof f !== 'object') return at + 'not an object';
    if (!checkId(f.id)) return at + 'bad id';
    if (!isStr(f.name, 300)) return at + 'bad name';
    if (!Array.isArray(f.reasons) || f.reasons.length > 10 || f.reasons.some((r) => !REASONS.includes(r))) return at + 'bad reasons';
    if (f.note != null && !isStr(f.note, 4000)) return at + 'bad note';
    if (!isStr(f.flaggedAt, 40)) return at + 'bad flaggedAt';
    const s = f.snapshot;
    if (s != null) {
      if (typeof s !== 'object' || Array.isArray(s)) return at + 'bad snapshot';
      for (const k of ['kind', 'subtype', 'region', 'group']) if (s[k] != null && !isStr(s[k], 200)) return at + 'bad snapshot.' + k;
      for (const k of ['countryCodes', 'interests']) if (s[k] != null && (!Array.isArray(s[k]) || s[k].length > 20 || s[k].some((x) => !isStr(x, 60)))) return at + 'bad snapshot.' + k;
      if (s.hasOwnArt != null && typeof s.hasOwnArt !== 'boolean') return at + 'bad snapshot.hasOwnArt';
    }
  }
  return null;
}
function setFlags(j, source) {
  flagsImport = {
    source, importedAt: new Date().toISOString(), exportedAt: String(j.exportedAt || ''), app: String(j.app || ''),
    flags: j.flags.map((f) => ({ id: f.id, name: f.name, reasons: f.reasons, note: f.note || '', flaggedAt: f.flaggedAt, snapshot: f.snapshot || {} })),
  };
}
function loadResolved() {
  try {
    const j = JSON.parse(fs.readFileSync(path.join(IMPORT_DIR, 'resolved.json'), 'utf8'));
    return Array.isArray(j.resolved) ? j.resolved.filter((x) => typeof x === 'string') : [];
  } catch { return []; }
}
const flagKey = (f) => `${f.id}|${f.flaggedAt}`;
function readImportFile(name) {
  const j = JSON.parse(fs.readFileSync(path.join(IMPORT_DIR, IMPORT_FILES[name]), 'utf8'));
  const err = validateFlags(j);
  if (err) throw new Error(`${name}: ${err}`);
  return j;
}
try { if (fs.existsSync(path.join(IMPORT_DIR, 'review-flags.json'))) setFlags(readImportFile('review-flags.json'), 'imports/review-flags.json'); }
catch (e) { console.error('startup import skipped: ' + e.message); }

app.get('/api/flags', wrap((req, res) => {
  const files = Object.keys(IMPORT_FILES).filter((n) => fs.existsSync(path.join(IMPORT_DIR, n)));
  if (!flagsImport) return res.json({ loaded: false, files, rows: [] });
  const c = loadCatalog();
  const ov = loadOverrides();
  const arts = artSet();
  const resolved = new Set(loadResolved());
  const rows = flagsImport.flags.map((f) => {
    const p = c.byId.get(f.id);
    const o = ov.places[f.id];
    const e = p ? effective(p, o) : null;
    const s = f.snapshot;
    const cur = p ? { kind: p.kind, subtype: p.subtype, region: p.region || '', countryCodes: p.countryCodes, interests: p.interests || [], name: p.name } : null;
    const changed = [];
    if (cur) {
      if (s.kind != null && s.kind !== cur.kind) changed.push('kind');
      if (s.subtype != null && s.subtype !== cur.subtype) changed.push('subtype');
      if (s.region != null && s.region !== cur.region) changed.push('region');
      if (s.countryCodes && s.countryCodes.join() !== cur.countryCodes.join()) changed.push('countryCodes');
      if (s.interests && s.interests.join() !== cur.interests.join()) changed.push('interests');
      if (f.name !== cur.name) changed.push('name');
    }
    return {
      ...f, key: flagKey(f), resolved: resolved.has(flagKey(f)), inCatalog: !!p, current: cur, changed,
      override: o || null, effective: e, artKey: artFile(f.id), hasArt: arts.has(artFile(f.id)), aliasedTo: ov.aliases[f.id] || null,
    };
  });
  res.json({ loaded: true, files, source: flagsImport.source, importedAt: flagsImport.importedAt, exportedAt: flagsImport.exportedAt, app: flagsImport.app, reasons: REASONS, rows });
}));

app.post('/api/flags/import', wrap((req, res) => {
  const j = req.body && req.body.data !== undefined ? req.body.data : req.body;
  const err = validateFlags(j);
  if (err) return res.status(400).json({ error: err });
  setFlags(j, 'upload');
  fs.mkdirSync(IMPORT_DIR, { recursive: true });
  const ts = new Date().toISOString().replace(/[:.]/g, '-');
  fs.writeFileSync(path.join(IMPORT_DIR, `import-${ts}.json`), JSON.stringify(j, null, 2) + '\n');
  res.json({ ok: true, count: j.flags.length });
}));

app.post('/api/flags/load-file', wrap((req, res) => {
  const name = req.body && req.body.name;
  if (typeof name !== 'string' || !Object.prototype.hasOwnProperty.call(IMPORT_FILES, name)) return res.status(400).json({ error: 'unknown file' });
  if (!fs.existsSync(path.join(IMPORT_DIR, name))) return res.status(404).json({ error: name + ' not found in imports/' });
  let j;
  try { j = readImportFile(name); } catch (e) { return res.status(400).json({ error: e.message }); }
  setFlags(j, 'imports/' + name);
  if (name === 'review-flags.json') {
    const ts = new Date().toISOString().replace(/[:.]/g, '-');
    fs.writeFileSync(path.join(IMPORT_DIR, `import-${ts}.json`), JSON.stringify(j, null, 2) + '\n');
  }
  res.json({ ok: true, count: j.flags.length });
}));

app.post('/api/flags/resolve', wrap((req, res) => {
  const { id, flaggedAt, resolved } = req.body || {};
  if (!checkId(id) || typeof flaggedAt !== 'string' || flaggedAt.length > 40 || typeof resolved !== 'boolean') return res.status(400).json({ error: 'bad request' });
  const key = `${id}|${flaggedAt}`;
  const set = new Set(loadResolved());
  if (resolved) set.add(key); else set.delete(key);
  fs.mkdirSync(IMPORT_DIR, { recursive: true });
  const tmp = path.join(IMPORT_DIR, 'resolved.json.tmp-' + process.pid);
  fs.writeFileSync(tmp, JSON.stringify({ resolved: [...set].sort() }, null, 2) + '\n');
  fs.renameSync(tmp, path.join(IMPORT_DIR, 'resolved.json'));
  res.json({ ok: true });
}));

app.post('/api/flags/art-export', wrap((req, res) => {
  if (!flagsImport) return res.status(400).json({ error: 'no flags imported' });
  const c = loadCatalog();
  const arts = artSet();
  const resolved = new Set(loadResolved());
  const mdEsc = (s) => String(s || '').replace(/\r?\n/g, ' ').replace(/[|\\`*_{}[\]<>#]/g, (m) => '\\' + m);
  const rows = flagsImport.flags.filter((f) => f.reasons.includes('art') && !resolved.has(flagKey(f)));
  const lines = [
    '# Art flagged in review', '',
    `Generated ${new Date().toISOString()} from ${flagsImport.source} (exported ${flagsImport.exportedAt || 'unknown'}). ${rows.length} places flagged "art" and not resolved.`,
    '', '| # | id | name | country | subtype | note | current art key |', '|---|----|------|---------|---------|------|-----------------|',
  ];
  rows.forEach((f, i) => {
    const p = c.byId.get(f.id);
    const key = artFile(f.id) + (arts.has(artFile(f.id)) ? '' : ' (none)');
    lines.push(`| ${i + 1} | ${f.id} | ${mdEsc(p ? p.name : f.name)} | ${(p ? p.countryCodes : f.snapshot.countryCodes || []).join(', ')} | ${mdEsc(p ? p.subtype : f.snapshot.subtype)} | ${mdEsc(f.note)} | ${key} |`);
  });
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const file = path.join(OUT_DIR, 'art-flagged.md');
  fs.writeFileSync(file, lines.join('\n') + '\n');
  res.json({ ok: true, file: path.relative(ROOT, file), count: rows.length });
}));

// Art images: id is validated, only fixed args reach sips.
app.get('/api/art/:id', (req, res) => {
  const id = req.params.id;
  if (!checkId(id) || !artSet().has(artFile(id))) return res.status(404).end();
  const src = path.join(ART_DIR, artFile(id));
  const thumb = path.join(THUMB_DIR, artFile(id));
  const send = (f) => res.set('Cache-Control', 'private, max-age=300').type('png').sendFile(f);
  try {
    if (fs.existsSync(thumb) && fs.statSync(thumb).mtimeMs >= fs.statSync(src).mtimeMs) return send(thumb);
    fs.mkdirSync(THUMB_DIR, { recursive: true });
  } catch { return send(src); }
  execFile('sips', ['-Z', '480', src, '--out', thumb], { timeout: 15000 }, (err) => {
    if (err) return send(src);
    send(thumb);
  });
});

app.use('/api', (req, res) => res.status(404).json({ error: 'not found' }));
app.use((err, req, res, next) => {
  if (err && err.type === 'entity.too.large') return res.status(413).json({ error: 'body too large' });
  if (err && err.type === 'entity.parse.failed') return res.status(400).json({ error: 'bad JSON' });
  console.error(err);
  res.status(500).json({ error: 'server error' });
});

const server = app.listen(PORT, HOST, () => {
  console.log(`Roampass catalog admin: http://${HOST}:${PORT}  (local only; writes only Scripts/overrides.json)`);
});
server.on('error', (e) => { console.error(e.message); process.exit(1); });
