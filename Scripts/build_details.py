#!/usr/bin/env python3
"""Build Roampass/Resources/details.sqlite (via details_store.py; the single source of truth for place details, no details.json).

Sources (all redistributable, see Scripts/README-details.md):
  * Wikidata (CC0 1.0)                       wbgetentities API
  * English Wikipedia intros (CC BY-SA 4.0)   MediaWiki extracts API
  * NPS Data API (US public domain), optional, needs NPS_API_KEY

Python 3 stdlib only. Resumable: every HTTP response is cached under
Scripts/.cache-details/ (gzip), so a rerun only fetches what is missing.

Usage:  python3 Scripts/build_details.py [--selftest] [--no-network]
        --no-network: only use the caches in Scripts/.cache-details/; places the caches cannot rebuild keep their existing record.
"""
import gzip
import hashlib
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter

import details_blocklist
import catalog_io
import details_store

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "Roampass/Resources/catalog.json")
CACHE = os.path.join(ROOT, "Scripts/.cache-details")
UA = "Roampass-details-builder/1.0 (offline iOS data build)"
TIMEOUT = 60
RETRIES = 3
MIN_INTERVAL = 1.0
NO_NETWORK = "--no-network" in sys.argv
SUMMARY_MAX = None   # no cap: the cached extract (exintro, up to 4 sentences, longest about 1,360 characters) is used as is;
                     # make_summary only drops a trailing fragment that does not end a sentence (CC BY-SA: never edit beyond that)
SUMMARY_MIN = 60

WIKIDATA_API = "https://www.wikidata.org/w/api.php"
WIKIPEDIA_API = "https://en.wikipedia.org/w/api.php"
NPS_URL = "https://developer.nps.gov/api/v1/parks?limit=500"

_last_request = 0.0
failures = []


# --------------------------------------------------------------------------- HTTP

def _cache_path(key):
    return os.path.join(CACHE, hashlib.sha1(key.encode()).hexdigest() + ".json.gz")


def fetch_json(url, headers=None, cache=True, cache_key=None):
    """GET json with cache, pacing (1 req/s), retries. Returns None on failure."""
    global _last_request
    key = cache_key or url
    path = _cache_path(key)
    if cache and os.path.exists(path):
        try:
            with gzip.open(path, "rt", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            os.remove(path)
    if NO_NETWORK:
        return None
    h = {"User-Agent": UA, "Accept": "application/json", "Accept-Encoding": "gzip"}
    h.update(headers or {})
    for attempt in range(1, RETRIES + 1):
        wait = MIN_INTERVAL - (time.time() - _last_request)
        if wait > 0:
            time.sleep(wait)
        _last_request = time.time()
        try:
            req = urllib.request.Request(url, headers=h)
            with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
                raw = r.read()
                if r.headers.get("Content-Encoding") == "gzip":
                    raw = gzip.decompress(raw)
            data = json.loads(raw.decode("utf-8"))
            if isinstance(data, dict) and "error" in data and "query" not in data and "entities" not in data:
                raise ValueError("API error: %s" % str(data["error"])[:200])
            if cache:
                os.makedirs(CACHE, exist_ok=True)
                tmp = path + ".tmp"
                with gzip.open(tmp, "wt", encoding="utf-8") as f:
                    json.dump(data, f, separators=(",", ":"))
                os.replace(tmp, path)
            return data
        except urllib.error.HTTPError as e:
            retry_after = e.headers.get("Retry-After") if e.headers else None
            msg = "HTTP %s" % e.code
            if e.code not in (429, 500, 502, 503, 504):
                break
            delay = int(retry_after) if retry_after and retry_after.isdigit() else 30 * attempt
        except Exception as e:  # network, timeout, bad json
            msg = repr(e)[:150]
            delay = 5 * attempt
        print("  retry %d/%d (%s)" % (attempt, RETRIES, msg), flush=True)
        if attempt < RETRIES:
            time.sleep(delay)
    failures.append(url[:120])
    return None


# --------------------------------------------------------------------------- validation (mirrors Core DetailsCatalog)

_BAD_URL_CHARS = set('<>"{}|\\^`')


def clean_url(s):
    """Return a normalized http(s) URL with a host, or None."""
    if not isinstance(s, str):
        return None
    s = s.strip()
    if not s or any(c.isspace() for c in s) or any(c in _BAD_URL_CHARS for c in s):
        return None
    try:
        p = urllib.parse.urlsplit(s)
    except ValueError:
        return None
    if p.scheme.lower() not in ("http", "https") or not p.hostname:
        return None
    try:
        host = p.hostname.encode("idna").decode("ascii")
    except UnicodeError:
        return None
    netloc = host
    if p.port:
        netloc += ":%d" % p.port
    if p.username:
        return None
    q = lambda part, safe: urllib.parse.quote(part, safe=safe)
    path = q(p.path, "/%:@!$&'()*+,;=-._~")
    query = q(p.query, "/%:@!$&'()*+,;=-._~?")
    frag = q(p.fragment, "/%:@!$&'()*+,;=-._~?")
    out = urllib.parse.urlunsplit((p.scheme.lower(), netloc, path, query, frag))
    return out if len(out) <= 500 else None


def clean_email(s):
    if not isinstance(s, str):
        return None
    s = s.strip()
    if s.lower().startswith("mailto:"):
        s = s[7:]
    s = s.split("?")[0].strip()
    if not s or any(c.isspace() for c in s):
        return None
    parts = s.split("@")
    if len(parts) != 2 or not parts[0] or "." not in parts[1] or parts[1].startswith(".") or parts[1].endswith("."):
        return None
    return s


def clean_phone(s):
    if not isinstance(s, str):
        return None
    s = s.strip()
    if s.lower().startswith("tel:"):
        s = s[4:].strip()
    s = re.sub(r"\s+", " ", s)
    if sum(c.isdigit() for c in s) < 6 or len(s) > 40:
        return None
    return s


def year_ok(y):
    return isinstance(y, int) and 1000 <= y <= 2100


# --------------------------------------------------------------------------- Wikidata extraction

AREA_FACTORS = {  # unit QID -> km2
    "Q712226": 1.0,
    "Q25343": 1e-6,
    "Q35852": 0.01,
    "Q232291": 2.589988110336,
    "Q81292": 0.00404685642,
}
LENGTH_FACTORS = {"Q11573": 1.0, "Q3710": 0.3048}  # -> metres


def _statements(claims, pid):
    out = [s for s in claims.get(pid, []) if s.get("rank") != "deprecated"]
    # preferred first, stable otherwise
    return sorted(out, key=lambda s: 0 if s.get("rank") == "preferred" else 1)


def _value(st):
    snak = st.get("mainsnak", {})
    if snak.get("snaktype") != "value":
        return None
    return snak.get("datavalue", {}).get("value")


def _time_year(v):
    if not isinstance(v, dict):
        return None
    t = v.get("time")
    if not isinstance(t, str) or not t.startswith("+"):
        return None
    if v.get("precision", 9) < 9:
        return None
    m = re.match(r"\+(\d{1,})-", t)
    return int(m.group(1)) if m else None


def _unit_qid(v):
    u = v.get("unit", "") if isinstance(v, dict) else ""
    return u.rsplit("/", 1)[-1]


def _amount(v):
    try:
        return float(v["amount"])
    except (KeyError, TypeError, ValueError):
        return None


def extract_wikidata(entity):
    """Fields derived from one Wikidata entity (dict from wbgetentities). Returns (fields, managerQID)."""
    f = {}
    claims = entity.get("claims", {}) or {}

    desc = (entity.get("descriptions", {}) or {}).get("en", {}).get("value")
    if isinstance(desc, str) and desc.strip():
        f["shortDescription"] = re.sub(r"\s+", " ", desc.strip())

    years = [y for st in _statements(claims, "P571") for y in [_time_year(_value(st))] if year_ok(y)]
    if years:
        f["inceptionYear"] = min(years)

    for st in _statements(claims, "P856"):
        u = clean_url(_value(st))
        if u:
            f["website"] = u
            break

    for st in _statements(claims, "P2046"):
        v = _value(st)
        fac = AREA_FACTORS.get(_unit_qid(v))
        a = _amount(v)
        if fac is not None and a is not None and a > 0:
            f["areaSquareKm"] = float("%.4g" % (a * fac)) if a * fac < 10 else round(a * fac, 1)
            break

    # Elevation: the first preferred-rank value, else the median of the normal-rank values (several are common).
    elev_pref, elev_all = [], []
    for st in _statements(claims, "P2044"):
        v = _value(st)
        fac = LENGTH_FACTORS.get(_unit_qid(v))
        a = _amount(v)
        if fac is not None and a is not None:
            m = round(a * fac, 1)
            if -500 <= m <= 9000:
                (elev_pref if st.get("rank") == "preferred" else elev_all).append(m)
    if elev_pref:
        f["elevationMeters"] = elev_pref[0]
    elif elev_all:
        srt = sorted(elev_all)
        mid = len(srt) // 2
        f["elevationMeters"] = srt[mid] if len(srt) % 2 else round((srt[mid - 1] + srt[mid]) / 2, 1)

    best = None  # (time, amount)
    for st in _statements(claims, "P1174"):
        v = _value(st)
        a = _amount(v)
        if a is None or a < 0 or a != int(a):
            continue
        ts = ""
        for q in st.get("qualifiers", {}).get("P585", []):
            qv = q.get("datavalue", {}).get("value", {})
            if isinstance(qv, dict) and isinstance(qv.get("time"), str):
                ts = qv["time"]
        if best is None or ts > best[0]:
            best = (ts, int(a))
    if best:
        f["annualVisitors"] = best[1]

    for st in claims.get("P1435", []):
        if st.get("rank") == "deprecated":
            continue
        v = _value(st)
        if isinstance(v, dict) and v.get("id") == "Q9259":
            for q in st.get("qualifiers", {}).get("P580", []):
                y = _time_year(q.get("datavalue", {}).get("value"))
                if year_ok(y):
                    f["unescoYear"] = y
                    break
            if "unescoYear" in f:
                break

    manager = None
    for pid in ("P137", "P859"):
        for st in _statements(claims, pid):
            v = _value(st)
            if isinstance(v, dict) and re.fullmatch(r"Q\d+", v.get("id", "")):
                manager = v["id"]
                break
        if manager:
            break

    for st in _statements(claims, "P1329"):
        v = _value(st)
        p = clean_phone(v) if isinstance(v, str) else None
        if p:
            f["phone"] = p
            break
        break  # keep the first value only

    for st in _statements(claims, "P968"):
        v = _value(st)
        e = clean_email(v) if isinstance(v, str) else None
        if e:
            f["email"] = e
            break

    return f, manager


def wikipedia_title(entity):
    t = (entity.get("sitelinks", {}) or {}).get("enwiki", {}).get("title")
    return t if isinstance(t, str) and t.strip() else None


def wiki_url(title):
    return "https://en.wikipedia.org/wiki/" + urllib.parse.quote(title.replace(" ", "_"), safe="_()',:!*~-.")


# --------------------------------------------------------------------------- Wikipedia text cleaning

_ABBR = {"st", "mt", "dr", "jr", "sr", "mr", "mrs", "ms", "no", "vs", "ft", "co", "inc", "ltd", "u.s", "u.k",
         "e.g", "i.e", "approx", "ca", "vol", "gen", "col", "lt", "capt", "sgt", "rev", "prof", "fr", "hon",
         "gov", "pres", "sen", "rep", "mt", "ste", "sta", "dept", "est", "fig", "al", "b", "d", "r", "c"}
_MARK = re.compile(r"\[\s*(?:\d+|[a-z]|nb \d+|note \d+|citation needed|clarification needed|when\?|who\?)\s*\]", re.I)
_IPA_PAREN = re.compile(r"\(([^()]*?/[^/()\s][^/()]*?/[^()]*?)\)")
_IPA_CHARS = re.compile(r"[ˈˌəɪʊɒæɑɔʃʒθðŋːɛɜɐɡʌɨɯɹʔˑ]")
_SENT_END = re.compile(r"[.!?][\"'”’)\]»]*(?=\s)")


def _strip_pronunciation(m):
    inner = m.group(1)
    return "" if _IPA_CHARS.search(inner) else m.group(0)


def clean_text(t):
    t = _MARK.sub("", t)
    t = _IPA_PAREN.sub(_strip_pronunciation, t)
    t = re.sub(r"\(\s*(?:listen|help·info|\(\s*\))\s*\)", "", t, flags=re.I)
    for _ in range(3):  # parentheses left empty or holding only punctuation
        t = re.sub(r"\(\s*[;,:\s]*\)", "", t)
        t = re.sub(r"\(\s*[;,]\s*", "(", t)
    t = re.sub(r"\s+", " ", t)
    t = re.sub(r"\s+([,.;:!?])", r"\1", t)
    t = re.sub(r"\(\s+", "(", t)
    return t.strip()


def split_sentences(t):
    out, start = [], 0
    for m in _SENT_END.finditer(t):
        end = m.end()
        nxt = t[end:].lstrip()[:1]
        if nxt and nxt.islower():
            continue
        words = t[start:m.start() + 1].split()
        last = words[-1].strip("\"'“‘(").rstrip(".!?\"'”’)]»").lower() if words else ""
        if t[m.start()] == "." and (last in _ABBR or (len(last) == 1 and last.isalpha() and last.upper() == last
                                                       or re.fullmatch(r"(?:[a-z]\.)+[a-z]", last))):
            # keep abbreviations/initials inside the sentence unless the next word starts a clear new sentence
            continue
        out.append(t[start:end].strip())
        start = end
    rest = t[start:].strip()
    if rest:
        out.append(rest)
    return out


def _ends_sentence(s):
    s = s.rstrip()
    while s and s[-1] in "\"')]”’»":
        s = s[:-1]
    return bool(s) and s[-1] in ".!?"


def make_summary(extract, limit=None):
    limit = limit or SUMMARY_MAX or float("inf")
    if not isinstance(extract, str):
        return None
    t = clean_text(extract)
    if len(t) < SUMMARY_MIN:
        return None
    head = t[:200].lower()
    if "may refer to" in head or "may also refer to" in head or "can refer to" in head:
        return None
    sents = split_sentences(t)
    while sents and not _ends_sentence(sents[-1]):
        sents.pop()
    chosen, total = [], 0
    for s in sents:
        add = len(s) + (1 if chosen else 0)
        if total + add > limit:
            break
        chosen.append(s)
        total += add
    if not chosen:
        return None
    out = " ".join(chosen)
    return out if len(out) >= SUMMARY_MIN else None


# --------------------------------------------------------------------------- NPS

_DESIG = re.compile(r"\b(national (?:park|monument|memorial|historic site|historical park|historic park|"
                    r"recreation area|seashore|lakeshore|preserve|reserve|battlefield park|battlefield|"
                    r"military park|river|scenic trail|parkway|wild and scenic river)|"
                    r"national and state parks|park|nps|and preserve)\b")


def norm_name(s, strip_designation=False):
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c)).lower().replace("&", " and ")
    s = s.replace("’", "'")
    if strip_designation:
        s = _DESIG.sub(" ", s)
    s = re.sub(r"[^a-z0-9]+", " ", s)
    s = re.sub(r"\bthe\b", " ", s)
    s = re.sub(r"\bsaint\b", "st", s)
    return re.sub(r"\s+", " ", s).strip()


def _fmt_phone_us(num, ext=""):
    d = re.sub(r"\D", "", num or "")
    if len(d) == 10:
        d = "%s-%s-%s" % (d[:3], d[3:6], d[6:])
    elif len(d) == 11 and d[0] == "1":
        d = "%s-%s-%s" % (d[1:4], d[4:7], d[7:])
    elif len(d) < 6:
        return None
    if ext and re.sub(r"\D", "", ext):
        d += " ext. " + re.sub(r"\D", "", ext)
    return d


_DAYS = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
_DAY3 = {d: d[:3].capitalize() for d in _DAYS}


def summarize_week(std):
    """standardHours dict -> 'Mon-Fri: 9am-5pm; Sat-Sun: Closed'."""
    runs = []
    for d in _DAYS:
        v = (std or {}).get(d)
        if not isinstance(v, str) or not v.strip():
            continue
        v = v.strip()
        if runs and runs[-1][1] == v and runs[-1][3] == _DAYS.index(d) - 1:
            runs[-1][2] = d
            runs[-1][3] = _DAYS.index(d)
        else:
            runs.append([d, v, d, _DAYS.index(d)])
    parts = []
    for first, v, last, _ in runs:
        label = _DAY3[first] if first == last else "%s–%s" % (_DAY3[first], _DAY3[last])
        parts.append("%s: %s" % (label, v))
    return "; ".join(parts)


def nps_extract(park):
    """One NPS park dict -> partial PlaceDetails fields."""
    f = {}
    c = park.get("contacts", {}) or {}
    for p in c.get("phoneNumbers", []) or []:
        if str(p.get("type", "")).lower() == "voice":
            ph = _fmt_phone_us(p.get("phoneNumber", ""), p.get("extension", ""))
            if ph:
                f["phone"] = ph
                break
    for e in c.get("emailAddresses", []) or []:
        em = clean_email(e.get("emailAddress", ""))
        if em:
            f["email"] = em
            break
    for a in park.get("addresses", []) or []:
        if str(a.get("type", "")).lower() == "physical":
            lines = [str(a.get(k, "")).strip() for k in ("line1", "line2", "line3")]
            lines = [x for x in lines if x]
            city = str(a.get("city", "")).strip()
            tail = " ".join(x for x in [str(a.get("stateCode", "")).strip(), str(a.get("postalCode", "")).strip()] if x)
            parts = lines + [x for x in [city, tail] if x]
            if parts:
                f["address"] = ", ".join(parts)
                break
    hours = []
    for oh in (park.get("operatingHours", []) or [])[:3]:
        title = str(oh.get("name", "")).strip() or "Hours"
        bits = []
        desc = re.sub(r"\s+", " ", str(oh.get("description", "")).strip())
        if desc:
            bits.append(desc)
        week = summarize_week(oh.get("standardHours"))
        if week:
            bits.append(week)
        if bits:
            hours.append({"title": title, "text": " ".join(bits)})
        for ex in (oh.get("exceptions", []) or [])[:4]:
            name = str(ex.get("name", "")).strip()
            if not name:
                continue
            span = " – ".join(x for x in [str(ex.get("startDate", "")).strip(),
                                               str(ex.get("endDate", "")).strip()] if x)
            hrs = summarize_week(ex.get("exceptionHours"))
            text = "; ".join(x for x in [span, hrs] if x)
            if text:
                hours.append({"title": name, "text": text})
    if hours:
        f["hours"] = hours
    fees = []
    for fee in (park.get("entranceFees", []) or [])[:12]:
        title = str(fee.get("title", "")).strip()
        cost = str(fee.get("cost", "")).strip()
        if not title or not cost:
            continue
        try:
            cost = "$%.2f" % float(cost)
        except ValueError:
            pass
        fees.append({"title": title, "cost": cost, "text": re.sub(r"\s+", " ", str(fee.get("description", "")).strip())})
    if fees:
        f["fees"] = fees
    code = str(park.get("parkCode", "")).strip().lower()
    if code and f:
        f["_attr"] = {"name": "National Park Service", "license": "Public domain (US Government)",
                      "url": "https://www.nps.gov/%s/" % code}
    return f


def match_nps(places, parks):
    """Map place id -> NPS park dict for US national places. Returns (matches, unmatched_parks)."""
    exact, loose = {}, {}
    for p in parks:
        for n in (p.get("fullName", ""), p.get("name", "")):
            if n:
                exact.setdefault(norm_name(n), []).append(p)
                loose.setdefault(norm_name(n, True), []).append(p)
    matches, used = {}, set()
    for pl in places:
        if pl["kind"] != "national" or "US" not in pl["countryCodes"]:
            continue
        cand = exact.get(norm_name(pl["name"])) or loose.get(norm_name(pl["name"], True))
        uniq = {c.get("parkCode") for c in cand or []}
        if cand and len(uniq) == 1:
            matches[pl["id"]] = cand[0]
            used.add(cand[0].get("parkCode"))
    unmatched = [p for p in parks if p.get("parkCode") not in used]
    return matches, unmatched


def apply_nps(rec, f):
    f = dict(f)
    attr = f.pop("_attr", None)
    if not f:
        return
    rec.update(f)  # NPS contact data is authoritative for US parks
    if attr:
        rec.setdefault("sources", []).append(attr)


# --------------------------------------------------------------------------- pipeline

def chunks(seq, n):
    for i in range(0, len(seq), n):
        yield seq[i:i + n]


def run_wikidata(qids):
    entities = {}
    batches = list(chunks(qids, 50))
    print("Wikidata: %d entities, %d requests" % (len(qids), len(batches)), flush=True)
    for i, b in enumerate(batches, 1):
        url = WIKIDATA_API + "?" + urllib.parse.urlencode({
            "action": "wbgetentities", "ids": "|".join(b), "props": "claims|sitelinks|descriptions",
            "languages": "en", "sitefilter": "enwiki", "format": "json"})
        d = fetch_json(url)
        if d:
            entities.update(d.get("entities", {}))
        if i % 10 == 0 or i == len(batches):
            print("  wikidata %d/%d" % (i, len(batches)), flush=True)
    return entities


def run_labels(qids):
    labels = {}
    for i, b in enumerate(chunks(sorted(qids), 50), 1):
        url = WIKIDATA_API + "?" + urllib.parse.urlencode({
            "action": "wbgetentities", "ids": "|".join(b), "props": "labels", "languages": "en", "format": "json"})
        d = fetch_json(url)
        for q, e in ((d or {}).get("entities", {}) or {}).items():
            v = (e.get("labels", {}) or {}).get("en", {}).get("value")
            if isinstance(v, str) and v.strip():
                labels[q] = v.strip()
    return labels


def _wp_url(batch):
    return WIKIPEDIA_API + "?" + urllib.parse.urlencode({
        "action": "query", "prop": "extracts", "exintro": 1, "explaintext": 1, "exsentences": 4,
        "exlimit": "max", "redirects": 1, "format": "json", "formatversion": 2, "titles": "|".join(batch)})


def _wp_apply(d, batch, result):
    q = d.get("query", {}) or {}
    alias = {}
    for key in ("normalized", "redirects"):
        for m in q.get(key, []) or []:
            alias[m["from"]] = m["to"]
    page = {p.get("title"): p for p in q.get("pages", []) or []}
    for t in batch:
        cur, seen = t, 0
        while cur in alias and seen < 5:
            cur, seen = alias[cur], seen + 1
        p = page.get(cur)
        if p and not p.get("missing") and "pageprops" not in p:
            result[t] = p.get("extract")


def run_extracts(titles, priority=None, on_progress=None, every=20):
    """title -> extract text. `titles` is the sorted list; `priority` the same titles most popular first.

    Phase 1 replays cached batches of the sorted list (no network). Phase 2 fetches what is still missing
    in priority order and calls on_progress(result) every `every` network requests."""
    result, attempted = {}, set()
    titles = [t for t in titles if "|" not in t]
    sorted_batches = list(chunks(titles, 20))
    print("Wikipedia: %d titles" % len(titles), flush=True)
    hits = 0
    for b in sorted_batches:
        if os.path.exists(_cache_path(_wp_url(b))):
            d = fetch_json(_wp_url(b))
            if d:
                _wp_apply(d, b, result)
                attempted.update(b)
                hits += 1
    print("  wikipedia cache replay: %d batches" % hits, flush=True)
    order = [t for t in (priority or titles) if t in set(titles) and t not in attempted]
    batches = list(chunks(order, 20))
    print("  wikipedia network requests needed: %d" % len(batches), flush=True)
    for i, b in enumerate(batches, 1):
        d = fetch_json(_wp_url(b))
        if d:
            _wp_apply(d, b, result)
        if i % 25 == 0 or i == len(batches):
            print("  wikipedia %d/%d" % (i, len(batches)), flush=True)
        if on_progress and i % every == 0 and i != len(batches):
            on_progress(result)
    return result


GEO_PATH = os.path.join(ROOT, "Roampass/Resources/geo.json")


def load_geo_sources():
    """{place id: src} from geo.json (written by Scripts/build_geo.py), so each polygon is credited in `sources`."""
    try:
        with open(GEO_PATH, encoding="utf-8") as f:
            return {ft["id"]: ft["properties"]["src"] for ft in json.load(f)["features"]}
    except (OSError, ValueError, KeyError):
        return {}


def geo_source(src, pid):
    if src == "nps":
        return {"name": "National Park Service", "license": "US Government work, public domain",
                "url": "https://www.nps.gov/subjects/geospatialdata/index.htm"}
    return {"name": "Wikidata geoshape (Wikimedia Commons)", "license": "CC0 1.0",
            "url": "https://www.wikidata.org/wiki/" + pid[3:]}


GEO_SOURCES = load_geo_sources()


def main_build():
    places = [p for p in catalog_io.load_places() if not p.get("retired")]
    ids = [p["id"] for p in places if re.fullmatch(r"wd:Q\d+", p["id"])]
    print("catalog places: %d" % len(ids), flush=True)

    entities = run_wikidata([i[3:] for i in ids])
    parsed, managers, titles = {}, {}, {}
    for i in ids:
        e = entities.get(i[3:])
        if not e or "missing" in e:
            continue
        fields, mgr = extract_wikidata(e)
        parsed[i] = fields
        if mgr:
            managers[i] = mgr
        t = wikipedia_title(e)
        if t:
            titles[i] = t
    labels = run_labels(set(managers.values()))
    for i, q in managers.items():
        if q in labels:
            parsed[i]["managedBy"] = labels[q]

    nps = {}
    key = os.environ.get("NPS_API_KEY", "").strip()
    if key:
        d = fetch_json(NPS_URL, headers={"X-Api-Key": key}, cache_key="nps-parks")
        parks = (d or {}).get("data", [])
        matches, unmatched = match_nps(places, parks)
        for pid, park in matches.items():
            nps[pid] = nps_extract(park)
        print("NPS: %d parks, %d matched, %d unmatched" % (len(parks), len(matches), len(unmatched)))
        for p in unmatched:
            print("  unmatched NPS: %s (%s)" % (p.get("fullName"), p.get("parkCode")))
    else:
        print("NPS_API_KEY not set: skipping National Park Service data.")

    def assemble(extracts):
        records = {}
        for i in ids:
            fields = dict(parsed.get(i, {}))
            wikidata_derived = bool(fields)
            title = titles.get(i)
            rec = dict(fields)
            sources = []
            if title:
                rec["wikipediaURL"] = wiki_url(title)
                wikidata_derived = True
                s = make_summary(extracts.get(title))
                if s:
                    rec["summary"] = s
                    sources.append({"name": "Wikipedia", "license": "CC BY-SA 4.0", "url": wiki_url(title)})
            if wikidata_derived:
                sources.append({"name": "Wikidata", "license": "CC0 1.0", "url": "https://www.wikidata.org/wiki/" + i[3:]})
            rec["sources"] = sources
            if i in nps:
                apply_nps(rec, nps[i])
            if i in GEO_SOURCES:
                rec["sources"].append(geo_source(GEO_SOURCES[i], i))
            if not any(k != "sources" for k in rec) or not rec["sources"]:
                continue
            records[i] = rec
        return records

    def write(extracts, final=True):
        records = assemble(extracts)
        # a place the fresh build cannot produce (no cached entity, details added later by fill_details.py) keeps its existing record
        old = details_store.load()
        live = {p["id"] for p in places}
        merged = {i: r for i, r in old.items() if i in live}
        merged.update(records)
        details_blocklist.apply(merged)
        _, changed = details_store.save(merged)
        size = os.path.getsize(details_store.PATH)
        print("  details.sqlite: %d records (%d fresh), %.2f MB, %s" % (len(merged), len(records), size / 1048576,
                                                                       "written" if changed else "unchanged"), flush=True)
        catalog_io.refresh_after("details.sqlite", changed)
        return merged, size

    pop = {p["id"]: p.get("pop", 0) for p in places}
    by_title = {}
    for i, t in titles.items():
        by_title[t] = max(by_title.get(t, 0), pop.get(i, 0))
    priority = sorted(by_title, key=lambda t: (-by_title[t], t))
    extracts = run_extracts(sorted(by_title), priority=priority)
    records, size = write(extracts, final=True)
    report(places, records, size)


def report(places, records, size):
    print("\n=== details report ===")
    print("records: %d of %d places" % (len(records), len(places)))
    fields = ["summary", "shortDescription", "inceptionYear", "website", "wikipediaURL", "areaSquareKm",
              "elevationMeters", "managedBy", "annualVisitors", "unescoYear", "phone", "email", "address",
              "hours", "fees"]
    for k in fields:
        print("  %-16s %6d" % (k, sum(1 for r in records.values() if k in r)))
    print("per kind (records / places, with summary):")
    byid = {p["id"]: p for p in places}
    for kind in ("national", "regional", "protected", "landmark"):
        tot = sum(1 for p in places if p["kind"] == kind)
        have = [i for i in records if byid.get(i, {}).get("kind") == kind]
        summ = sum(1 for i in have if "summary" in records[i])
        print("  %-10s %5d / %5d (%3.0f%%), summary %5d (%3.0f%%)" % (
            kind, len(have), tot, 100.0 * len(have) / max(tot, 1), summ, 100.0 * summ / max(tot, 1)))
    cc = Counter(c for i in records for c in byid.get(i, {}).get("countryCodes", [])[:1])
    print("top countries:", ", ".join("%s %d" % kv for kv in cc.most_common(10)))
    print("size: %.2f MB" % (size / 1048576))
    if failures:
        print("FAILED requests (rerun to retry): %d" % len(failures))
        for u in failures[:5]:
            print("  ", u)


# --------------------------------------------------------------------------- selftest

def selftest():
    def claim(value, rank="normal", qualifiers=None):
        return {"rank": rank, "mainsnak": {"snaktype": "value", "datavalue": {"value": value}},
                "qualifiers": qualifiers or {}}

    def qty(a, unit):
        return {"amount": a, "unit": "http://www.wikidata.org/entity/" + unit}

    def time_(y, precision=9):
        return {"time": "+%04d-00-00T00:00:00Z" % y, "precision": precision}

    # unit conversion
    ent = {"claims": {
        "P2046": [claim(qty("+1000", "Q35852"))],
        "P2044": [claim(qty("+1000", "Q3710"))],
    }}
    f, _ = extract_wikidata(ent)
    assert f["areaSquareKm"] == 10.0, f
    assert f["elevationMeters"] == 304.8, f
    for unit, a, want in [("Q712226", "+12.5", 12.5), ("Q25343", "+5000000", 5.0), ("Q232291", "+1", 2.59),
                          ("Q81292", "+1000", 4.047)]:
        f, _ = extract_wikidata({"claims": {"P2046": [claim(qty(a, unit))]}})
        assert abs(f["areaSquareKm"] - want) < 0.01, (unit, f)
    f, _ = extract_wikidata({"claims": {"P2046": [claim(qty("+3", "Q999"))], "P2044": [claim(qty("+30000", "Q11573"))]}})
    assert "areaSquareKm" not in f and "elevationMeters" not in f
    # years
    f, _ = extract_wikidata({"claims": {"P571": [claim(time_(1900)), claim(time_(1872)), claim(time_(5))]}})
    assert f["inceptionYear"] == 1872, f
    f, _ = extract_wikidata({"claims": {"P571": [claim(time_(2200))]}})
    assert "inceptionYear" not in f
    # visitors latest by P585
    def q585(y):
        return {"P585": [{"datavalue": {"value": time_(y)}}]}
    f, _ = extract_wikidata({"claims": {"P1174": [claim(qty("+10", "Q199"), qualifiers=q585(2015)),
                                                  claim(qty("+99", "Q199"), qualifiers=q585(2019)),
                                                  claim(qty("-5", "Q199"), qualifiers=q585(2023))]}})
    assert f["annualVisitors"] == 99, f
    # unesco, website, phone, email, manager
    f, m = extract_wikidata({"claims": {
        "P1435": [claim({"id": "Q9259"}, qualifiers={"P580": [{"datavalue": {"value": time_(1978)}}]}),
                  claim({"id": "Q1234"}, qualifiers={"P580": [{"datavalue": {"value": time_(1900)}}]})],
        "P856": [claim("ftp://x.org", "preferred"), claim("https://example.org/a b"), claim("https://www.example.org/x")],
        "P1329": [claim("tel:+1-307-344-7381")],
        "P968": [claim("mailto:info@example.org")],
        "P137": [claim({"id": "Q333"})],
    }, "descriptions": {"en": {"value": "national park in Wyoming"}}})
    assert f["unescoYear"] == 1978 and f["website"] == "https://www.example.org/x", f
    assert f["phone"] == "+1-307-344-7381" and f["email"] == "info@example.org" and m == "Q333", (f, m)
    assert f["shortDescription"] == "national park in Wyoming"
    assert clean_email("bad@nodot") is None and clean_phone("12345") is None
    assert clean_url("https://exämple.org/pâth") == "https://xn--exmple-cua.org/p%C3%A2th"
    assert wiki_url("Yellowstone National Park") == "https://en.wikipedia.org/wiki/Yellowstone_National_Park"
    assert wiki_url("Café (place)/x") == "https://en.wikipedia.org/wiki/Caf%C3%A9_(place)%2Fx"

    # Wikipedia cleaning
    raw = ("The Eiffel Tower (/ˈaɪfəl/ EYE-fəl; French: tour Eiffel) is a wrought-iron lattice tower in Paris.[1] "
           "It is named after Gustave Eiffel.[a] It was built in 1889 ( ).\n\nIt stands 330 m tall. Fifth sentence here.")
    s = make_summary(raw)
    assert "/" not in s and "[" not in s and "( )" not in s and "\n" not in s, s
    assert s.startswith("The Eiffel Tower is a wrought-iron") and s.endswith("Fifth sentence here."), s
    long = "Alpha is a place with a long description. " + ("Beta sentence goes on and on and on for ages. " * 30)
    s = make_summary(long, 900)   # an explicit limit still cuts at a sentence boundary
    assert s and len(s) <= 900 and s.endswith("."), len(s or "")
    assert len(make_summary(long)) > 900
    assert make_summary("X" * 1000 + ".", 900) is None  # first sentence too long
    assert make_summary("Short.") is None
    assert make_summary("Paris may refer to: the capital of France, a city in Texas, and many other things.") is None
    s = make_summary("Mount St. Helens is an active stratovolcano in Washington. It erupted in 1980 and killed 57 people.")
    assert s.startswith("Mount St. Helens is") and s.count(".") >= 3, s
    assert make_summary("A line that never really finishes properly and keeps going without any end mark at all") is None

    # NPS
    park = {"parkCode": "yell", "fullName": "Yellowstone National Park", "name": "Yellowstone",
            "contacts": {"phoneNumbers": [{"phoneNumber": "3073447381", "extension": "", "type": "Fax"},
                                          {"phoneNumber": "3073447381", "extension": "12", "type": "Voice"}],
                         "emailAddresses": [{"emailAddress": "yell_info@nps.gov"}]},
            "entranceFees": [{"cost": "35.00", "description": "Valid for 7 days.", "title": "Private Vehicle"}],
            "operatingHours": [{"name": "Yellowstone", "description": "Open all year.",
                                "standardHours": {"monday": "All Day", "tuesday": "All Day", "wednesday": "All Day",
                                                  "thursday": "All Day", "friday": "All Day", "saturday": "All Day",
                                                  "sunday": "All Day"},
                                "exceptions": [{"name": "Winter closure", "startDate": "2024-11-01",
                                                "endDate": "2025-04-15", "exceptionHours": {}}]}],
            "addresses": [{"type": "Mailing", "line1": "PO Box 168", "city": "Yellowstone", "stateCode": "WY", "postalCode": "82190"},
                          {"type": "Physical", "line1": "2 Officers Row", "line2": "", "line3": "", "city": "Mammoth",
                           "stateCode": "WY", "postalCode": "82190"}]}
    n = nps_extract(park)
    assert n["phone"] == "307-344-7381 ext. 12" and n["email"] == "yell_info@nps.gov", n
    assert n["address"] == "2 Officers Row, Mammoth, WY 82190", n
    assert n["fees"] == [{"title": "Private Vehicle", "cost": "$35.00", "text": "Valid for 7 days."}], n
    assert n["hours"][0] == {"title": "Yellowstone", "text": "Open all year. Mon–Sun: All Day"}, n["hours"]
    assert n["hours"][1] == {"title": "Winter closure", "text": "2024-11-01 – 2025-04-15"}, n["hours"]
    assert n["_attr"]["url"] == "https://www.nps.gov/yell/"
    places = [{"id": "wd:Q351", "name": "Yellowstone National Park", "countryCodes": ["US"], "kind": "national"},
              {"id": "wd:Q1", "name": "Foo", "countryCodes": ["US"], "kind": "national"}]
    parks = [park, {"parkCode": "bibe", "fullName": "Big Bend National Park", "name": "Big Bend"}]
    mt, un = match_nps(places, parks)
    assert list(mt) == ["wd:Q351"] and [p["parkCode"] for p in un] == ["bibe"]
    assert norm_name("Saint Louis Gateway Arch National Park", True) == norm_name("St. Louis Gateway Arch", True)
    rec = {"phone": "x", "sources": [{"name": "Wikidata", "license": "CC0 1.0", "url": "u"}]}
    apply_nps(rec, n)
    assert rec["phone"] == "307-344-7381 ext. 12" and rec["sources"][-1]["name"] == "National Park Service"
    print("selftest OK")


if __name__ == "__main__":
    if "--selftest" in sys.argv:
        selftest()
    else:
        main_build()
