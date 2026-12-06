#!/usr/bin/env python3 -I
"""Builds db/resort_maps/<slug>.json: each resort's lifts and named runs, for the app's Slopes-style day map.

Source: OpenSkiMap's daily GeoJSON export of OpenStreetMap (ODbL, "© OpenStreetMap contributors"):
  https://tiles.openskimap.org/geojson/{ski_areas,lifts,runs}.geojson

Usage: script/resort_maps.py <dir with the three .geojson files>
Writes one file per matched resort plus db/resort_maps/_matches.txt (which OSM ski area each resort used, and why).

Matching: each resort is matched to the OpenSkiMap ski area(s) nearest its coordinates, preferring one whose
website shares the resort's domain or whose name matches. Lifts and downhill runs that belong to a matched ski
area are kept. Lines are simplified (about 4 m) and rounded to 5 decimals (about 1 m) to keep files small.
"""
import json, math, os, re, sys
import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "db", "resort_maps")
STOP = {"ski", "area", "resort", "mountain", "mount", "mt", "the", "and", "de", "la", "le", "snow", "valley", "basin", "bowl"}


def words(name):
    name = (name or "").lower().replace("&", " ").replace("'", "")
    return {w for w in re.findall(r"[a-z0-9]+", name) if w not in STOP}


def domain(url):
    m = re.search(r"https?://(?:www\.)?([^/]+)", url or "")
    return m.group(1).lower() if m else None


def km(a, b):  # (lat, lng)
    la1, lo1, la2, lo2 = map(math.radians, (a[0], a[1], b[0], b[1]))
    h = math.sin((la2 - la1) / 2) ** 2 + math.cos(la1) * math.cos(la2) * math.sin((lo2 - lo1) / 2) ** 2
    return 12742 * math.asin(math.sqrt(h))


def rings(geom):
    t, c = geom["type"], geom["coordinates"]
    if t == "Point": return [[c]]
    if t == "Polygon": return c
    if t == "MultiPolygon": return [r for p in c for r in p]
    return []


def nearest_km(geom, p):
    best = 1e9
    for ring in rings(geom):
        for i, (lng, lat, *_) in enumerate(ring):
            if i % 4 == 0 or len(ring) < 40: best = min(best, km(p, (lat, lng)))
    return best


def simplify(pts, tol_m=4.0):
    """Douglas-Peucker on [lng, lat] points, tolerance in meters."""
    if len(pts) < 3: return pts
    lat0 = math.radians(pts[0][1])
    xy = [(p[0] * 111320 * math.cos(lat0), p[1] * 110540) for p in pts]
    keep = [False] * len(pts); keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        (ax, ay), (bx, by) = xy[a], xy[b]
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy) or 1e-9
        far, idx = 0, None
        for i in range(a + 1, b):
            d = abs(dy * (xy[i][0] - ax) - dx * (xy[i][1] - ay)) / L
            if d > far: far, idx = d, i
        if idx is not None and far > tol_m:
            keep[idx] = True
            stack += [(a, idx), (idx, b)]
    return [p for p, k in zip(pts, keep) if k]


def lines(geom):
    t, c = geom["type"], geom["coordinates"]
    if t == "LineString": return [c]
    if t == "MultiLineString": return c
    if t == "Polygon": return [c[0]]  # a run drawn as an area: its outline
    if t == "MultiPolygon": return [p[0] for p in c]
    return []


def features(path):
    """Streams a FeatureCollection written one feature per line (OpenSkiMap's format)."""
    with open(path) as f:
        for line in f:
            line = line.strip().rstrip(",")
            if line.startswith('{"type":"Feature"'):
                yield json.loads(line)


def main(src):
    resorts = yaml.safe_load(open(os.path.join(ROOT, "db", "resorts.yml")))
    areas = [a for a in json.load(open(os.path.join(src, "ski_areas.geojson")))["features"]
             if "downhill" in (a["properties"].get("activities") or [])]

    matches, report = {}, []
    for r in resorts:
        p = (float(r["latitude"]), float(r["longitude"]))
        rw, rd = words(r["name"]), domain(r.get("website_url"))
        cands = []
        for a in areas:
            props = a["properties"]
            c = props.get("location", {}) or {}
            d = nearest_km(a["geometry"], p)
            if d > 12: continue
            aw = words(props.get("name"))
            name_score = len(rw & aw) / max(1, len(rw)) if rw else 0
            dom = rd is not None and any(domain(w) == rd for w in props.get("websites") or [])
            runs = ((props.get("statistics") or {}).get("runs") or {}).get("byActivity", {}).get("downhill", {})
            size = sum(v.get("count", 0) for v in (runs.get("byDifficulty") or {}).values())
            cands.append((d, name_score, dom, size, a))
        if not cands:
            report.append(f"{r['slug']}: NO MATCH"); continue
        # Same website or name, close by, wins; else the nearest area that has runs, if it's very close.
        strong = [c for c in cands if (c[2] or c[1] >= 0.5) and c[0] < 8]
        if strong:
            best = sorted(strong, key=lambda c: (not c[2], -c[1], c[0]))[0]
            why = "website" if best[2] else f"name {best[1]:.1f}"
        else:
            near = sorted([c for c in cands if c[3] > 0 and c[0] < 2], key=lambda c: c[0])
            if not near:
                report.append(f"{r['slug']}: NO MATCH (nearest {min(c[0] for c in cands):.1f} km)"); continue
            best, why = near[0], "nearest"
        ids = {best[4]["properties"]["id"]}
        # OSM often splits one resort into neighbors with the same website (Whistler / Blackcomb): take them too.
        if best[2]:
            ids |= {c[4]["properties"]["id"] for c in cands if c[2] and c[0] < 8}
        matches[r["slug"]] = {"ids": ids, "lifts": [], "runs": []}
        names = sorted({c[4]["properties"].get("name") or "?" for c in cands if c[4]["properties"]["id"] in ids})
        report.append(f"{r['slug']}: {', '.join(names)} ({why}, {best[0]:.1f} km)")

    by_area = {}
    for slug, m in matches.items():
        for i in m["ids"]: by_area.setdefault(i, []).append(slug)

    def owners(props):
        return {s for sa in props.get("skiAreas") or [] for s in by_area.get(sa["properties"]["id"], [])}

    for f in features(os.path.join(src, "lifts.geojson")):
        pr = f["properties"]
        if pr.get("status") not in (None, "operating"): continue
        for slug in owners(pr):
            for ln in lines(f["geometry"]):
                matches[slug]["lifts"].append({"name": pr.get("name"), "type": pr.get("liftType"),
                                               "points": [[round(q[1], 5), round(q[0], 5)] for q in simplify(ln)]})
    for f in features(os.path.join(src, "runs.geojson")):
        pr = f["properties"]
        if "downhill" not in (pr.get("uses") or []) or pr.get("status") not in (None, "operating"): continue
        for slug in owners(pr):
            for ln in lines(f["geometry"]):
                matches[slug]["runs"].append({"name": pr.get("name"), "difficulty": pr.get("difficulty"),
                                              "points": [[round(q[1], 5), round(q[0], 5)] for q in simplify(ln)]})

    os.makedirs(OUT, exist_ok=True)
    for name in os.listdir(OUT):
        if name.endswith(".json"): os.remove(os.path.join(OUT, name))
    written = 0
    for slug, m in matches.items():
        if not m["lifts"] and not m["runs"]: continue
        doc = {"source": "© OpenStreetMap contributors (ODbL), via OpenSkiMap", "lifts": m["lifts"], "runs": m["runs"]}
        with open(os.path.join(OUT, f"{slug}.json"), "w") as f:
            json.dump(doc, f, separators=(",", ":"), ensure_ascii=False)
        written += 1
    counts = {s: (len(m["lifts"]), len(m["runs"])) for s, m in matches.items()}
    with open(os.path.join(OUT, "_matches.txt"), "w") as f:
        for line in report:
            slug = line.split(":")[0]
            lr = counts.get(slug)
            f.write(line + (f" -> {lr[0]} lifts, {lr[1]} runs" if lr else "") + "\n")
    print(f"{written} resort maps written, {sum(1 for l in report if 'NO MATCH' in l)} unmatched")


if __name__ == "__main__":
    main(sys.argv[1])
