#!/usr/bin/env python3
"""Wikimedia pageviews from the monthly bulk dumps (CC0 1.0), streamed and filtered. No API calls.

Source: https://dumps.wikimedia.org/other/pageview_complete/monthly/YYYY/YYYY-MM/pageviews-YYYYMM-user.bz2 (about 4 GB each,
agent type user, all access methods). Line format: project title page_id access_type monthly_total hourly_string.
Each month is streamed (HTTP -> bz2 decompressor in memory -> filter) so nothing but the small filtered result is written:
Scripts/ratings/cache/pageviews/month-YYYYMM.json. Resumable: a finished month file is skipped. One connection, sequential.
The user agent is a generic client name given on the command line (no personal data).

Title matching. Wanted keys come from titles.json (Wikidata sitelink names, collect_titles.py). Dump titles use underscores for
spaces and are matched in the raw form and percent-decoded form. Mobile rows (project en.m.wikipedia) are added to desktop.
Redirects: the dump counts a view under the title that was requested, so views that arrive through a redirect title are not
attributed to the article (a small, roughly uniform under-count; documented in the report).

    python3 Scripts/rating/collect_pageviews.py --dry-run --user-agent RoampassRatingProbe/1.0
    nice python3 Scripts/rating/collect_pageviews.py --user-agent RoampassRatingProbe/1.0 --confirm-download

Output after all months: Scripts/ratings/pageviews.json = per place and language the median of the 12 monthly totals.
"""
import argparse
import bz2
import datetime
import json
import os
import statistics
import sys
import time
import urllib.parse
import urllib.request

import lib

DUMP_URL = "https://dumps.wikimedia.org/other/pageview_complete/monthly/%s/%s-%s/pageviews-%s-user.bz2"
MAX_DISK_BYTES = 10 * 1024 ** 3  # nothing large is written; this is the hard stop for the cache directory


def last_months(today=None, n=12):
    t = today or datetime.date.today()
    y, m = t.year, t.month
    out = []
    for _ in range(n):
        m -= 1
        if m == 0:
            y, m = y - 1, 12
        out.append("%04d%02d" % (y, m))
    return sorted(out)


def url_for(month):
    return DUMP_URL % (month[:4], month[:4], month[4:], month)


def log(msg):
    print(time.strftime("%H:%M:%S ") + msg, flush=True)


def build_wanted(titles):
    """{(project_bytes, title_bytes): (qid, lang)} for desktop and mobile project names, raw and decoded title forms."""
    wanted = {}
    for qid, d in titles.items():
        for lang, t in d.items():
            base = t.replace(" ", "_")
            forms = {base, urllib.parse.quote(base, safe="_()!,'*~-.:;@$&=+/")}
            for proj in (lang + ".wikipedia", lang + ".m.wikipedia"):
                for f in forms:
                    wanted[(proj.encode(), f.encode("utf-8"))] = (qid, lang)
    return wanted


def dir_size(path):
    return sum(os.path.getsize(os.path.join(path, f)) for f in os.listdir(path)) if os.path.isdir(path) else 0


def stream_month(month, wanted, ua, out_path):
    if os.path.exists(out_path):
        log("%s already done, skipping" % month)
        return
    req = urllib.request.Request(url_for(month), headers={"User-Agent": ua})
    dec = bz2.BZ2Decompressor()
    tail, total, lines_n, hits = b"", 0, 0, {}
    t0 = time.time()
    next_log = 0
    with urllib.request.urlopen(req, timeout=120) as r:
        size = int(r.headers.get("Content-Length") or 0)
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            total += len(chunk)
            data, buf = tail, chunk
            while True:  # bz2 files may hold several streams
                data += dec.decompress(buf)
                if dec.eof:
                    buf = dec.unused_data
                    dec = bz2.BZ2Decompressor()
                    if buf:
                        continue
                break
            parts = data.split(b"\n")
            tail = parts.pop()
            for ln in parts:
                lines_n += 1
                p1 = ln.find(b" ")
                p2 = ln.find(b" ", p1 + 1)
                key = (ln[:p1], ln[p1 + 1:p2])
                if key in wanted:
                    f = ln.split(b" ")
                    try:
                        hits[key] = hits.get(key, 0) + int(f[4])
                    except (IndexError, ValueError):
                        pass
            if total >= next_log:
                next_log = total + (500 << 20)
                log("%s: %d/%d MB, %d lines, %d wanted rows, %.0f s" % (month, total >> 20, size >> 20, lines_n, len(hits), time.time() - t0))
    rows = {}
    for (proj, title), v in hits.items():
        qid, lang = wanted[(proj, title)]
        rows["%s\t%s" % (qid, lang)] = rows.get("%s\t%s" % (qid, lang), 0) + v
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    tmp = out_path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"month": month, "source": url_for(month), "linesRead": lines_n, "rows": rows}, f)
    os.replace(tmp, out_path)
    log("%s done: %d lines, %d place-language rows, %.0f s" % (month, lines_n, len(rows), time.time() - t0))


def head(url, ua):
    req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": ua})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, int(r.headers.get("Content-Length") or 0)
    except Exception as e:  # noqa: BLE001 - report any failure in the dry run
        return getattr(e, "code", None) or str(e), 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--user-agent", required=True, help="generic client name; no person, no email")
    ap.add_argument("--dry-run", action="store_true", help="list the URLs, HEAD-check each, download nothing")
    ap.add_argument("--confirm-download", action="store_true", help="required to stream the dumps")
    ap.add_argument("--months", help="comma list YYYYMM; default the 12 most recent complete months")
    ap.add_argument("--titles", default=os.path.join(lib.RATINGS, "titles.json"))
    args = ap.parse_args()
    months = args.months.split(",") if args.months else last_months()
    if args.dry_run:
        tot = 0
        for m in months:
            st, size = head(url_for(m), args.user_agent)
            tot += size
            print("%s  HTTP %s  %.2f GB  %s" % (m, st, size / 1e9, url_for(m)))
            time.sleep(1.0)
        print("total %.1f GB to stream (nothing is stored except the filtered rows)" % (tot / 1e9))
        return 0
    if not args.confirm_download:
        sys.exit("refusing to download without --confirm-download (use --dry-run to check the URLs)")
    titles = lib.load_json(args.titles)["titles"]
    wanted = build_wanted(titles)
    log("%d wanted (project,title) keys for %d places; months %s" % (len(wanted), len(titles), months))
    cdir = os.path.join(lib.CACHE, "pageviews")
    for m in months:
        if dir_size(cdir) > MAX_DISK_BYTES:
            sys.exit("cache directory over the disk cap, stopping")
        stream_month(m, wanted, args.user_agent, os.path.join(cdir, "month-%s.json" % m))
    per = {}
    for m in months:
        d = lib.load_json(os.path.join(cdir, "month-%s.json" % m))["rows"]
        for k, v in d.items():
            qid, lang = k.split("\t")
            per.setdefault((qid, lang), {})[m] = v
    out = {}
    for (qid, lang), mv in per.items():
        out.setdefault(qid, {})[lang] = statistics.median([mv.get(m, 0) for m in months])
    lib.write_json_atomic(os.path.join(lib.RATINGS, "pageviews.json"), {
        "meta": {"months": months, "agent": "user", "access": "all", "source": "dumps.wikimedia.org pageview_complete monthly (CC0 1.0)",
                 "statistic": "median of 12 monthly totals per place and language; a month with no row counts as 0",
                 "titlesMeta": lib.load_json(args.titles)["meta"]},
        "medianMonthly": out})
    log("wrote pageviews.json for %d places" % len(out))


if __name__ == "__main__":
    main()
