#!/usr/bin/env python3
"""Attaches the blog's stories (TSV: url TAB title) to catalog places by URL slug and rewrites Scripts/stories.json (offline).
Usage: python3 Scripts/blog/attach_stories.py <stories.tsv>   then python3 Scripts/build_stories.py"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
AUTHOR = "Everymilestory.com"
BY_SLUG = {  # slug -> catalog place ids (most specific places the story is about)
    "civenna-a-peaceful-corner-of-italys-lake-como": ["Q244433"],
    "on-the-road-to-edinburgh-whisky-castles-and-one-day-in-scotland": ["Q23436"],
    "schwyz-a-quiet-town-at-the-heart-of-switzerland": ["Q68155"],
    "ifa-berlin-2026-a-day-in-the-world-of-future-technology": ["Q64"],
    "wildspitz-gnipen-a-scenic-hike-along-the-rossberg-ridge": ["Q92779096"],
    "deauville-trouville-two-towns-one-coast-and-the-magic-of-normandys-tides": ["Q209021", "Q272320"],
    "tartu-the-heart-of-estonian-science-and-charm": ["Q13972"],
    "wirzweli-from-the-fog-into-the-sun": ["Q1734799"],
    "ulcinj-a-labyrinth-of-stone-streets-above-the-adriatic": ["Q189969"],
    "manchester-one-day-between-industrial-heritage-and-football-legends": ["Q18125"],
    "zurich-a-city-of-lakes-trams-and-inner-peace": ["Q72"],
    "journey-across-lake-lugano-cantine-di-gandria-and-a-museum-full-of-living-stories": ["Q133551466"],
    "pietra-ligure-a-small-summer-town-with-the-atmosphere-of-real-liguria": ["Q271152"],
    "affenberg-landskron-a-wild-experience-near-villach": ["Q382301"],
    "a-quiet-escape-to-sviatohirsk": ["Q1020087"],
    "slow-travel-in-obwalden-sarnen-to-sachseln": ["Q63964", "Q64614"],
    "talsi-the-town-of-nine-hills-and-quiet-reflections": ["Q520405"],
    "chernobyl-between-silence-and-memory": ["Q129677"],
    "umbrellas-mountains-and-a-slow-afternoon-in-villach": ["Q483522"],
    "a-day-in-nazare-where-the-ocean-shows-its-power": ["Q497179"],
    "trub-napf": ["Q15299", "Q67842"],
    "rabefasnacht-baar-four-days-of-color-noise-and-togetherness": ["Q64087"],
    "quiet-walks-in-and-around-klagenfurt-am-worthersee": ["Q41753"],
    "birmingham-canals-red-brick-one-perfect-day-with-my-brother": ["Q2256"],
    "duisburg-slow-moments-in-an-industrial-city": ["Q2100"],
    "plitvice-lakes-on-the-way-to-the-adriatic": ["Q189849"],
    "sofiyivka-dendrological-park-uman": ["Q208499"],   # no Wikidata item for the park was found by exact label: the town
    "two-magical-days-in-guarda-a-village-that-breathes-history": ["Q22652232"],
    "bourg-en-lavaux-vineyards-above-lake-geneva": ["Q52274"],
    "bukskyi-canyon": ["Q4098663"],
    "varigotti-a-short-escape-to-the-ligurian-coast": ["Q1098583"],
    "a-sunny-family-day-in-geneva": ["Q71"],
    "savona": ["Q13320"],
    "montreux": ["Q69354"],
    "tscheppaschlucht-ferlach": ["Q2457740", "Q610514"],
    "krakow": ["Q31487"],
    "velden-am-worthersee": ["Q660687"],
    "drive-to-keutschach-am-worthersee-pyramidenkogel-a-view-worth-the-journey": ["Q511822", "Q662784"],
    "genoa": ["Q1449"],
    "bratislava": ["Q1780"],
    "yaremche": ["Q146524"],
    "trieste-a-spontaneous-trip-that-became-a-small-adventure": ["Q546"],
    "split": ["Q1663"],
    "liverpool": ["Q24826"],
    "sattel-hochstuckli-winter": ["Q5875455", "Q65465"],
    "krumpendorf-am-worthersee": ["Q662440"],
    "glencoe-buachaille-etive-mor": ["Q92671"],
    "lienz-where-sunshine-meets-the-alps": ["Q336250"],
    "lauerz-lake": ["Q14518", "Q69627"],
    "cama-ticino": ["Q66024"],
    "ljubljana-a-few-hours-in-the-heart-of-slovenia": ["Q437"],
    "cavergno-foroglio": ["Q76476", "Q59276047"],
    "realp-a-tiny-station-between-mountains-and-dreams": ["Q67161"],
    "oberageri-unterageri-reflections-of-a-first-swiss-memory": ["Q65017", "Q65658"],
    "basel-where-borders-blur": ["Q78"],
    "unexpected-love-bergamo": ["Q628"],
    "arth-goldau": ["Q69742", "Q688043", "Q474619"],
    "innsbruck-stopover": ["Q1735"],
    "baar-switzerland": ["Q64087"],
    "st-gallen-switzerland": ["Q25607"],
    "marezige-slovenia": ["Q3272338"],
    "venice-italy": ["Q641"],
}


def main(tsv):
    stories = {}
    rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8") if l.strip()]
    seen = set()
    for url, title in rows:
        slug = url.rstrip("/").rsplit("/", 1)[1]
        assert url.startswith("https://everymilestory.com/trips/") and slug in BY_SLUG, f"unmapped story: {url}"
        seen.add(slug)
        for q in BY_SLUG[slug]:
            stories.setdefault("wd:" + q, []).append({"title": title, "author": AUTHOR, "url": url, "lang": "en"})
    assert seen == set(BY_SLUG), set(BY_SLUG) - seen
    path = os.path.join(ROOT, "Scripts", "stories.json")
    json.dump({"version": 1, "stories": stories}, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    open(path, "a").write("\n")
    print(f"{len(rows)} stories on {len(stories)} places")


if __name__ == "__main__":
    main(sys.argv[1])
