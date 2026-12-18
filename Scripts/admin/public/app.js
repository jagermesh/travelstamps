'use strict';
// No innerHTML anywhere: all text goes through textContent, so output is escaped by construction.
const $ = (s) => document.querySelector(s);
function h(tag, attrs, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
    else if (k === 'class') e.className = v;
    else if (v === true) e.setAttribute(k, '');
    else if (v !== false && v != null) e.setAttribute(k, v);
  }
  for (const k of kids.flat()) if (k != null && k !== false) e.append(k.nodeType ? k : document.createTextNode(String(k)));
  return e;
}
async function api(url, method = 'GET', body) {
  const r = await fetch(url, { method, headers: body ? { 'Content-Type': 'application/json' } : {}, body: body ? JSON.stringify(body) : undefined });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.error || r.statusText);
  return j;
}
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.add('show'); setTimeout(() => t.classList.remove('show'), 2200); }
function fail(e) { toast('Error: ' + e.message); }
const view = $('#view');
let meta = null;
const state = { q: '', country: '', kind: '', subtype: '', interest: '', feat: '', art: '', details: '', edited: '', aiClaude: '', aiGpt: '', aiAgree: '', aiReview: '', aiDiffers: '', sort: 'pop', dir: 'desc', page: 1 };

document.querySelectorAll('#tabs button').forEach((b) => b.addEventListener('click', () => go(b.dataset.tab)));
function go(tab, arg) {
  document.querySelectorAll('.drawer, .ctxmenu').forEach((e) => e.remove());
  document.querySelectorAll('#tabs button').forEach((b) => b.classList.toggle('active', b.dataset.tab === tab));
  view.replaceChildren();
  ({ places: placesView, edit: editView, review: reviewView, dups: dupsView, art: artView, stamps: stampsView, stories: storiesView, diff: diffView })[tab](arg).catch(fail);
}
const sel = (opts, value, onchange, any) => {
  const s = h('select', { onchange: (e) => onchange(e.target.value) }, h('option', { value: '' }, any),
    opts.map((o) => h('option', { value: o.v ?? o, selected: (o.v ?? o) === value }, o.t ?? o)));
  return s;
};
const yn = (label, key, reload) => sel([{ v: 'yes', t: 'yes' }, { v: 'no', t: 'no' }], state[key], (v) => { state[key] = v; state.page = 1; reload(); }, label + ': any');

// Column configuration: ordered list of visible column keys, persisted in localStorage.
const COLKEY = 'cols3';
let colOrder = null; // ordered visible keys
function defaultCols() { return meta.cols.filter((c) => c.dflt).sort((a, b) => (a.dord || 99) - (b.dord || 99)).map((c) => c.key); }
function loadCols() {
  let saved = null;
  try { saved = JSON.parse(localStorage.getItem(COLKEY)); } catch { saved = null; }
  const known = new Set(meta.cols.map((c) => c.key));
  colOrder = Array.isArray(saved) ? saved.filter((k) => known.has(k)) : defaultCols();
  // Default columns added after the owner last saved his layout are appended once (tracked in cols3seen).
  let seen = null;
  try { seen = JSON.parse(localStorage.getItem(COLKEY + 'seen')); } catch { seen = null; }
  if (Array.isArray(saved)) {
    for (const k of defaultCols()) {
      const isNew = Array.isArray(seen) ? !seen.includes(k) : k.startsWith('ai'); // first run of this migration: only the AI columns
      if (isNew && !colOrder.includes(k)) colOrder.push(k);
    }
  }
  localStorage.setItem(COLKEY + 'seen', JSON.stringify(meta.cols.map((c) => c.key)));
  saveCols();
}
function saveCols() { localStorage.setItem(COLKEY, JSON.stringify(colOrder)); }
const fmtVal = (c, v) => {
  if (v === undefined || v === null) return '';
  if (c.type === 'bool') return v ? '✓' : '';
  if (c.type === 'tri') return v ? '✓' : '–';
  if (c.type === 'text') return String(v);
  if (c.plain) return Number(v).toFixed(c.dec || 0);
  return Number(v).toLocaleString('en-US', { minimumFractionDigits: c.dec || 0, maximumFractionDigits: c.dec || 0 });
};
const headLabel = (label) => label.split('\n').flatMap((x, i) => (i ? [h('br'), x] : [x]));

async function placesView() {
  meta = meta || await api('/api/meta');
  if (!colOrder) loadCols();
  const bar = h('div', { class: 'bar' });
  const out = h('div');
  const chooser = h('div', { class: 'drawer' });
  const colBtn = h('button', { class: 'primary colbtn', onclick: () => chooser.classList.toggle('open') });
  document.body.append(chooser);
  view.append(bar, out);
  const colBy = new Map(meta.cols.map((c) => [c.key, c]));

  // ----- chooser -----
  let filter = '';
  const dragKey = { v: null };
  const drawChooser = () => {
    const total = meta.cols.length;
    const search = h('input', { type: 'text', placeholder: 'Search columns', value: filter, oninput: (e) => { filter = e.target.value.toLowerCase(); drawLists(); } });
    const lists = h('div');
    const drawLists = () => {
      const order = h('div', { class: 'colorder' }, colOrder.map((k, idx) => {
        const c = colBy.get(k);
        return h('div', { class: 'colitem', draggable: 'true',
          ondragstart: (e) => { dragKey.v = k; e.dataTransfer.effectAllowed = 'move'; },
          ondragover: (e) => e.preventDefault(),
          ondrop: (e) => { e.preventDefault(); const from = colOrder.indexOf(dragKey.v); if (from < 0 || dragKey.v === k) return; colOrder.splice(from, 1); colOrder.splice(colOrder.indexOf(k) + (from < idx ? 1 : 0), 0, dragKey.v); saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail); } },
          h('span', { class: 'grip' }, '☰'), h('span', { class: 'cl' }, c.label.replace('\n', ' ')), h('span', { class: 'mut' }, c.group),
          h('button', { title: 'Move left', disabled: idx === 0, onclick: () => move(idx, -1) }, '↑'), h('button', { title: 'Move right', disabled: idx === colOrder.length - 1, onclick: () => move(idx, 1) }, '↓'),
          h('button', { title: 'Hide', onclick: () => toggle(k, false) }, '×'));
      }));
      const groups = [...new Set(meta.cols.map((c) => c.group))];
      const gl = groups.map((g) => {
        const cs = meta.cols.filter((c) => c.group === g);
        const shown = cs.filter((c) => colOrder.includes(c.key)).length;
        const match = cs.filter((c) => !filter || (c.label + ' ' + c.key).toLowerCase().includes(filter));
        if (!match.length) return null;
        return h('details', { class: 'cgroup', open: !!filter || shown > 0 }, h('summary', {}, `${g} (${shown} of ${cs.length} shown)`),
          h('div', { class: 'colpanel' }, match.map((c) => h('label', {}, h('input', { type: 'checkbox', checked: colOrder.includes(c.key), onchange: (e) => toggle(c.key, e.target.checked) }), ' ' + c.label.replace('\n', ' ')))));
      });
      lists.replaceChildren(h('strong', {}, 'Visible columns, in table order (drag or use the arrows)'), order, h('hr'), ...gl);
    };
    colBtn.textContent = `Columns (${colOrder.length} of ${total})`;
    chooser.replaceChildren(h('div', { class: 'bar drawerhead' }, h('strong', {}, `Columns (${colOrder.length} of ${total} shown)`), h('button', { onclick: () => chooser.classList.remove('open') }, 'Close')),
      h('div', { class: 'bar' }, search,
        h('button', { onclick: () => { colOrder = meta.cols.map((c) => c.key); saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail); } }, 'Show all'),
        h('button', { onclick: () => { colOrder = ['art', 'feat', 'name']; saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail); } }, 'Hide all but essentials'),
        h('button', { onclick: () => { colOrder = defaultCols(); saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail); } }, 'Reset to default')), lists);
    drawLists();
  };
  const move = (idx, d) => { const k = colOrder.splice(idx, 1)[0]; colOrder.splice(idx + d, 0, k); saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail); };
  const toggle = (k, on) => {
    if (on && !colOrder.includes(k)) colOrder.push(k);
    if (!on) { colOrder = colOrder.filter((x) => x !== k); if (state.sort === k) { state.sort = 'pop'; state.dir = 'desc'; } }
    saveCols(); drawChooser(); chooser.classList.add('open'); load().catch(fail);
  };

  const colMenu = (k, x, y) => {
    document.querySelectorAll('.ctxmenu').forEach((e) => e.remove());
    const idx = colOrder.indexOf(k);
    const item = (label, fn, dis) => h('button', { disabled: !!dis, onclick: () => { menu.remove(); fn(); } }, label);
    const menu = h('div', { class: 'ctxmenu' }, item('Hide column', () => toggle(k, false)),
      item('Move left', () => move(idx, -1), idx === 0), item('Move right', () => move(idx, 1), idx === colOrder.length - 1),
      item('Choose columns...', () => chooser.classList.add('open')));
    menu.style.left = Math.min(x, window.innerWidth - 180) + 'px'; menu.style.top = y + 'px';
    document.body.append(menu);
    setTimeout(() => document.addEventListener('click', () => menu.remove(), { once: true }), 0);
  };

  // ----- table -----
  const load = async () => {
    const qs = new URLSearchParams(Object.entries(state).filter(([, v]) => v !== '' && v != null));
    const d = await api('/api/places?' + qs);
    const setFeat = (r, val) => api('/api/places/' + encodeURIComponent(r.id), 'PATCH', { feat: val }).then(() => load()).catch((e) => { fail(e); load(); });
    const th = (c) => h('th', { class: 'sort' + (c.type === 'num' ? ' num' : '') + (c.key === 'art' ? ' artcol' : '') + (c.key === 'name' ? ' namecol' : ''),
      oncontextmenu: (e) => { e.preventDefault(); colMenu(c.key, e.clientX, e.clientY); },
      onclick: () => { state.dir = state.sort === c.key && state.dir === 'desc' ? 'asc' : 'desc'; state.sort = c.key; load().catch(fail); } },
      headLabel(c.label), state.sort === c.key ? (state.dir === 'desc' ? ' ▾' : ' ▴') : '',
      h('button', { class: 'kebab', title: 'Column menu (hide, move)', onclick: (e) => { e.stopPropagation(); const r = e.target.getBoundingClientRect(); colMenu(c.key, r.left, r.bottom); } }, '⋮'));
    const cell = (c, r) => {
      if (c.key === 'art') return h('td', { class: 'artcol', title: r.hasArt ? 'has art' : '' }, r.hasArt ? '✓' : '');
      if (c.key === 'feat') return h('td', { class: 'featcol' + (r.featOverride !== null ? ' edited' : ''), onclick: (e) => e.stopPropagation() },
        h('input', { type: 'checkbox', checked: r.feat, title: (r.featOverride !== null ? 'override: ' + r.featOverride + '. ' : '') + 'Edits the AI featured value: the build applies this override to ai_featured (it also overrides the old feat today).', onchange: (e) => setFeat(r, e.target.checked) }),
        r.featOverride !== null ? h('button', { class: 'undo', title: 'Undo featured override (back to catalog value)', onclick: () => setFeat(r, null) }, '↺') : null);
      if (c.key === 'name') return h('td', { class: 'namecol' }, r.name, r.name !== r.catalogName ? h('div', { class: 'mut' }, 'was: ' + r.catalogName) : null,
        r.edited ? h('span', { class: 'tag edit' }, 'edited') : null, r.retired ? h('span', { class: 'tag bad' }, 'retired') : null, r.aliased ? h('span', { class: 'tag bad' }, 'alias') : null);
      if (c.key === 'interests') return h('td', {}, (r.interests || []).map((i) => h('span', { class: 'tag' }, i)));
      if (c.key === 'id') return h('td', { class: 'mut' }, r.id);
      return h('td', { class: (c.type === 'num' ? 'num' : '') + (c.type === 'bool' || c.type === 'tri' ? ' boolcol' : '') }, fmtVal(c, r.r[c.key]));
    };
    const vis = colOrder.map((k) => colBy.get(k));
    out.replaceChildren(
      h('p', { class: 'mut' }, `${d.total} places. Page ${d.page} of ${d.pages}. Catalog generated ${meta.generatedAt}. ${meta.editedCount} edited, ${meta.aliasCount} aliases.`),
      h('div', { class: 'tablewrap' }, h('table', {}, h('thead', {}, h('tr', {}, vis.map(th))),
        h('tbody', {}, d.rows.map((r) => h('tr', { class: 'click', onclick: () => go('edit', r.id) }, vis.map((c) => cell(c, r))))))),
      h('div', { class: 'bar' }, h('button', { disabled: d.page <= 1, onclick: () => { state.page = d.page - 1; load(); } }, 'Prev'),
        h('button', { disabled: d.page >= d.pages, onclick: () => { state.page = d.page + 1; load(); } }, 'Next')));
  };
  const reload = () => { state.page = 1; load().catch(fail); };
  const q = h('input', { type: 'text', placeholder: 'Search name or id', value: state.q, class: 'q' });
  q.style.width = '240px';
  let t; q.addEventListener('input', () => { clearTimeout(t); t = setTimeout(() => { state.q = q.value.trim(); reload(); }, 250); });
  bar.append(q,
    sel(meta.countries.map((c) => ({ v: c.code, t: `${c.name} (${c.code})` })), state.country, (v) => { state.country = v; reload(); }, 'Country: any'),
    sel(meta.kinds, state.kind, (v) => { state.kind = v; reload(); }, 'Kind: any'),
    sel(meta.subtypes, state.subtype, (v) => { state.subtype = v; reload(); }, 'Subtype: any'),
    sel([{ v: 'none', t: '(no interest)' }, ...meta.interests], state.interest, (v) => { state.interest = v; reload(); }, 'Interest: any'),
    yn('AI featured', 'feat', reload), yn('Needs review', 'aiReview', reload), yn('AI differs from old', 'aiDiffers', reload), yn('Has art', 'art', reload), yn('Has details', 'details', reload), yn('Edited', 'edited', reload),
    yn('Claude featured', 'aiClaude', reload), yn('GPT featured', 'aiGpt', reload),
    sel([{ v: 'yes', t: 'both yes' }, { v: 'no', t: 'both no' }, { v: 'split', t: 'split' }], state.aiAgree, (v) => { state.aiAgree = v; reload(); }, 'Models agree: any'),
    h('button', { onclick: () => { Object.assign(state, { q: '', country: '', kind: '', subtype: '', interest: '', feat: '', art: '', details: '', edited: '', aiClaude: '', aiGpt: '', aiAgree: '', aiReview: '', aiDiffers: '', page: 1 }); go('places'); } }, 'Reset filters'), colBtn);
  drawChooser();
  await load();
}

// Travel stories card (editor): ordered list, at most max; saved to Scripts/stories.json, then build_stories.py runs.
async function storiesCard(id) {
  const d = await api('/api/stories/' + encodeURIComponent(id));
  let list = d.stories.map((x) => ({ title: x.title, author: x.author, url: x.url, lang: x.lang || 'en' }));
  const box = h('div', {}), msg = h('p', { class: 'mut' });
  const problems = () => {
    const e = [], seen = new Set();
    if (list.length > d.max) e.push(`at most ${d.max} stories per place`);
    list.forEach((x, i) => {
      if (!x.title.trim()) e.push(`story ${i + 1}: title is empty`);
      if (!x.author.trim()) e.push(`story ${i + 1}: author is empty`);
      const u = x.url.trim(); let ok = false;
      try { const p = new URL(u); ok = p.protocol === 'https:' && !!p.hostname; } catch (err) { ok = false; }
      if (!ok) e.push(`story ${i + 1}: the url must be an https link`); else if (seen.has(u)) e.push(`story ${i + 1}: duplicate url`);
      seen.add(u);
    });
    return e;
  };
  const draw = () => {
    const pr = problems();
    msg.className = pr.length ? 'bad' : 'mut';
    msg.textContent = pr.length ? pr.join('; ') : `${list.length} of ${d.max} stories`;
    box.replaceChildren(...list.map((x, i) => h('div', { class: 'card' },
      h('div', { class: 'grid' },
        h('label', {}, 'Title'), h('input', { type: 'text', value: x.title, maxlength: 200, oninput: (e) => { x.title = e.target.value; msg.textContent = ''; } }),
        h('label', {}, 'Author'), h('input', { type: 'text', value: x.author, maxlength: 120, oninput: (e) => { x.author = e.target.value; } }),
        h('label', {}, 'URL (https)'), h('input', { type: 'text', value: x.url, maxlength: 500, oninput: (e) => { x.url = e.target.value; } }),
        h('label', {}, 'Language'), h('input', { type: 'text', value: x.lang, maxlength: 8, oninput: (e) => { x.lang = e.target.value; } })),
      h('div', { class: 'bar' },
        h('button', { disabled: i === 0, onclick: () => { [list[i - 1], list[i]] = [list[i], list[i - 1]]; draw(); } }, '↑'),
        h('button', { disabled: i === list.length - 1, onclick: () => { [list[i + 1], list[i]] = [list[i], list[i + 1]]; draw(); } }, '↓'),
        h('button', { class: 'danger', onclick: () => { list.splice(i, 1); draw(); } }, 'Remove')))));
  };
  draw();
  const save = async () => {
    const pr = problems();
    if (pr.length) { msg.className = 'bad'; msg.textContent = pr.join('; '); return; }
    const r = await api('/api/stories/' + encodeURIComponent(id), 'PUT', { stories: list });
    toast(r.built ? 'Stories saved and built' : 'Saved, see message'); msg.className = r.built ? 'ok' : 'bad'; msg.textContent = r.message;
  };
  return h('div', { class: 'card' }, h('h3', {}, 'Travel stories (links to a blogger\'s review, opened in an in-app Safari sheet)'),
    h('p', { class: 'mut' }, 'We link out only; the text and pictures stay on the author\'s site. Keep the author\'s written permission.'),
    box, msg,
    h('div', { class: 'bar' }, h('button', { onclick: () => { if (list.length >= d.max) { toast('At most ' + d.max); return; } list.push({ title: '', author: '', url: 'https://', lang: 'en' }); draw(); } }, 'Add story'),
      h('button', { class: 'primary', onclick: () => save().catch(fail) }, 'Save stories')));
}

async function storiesView() {
  const d = await api('/api/stories');
  view.append(h('p', {}, `${d.rows.length} places with travel stories (${d.rows.reduce((a, r) => a + r.count, 0)} stories). Open a place in Places to add one.`),
    h('table', {}, h('thead', {}, h('tr', {}, ['Place', 'Id', 'Country', 'Stories'].map((x) => h('th', {}, x)))),
      h('tbody', {}, d.rows.map((r) => h('tr', { class: 'click', onclick: () => go('edit', r.id) }, h('td', {}, r.name), h('td', { class: 'mut' }, r.id), h('td', {}, r.countryCodes.join(', ')),
        h('td', {}, r.stories.map((x) => x.title).join(' | ')))))));
}

async function editView(id) {
  meta = meta || await api('/api/meta');
  const d = await api('/api/places/' + encodeURIComponent(id));
  const c = d.catalog, o = d.override || {};
  const f = {
    name: h('input', { type: 'text', value: o.name || '', placeholder: c.name, maxlength: 200 }),
    subtype: h('input', { type: 'text', value: o.subtype || '', placeholder: c.subtype, list: 'subtypes', maxlength: 60 }),
    region: h('input', { type: 'text', value: o.region || '', placeholder: c.region || '', maxlength: 200 }),
    note: h('textarea', { rows: 4, maxlength: 4000 }, o.note || ''),
    feat: sel([{ v: 'true', t: 'featured (true)' }, { v: 'false', t: 'not featured (false)' }], o.feat == null ? '' : String(o.feat), () => {}, 'auto (catalog: ' + (c.feat !== false) + ')'),
    retired: h('input', { type: 'checkbox', checked: o.retired === true }),
  };
  const useInt = h('input', { type: 'checkbox', checked: Array.isArray(o.interests) });
  const cur = new Set(Array.isArray(o.interests) ? o.interests : (c.interests || []));
  const boxes = meta.interests.map((i) => h('label', {}, h('input', { type: 'checkbox', value: i, checked: cur.has(i) }), ' ' + i));
  const save = async () => {
    const body = {
      name: f.name.value, subtype: f.subtype.value, region: f.region.value, note: f.note.value,
      feat: f.feat.value === '' ? null : f.feat.value === 'true', retired: f.retired.checked ? true : null,
      interests: useInt.checked ? boxes.filter((b) => b.firstChild.checked).map((b) => b.firstChild.value) : null,
    };
    await api('/api/places/' + encodeURIComponent(id), 'PUT', body);
    meta = await api('/api/meta');
    toast('Saved to overrides.json');
  };
  view.append(h('div', { class: 'bar' }, h('button', { onclick: () => go('places') }, '← Back'), h('strong', {}, c.name), h('span', { class: 'mut' }, c.id)),
    h('datalist', { id: 'subtypes' }, meta.subtypes.map((s) => h('option', { value: s }))),
    h('div', { class: 'editor' },
      h('div', {},
        h('div', { class: 'card' }, h('h3', {}, 'Catalog (read-only)'), h('div', { class: 'grid' },
          [['Id', c.id], ['Name', c.name], ['Countries', c.countryCodes.map((x, i) => `${x} ${d.countryNames[i]}`).join(', ')], ['Kind', c.kind], ['Subtype', c.subtype], ['Biome', c.biome],
            ['Position', `${c.latitude}, ${c.longitude}`], ['Region', c.region || ''], ['Regions', (c.regions || []).join(', ')], ['Interests', (c.interests || []).join(', ')], ['Popularity', c.pop || 0],
            ['Featured', String(c.feat !== false)]].flatMap(([k, v]) => [h('label', {}, k), h('div', {}, v)]))),
        h('div', { class: 'card' }, h('h3', {}, 'Your edits (empty = keep catalog value)'),
          d.alias ? h('p', { class: 'bad' }, 'This place is merged into ' + d.alias + ' (alias).') : null,
          d.aliasedFrom.length ? h('p', { class: 'mut' }, 'Absorbs aliases: ' + d.aliasedFrom.join(', ')) : null,
          h('div', { class: 'grid' }, h('label', {}, 'Display name'), f.name, h('label', {}, 'Subtype'), f.subtype, h('label', {}, 'Region'), f.region,
            h('label', {}, 'Featured'), f.feat,
            h('label', {}, 'Interests'), h('div', { class: 'chips' }, h('label', {}, useInt, ' override the tag set'), h('br'), boxes),
            h('label', {}, 'Remove from catalog'), h('label', {}, f.retired, ' retired'),
            h('label', {}, 'Note'), f.note),
          h('div', { class: 'bar' }, h('button', { class: 'primary', onclick: () => save().catch(fail) }, 'Save'),
            h('button', { class: 'danger', onclick: () => api('/api/places/' + encodeURIComponent(id), 'DELETE').then(() => { toast('Edits cleared'); go('edit', id); }).catch(fail) }, 'Clear my edits'))),
        await storiesCard(id)),
      h('div', {},
        d.hasArt ? h('img', { src: '/api/art/' + encodeURIComponent(id), alt: 'Art for ' + c.name }) : h('p', { class: 'mut' }, 'No art (Art/places/' + 'wd_' + id.slice(3) + '.png)'),
        Object.keys(d.opinions || {}).length ? h('div', { class: 'card' }, h('h3', {}, 'AI opinions (read-only)'),
          ...[['claude', 'Claude'], ['gpt', 'GPT-6.2']].filter(([k]) => d.opinions[k]).map(([k, label]) => { const o = d.opinions[k];
            return h('div', {}, h('strong', {}, label), `: featured ${o.f === 1 ? '\u2713' : o.f === 0 ? '\u2013' : '?'}, global ${o.rg ?? '-'}, category ${o.rgc ?? '-'}, country ${o.rc ?? '-'}, country+category ${o.rcc ?? '-'}, confidence ${o.conf ?? '-'}`,
              o.n ? h('div', { class: 'mut' }, 'Note (' + label + '): ' + o.n) : null); })) : null,
        h('div', { class: 'card' }, h('h3', {}, 'Details'),
          d.details ? [h('p', { class: 'mut' }, d.details.shortDescription), h('div', { class: 'summary' }, d.details.summary || '(no summary)'),
            h('p', { class: 'mut' }, 'Sources: ' + d.details.sources.map((s) => `${s.name} (${s.license})`).join('; '))] : h('p', { class: 'mut' }, 'No details record.')))));
}

const rstate = { sort: 'pop', dir: 'desc', page: 1, reason: '' };
async function reviewView() {
  meta = meta || await api('/api/meta');
  const box = h('div');
  view.append(h('p', { class: 'mut' }, 'Places the AI featured flag marks as needing review. Nothing is excluded or removed automatically; use the checkbox or the On / Off buttons to set a featured override (written to Scripts/overrides.json; the build applies it to ai_featured).'), box);
  const colsR = [['name', 'Name'], ['id', 'Id'], ['countries', 'Country'], ['kindSubtype', 'Kind / subtype'], ['pop', 'Wiki Pop'], ['aiRating', 'AI rating'], ['aiConf', 'AI conf.'], ['aiReview', 'Reason'],
    ['aiClaudeF', 'Claude f'], ['aiGptF', 'GPT f'], ['aiOldF', 'Old f'], ['feat', 'AI featured']];
  const load = async () => {
    const qs = new URLSearchParams({ aiReview: 'yes', withNotes: '1', sort: rstate.sort, dir: rstate.dir, page: rstate.page, pageSize: 50 });
    if (rstate.reason) qs.set('aiReason', rstate.reason);
    const d = await api('/api/places?' + qs);
    const colBy = new Map(meta.cols.map((c) => [c.key, c]));
    const set = (r, v) => api('/api/places/' + encodeURIComponent(r.id), 'PATCH', { feat: v }).then(() => load()).catch((e) => { fail(e); load(); });
    const th = ([k, label]) => h('th', { class: 'sort', onclick: () => { rstate.dir = rstate.sort === k && rstate.dir === 'desc' ? 'asc' : 'desc'; rstate.sort = k; rstate.page = 1; load().catch(fail); } }, label + (rstate.sort === k ? (rstate.dir === 'desc' ? ' ▾' : ' ▴') : ''));
    box.replaceChildren(
      h('div', { class: 'bar' }, sel(['conf1_and_sentinel', 'both_conf1'], rstate.reason, (v) => { rstate.reason = v; rstate.page = 1; load().catch(fail); }, 'Reason: any'), h('span', { class: 'mut' }, `${d.total} places need review. Page ${d.page} of ${d.pages}.`)),
      h('div', { class: 'tablewrap' }, h('table', {}, h('thead', {}, h('tr', {}, colsR.map(th), h('th', {}, 'Claude note'), h('th', {}, 'GPT note'), h('th', {}, 'Set featured'))),
        h('tbody', {}, d.rows.map((r) => h('tr', {},
          colsR.map(([k]) => { const c = colBy.get(k);
            if (k === 'name') return h('td', { class: 'namecol' }, h('a', { href: '#', onclick: (e) => { e.preventDefault(); go('edit', r.id); } }, r.name));
            if (k === 'feat') return h('td', { class: 'featcol' + (r.featOverride !== null ? ' edited' : '') }, h('input', { type: 'checkbox', checked: r.feat, onchange: (e) => set(r, e.target.checked) }), r.featOverride !== null ? h('button', { class: 'undo', title: 'Undo override', onclick: () => set(r, null) }, '↺') : null);
            return h('td', { class: (c.type === 'num' ? 'num' : '') + (c.type === 'tri' ? ' boolcol' : '') }, fmtVal(c, r.r[k])); }),
          h('td', { class: 'note' }, r.notes.claude), h('td', { class: 'note' }, r.notes.gpt),
          h('td', { class: 'nowrap' }, h('button', { onclick: () => set(r, true) }, 'On'), ' ', h('button', { onclick: () => set(r, false) }, 'Off'))))))),
      h('div', { class: 'bar' }, h('button', { disabled: d.page <= 1, onclick: () => { rstate.page = d.page - 1; load().catch(fail); } }, 'Prev'), h('button', { disabled: d.page >= d.pages, onclick: () => { rstate.page = d.page + 1; load().catch(fail); } }, 'Next')));
  };
  await load();
}

const dstate = { mode: 'compare', status: 'open', rule: '', live: false, idx: 0 };
const fmtKm = (km) => (km < 10 ? km.toFixed(1) : String(Math.round(km)));
async function dupsView() {
  const d = await api('/api/duplicates');
  if (!d.available) { view.append(h('div', { class: 'card' }, h('p', {}, 'The duplicates probe file was not found: ' + d.source), h('p', { class: 'mut' }, 'Regenerate it from the repo root with:'), h('pre', {}, d.regenerate))); return; }
  // Members of a group in panel order; choosing panel i keeps member i and merges the others into it (alias other -> kept).
  const members = (g) => [g.keep, ...g.drops];
  const decide = (g, action, idx) => {
    const m = members(g), i = idx || 0;
    return api('/api/duplicates/decide', 'POST', { keep: m[i].id, drops: m.filter((_, j) => j !== i).map((x) => x.id), action });
  };
  const ruleTag = (g) => h('span', { class: 'tag', title: g.ruleHelp }, 'Rule ' + g.ruleKey);
  const stTag = (g) => h('span', { class: 'tag ' + (g.status === 'open' ? '' : 'edit') }, g.status);

  const counts = { open: 0, merged: 0, ignored: 0 };
  for (const g of d.groups) { if (counts[g.status] !== undefined) counts[g.status]++; }
  const filtered = () => d.groups.filter((g) => (!dstate.status || g.status === dstate.status || (dstate.status === 'open' && g.status === 'partial')) && (!dstate.rule || g.ruleKey === dstate.rule) && (!dstate.live || g.bothLive));
  const rules = [...new Set(d.groups.map((g) => g.ruleKey))].sort();
  const body = h('div');
  const head = h('div', { class: 'bar' },
    h('button', { class: dstate.mode === 'compare' ? 'primary' : '', onclick: () => { dstate.mode = 'compare'; go('dups'); } }, 'Compare'),
    h('button', { class: dstate.mode === 'list' ? 'primary' : '', onclick: () => { dstate.mode = 'list'; go('dups'); } }, 'All groups'),
    sel(['open', 'merged', 'ignored'], dstate.status, (v) => { dstate.status = v; dstate.idx = 0; draw(); }, 'Status: any'),
    sel(rules.map((r) => ({ v: r, t: 'Rule ' + r + ' (' + (d.groups.find((g) => g.ruleKey === r).ruleHelp.split(': ')[1] || '') + ')' })), dstate.rule, (v) => { dstate.rule = v; dstate.idx = 0; draw(); }, 'Rule: any'),
    h('label', {}, h('input', { type: 'checkbox', checked: dstate.live, onchange: (e) => { dstate.live = e.target.checked; dstate.idx = 0; draw(); } }), ' only where both are live in catalog'),
    h('span', { class: 'mut' }, `${d.groups.length} groups from ${d.source}: ${counts.open} open, ${counts.merged} merged, ${counts.ignored} ignored`));
  view.append(head, body);

  function cardPair(g, onKeep) {
    const sm = g.drops[0].summary2;
    const m = members(g);
    return h('div', {},
      h('div', { class: 'dupsum' + (sm.flags.length ? ' differs' : '') }, sm.text, m.length > 2 ? ` (this group has ${m.length} places; the line compares the first two)` : ''),
      h('div', { class: 'dupcols' }, m.map((p, i) => placeCard(p, 'ABC'[i], m[i === 0 ? 1 : 0], g, i, onKeep))));
  }
  function placeCard(p, role, other, g, idx, onKeep) {
    const km = p.inCatalog && other.inCatalog ? haversineKmClient(p, other) : null;
    const rows = [];
    const row = (k, v) => { if (v !== undefined && v !== null && v !== '' && !(Array.isArray(v) && !v.length)) rows.push(h('div', { class: 'k' }, k), h('div', {}, v)); };
    row('Id', h('span', {}, p.id, ' ', h('a', { href: p.wikidataUrl, target: '_blank', rel: 'noopener noreferrer' }, 'Wikidata'), p.wikipediaUrl ? [' ', h('a', { href: p.wikipediaUrl, target: '_blank', rel: 'noopener noreferrer' }, 'Wikipedia')] : null));
    if (p.inCatalog) {
      row('Kind / subtype / biome', `${p.kind} / ${p.subtype} / ${p.biome}`);
      row('Country / region', `${p.countryCodes.join(', ')}${p.region ? ' / ' + p.region : ''}`);
      row('Coordinates', h('span', {}, `${p.latitude}, ${p.longitude} `, h('a', { href: p.mapUrl, target: '_blank', rel: 'noopener noreferrer' }, 'Open in Google Maps')));
      if (km !== null) row('Distance to the other place', fmtKm(km) + ' km');
      row('Interests', p.interests.join(', '));
      row('Popularity', `${p.pop} Wikipedia sitelinks (probe: sl ${p.sl ?? '-'})`);
      row('AI featured / old featured', `${p.aiFeat ? 'yes' : 'no'} / ${p.oldFeat ? 'yes' : 'no'}${p.aiRating !== undefined ? ', AI rating ' + p.aiRating.toFixed(1) : ''}${p.aiReview ? ', needs review' : ''}`);
      row('Named art', p.hasArt ? 'yes (Art/places PNG exists)' : 'no');
      row('Description', p.shortDescription);
      row('Summary', p.summary);
    } else {
      row('Probe line', p.probeMeta);
    }
    return h('div', { class: 'card placecard' + (g.mergedInto === p.id ? ' kept' : '') }, h('div', { class: 'mut' }, 'Place ' + role, g.suggestedKeeper === p.id ? h('span', { class: 'tag', title: 'The probe suggests this one as keeper because it ' + g.suggestedReason }, 'suggested keeper: ' + g.suggestedReason) : null, g.mergedInto === p.id ? h('span', { class: 'tag edit' }, 'kept') : null), h('h3', {}, h('a', { href: '#', onclick: (e) => { e.preventDefault(); go('edit', p.id); } }, p.name)),
      p.inCatalog ? h('span', { class: 'tag' }, 'live in catalog') : h('span', { class: 'tag bad', title: 'This id is not a live place in the current catalog (already merged or removed earlier). Merging then only records an alias in overrides.json; no live place changes.' }, 'not in catalog'),
      p.mergedInto ? h('span', { class: 'tag edit' }, 'alias of ' + p.mergedInto) : null,
      p.inCatalog ? null : h('p', { class: 'mut' }, 'Not a live catalog place: for a drop id this means the merge only records an alias, no place disappears from the list.'),
      h('div', { class: 'grid' }, rows),
      onKeep ? h('div', { class: 'bar keepbar' }, h('button', { class: 'primary blue wide', title: 'Merge the other place(s) into this one (alias other -> this)', onclick: () => onKeep(idx) }, `Keep this one (${idx + 1})`)) : null);
  }
  const haversineKmClient = (a, b) => { const R = 6371, r = Math.PI / 180, dLat = (b.latitude - a.latitude) * r, dLon = (b.longitude - a.longitude) * r; const x = Math.sin(dLat / 2) ** 2 + Math.cos(a.latitude * r) * Math.cos(b.latitude * r) * Math.sin(dLon / 2) ** 2; return 2 * 6371 * Math.asin(Math.sqrt(x)); };

  let keyHandler = null;
  function draw() {
    if (keyHandler) { document.removeEventListener('keydown', keyHandler); keyHandler = null; }
    const list = filtered();
    if (dstate.mode === 'list') {
      body.replaceChildren(h('div', { class: 'tablewrap' }, h('table', {}, h('thead', {}, h('tr', {}, ['Rule', 'Status', 'Keep', 'Drop', 'Summary', ''].map((x) => h('th', {}, x)))),
        h('tbody', {}, list.map((g, i) => h('tr', {}, h('td', {}, ruleTag(g)), h('td', {}, stTag(g)),
          h('td', {}, g.keep.name, h('div', { class: 'mut' }, g.keep.id)), h('td', {}, g.drops.map((x) => h('div', {}, x.name, ' ', h('span', { class: 'mut' }, x.id)))),
          h('td', {}, g.drops[0].summary2.text), h('td', {}, h('button', { onclick: () => { dstate.mode = 'compare'; dstate.status = ''; dstate.rule = ''; dstate.live = false; dstate.idx = d.groups.indexOf(g); go('dups'); } }, 'Compare'))))))));
      return;
    }
    if (!list.length) { body.replaceChildren(h('p', { class: 'mut' }, 'No groups match the filters.')); return; }
    dstate.idx = Math.max(0, Math.min(dstate.idx, list.length - 1));
    const g = list[dstate.idx];
    const after = async (fn) => { try { await fn(); toast('Saved'); const n = await api('/api/duplicates'); d.groups = n.groups; const l2 = filtered(); if (dstate.status === 'open') { dstate.idx = Math.min(dstate.idx, Math.max(0, l2.length - 1)); } else dstate.idx = Math.min(dstate.idx + 1, Math.max(0, l2.length - 1)); draw(); } catch (e) { fail(e); } };
    const next = () => { dstate.idx = Math.min(dstate.idx + 1, list.length - 1); draw(); };
    const prev = () => { dstate.idx = Math.max(dstate.idx - 1, 0); draw(); };
    const keepIdx = (i) => after(() => decide(g, 'merge', i));
    const actions = { both: () => after(() => decide(g, 'ignore', 0)), skip: next, undo: () => after(() => decide(g, 'reset', 0)) };
    body.replaceChildren(
      h('div', { class: 'bar' }, h('button', { onclick: prev, disabled: dstate.idx === 0, title: 'J or left arrow' }, '\u2190 Prev (J)'), h('strong', {}, `${dstate.idx + 1} of ${list.length}`), h('button', { onclick: next, disabled: dstate.idx >= list.length - 1, title: 'K or right arrow' }, 'Next (K) \u2192'),
        ruleTag(g), h('span', { class: 'mut' }, g.ruleHelp), stTag(g), g.review ? h('span', { class: 'tag bad' }, 'probe says: maybe different places') : null),
      cardPair(g, keepIdx),
      h('div', { class: 'bar' }, h('button', { class: 'primary blue wide', title: 'B: these are not duplicates', onclick: actions.both }, 'Keep both (B)'),
        h('button', { class: 'primary blue wide', title: 'S', onclick: actions.skip }, 'Skip (S)'), h('button', { class: 'primary blue wide', title: 'Remove the merge or ignore decision of this group', onclick: actions.undo }, 'Undo'),
        h('span', { class: 'mut' }, 'Keys: 1 / 2 keep that panel, B keep both, S skip, J / K or arrows prev / next')));
    keyHandler = (e) => {
      if (/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName) || e.metaKey || e.ctrlKey || e.altKey) return;
      if (!document.body.contains(body)) { document.removeEventListener('keydown', keyHandler); return; }
      const k = e.key.toLowerCase();
      if (k === 'arrowleft' || k === 'j') prev(); else if (k === 'arrowright' || k === 'k') next(); else if (k === '1' || k === '2' || k === '3') { if (Number(k) <= members(g).length) keepIdx(Number(k) - 1); } else if (k === 's') actions.skip(); else if (k === 'b') actions.both(); else return;
      e.preventDefault();
    };
    document.addEventListener('keydown', keyHandler);
  }
  draw();
}

async function artView() {
  const d = await api('/api/missing-art?limit=500');
  view.append(h('div', { class: 'bar' }, h('span', {}, `${d.total} featured or interest places without art (showing top ${d.rows.length}).`),
    h('button', { class: 'primary', onclick: () => api('/api/missing-art/export', 'POST', {}).then((r) => toast(`Wrote ${r.file} (${r.count})`)).catch(fail) }, 'Export list as brief')),
    h('table', {}, h('thead', {}, h('tr', {}, ['Name', 'Id', 'Country', 'Kind / subtype', 'Interests', 'Pop'].map((x) => h('th', {}, x)))),
      h('tbody', {}, d.rows.map((r) => h('tr', { class: 'click', onclick: () => go('edit', r.id) }, h('td', {}, r.name), h('td', { class: 'mut' }, r.id), h('td', {}, r.countryCodes.join(', ')),
        h('td', {}, `${r.kind} / ${r.subtype}`), h('td', {}, r.interests.join(', ')), h('td', {}, r.pop))))));
}

async function stampsView() {
  const d = await api('/api/stamps');
  if (!d.available) { view.append(h('p', { class: 'mut' }, 'Could not read ' + d.source)); return; }
  view.append(h('p', {}, `${d.rows.length} named-stamp ids from ${d.source}. `, d.missing ? h('strong', { class: 'bad' }, `${d.missing} missing from the catalog.`) : h('span', { class: 'ok' }, 'All present.')),
    h('table', {}, h('thead', {}, h('tr', {}, ['Id', 'Stamp', 'Catalog name', 'Status'].map((x) => h('th', {}, x)))),
      h('tbody', {}, d.rows.map((r) => h('tr', {}, h('td', {}, r.id), h('td', {}, r.stamp), h('td', {}, r.name),
        h('td', {}, r.inCatalog ? h('span', { class: 'ok' }, 'ok') : h('strong', { class: 'bad' }, 'MISSING'),
          r.retired ? h('span', { class: 'bad' }, ' (retired by overrides!)') : null, r.aliasedTo ? h('span', { class: 'bad' }, ' (aliased to ' + r.aliasedTo + '!)') : null))))));
}

async function diffView() {
  const d = await api('/api/diff');
  view.append(h('div', { class: 'bar' }, h('span', {}, `${d.rows.length} changes versus the current catalog.`),
    h('button', { class: 'primary', onclick: () => { const a = h('a', { href: URL.createObjectURL(new Blob([JSON.stringify(d, null, 2)], { type: 'application/json' })), download: 'overrides-diff.json' }); document.body.append(a); a.click(); a.remove(); } }, 'Download diff')),
    h('table', {}, h('thead', {}, h('tr', {}, ['Id', 'Name', 'Field', 'Before', 'After'].map((x) => h('th', {}, x)))),
      h('tbody', {}, d.rows.map((r) => h('tr', {}, h('td', { class: 'mut' }, r.id), h('td', {}, r.name), h('td', {}, r.field), h('td', {}, r.before), h('td', {}, r.after))))));
}
go('places');
