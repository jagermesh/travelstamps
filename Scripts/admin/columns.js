'use strict';
// Column registry for the Places grid. READ-ONLY: reads catalog/details values passed in, files under Scripts/ratings,
// builder constants (parsed as text from Scripts/*.py, never executed) and a few review CSVs. Writes nothing.

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const SCRIPTS = path.join(ROOT, 'Scripts');
const RATINGS_DIR = path.join(SCRIPTS, 'ratings');

const info = { loaded: [], missing: [] };
function readText(file, label) {
  try { const t = fs.readFileSync(file, 'utf8'); info.loaded.push(label); return t; } catch { info.missing.push(label); return null; }
}
function readJson(file, label) {
  const t = readText(file, label);
  if (t === null) return null;
  try { return JSON.parse(t); } catch { info.loaded.pop(); info.missing.push(label + ' (bad JSON)'); return null; }
}

// ---------- column definitions ----------
// type: num | text | bool. dec: decimals for num; plain: no thousands separators. Label may contain \n (two-line header).
const COLS = [];
function def(group, key, label, type, extra) { COLS.push({ key, label, group, type, ...(extra || {}) }); }
const G = {
  cat: 'Catalog', det: 'Details', sig: 'Wikidata signals', pv: 'Pageviews', v1: 'Rating v1 (Wikidata only)',
  v1pv: 'Rating v1 + pageviews', v2: 'Rating v2', flags: 'Builder flags', fs: 'Featured logic', ai: 'AI opinions',
};

// Catalog (the first two, art and feat, are rendered specially by the client)
def(G.cat, 'art', 'Art', 'bool', { dflt: true, dord: 1 });
def(G.cat, 'feat', 'AI featured (editable; override wins)', 'bool', { dflt: true, dord: 2 });
def(G.cat, 'name', 'Name', 'text', { dflt: true, dord: 6 });
def(G.cat, 'id', 'Id', 'text', { dflt: true, dord: 7 });
def(G.cat, 'countries', 'Country', 'text', { dflt: true, dord: 8 });
def(G.cat, 'kindSubtype', 'Kind / subtype', 'text', { dflt: true, dord: 9 });
def(G.cat, 'interests', 'Interests', 'text', { dflt: true, dord: 10 });
def(G.cat, 'pop', 'Wiki\nPop', 'num', { dflt: true, dord: 11, dec: 0 });
def(G.cat, 'kind', 'Kind', 'text');
def(G.cat, 'subtype', 'Subtype', 'text');
def(G.cat, 'biome', 'Biome', 'text');
def(G.cat, 'region', 'Region', 'text');
def(G.cat, 'regions', 'Regions (all)', 'text');
def(G.cat, 'regionCountries', 'Region countries', 'text');
def(G.cat, 'latitude', 'Latitude (deg)', 'num', { dec: 4, plain: true });
def(G.cat, 'longitude', 'Longitude (deg)', 'num', { dec: 4, plain: true });
def(G.cat, 'featCatalog', 'Old featured in catalog (feat key: absent = yes)', 'bool');
def(G.cat, 'isCapital', 'Capital (capitals tag or capital subtype)', 'bool');
def(G.cat, 'isUnesco', 'UNESCO (unesco tag or world_heritage subtype)', 'bool');
def(G.cat, 'hasBoundary', 'Has boundary polygon (geo.json)', 'bool');
def(G.cat, 'boundarySrc', 'Boundary source', 'text');
def(G.cat, 'aliasTarget', 'Alias in overrides (merged into)', 'text');
def(G.cat, 'edited', 'Edited in overrides.json', 'bool');

// Details
def(G.det, 'summaryLen', 'Summary length (chars)', 'num', { dec: 0 });
def(G.det, 'shortDescription', 'Short description', 'text');
def(G.det, 'wikipediaURL', 'Wikipedia URL', 'text');
def(G.det, 'website', 'Website', 'text');
def(G.det, 'inceptionYear', 'Inception year (details)', 'num', { dec: 0, plain: true });
def(G.det, 'areaSquareKm', 'Area (km2, details)', 'num', { dec: 1 });
def(G.det, 'elevationMeters', 'Elevation (m, details)', 'num', { dec: 0 });
def(G.det, 'managedBy', 'Managed by', 'text');
def(G.det, 'unescoYear', 'UNESCO inscription year', 'num', { dec: 0, plain: true });
def(G.det, 'annualVisitors', 'Annual visitors (details, people / year)', 'num', { dec: 0 });
def(G.det, 'phone', 'Phone', 'text');
def(G.det, 'email', 'Email', 'text');
def(G.det, 'sourcesN', 'Sources (count)', 'num', { dec: 0 });
def(G.det, 'sourcesText', 'Sources (names)', 'text');

// Wikidata signals (signals.json)
def(G.sig, 'slTotal', 'Sitelinks, all projects (count)', 'num', { dec: 0 });
def(G.sig, 'wpLangs', 'Wikipedia language versions (count)', 'num', { dec: 0 });
def(G.sig, 'wpLangList', 'Wikipedia languages tracked (list)', 'text');
def(G.sig, 'wvLangs', 'Wikivoyage languages (count)', 'num', { dec: 0 });
def(G.sig, 'wvList', 'Wikivoyage languages (list)', 'text');
def(G.sig, 'visitors', 'Visitors P1174 (people / year)', 'num', { dec: 0 });
def(G.sig, 'visitorsYear', 'Visitors year', 'num', { dec: 0, plain: true });
def(G.sig, 'designationsN', 'Designations (count: UNESCO, status)', 'num', { dec: 0 });
def(G.sig, 'designations', 'Designations (Wikidata ids)', 'text');
def(G.sig, 'population', 'Population P1082 (people)', 'num', { dec: 0 });
def(G.sig, 'populationYear', 'Population year', 'num', { dec: 0, plain: true });
def(G.sig, 'elevationWd', 'Elevation P2044 (m)', 'num', { dec: 0 });
def(G.sig, 'areaWd', 'Area P2046 (km2)', 'num', { dec: 1 });
def(G.sig, 'lengthWd', 'Length P2043 (km)', 'num', { dec: 1 });
def(G.sig, 'heightWd', 'Height P2048 (m)', 'num', { dec: 1 });
def(G.sig, 'depthWd', 'Depth P4511 (m)', 'num', { dec: 0 });
def(G.sig, 'prominenceWd', 'Prominence P2660 (m)', 'num', { dec: 0 });
def(G.sig, 'passengers', 'Passengers P3872 (people / year)', 'num', { dec: 0 });
def(G.sig, 'inceptionWd', 'Inception year (Wikidata)', 'num', { dec: 0, plain: true });
def(G.sig, 'highPointOf', 'High point of (countries)', 'text');
def(G.sig, 'summitSet', 'In Seven Summits / eight-thousanders set', 'bool');

// Pageviews (pageviews.json: per-language monthly median over 12 months)
def(G.pv, 'pvMonth', 'Views / month, all languages (sum of medians)', 'num', { dec: 0 });
def(G.pv, 'pv12', 'Views / 12 months (est. = 12 x monthly median)', 'num', { dec: 0 });
def(G.pv, 'pvBestN', 'Best language views / month', 'num', { dec: 0 });
def(G.pv, 'pvBestLang', 'Best language', 'text');
def(G.pv, 'pvLangs', 'Languages with views (count)', 'num', { dec: 0 });
def(G.pv, 'pvEn', 'English views / month', 'num', { dec: 0 });

// Rating v1 (Wikidata only): ratings.json + breakdown.json
def(G.v1, 'rating', 'Rating (0-10)', 'num', { dec: 1 });
def(G.v1, 'crating', 'Country rating, crating (0-10)', 'num', { dec: 1 });
def(G.v1, 'confidence', 'Confidence (0-1)', 'num', { dec: 2 });
def(G.v1, 'family', 'Family', 'text');
def(G.v1, 'fallback', 'Fallback rating (pop percentile)', 'bool');
def(G.v1, 'ratingSource', 'Rating source', 'text');
def(G.v1, 'skey', 'Airport sort key skey (passengers / 1000)', 'num', { dec: 0 });
def(G.v1, 'cratings', 'Per-country ratings (cratings)', 'text');
def(G.v1, 'class', 'Prior class', 'text');
def(G.v1, 'cR', 'Component R (0-10)', 'num', { dec: 2 });
def(G.v1, 'cS', 'Component S (0-10)', 'num', { dec: 2 });
def(G.v1, 'cT', 'Component T (0-10)', 'num', { dec: 2 });
def(G.v1, 'cU', 'Component U (0-10)', 'num', { dec: 2 });
def(G.v1, 'raw', 'Raw score', 'num', { dec: 2 });
def(G.v1, 'shrunk', 'Shrunk score', 'num', { dec: 2 });
def(G.v1, 'spread', 'Language spread (count of 10 tracked)', 'num', { dec: 0 });
def(G.v1, 'lowConf', 'Low confidence', 'bool');
def(G.v1, 'missing', 'Missing signals (list)', 'text');
def(G.v1, 'confCov', 'Confidence part: coverage', 'num', { dec: 2 });
def(G.v1, 'confFresh', 'Confidence part: freshness', 'num', { dec: 2 });
def(G.v1, 'confIndep', 'Confidence part: independence', 'num', { dec: 2 });
def(G.v1, 'confMatch', 'Confidence part: match', 'num', { dec: 2 });
def(G.v1, 'rgCountry', 'Regional group country', 'text');
def(G.v1, 'rgN', 'Regional group size (places)', 'num', { dec: 0 });
def(G.v1, 'rgP', 'Regional group percentile (0-1)', 'num', { dec: 2 });
def(G.v1, 'rgFlags', 'Regional group flags', 'text');
def(G.v1, 'sigSl', 'Signal: Wikipedia sitelinks (count)', 'num', { dec: 0 });
def(G.v1, 'sigWv', 'Signal: Wikivoyage score (0 / 0.5 / 1)', 'num', { dec: 1 });
def(G.v1, 'sigAge', 'Signal: age (years)', 'num', { dec: 0 });
def(G.v1, 'sigArea', 'Signal: area (km2)', 'num', { dec: 1 });
def(G.v1, 'sigHeight', 'Signal: height (m)', 'num', { dec: 1 });
def(G.v1, 'sigElevation', 'Signal: elevation (m)', 'num', { dec: 0 });
def(G.v1, 'sigPopulation', 'Signal: population (people)', 'num', { dec: 0 });
def(G.v1, 'sigVisitors', 'Signal: visitors (people / year)', 'num', { dec: 0 });
def(G.v1, 'sigPassengers', 'Signal: passengers (people / year)', 'num', { dec: 0 });

// Rating v1 + pageviews: pv/ratings.json + pv/breakdown.json
def(G.v1pv, 'pvRating', 'Rating (0-10)', 'num', { dec: 1 });
def(G.v1pv, 'pvCrating', 'Country rating, crating (0-10)', 'num', { dec: 1 });
def(G.v1pv, 'pvConfidence', 'Confidence (0-1)', 'num', { dec: 2 });
def(G.v1pv, 'pvFallback', 'Fallback rating', 'bool');
def(G.v1pv, 'pvR', 'Component R, incl. pageviews (0-10)', 'num', { dec: 2 });
def(G.v1pv, 'pvS', 'Component S (0-10)', 'num', { dec: 2 });
def(G.v1pv, 'pvT', 'Component T (0-10)', 'num', { dec: 2 });
def(G.v1pv, 'pvU', 'Component U (0-10)', 'num', { dec: 2 });
def(G.v1pv, 'pvRaw', 'Raw score', 'num', { dec: 2 });
def(G.v1pv, 'pvPercentile', 'Pageview percentile PVs (0-1)', 'num', { dec: 3 });
def(G.v1pv, 'pvLowConf', 'Low confidence', 'bool');

// Rating v2
def(G.v2, 'globalRating', 'Global rating (0-10)', 'num', { dec: 1, dflt: true, dord: 12 });
def(G.v2, 'categoryRating', 'Category rating (0-10)', 'num', { dec: 1, dflt: true, dord: 13 });
def(G.v2, 'countryRating', 'Country rating (0-10)', 'num', { dec: 1, dflt: true, dord: 14 });
def(G.v2, 'confV2', 'Confidence (0-1)', 'num', { dec: 2 });
def(G.v2, 'familyV2', 'Family', 'text');
def(G.v2, 'v2C', 'Component C: country (0-10)', 'num', { dec: 2 });
def(G.v2, 'v2F', 'Component F: fame (0-10)', 'num', { dec: 2 });
def(G.v2, 'v2S', 'Component S: size/status (0-10)', 'num', { dec: 2 });
def(G.v2, 'v2T', 'Component T: tourism (0-10)', 'num', { dec: 2 });
def(G.v2, 'v2knownC', 'C known (0-1)', 'num', { dec: 1 });
def(G.v2, 'v2knownF', 'F known (0-1)', 'num', { dec: 1 });
def(G.v2, 'v2knownS', 'S known (0-1)', 'num', { dec: 1 });
def(G.v2, 'v2knownT', 'T known (0-1)', 'num', { dec: 1 });
def(G.v2, 'v2Raw', 'Raw score', 'num', { dec: 2 });
def(G.v2, 'v2Magnitude', 'Magnitude percentile (0-1)', 'num', { dec: 2 });
def(G.v2, 'v2LegacyPop', 'Legacy pop (Wikipedia sitelinks)', 'num', { dec: 0 });
def(G.v2, 'v2Pvs', 'Signal: pageview percentile PVs (0-1)', 'num', { dec: 3 });
def(G.v2, 'v2Qsl', 'Signal: sitelink percentile QSL (0-1)', 'num', { dec: 3 });
def(G.v2, 'v2Wv', 'Signal: Wikivoyage languages (count)', 'num', { dec: 0 });
def(G.v2, 'v2Visitors', 'Signal: visitors (people / year)', 'num', { dec: 0 });
def(G.v2, 'v2Priors', 'Priors used (components)', 'text');

// Builder flags (constants parsed from Scripts/*.py and review files)
def(G.flags, 'fTourism', 'In TOURISM_CITIES (regional_cities.py)', 'bool');
def(G.flags, 'fWhCityTagged', 'In WH_CITY_TAGGED (regional_cities.py)', 'bool');
def(G.flags, 'fRegionalCity', 'Tagged regionalCities', 'bool');
def(G.flags, 'fOwnerAdded', 'In OWNER_ADDED_IDS (build_catalog.py)', 'bool');
def(G.flags, 'fOwnerCity', 'In OWNER_CITY_TAGGED (build_catalog.py)', 'bool');
def(G.flags, 'fNameOverride', 'Name pinned by NAME_OVERRIDES', 'bool');
def(G.flags, 'fCountryOverride', 'Country pinned by COUNTRY_OVERRIDES', 'bool');
def(G.flags, 'fMountainExclude', 'In MOUNTAIN_EXCLUDE', 'bool');
def(G.flags, 'fLivingWh', 'In LIVING_WH (classification_fixes.py)', 'bool');
def(G.flags, 'fAncientWh', 'In ANCIENT_WH (classification_fixes.py)', 'bool');
def(G.flags, 'fKeepSubtype', 'In KEEP_SUBTYPE (classification_fixes.py)', 'bool');
def(G.flags, 'fSubtypeFix', 'SUBTYPE_FIX target', 'text');
def(G.flags, 'fBiomeFix', 'BIOME_FIX target', 'text');
def(G.flags, 'fPalace', 'In palace_retype.json', 'bool');
def(G.flags, 'fDedupeScope', 'In dedupe_scope.json', 'bool');
def(G.flags, 'fAliasKept', 'Kept side of a MANUAL_ALIASES entry (dedupe_places.py)', 'text');
def(G.flags, 'fRevoked', 'In REVOKED (dedupe_places.py)', 'bool');
def(G.flags, 'fUnescoProposal', 'unesco_layout.csv: proposed subtype', 'text');
def(G.flags, 'fUnescoGroup', 'unesco_layout.csv: resulting group', 'text');
def(G.flags, 'fUnescoConf', 'unesco_layout.csv: confidence', 'text');
def(G.flags, 'fUnescoFlags', 'unesco_layout.csv: flags', 'text');
def(G.flags, 'fIconicWhy', 'Iconic cities review: why tagged', 'text');
def(G.flags, 'fIconicProposal', 'Iconic cities review: proposal', 'text');

// Featured logic (Scripts/ratings/featured-scores.json, written by the catalog owner; read lazily, skipped when missing)
def(G.fs, 'fsScore', 'Featured importance score', 'num', { dec: 2 });
def(G.fs, 'fsRank', 'Rank in country (1 = best)', 'num', { dec: 0 });
def(G.fs, 'fsPct', 'Percentile in country (0-1, lower = better)', 'num', { dec: 3 });
def(G.fs, 'fsCountry', 'Ranking country', 'text');
def(G.fs, 'fsFeatured', 'Featured by the rules', 'bool');
def(G.fs, 'fsRule', 'Rule that decided featured (decided_by)', 'text');
def(G.fs, 'fsGroup', 'Group', 'text');
def(G.fs, 'fsOverride', 'Override applied', 'bool');

// AI opinions (Scripts/opinions/*.json, read-only, reloaded when the file changes)
def(G.ai, 'aiOldF', 'Old featured (catalog feat)', 'tri', { dflt: true, dord: 3 });
def(G.ai, 'aiClaudeF', 'Claude: featured opinion', 'tri', { dflt: true, dord: 4 });
def(G.ai, 'aiGptF', 'GPT-6.2: featured opinion', 'tri', { dflt: true, dord: 5 });
def(G.ai, 'aiRating', 'AI rating (0-10)', 'num', { dec: 1 });
def(G.ai, 'aiConf', 'AI confidence (0-1)', 'num', { dec: 2 });
def(G.ai, 'aiReview', 'Needs review (reason)', 'text');
def(G.ai, 'aiDiffers', 'AI featured differs from old featured', 'tri');
def(G.ai, 'aiAgree', 'Models agree on featured', 'text');
for (const [m, label] of [['Claude', 'Claude'], ['Gpt', 'GPT-6.2']]) {
  def(G.ai, `ai${m}Rg`, `${label}: global rating (0-10)`, 'num', { dec: 1 });
  def(G.ai, `ai${m}Rgc`, `${label}: category rating (0-10)`, 'num', { dec: 1 });
  def(G.ai, `ai${m}Rc`, `${label}: country rating (0-10)`, 'num', { dec: 1 });
  def(G.ai, `ai${m}Rcc`, `${label}: country+category rating (0-10)`, 'num', { dec: 1 });
  def(G.ai, `ai${m}Conf`, `${label}: confidence`, 'num', { dec: 0 });
}

const COL_KEYS = new Set(COLS.map((c) => c.key));
const COL_BY_KEY = new Map(COLS.map((c) => [c.key, c]));

// ---------- static data (loaded once) ----------
const ST = new Map(); // id -> { key: value } for every column that does not come from catalog/details
const GEO = new Map(); // id -> src
function row(id) { let r = ST.get(id); if (!r) { r = {}; ST.set(id, r); } return r; }
const num = (v) => (typeof v === 'number' && Number.isFinite(v) ? v : undefined);
function put(r, k, v) { if (v !== undefined && v !== null && v !== '') r[k] = v; }
const list = (a) => (Array.isArray(a) && a.length ? a.join(', ') : undefined);

// Python constant block parsing (text only): returns the text of `NAME = <literal>` up to the matching bracket.
function pyBlock(src, name) {
  const m = new RegExp('^' + name + '\\s*=\\s*', 'm').exec(src);
  if (!m) return '';
  let i = m.index + m[0].length;
  const open = src[i];
  if (open !== '{' && open !== '[' && !src.startsWith('set(', i)) return src.slice(i, src.indexOf('\n', i));
  let depth = 0, j = i;
  for (; j < src.length; j++) {
    const c = src[j];
    if (c === '"') { j = src.indexOf('"', j + 1); continue; }
    if (c === '#') { j = src.indexOf('\n', j); if (j < 0) break; continue; }
    if (c === '{' || c === '[') depth++;
    else if (c === '}' || c === ']') { depth--; if (depth === 0) break; }
  }
  return src.slice(i, j + 1);
}
const qids = (block) => [...block.replace(/#[^\n]*/g, '').matchAll(/"(?:wd:)?(Q\d+)"/g)].map((m) => 'wd:' + m[1]);
const qpairs = (block) => [...block.replace(/#[^\n]*/g, '').matchAll(/"(?:wd:)?(Q\d+)"\s*:\s*"([^"]*)"/g)].map((m) => ['wd:' + m[1], m[2]]);

function csv(text) {
  const rows = []; let f = '', r = [], q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) { if (c === '"') { if (text[i + 1] === '"') { f += '"'; i++; } else q = false; } else f += c; }
    else if (c === '"') q = true;
    else if (c === ',') { r.push(f); f = ''; }
    else if (c === '\n') { r.push(f); rows.push(r); r = []; f = ''; }
    else if (c !== '\r') f += c;
  }
  if (f || r.length) { r.push(f); rows.push(r); }
  return rows.filter((x) => x.length > 1 && !x[0].startsWith('#'));
}

function loadStatic() {
  let j = readJson(path.join(RATINGS_DIR, 'pageviews.json'), 'ratings/pageviews.json');
  if (j && j.medianMonthly) for (const [q, langs] of Object.entries(j.medianMonthly)) {
    const r = row('wd:' + q); let sum = 0, best = 0, bl = '', n = 0;
    for (const [l, v] of Object.entries(langs)) { if (v > 0) n++; sum += v; if (v > best) { best = v; bl = l; } }
    if (n) { r.pvMonth = Math.round(sum); r.pv12 = Math.round(sum * 12); r.pvBestN = Math.round(best); r.pvBestLang = bl; r.pvLangs = n; if (langs.en) r.pvEn = Math.round(langs.en); }
  }
  j = readJson(path.join(RATINGS_DIR, 'signals.json'), 'ratings/signals.json');
  if (j && j.signals) for (const [q, v] of Object.entries(j.signals)) {
    const r = row('wd:' + q), sl = v.sitelinks || {};
    put(r, 'slTotal', num(sl.total)); put(r, 'wpLangs', num(sl.wp)); put(r, 'wpLangList', list(sl.wpLangs));
    if (Array.isArray(sl.wv)) { r.wvLangs = sl.wv.length; put(r, 'wvList', list(sl.wv)); }
    if (Array.isArray(v.designations)) { r.designationsN = v.designations.length; put(r, 'designations', list(v.designations)); }
    const pv = (k) => (v[k] ? num(v[k].v) : undefined);
    if (v.P1174) { put(r, 'visitors', num(v.P1174.v)); put(r, 'visitorsYear', num(v.P1174.year)); }
    if (v.P1082) { put(r, 'population', num(v.P1082.v)); put(r, 'populationYear', num(v.P1082.year)); }
    put(r, 'elevationWd', pv('P2044')); put(r, 'areaWd', pv('P2046')); put(r, 'lengthWd', pv('P2043')); put(r, 'heightWd', pv('P2048'));
    put(r, 'depthWd', pv('P4511')); put(r, 'prominenceWd', pv('P2660')); put(r, 'passengers', pv('P3872'));
    put(r, 'inceptionWd', num(v.inceptionYear)); put(r, 'highPointOf', list(v.highPointOf)); if (v.summitSet) r.summitSet = true;
  }
  j = readJson(path.join(RATINGS_DIR, 'ratings.json'), 'ratings/ratings.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id);
    put(r, 'rating', num(v.rating)); put(r, 'crating', num(v.crating)); put(r, 'confidence', num(v.confidence)); put(r, 'family', v.family);
    if (v.fallback) r.fallback = true; put(r, 'ratingSource', v.ratingSource); put(r, 'skey', num(v.skey));
    if (v.cratings && typeof v.cratings === 'object') put(r, 'cratings', Object.entries(v.cratings).map(([k, x]) => `${k} ${x}`).join(', '));
  }
  j = readJson(path.join(RATINGS_DIR, 'breakdown.json'), 'ratings/breakdown.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id), c = v.components || {}, s = v.signals || {}, cp = v.confidenceParts || {}, rg = (v.rg && v.rg[0]) || {};
    put(r, 'class', v.class); put(r, 'cR', num(c.R)); put(r, 'cS', num(c.S)); put(r, 'cT', num(c.T)); put(r, 'cU', num(c.U));
    put(r, 'raw', num(v.raw)); put(r, 'shrunk', num(v.shrunk)); put(r, 'spread', num(v.spread));
    if (v.lowConfidence) r.lowConf = true; put(r, 'missing', list(v.missing));
    put(r, 'confCov', num(cp.cov)); put(r, 'confFresh', num(cp.fresh)); put(r, 'confIndep', num(cp.indep)); put(r, 'confMatch', num(cp.match));
    put(r, 'rgCountry', rg.country); put(r, 'rgN', num(rg.n)); put(r, 'rgP', num(rg.p)); put(r, 'rgFlags', list(rg.flags));
    put(r, 'sigSl', num(s.sl)); put(r, 'sigWv', num(s.wv));
    const sv = (k) => (s[k] && typeof s[k] === 'object' ? num(s[k].v) : undefined);
    put(r, 'sigAge', sv('age')); put(r, 'sigArea', sv('area')); put(r, 'sigHeight', sv('height')); put(r, 'sigElevation', sv('elevation'));
    put(r, 'sigPopulation', sv('population')); put(r, 'sigVisitors', sv('visitors')); put(r, 'sigPassengers', sv('passengers'));
  }
  j = readJson(path.join(RATINGS_DIR, 'pv', 'ratings.json'), 'ratings/pv/ratings.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id); put(r, 'pvRating', num(v.rating)); put(r, 'pvCrating', num(v.crating)); put(r, 'pvConfidence', num(v.confidence)); if (v.fallback) r.pvFallback = true;
  }
  j = readJson(path.join(RATINGS_DIR, 'pv', 'breakdown.json'), 'ratings/pv/breakdown.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id), c = v.components || {};
    put(r, 'pvR', num(c.R)); put(r, 'pvS', num(c.S)); put(r, 'pvT', num(c.T)); put(r, 'pvU', num(c.U)); put(r, 'pvRaw', num(v.raw));
    put(r, 'pvPercentile', v.signals ? num(v.signals.pvs) : undefined); if (v.lowConfidence) r.pvLowConf = true;
  }
  j = readJson(path.join(RATINGS_DIR, 'v2', 'ratings.json'), 'ratings/v2/ratings.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id);
    put(r, 'globalRating', num(v.globalRating)); put(r, 'categoryRating', num(v.categoryRating)); put(r, 'countryRating', num(v.countryRating));
    put(r, 'confV2', num(v.confidence)); put(r, 'familyV2', v.family);
  }
  j = readJson(path.join(RATINGS_DIR, 'v2', 'breakdown.json'), 'ratings/v2/breakdown.json');
  if (j && j.places) for (const [id, v] of Object.entries(j.places)) {
    const r = row(id), c = v.components || {}, k = v.known || {}, s = v.signals || {};
    for (const x of ['C', 'F', 'S', 'T']) { put(r, 'v2' + x, num(c[x])); put(r, 'v2known' + x, num(k[x])); }
    put(r, 'v2Raw', num(v.raw)); put(r, 'v2Magnitude', num(v.magnitudePercentile)); put(r, 'v2LegacyPop', num(v.legacyPop));
    put(r, 'v2Pvs', num(s.pvs)); put(r, 'v2Qsl', num(s.qsl)); put(r, 'v2Wv', num(s.wvLangs)); put(r, 'v2Visitors', num(s.visitors));
    if (v.priorsUsed && Object.keys(v.priorsUsed).length) put(r, 'v2Priors', Object.keys(v.priorsUsed).join(', '));
  }
  // geo boundaries
  j = readJson(path.join(ROOT, 'Roampass', 'Resources', 'geo.json'), 'Resources/geo.json');
  if (j && j.features) for (const f of j.features) if (f.id) GEO.set(f.id, (f.properties && f.properties.src) || 'yes');
  // builder flags from python constants (text only)
  const flag = (ids, key) => { for (const id of ids) row(id)[key] = true; };
  let src = readText(path.join(SCRIPTS, 'regional_cities.py'), 'regional_cities.py');
  if (src) { flag(qids(pyBlock(src, 'TOURISM_CITIES')), 'fTourism'); flag(qids(pyBlock(src, 'WH_CITY_TAGGED')), 'fWhCityTagged'); }
  src = readText(path.join(SCRIPTS, 'build_catalog.py'), 'build_catalog.py');
  if (src) {
    flag(qids(pyBlock(src, 'OWNER_ADDED_IDS')), 'fOwnerAdded'); flag(qids(pyBlock(src, 'OWNER_CITY_TAGGED')), 'fOwnerCity');
    flag(qpairs(pyBlock(src, 'NAME_OVERRIDES')).map((x) => x[0]), 'fNameOverride');
    flag([...pyBlock(src, 'COUNTRY_OVERRIDES').matchAll(/"(Q\d+)"\s*:/g)].map((m) => 'wd:' + m[1]), 'fCountryOverride');
    flag(qids(pyBlock(src, 'MOUNTAIN_EXCLUDE')), 'fMountainExclude');
  }
  src = readText(path.join(SCRIPTS, 'classification_fixes.py'), 'classification_fixes.py');
  if (src) {
    flag(qids(pyBlock(src, 'LIVING_WH')), 'fLivingWh'); flag(qids(pyBlock(src, 'ANCIENT_WH')), 'fAncientWh'); flag(qids(pyBlock(src, 'KEEP_SUBTYPE')), 'fKeepSubtype');
    for (const [id, v] of qpairs(pyBlock(src, 'SUBTYPE_FIX'))) row(id).fSubtypeFix = v;
    for (const [id, v] of qpairs(pyBlock(src, 'BIOME_FIX'))) row(id).fBiomeFix = v;
  }
  j = readJson(path.join(SCRIPTS, 'palace_retype.json'), 'palace_retype.json');
  if (Array.isArray(j)) flag(j.filter((x) => typeof x === 'string'), 'fPalace');
  j = readJson(path.join(SCRIPTS, 'dedupe_scope.json'), 'dedupe_scope.json');
  if (Array.isArray(j)) flag(j.filter((x) => typeof x === 'string'), 'fDedupeScope');
  src = readText(path.join(SCRIPTS, 'dedupe_places.py'), 'dedupe_places.py');
  if (src) {
    flag(qids(pyBlock(src, 'REVOKED')), 'fRevoked');
    for (const [id, v] of qpairs(pyBlock(src, 'MANUAL_ALIASES'))) row(v).fAliasKept = 'kept over ' + id;
  }
  src = readText(path.join(SCRIPTS, 'unesco_layout.csv'), 'unesco_layout.csv');
  if (src) {
    const rows = csv(src), hd = rows.shift() || [], ix = (n) => hd.indexOf(n);
    for (const x of rows) {
      const r = row(x[ix('id')]);
      put(r, 'fUnescoProposal', x[ix('proposedSubtype')]); put(r, 'fUnescoGroup', x[ix('resultingGroup')]);
      put(r, 'fUnescoConf', x[ix('confidence')]); put(r, 'fUnescoFlags', x[ix('flags')]);
    }
  }
  src = readText(path.join(__dirname, 'imports', 'iconic-cities-review.csv'), 'admin/imports/iconic-cities-review.csv');
  if (src) {
    const rows = csv(src), hd = rows.shift() || [], ix = (n) => hd.indexOf(n);
    for (const x of rows) { const r = row(x[ix('id')]); put(r, 'fIconicWhy', x[ix('whyTagged')]); put(r, 'fIconicProposal', x[ix('proposal')]); }
  }
  console.log(`columns: ${COLS.length}, static rows ${ST.size}, loaded ${info.loaded.length} sources, missing: ${info.missing.join(', ') || 'none'}`);
}

// ---------- featured scores (lazy, reloaded when the file changes) ----------
const FS_PATH = path.join(RATINGS_DIR, 'featured-scores.json');
const fsState = { mtime: -1, map: new Map(), status: 'missing' };
function pick(o, names) { for (const n of names) if (o[n] !== undefined && o[n] !== null) return o[n]; return undefined; }
function featuredScores() {
  let st;
  try { st = fs.statSync(FS_PATH); } catch { fsState.mtime = -1; fsState.map = new Map(); fsState.status = 'missing'; return fsState.map; }
  if (st.mtimeMs === fsState.mtime) return fsState.map;
  fsState.mtime = st.mtimeMs;
  const m = new Map();
  try {
    let j = JSON.parse(fs.readFileSync(FS_PATH, 'utf8'));
    if (j && !Array.isArray(j) && typeof j === 'object') j = j.places || j.scores || j;
    const entries = Array.isArray(j) ? j.filter((x) => x && x.id).map((x) => [x.id, x]) : Object.entries(j);
    for (const [id, x] of entries) {
      if (!x || typeof x !== 'object' || !/^wd:Q\d+$/.test(id)) continue;
      const r = {};
      put(r, 'fsScore', num(pick(x, ['score', 'importance', '_score'])));
      put(r, 'fsRank', num(pick(x, ['rank', '_rank'])));
      put(r, 'fsPct', num(pick(x, ['percentile', 'pct', '_pct'])));
      put(r, 'fsCountry', pick(x, ['country']));
      const rule = pick(x, ['decided_by', 'decidedBy', 'rule']);
      put(r, 'fsRule', rule === undefined ? undefined : String(rule));
      if (rule !== undefined) { if (rule !== 'not featured') r.fsFeatured = true; } else if (pick(x, ['featured', 'feat']) === true) r.fsFeatured = true;
      put(r, 'fsGroup', pick(x, ['group']));
      if (pick(x, ['override']) === true) r.fsOverride = true;
      m.set(id, r);
    }
    fsState.status = `loaded (${m.size} places)`;
  } catch (e) { fsState.status = 'unreadable: ' + e.message; }
  fsState.map = m;
  return m;
}

// ---------- AI featured (final): catalog keys ai_featured/ai_rating/ai_confidence/ai_review, else Scripts/opinions/ai_featured-preview.json ----------
const PREVIEW_PATH = path.join(process.env.OPINIONS_DIR || path.join(SCRIPTS, 'opinions'), 'ai_featured-preview.json');
const pvState = { mtime: -1, places: {}, checked: 0 };
function preview(id) {
  const now = Date.now();
  if (now - pvState.checked >= 1000) {
    pvState.checked = now;
    try {
      const st = fs.statSync(PREVIEW_PATH);
      if (st.mtimeMs !== pvState.mtime) {
        const j = JSON.parse(fs.readFileSync(PREVIEW_PATH, 'utf8'));
        pvState.places = j.places && typeof j.places === 'object' ? j.places : {}; pvState.mtime = st.mtimeMs;
      }
    } catch { /* missing or mid-write: keep the previous data */ if (!fs.existsSync(PREVIEW_PATH)) { pvState.places = {}; pvState.mtime = -1; } }
  }
  return pvState.places[id];
}
// Final AI featured flag of a place (before overrides): catalog ai_featured wins, then the preview file, then the old feat.
function aiFinal(p) {
  if (typeof p.ai_featured === 'boolean') return p.ai_featured;
  const v = preview(p.id);
  if (v && typeof v.ai_featured === 'boolean') return v.ai_featured;
  return p.feat !== false;
}
function aiInfo(p) {
  const v = preview(p.id) || {};
  const rating = typeof p.ai_rating === 'number' ? p.ai_rating : num(v.ai_rating);
  const conf = typeof p.ai_confidence === 'number' ? p.ai_confidence : num(v.ai_confidence);
  const review = typeof p.ai_review === 'boolean' || p.ai_featured !== undefined ? p.ai_review === true : v.needs_review === true;
  return { rating, conf, review, reason: v.review_reason || undefined, hasData: typeof p.ai_featured === 'boolean' || !!preview(p.id) };
}

// ---------- AI opinions (lazy; stat at most once a second) ----------
const OPINION_FILES = { Claude: 'claude-sonnet.json', Gpt: 'gpt-6.2.json' };
const OPINIONS_DIR = process.env.OPINIONS_DIR || path.join(SCRIPTS, 'opinions'); // env override is for tests only
const opState = {}; // name -> { mtime, places, model, checked }
function opinionsOf(name) {
  const s = opState[name] || (opState[name] = { mtime: -1, places: {}, model: '', checked: 0 });
  const now = Date.now();
  if (now - s.checked < 1000) return s;
  s.checked = now;
  const file = path.join(OPINIONS_DIR, OPINION_FILES[name]);
  let st;
  try { st = fs.statSync(file); } catch { s.mtime = -1; s.places = {}; return s; }
  if (st.mtimeMs === s.mtime) return s;
  try {
    const j = JSON.parse(fs.readFileSync(file, 'utf8'));
    s.places = j.places && typeof j.places === 'object' ? j.places : {}; s.model = String(j.model || ''); s.mtime = st.mtimeMs;
  } catch { /* file mid-write: keep the previous data, retry on the next check */ s.mtime = -1; }
  return s;
}
function opinionFor(name, id) { const o = opinionsOf(name).places[id]; return o && typeof o === 'object' ? o : undefined; }
function opinionsFor(id) {
  const out = {};
  for (const [k, m] of [['claude', 'Claude'], ['gpt', 'Gpt']]) { const o = opinionFor(m, id); if (o) out[k] = { ...o, model: opinionsOf(m).model }; }
  return out;
}
function agree(id) {
  const a = opinionFor('Claude', id), b = opinionFor('Gpt', id);
  if (!a || !b || (a.f !== 0 && a.f !== 1) || (b.f !== 0 && b.f !== 1)) return undefined;
  return a.f === b.f ? (a.f === 1 ? 'both yes' : 'both no') : 'split';
}

// ---------- per-place values ----------
// ctx: { p (catalog place), det (details record or undefined), eff (effective fields), o (override or undefined), alias, hasArt }
function value(key, ctx) {
  const { p, det, eff } = ctx;
  switch (key) {
    case 'art': return ctx.hasArt ? true : undefined;
    case 'feat': return eff.feat;
    case 'name': return eff.name;
    case 'id': return p.id;
    case 'countries': return p.countryCodes.join(', ');
    case 'kindSubtype': return `${p.kind} / ${eff.subtype}`;
    case 'interests': return list(eff.interests);
    case 'pop': return p.pop || undefined;
    case 'kind': return p.kind;
    case 'subtype': return eff.subtype;
    case 'biome': return p.biome;
    case 'region': return eff.region || undefined;
    case 'regions': return list(p.regions);
    case 'regionCountries': return p.regionCountries ? Object.entries(p.regionCountries).map(([k, v]) => `${k}: ${v}`).join('; ') : undefined;
    case 'latitude': return p.latitude;
    case 'longitude': return p.longitude;
    case 'featCatalog': return p.feat !== false;
    case 'isCapital': return (p.interests || []).includes('capitals') || p.subtype === 'capital' ? true : undefined;
    case 'isUnesco': return (p.interests || []).includes('unesco') || p.subtype === 'world_heritage' ? true : undefined;
    case 'hasBoundary': return GEO.has(p.id) ? true : undefined;
    case 'boundarySrc': return GEO.get(p.id);
    case 'aliasTarget': return ctx.alias || undefined;
    case 'edited': return ctx.o ? true : undefined;
    case 'summaryLen': return det && det.summary ? det.summary.length : undefined;
    case 'shortDescription': case 'wikipediaURL': case 'website': case 'managedBy': case 'phone': case 'email':
      return det ? det[key] || undefined : undefined;
    case 'inceptionYear': case 'areaSquareKm': case 'elevationMeters': case 'unescoYear': return det ? num(det[key]) : undefined;
    case 'annualVisitors': return det ? num(det.annualVisitors) : undefined;
    case 'sourcesN': return det && det.sources ? det.sources.length : undefined;
    case 'sourcesText': return det && det.sources ? det.sources.map((s) => s.name).join(', ') : undefined;
    default: {
      if (key === 'aiOldF') return p.feat !== false;
      if (key === 'aiRating') return aiInfo(p).rating;
      if (key === 'aiConf') return aiInfo(p).conf;
      if (key === 'aiReview') { const i = aiInfo(p); return i.review ? '\u2713' + (i.reason ? ' ' + i.reason : '') : undefined; }
      if (key === 'aiDiffers') { const i = aiInfo(p); return i.hasData ? aiFinal(p) !== (p.feat !== false) : undefined; }
      if (key === 'aiAgree') return agree(p.id);
      if (key === 'aiClaudeF' || key === 'aiGptF') { const o = opinionFor(key === 'aiClaudeF' ? 'Claude' : 'Gpt', p.id); return o && (o.f === 0 || o.f === 1) ? o.f === 1 : undefined; }
      const am = /^ai(Claude|Gpt)(Rg|Rgc|Rc|Rcc|Conf)$/.exec(key);
      if (am) { const o = opinionFor(am[1], p.id); return o ? num(o[am[2].toLowerCase()]) : undefined; }
      if (key.startsWith('fs')) { const f = featuredScores().get(p.id); return f ? f[key] : undefined; }
      const r = ST.get(p.id); return r ? r[key] : undefined;
    }
  }
}

function status() { featuredScores(); return { ...info, featuredScores: fsState.status }; }
module.exports = { aiFinal, aiInfo, opinionsFor, agree, opinionFor, COLS, COL_KEYS, COL_BY_KEY, loadStatic, value, info, status };
