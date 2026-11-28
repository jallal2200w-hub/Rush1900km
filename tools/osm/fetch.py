#!/usr/bin/env python3
"""Builds data/maps/hemmat.json from OpenStreetMap (© OpenStreetMap contributors, ODbL).

The real Hemmat expressway carriageway is "unrolled" into a straight line: every feature is
stored as (s = distance along the road, x = offset to the right of the driving direction), so
its place relative to the road is kept while the bends disappear. Building outlines keep their
own shape. Needs only the Python standard library and access to an Overpass server.
"""
import heapq, json, math, sys, time, urllib.parse, urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "data/maps/tehran/hemmat.json"
SERVERS = ["https://overpass-api.de/api/interpreter",
           "https://overpass.kumi.systems/api/interpreter",
           "https://overpass.private.coffee/api/interpreter",
           "https://maps.mail.ru/osm/tools/overpass/api/interpreter"]
BBOX = "35.720,51.230,35.785,51.450"
MILAD = (35.744803, 51.375246)
WEST_LON, EAST_LON = 51.270, 51.425
LAT0, LON0 = 35.75, 51.35
KX, KY = 111320.0 * math.cos(math.radians(LAT0)), 110570.0
HALF_CLEAR = 24.0   # nothing may stand on the 30 m game road, its verges and flower beds
CORRIDOR = 220.0


def overpass(query):
    last = None
    for attempt in range(4):
        for url in SERVERS:
            try:
                req = urllib.request.Request(url, urllib.parse.urlencode({"data": query}).encode(),
                                             {"User-Agent": "rush1900km-map-tool/1.0 (github.com/jallal2200w-hub/Rush1900km)"})
                started = time.time()
                with urllib.request.urlopen(req, timeout=100) as r:
                    data = json.load(r)
                if "remark" in data and "error" in data["remark"].lower():
                    raise RuntimeError(data["remark"])
                print(f"  ok {url}: {len(data['elements'])} elements in {time.time() - started:.0f} s", flush=True)
                SERVERS.remove(url)
                SERVERS.insert(0, url)        # ask the server that answered first next time
                return data["elements"]
            except Exception as e:  # try the next mirror
                last = e
                print(f"  failed {url}: {e}", flush=True)
        time.sleep(20 * (attempt + 1))
    sys.exit(f"all Overpass servers failed: {last}")


def xy(lat, lon):
    return ((lon - LON0) * KX, (lat - LAT0) * KY)


def road_path():
    ways = overpass(f'[out:json][timeout:180];way["highway"~"^(motorway|trunk|motorway_link|trunk_link)$"]({BBOX});out body geom;')
    graph, pos = {}, {}
    names = {}
    for w in ways:
        t = w.get("tags", {})
        name = " ".join(t.get(k, "") for k in ("name", "name:fa", "name:en"))
        mine = ("همت" in name or "Hemmat" in name) and not t["highway"].endswith("_link")
        factor = 1.0 if mine else 6.0          # strongly prefer Hemmat itself, bridge small gaps
        nodes, geom = w["nodes"], w["geometry"]
        if t.get("oneway") == "-1":
            nodes, geom = nodes[::-1], geom[::-1]
        oneway = t.get("oneway") in ("yes", "1", "-1") or t["highway"].startswith("motorway")
        for i, n in enumerate(nodes):
            pos[n] = (geom[i]["lat"], geom[i]["lon"])
            if mine:
                names[n] = True
        for a, b in zip(nodes, nodes[1:]):
            d = math.dist(xy(*pos[a]), xy(*pos[b]))
            graph.setdefault(a, []).append((b, d * factor, d, mine))
            if not oneway:
                graph.setdefault(b, []).append((a, d * factor, d, mine))
    if not names:
        sys.exit("Hemmat was not found in the road data")

    def ends(lon):
        c = sorted(names, key=lambda n: abs(pos[n][1] - lon))
        return c[:40]

    best = None
    for start_lon, end_lon in ((WEST_LON, EAST_LON), (EAST_LON, WEST_LON)):
        goals = set(ends(end_lon))
        queue = [(0.0, n, None) for n in ends(start_lon)]
        heapq.heapify(queue)
        parent, mine_edge = {}, {}
        while queue:
            cost, n, p = heapq.heappop(queue)
            if n in parent:
                continue
            parent[n] = p
            if n in goals:
                path = [n]
                while parent[path[-1]] is not None:
                    path.append(parent[path[-1]])
                path.reverse()
                length = sum(math.dist(xy(*pos[a]), xy(*pos[b])) for a, b in zip(path, path[1:]))
                share = sum(1 for k in path if k in names) / len(path)
                print(f"  direction {start_lon}->{end_lon}: {length:.0f} m, {share:.0%} on Hemmat")
                score = (share, -length)
                if best is None or score > best[0]:
                    best = (score, [pos[k] for k in path], length, share)
                break
            for b, weighted, _, _ in graph.get(n, []):
                if b not in parent:
                    heapq.heappush(queue, (cost + weighted, b, n))
    if best is None or best[2] < 8000:
        sys.exit("no continuous Hemmat path of 8 km found")
    return best[1], best[3]


class Line:
    def __init__(self, latlon):
        self.p = [xy(*q) for q in latlon]
        self.s = [0.0]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + math.dist(a, b))
        self.length = self.s[-1]
        self.grid = {}
        for i, (a, b) in enumerate(zip(self.p, self.p[1:])):
            steps = int(math.dist(a, b) // 100) + 1
            for k in range(steps + 1):
                q = (a[0] + (b[0] - a[0]) * k / steps, a[1] + (b[1] - a[1]) * k / steps)
                self.grid.setdefault((int(q[0] // 300), int(q[1] // 300)), set()).add(i)

    def project(self, q, everywhere=False):
        """(s, x, unit tangent) of the nearest road point."""
        cx, cy = int(q[0] // 300), int(q[1] // 300)
        near = set()
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                near |= self.grid.get((cx + dx, cy + dy), set())
        if everywhere or not near:
            near = range(len(self.p) - 1)
        best = None
        for i in near:
            a, b = self.p[i], self.p[i + 1]
            vx, vy = b[0] - a[0], b[1] - a[1]
            l2 = vx * vx + vy * vy
            if l2 == 0:
                continue
            t = max(0.0, min(1.0, ((q[0] - a[0]) * vx + (q[1] - a[1]) * vy) / l2))
            dx, dy = q[0] - a[0] - vx * t, q[1] - a[1] - vy * t
            d = math.hypot(dx, dy)
            if best is None or d < best[0]:
                l = math.sqrt(l2)
                side = 1.0 if (vx * dy - vy * dx) < 0 else -1.0   # right of travel is positive
                best = (d, self.s[i] + l * t, side * d, (vx / l, vy / l))
        return best[1], best[2], best[3]


def outline(el):
    g = el.get("geometry")
    if not g and el.get("members"):
        outer = [m for m in el["members"] if m.get("role") == "outer" and m.get("geometry")]
        g = max(outer, key=lambda m: len(m["geometry"]))["geometry"] if outer else None
    return [xy(p["lat"], p["lon"]) for p in g if p] if g else []


def height_of(tags, area):
    for key, per in (("height", 1.0), ("building:levels", 3.2)):
        try:
            return min(120.0, max(3.0, float(tags[key].split()[0].replace("m", "")) * per)), True
        except (KeyError, ValueError, IndexError):
            pass
    return (7.0 if area < 120 else 12.0 if area < 600 else 16.0), False


def main():
    latlon, share = road_path()
    line = Line(latlon)
    print(f"road: {line.length:.0f} m")
    # Small bounding boxes along the road are far cheaper for the server than one corridor query.
    pad_lat, pad_lon = (CORRIDOR + 60) / KY, (CORRIDOR + 60) / KX
    pieces, current = [], [latlon[0]]
    for q in latlon[1:]:
        current.append(q)
        if math.dist(xy(*current[0]), xy(*q)) > 1600:
            pieces.append(current)
            current = [q]
    if len(current) > 1:
        pieces.append(current)
    found = {}
    for number, piece in enumerate(pieces, 1):
        box = (f"({min(p[0] for p in piece) - pad_lat:.5f},{min(p[1] for p in piece) - pad_lon:.5f},"
               f"{max(p[0] for p in piece) + pad_lat:.5f},{max(p[1] for p in piece) + pad_lon:.5f})")
        print(f"piece {number}/{len(pieces)}", flush=True)
        for el in overpass(f"""[out:json][timeout:90];(
          way["building"]{box}; relation["building"]{box};
          node["natural"="tree"]{box}; way["natural"="tree_row"]{box};
          way["landuse"~"^(grass|forest|meadow|orchard|recreation_ground)$"]{box};
          way["leisure"~"^(park|garden)$"]{box}; way["natural"~"^(wood|scrub|grassland)$"]{box};
          way["highway"~"^(footway|steps|pedestrian|path)$"]["bridge"]["bridge"!="no"]{box};
          way["man_made"="bridge"]{box};
        );out body geom;"""):
            found[(el["type"], el["id"])] = el
    things = list(found.values())
    buildings, trees, green, bridges = [], [], [], []
    dropped = known = 0
    for el in things:
        t = el.get("tags", {})
        if el["type"] == "node":
            s, x, _ = line.project(xy(el["lat"], el["lon"]))
            if HALF_CLEAR < abs(x) < CORRIDOR and 0.5 < s < line.length - 0.5:
                trees.append([round(s, 1), round(x, 1)])
            continue
        pts = outline(el)
        if len(pts) < 2:
            continue
        if "building" in t:
            if pts[0] == pts[-1]:
                pts = pts[:-1]
            if len(pts) < 3:
                continue
            cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
            s, x, (tx, ty) = line.project((cx, cy))
            # (along, right) of each corner in the road's local frame at s
            local = [((px - cx) * tx + (py - cy) * ty, (px - cx) * ty - (py - cy) * tx) for px, py in pts]
            if abs(x) > CORRIDOR + 30 or s <= 0.5 or s >= line.length - 0.5:
                continue
            if min(abs(x + r) for _, r in local) < HALF_CLEAR or min(x + r for _, r in local) < 0 < max(x + r for _, r in local):
                dropped += 1
                continue
            area = abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(local, local[1:] + local[:1]))) / 2
            h, real = height_of(t, area)
            known += real
            buildings.append({"s": round(s, 1), "x": round(x, 1), "h": round(h, 1),
                              "p": [[round(a, 1), round(r, 1)] for a, r in local[:40]]})
        elif t.get("natural") == "tree_row":
            for a, b in zip(pts, pts[1:]):
                n = max(1, int(math.dist(a, b) // 8))
                for k in range(n):
                    s, x, _ = line.project((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n))
                    if HALF_CLEAR < abs(x) < CORRIDOR:
                        trees.append([round(s, 1), round(x, 1)])
        elif ("highway" in t and t.get("bridge", "no") != "no") or t.get("man_made") == "bridge":
            foot = "highway" in t or t.get("foot") == "yes"
            proj = [line.project(p) for p in pts]
            crossing = None
            for a, b in zip(proj, proj[1:]):
                if a[1] * b[1] <= 0 and abs(a[0] - b[0]) < 150 and abs(a[1] - b[1]) < 400:
                    k = abs(a[1]) / max(abs(a[1]) + abs(b[1]), 1e-6)
                    crossing = a[0] + (b[0] - a[0]) * k
            if foot and crossing is not None and 0 < crossing < line.length:
                bridges.append({"s": round(crossing, 1), "name": t.get("name", ""), "osm": el["id"]})
        else:
            proj = [line.project(p) for p in pts]
            poly = [[round(s, 1), round(x, 1)] for s, x, _ in proj]
            if len(poly) >= 3 and min(abs(p[1]) for p in poly) < CORRIDOR:
                green.append(poly[:80])
    bridges.sort(key=lambda b: b["s"])
    merged = []
    for b in bridges:
        if not merged or b["s"] - merged[-1]["s"] > 25:
            merged.append(b)
    s, x, _ = line.project(xy(*MILAD), everywhere=True)
    data = {"attribution": "© OpenStreetMap contributors (ODbL)", "road": "Hemmat Expressway, Tehran",
            "fetched": time.strftime("%Y-%m-%d"), "length": round(line.length, 1),
            "hemmat_share": round(share, 3), "milad": {"s": round(s, 1), "x": round(x, 1)},
            "buildings": sorted(buildings, key=lambda b: b["s"]), "trees": sorted(trees),
            "green": green, "footbridges": merged,
            "stats": {"buildings_with_real_height": known, "buildings_dropped_on_road": dropped}}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"buildings {len(buildings)} (real height {known}, on road {dropped}), trees {len(trees)}, "
          f"green {len(green)}, footbridges {len(merged)}, milad {data['milad']}, bytes {OUT.stat().st_size}")
    if not buildings:
        sys.exit("no buildings found")


if __name__ == "__main__":
    main()
