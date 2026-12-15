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
const state = { q: '', country: '', kind: '', subtype: '', interest: '', feat: '', art: '', details: '', edited: '', sort: 'pop', dir: 'desc', page: 1 };

document.querySelectorAll('#tabs button').forEach((b) => b.addEventListener('click', () => go(b.dataset.tab)));
function go(tab, arg) {
  document.querySelectorAll('#tabs button').forEach((b) => b.classList.toggle('active', b.dataset.tab === tab));
  view.replaceChildren();
  ({ places: placesView, edit: editView, flags: flagsView, dups: dupsView, art: artView, stamps: stampsView, diff: diffView })[tab](arg).catch(fail);
}
const sel = (opts, value, onchange, any) => {
  const s = h('select', { onchange: (e) => onchange(e.target.value) }, h('option', { value: '' }, any),
    opts.map((o) => h('option', { value: o.v ?? o, selected: (o.v ?? o) === value }, o.t ?? o)));
  return s;
};
const yn = (label, key, reload) => sel([{ v: 'yes', t: 'yes' }, { v: 'no', t: 'no' }], state[key], (v) => { state[key] = v; state.page = 1; reload(); }, label + ': any');

async function placesView() {
  meta = meta || await api('/api/meta');
  const bar = h('div', { class: 'bar' });
  const out = h('div');
  view.append(bar, out);
  const load = async () => {
    const qs = new URLSearchParams(Object.entries(state).filter(([, v]) => v !== '' && v != null));
    const d = await api('/api/places?' + qs);
    const th = (label, key) => h('th', { class: key ? 'sort' : '', onclick: key ? () => { state.dir = state.sort === key && state.dir === 'desc' ? 'asc' : 'desc'; state.sort = key; load(); } : null },
      label + (state.sort === key ? (state.dir === 'desc' ? ' ▾' : ' ▴') : ''));
    out.replaceChildren(
      h('p', { class: 'mut' }, `${d.total} places. Page ${d.page} of ${d.pages}. Catalog generated ${meta.generatedAt}. ${meta.editedCount} edited, ${meta.aliasCount} aliases.`),
      h('table', {}, h('thead', {}, h('tr', {}, th('Name', 'name'), th('Id'), th('Country'), th('Kind / subtype'), th('Interests'), th('Pop', 'pop'), th('Flags'))),
        h('tbody', {}, d.rows.map((r) => h('tr', { class: 'click', onclick: () => go('edit', r.id) },
          h('td', {}, r.name, r.name !== r.catalogName ? h('div', { class: 'mut' }, 'was: ' + r.catalogName) : null),
          h('td', { class: 'mut' }, r.id), h('td', {}, r.countryCodes.join(', ')), h('td', {}, `${r.kind} / ${r.subtype}`),
          h('td', {}, r.interests.map((i) => h('span', { class: 'tag' }, i))), h('td', {}, r.pop),
          h('td', {}, r.feat ? h('span', { class: 'tag' }, 'featured') : null, r.hasArt ? h('span', { class: 'tag' }, 'art') : null,
            r.hasDetails ? h('span', { class: 'tag' }, 'details') : null, r.edited ? h('span', { class: 'tag edit' }, 'edited') : null,
            r.retired ? h('span', { class: 'tag bad' }, 'retired') : null, r.aliased ? h('span', { class: 'tag bad' }, 'alias') : null))))),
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
    yn('Featured', 'feat', reload), yn('Has art', 'art', reload), yn('Has details', 'details', reload), yn('Edited', 'edited', reload),
    h('button', { onclick: () => { Object.assign(state, { q: '', country: '', kind: '', subtype: '', interest: '', feat: '', art: '', details: '', edited: '', page: 1 }); go('places'); } }, 'Reset'));
  await load();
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
            h('button', { class: 'danger', onclick: () => api('/api/places/' + encodeURIComponent(id), 'DELETE').then(() => { toast('Edits cleared'); go('edit', id); }).catch(fail) }, 'Clear my edits')))),
      h('div', {},
        d.hasArt ? h('img', { src: '/api/art/' + encodeURIComponent(id), alt: 'Art for ' + c.name }) : h('p', { class: 'mut' }, 'No art (Art/places/' + 'wd_' + id.slice(3) + '.png)'),
        h('div', { class: 'card' }, h('h3', {}, 'Details'),
          d.details ? [h('p', { class: 'mut' }, d.details.shortDescription), h('div', { class: 'summary' }, d.details.summary || '(no summary)'),
            h('p', { class: 'mut' }, 'Sources: ' + d.details.sources.map((s) => `${s.name} (${s.license})`).join('; '))] : h('p', { class: 'mut' }, 'No details record.')))));
}

const fstate = { reason: '', country: '', subtype: '', showResolved: false };
async function flagsView() {
  meta = meta || await api('/api/meta');
  const d = await api('/api/flags');
  const top = h('div', { class: 'bar' });
  const doImport = (p) => p.then((r) => { toast(`Imported ${r.count} flags`); go('flags'); }).catch(fail);
  const fileIn = h('input', { type: 'file', accept: '.json,application/json', onchange: (e) => { const f = e.target.files[0]; if (!f) return; f.text().then((t) => { let j; try { j = JSON.parse(t); } catch { return fail(new Error('not valid JSON')); } doImport(api('/api/flags/import', 'POST', { data: j })); }); } });
  const paste = h('textarea', { rows: 3, placeholder: 'or paste review-flags.json here' });
  top.append(fileIn,
    ...['review-flags.json', 'sample-review-flags.json'].map((n) => h('button', { disabled: !d.files.includes(n), onclick: () => doImport(api('/api/flags/load-file', 'POST', { name: n })) }, 'Load imports/' + n)),
    h('button', { onclick: () => { let j; try { j = JSON.parse(paste.value); } catch { return fail(new Error('pasted text is not valid JSON')); } doImport(api('/api/flags/import', 'POST', { data: j })); } }, 'Import pasted text'));
  view.append(top, paste);
  if (!d.loaded) { view.append(h('p', { class: 'mut' }, 'No flags loaded. Run Scripts/pull_review_flags.sh, upload a file, or load the sample.')); return; }
  const rowsBox = h('div');
  const countries = [...new Set(d.rows.flatMap((r) => (r.current || r.snapshot).countryCodes || []))].sort();
  const subtypes = [...new Set(d.rows.map((r) => (r.current || r.snapshot).subtype).filter(Boolean))].sort();
  const bar = h('div', { class: 'bar' },
    sel(d.reasons, fstate.reason, (v) => { fstate.reason = v; draw(); }, 'Reason: any'),
    sel(countries, fstate.country, (v) => { fstate.country = v; draw(); }, 'Country: any'),
    sel(subtypes, fstate.subtype, (v) => { fstate.subtype = v; draw(); }, 'Subtype: any'),
    h('label', {}, h('input', { type: 'checkbox', checked: fstate.showResolved, onchange: (e) => { fstate.showResolved = e.target.checked; draw(); } }), ' show resolved'),
    h('button', { class: 'primary', onclick: () => api('/api/flags/art-export', 'POST', {}).then((r) => toast(`Wrote ${r.file} (${r.count})`)).catch(fail) }, 'Art brief from flags'));
  const patch = (r, body, msg) => api('/api/places/' + encodeURIComponent(r.id), 'PATCH', body).then(() => { toast(msg); return refresh(); }).catch(fail);
  const refresh = async () => { const n = await api('/api/flags'); d.rows = n.rows; draw(); };
  const cmp = (label, snapV, curV, ch) => h('div', {}, h('span', { class: 'mut' }, label + ': '), snapV, ch ? h('span', { class: 'bad' }, ' → now ' + curV) : null);
  function card(r) {
    const s = r.snapshot, cur = r.current;
    const iName = h('input', { type: 'text', value: r.effective ? r.effective.name : r.name }), iSub = h('input', { type: 'text', list: 'subtypes', value: r.effective ? r.effective.subtype : '' }), iReg = h('input', { type: 'text', value: r.effective ? r.effective.region : '' });
    const act = (label, input, field) => h('div', { class: 'bar' }, input, h('button', { onclick: () => patch(r, { [field]: input.value.trim() || null }, `${label} saved`) }, 'Set ' + label));
    return h('div', { class: 'card flag' },
      h('div', { class: 'bar' }, h('strong', {}, r.name), h('a', { href: '#', onclick: (e) => { e.preventDefault(); go('edit', r.id); } }, r.id), r.reasons.map((x) => h('span', { class: 'tag bad' }, x)),
        r.resolved ? h('span', { class: 'tag edit' }, 'resolved') : null, r.override ? h('span', { class: 'tag edit' }, 'edited') : null, !r.inCatalog ? h('span', { class: 'tag bad' }, 'not in catalog') : null,
        r.aliasedTo ? h('span', { class: 'tag bad' }, 'alias of ' + r.aliasedTo) : null, h('span', { class: 'mut' }, r.flaggedAt)),
      r.note ? h('p', {}, '“', r.note, '”') : null,
      h('div', { class: 'flagcols' },
        r.hasArt ? h('img', { class: 'thumb', loading: 'lazy', src: '/api/art/' + encodeURIComponent(r.id), alt: 'Art for ' + r.name }) : h('div', { class: 'thumb mut' }, 'no art (' + r.artKey + ')'),
        h('div', {}, h('div', { class: 'mut' }, 'Snapshot at flag time → current catalog'),
          cmp('kind', s.kind, cur && cur.kind, r.changed.includes('kind')), cmp('subtype', s.subtype, cur && cur.subtype, r.changed.includes('subtype')),
          cmp('region', s.region, cur && cur.region, r.changed.includes('region')), cmp('countries', (s.countryCodes || []).join(', '), cur && cur.countryCodes.join(', '), r.changed.includes('countryCodes')),
          cmp('interests', (s.interests || []).join(', '), cur && cur.interests.join(', '), r.changed.includes('interests')),
          h('div', {}, h('span', { class: 'mut' }, 'group: '), s.group || '', h('span', { class: 'mut' }, '  own art then: '), String(s.hasOwnArt), h('span', { class: 'mut' }, '  now: '), String(r.hasArt))),
        h('div', {}, act('name', iName, 'name'), act('subtype', iSub, 'subtype'), act('region', iReg, 'region'),
          h('div', { class: 'bar' }, h('button', { class: 'danger', disabled: !r.inCatalog, onclick: () => patch(r, { retired: true }, 'Retired (remove)') }, 'Remove from catalog'),
            h('button', { onclick: () => go('dups', r.id) }, 'Mark as duplicate'),
            h('button', { onclick: () => api('/api/flags/resolve', 'POST', { id: r.id, flaggedAt: r.flaggedAt, resolved: !r.resolved }).then(refresh).catch(fail) }, r.resolved ? 'Unresolve' : 'Mark resolved')))));
  }
  function draw() {
    const list = d.rows.filter((r) => (fstate.showResolved || !r.resolved) && (!fstate.reason || r.reasons.includes(fstate.reason))
      && (!fstate.country || ((r.current || r.snapshot).countryCodes || []).includes(fstate.country)) && (!fstate.subtype || (r.current || r.snapshot).subtype === fstate.subtype));
    rowsBox.replaceChildren(h('p', { class: 'mut' }, `${list.length} of ${d.rows.length} flags. Source: ${d.source}, exported ${d.exportedAt}, imported ${d.importedAt}.`), ...list.map(card));
  }
  view.append(h('datalist', { id: 'subtypes' }, meta.subtypes.map((x) => h('option', { value: x }))), bar, rowsBox);
  draw();
}

async function dupsView(focusId) {
  const d = await api('/api/duplicates');
  if (focusId) d.groups = d.groups.filter((g) => [g.keep, ...g.drops].some((x) => x.id === focusId));
  if (!d.available) { view.append(h('p', { class: 'mut' }, 'Probe file not found: ' + d.source)); return; }
  const act = (g, action) => async () => {
    await api('/api/duplicates/decide', 'POST', { keep: g.keep.id, drops: g.drops.map((x) => x.id), action });
    toast('Saved'); go('dups');
  };
  const fl = h('select', { onchange: (e) => { st = e.target.value; draw(); } }, ['all', 'open', 'merged', 'ignored', 'review'].map((x) => h('option', { value: x }, x)));
  let st = 'all';
  const box = h('div');
  const draw = () => box.replaceChildren(...d.groups.filter((g) => st === 'all' || g.status === st || (st === 'review' && g.review)).map((g) => h('div', { class: 'card' },
    h('div', { class: 'bar' }, h('span', { class: 'tag' }, g.rule.slice(0, 7)), g.review ? h('span', { class: 'tag bad' }, 'review: maybe different places') : null,
      h('span', { class: 'tag ' + (g.status === 'open' ? '' : 'edit') }, g.status)),
    h('div', {}, 'KEEP ', h('a', { href: '#', onclick: (e) => { e.preventDefault(); go('edit', g.keep.id); } }, g.keep.name), ' ', h('span', { class: 'mut' }, g.keep.id + ' [' + g.keep.meta + ']'), g.keep.inCatalog ? '' : h('span', { class: 'bad' }, ' not in catalog')),
    g.drops.map((x) => h('div', {}, '  drop ', h('a', { href: '#', onclick: (e) => { e.preventDefault(); go('edit', x.id); } }, x.name), ' ', h('span', { class: 'mut' }, x.id + ' [' + x.meta + ']'),
      x.mergedInto ? h('span', { class: 'ok' }, ' → alias of ' + x.mergedInto) : null, x.inCatalog ? '' : h('span', { class: 'bad' }, ' not in catalog'))),
    h('div', { class: 'bar' }, h('button', { class: 'primary', onclick: () => act(g, 'merge')().catch(fail) }, 'Merge into kept id (alias)'),
      h('button', { onclick: () => act(g, 'ignore')().catch(fail) }, 'Keep both / ignore group'), h('button', { onclick: () => act(g, 'reset')().catch(fail) }, 'Undo')))));
  if (focusId) {
    const inp = h('input', { type: 'text', placeholder: 'wd:Q... (kept id)' });
    view.append(h('div', { class: 'card' }, h('div', {}, `Flagged place ${focusId}: ${d.groups.length ? d.groups.length + ' probe group(s) contain it.' : 'no probe group contains it.'} You can also merge it into a kept id by hand:`),
      h('div', { class: 'bar' }, inp, h('button', { class: 'primary', onclick: () => api('/api/duplicates/decide', 'POST', { keep: inp.value.trim(), drops: [focusId], action: 'merge' }).then(() => { toast('Alias saved'); go('dups', focusId); }).catch(fail) }, 'Merge into kept id (alias)'),
        h('button', { onclick: () => go('flags') }, 'Back to Flagged'), h('button', { onclick: () => go('dups') }, 'Show all groups'))));
  }
  view.append(h('div', { class: 'bar' }, 'Show: ', fl, h('span', { class: 'mut' }, `${d.groups.length} groups from ${d.source}`)), box);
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
