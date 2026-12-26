"""Highlights (Spaß-Objekte) für jedes Level: Fahrzeug mit Tore-Rennen, Kanonen, Rohrpost, Trampoline, Lüfter,
Drehscheiben, Bumper-Felder, Hau den Lukas, Zünder, Zerbrechliches und Tauben.
Aufruf in den Generatoren vor dem Auffüllen: highlights.place(m, "park", regionen, alt=(ox, oy, W0, H0))
Die Logik im Spiel steckt in godot/scripts/game/gimmicks.gd, das Zeichnen in godot/scripts/level/gimmick.gd.
"""
import math
import random
import spots as sp

# Fahrzeug, zerbrechliche Dinge, Trampolin-Farbe, Name des Fahrzeugs (für Schild)
CFG = {
    "freibad": {"car": "golf", "smash": ["melon", "bottles"], "tint": 0},
    "schule": {"car": "kart", "smash": ["tv", "cones"], "tint": 2},
    "docks": {"car": "forklift", "smash": ["barrel", ""], "tint": 3},
    "mall": {"car": "cart", "smash": ["tv", "bottles"], "tint": 1},
    "park": {"car": "mower", "smash": ["cones", "melon"], "tint": 2},
    "plaza": {"car": "kart", "smash": ["bottles", "cones"], "tint": 1},
    "kanal": {"car": "kart", "smash": ["barrel", "bottles"], "tint": 0},
    "dach": {"car": "golf", "smash": ["tv", ""], "tint": 3},
    "winter": {"car": "sled", "smash": ["snowman", ""], "tint": 0},
    "giesserei": {"car": "forklift", "smash": ["barrel", ""], "tint": 3},
}
CAR_LABEL = {"golf": "GOLFWAGEN-RENNEN", "kart": "KART-RENNEN", "forklift": "STAPLER-RENNEN", "cart": "EINKAUFSWAGEN-RENNEN",
             "mower": "RASENMÄHER-RENNEN", "sled": "SCHLITTEN-RENNEN"}
CAR_SIZE = {"golf": (30, 18), "kart": (26, 16), "forklift": (30, 18), "cart": (26, 18), "mower": (24, 16), "sled": (30, 16)}
FUSES = ["moon", "turbo", "party", "cash"]
# Kanone: Flugweite bei vz 330, v 300, G 420, Start 14 px über dem Boden
CANNON_RANGE = 300 * (330 + math.sqrt(330 ** 2 + 2 * 420 * 14)) / 420.0


def gim(m, x, y, kind, **kw):
    p = {"position": ("v2", x, y), "kind": kind}
    for k, v in kw.items():
        if k == "size":
            p["size"] = ("v2i",) + tuple(int(a) for a in v)
        elif k == "target":
            p["target"] = ("v2i",) + tuple(int(a) for a in v)
        else:
            p[k] = v
    m.add("Objects", {"car": "Fahrzeug", "cannon": "Kanone", "tube": "Rohrpost"}.get(kind, "Gimmick"), "gimmick", p)


def _ignore_old(e, alt):
    return alt is not None and len(e) > 4 and e[4] in ("Altbereich",)


def _free(m, x, y, w, h, margin, alt=None):
    for e in m.__dict__.get("occ", []):
        if _ignore_old(e, alt):
            continue
        ox, oy, ow, oh = e[:4]
        if x - margin < ox + ow and ox < x + w + margin and y - margin < oy + oh and oy < y + h + margin:
            return False
    W, H = m.size
    return x >= 40 and y >= 40 and x + w <= W - 40 and y + h <= H - 40


def _find(m, rnd, region, w, h, margin, tries=900, alt=None, prefer=None):
    x0, y0, x1, y1 = region
    if x1 - x0 < w + 2 * margin or y1 - y0 < h + 2 * margin:
        return None
    best = None
    for _ in range(tries):
        x = rnd.randint(x0 + margin, x1 - w - margin)
        y = rnd.randint(y0 + margin, y1 - h - margin)
        if _free(m, x, y, w, h, margin, alt):
            if prefer is None:
                return (x, y)
            d = (x + w / 2 - prefer[0]) ** 2 + (y + h / 2 - prefer[1]) ** 2
            if best is None or d < best[0]:
                best = (d, x, y)
    return None if best is None else (best[1], best[2])


def _claim(m, x, y, w, h, name, kind="solid"):
    m.__dict__.setdefault("occ", []).append((x, y, w, h, name, kind, None))


def place(m, lid, regions, alt=None, seed=7, counts=None):
    """regions: Liste (x0, y0, x1, y1) der Erweiterung; alt: Rechteck des Altbereichs (für Rohrpost-Enden und kleine Gimmicks)."""
    sp._hazards_claimed(m)
    cfg = CFG[lid]
    rnd = random.Random(seed * 7919 + len(lid))
    big = sorted(regions, key=lambda r: -(r[2] - r[0]) * (r[3] - r[1]))
    altr = None
    if alt:
        ax, ay, aw, ah = alt
        altr = (ax, ay, ax + aw, ay + ah)
    n = {"tramp": 4, "fan": 2, "spin": 2, "bumper": 2, "bell": 1, "fuse": 4, "smash": 12, "birds": 6, "cannon": 2, "tube": 2}
    n.update(counts or {})
    placed = {}

    def put(kind):
        placed[kind] = placed.get(kind, 0) + 1

    # 1) Fahrzeug: im größten Bereich, nahe am Altbereich
    cw, cd = CAR_SIZE[cfg["car"]]
    pref = None
    if alt:
        pref = (alt[0] + alt[2] / 2, alt[1] + alt[3] / 2)
    pos = _find(m, rnd, big[0], 90, 90, 20, prefer=pref)
    if pos:
        x, y = pos
        _claim(m, x, y, 90, 90, "Fahrzeug")
        gim(m, x + 45, y + 45, "car", size=(cw, cd), param=cfg["car"], label=CAR_LABEL[cfg["car"]], dir=0.0, tint=rnd.randint(0, 5))
        put("car")
    # 2) Kanonen mit freier Landefläche
    for i in range(n["cannon"]):
        reg = big[i % len(big)]
        for _ in range(300):
            pos = _find(m, rnd, reg, 50, 40, 16, tries=60)
            if not pos:
                break
            x, y = pos
            cx, cy = x + 25, y + 20
            ok = None
            for k in range(8):
                a = (k + rnd.randint(0, 7)) % 8 * math.pi / 4
                lx, ly = cx + math.cos(a) * CANNON_RANGE, cy + math.sin(a) * CANNON_RANGE
                if _free(m, lx - 45, ly - 45, 90, 90, 10) and reg[0] < lx < reg[2] and reg[1] < ly < reg[3]:
                    ok = (a, lx, ly)
                    break
            if ok:
                a, lx, ly = ok
                _claim(m, x, y, 50, 40, "Kanone")
                _claim(m, int(lx - 45), int(ly - 45), 90, 90, "Kanonen-Ziel", "clear")
                gim(m, cx, cy, "cannon", dir=round(a, 4), label="KANONE")
                put("cannon")
                break
    # 3) Rohrpost: Altbereich ↔ fernste Ecke, dann zwischen zwei Bereichen
    pairs = []
    if altr:
        pairs.append((altr, big[0], True))
    if len(big) > 1:
        pairs.append((big[1], big[-1] if len(big) > 2 else big[0], False))
    for (ra, rb, a_old) in pairs[: n["tube"]]:
        pa = _find(m, rnd, ra, 40, 40, 26, alt=(alt if a_old else None), tries=2500)
        if not pa:
            continue
        ca = (pa[0] + 20, pa[1] + 20)
        far = (rb[0] + rb[2] - ca[0], rb[1] + rb[3] - ca[1])
        pb = _find(m, rnd, rb, 40, 40, 26, prefer=far, tries=700)
        if not pb:
            continue
        cb = (pb[0] + 20, pb[1] + 20)
        _claim(m, pa[0], pa[1], 40, 40, "Rohrpost")
        _claim(m, pb[0], pb[1], 40, 40, "Rohrpost")
        gim(m, ca[0], ca[1], "tube", target=cb, label="ROHRPOST")
        gim(m, cb[0], cb[1], "tube", target=ca, label="ROHRPOST")
        put("tube")
    # 4) größere Flächen-Gimmicks verteilt über alle Bereiche
    def spread(kind, count, w, h, margin, build):
        for i in range(count):
            reg = regions[(i + rnd.randint(0, 9)) % len(regions)]
            pos = _find(m, rnd, reg, w, h, margin)
            if pos:
                _claim(m, pos[0], pos[1], w, h, kind)
                build(pos[0] + w / 2, pos[1] + h / 2, i)
                put(kind)

    spread("tramp", n["tramp"], 70, 46, 40, lambda x, y, i: gim(m, x, y, "tramp", size=(70, 46), tint=(cfg["tint"] + i) % 4))
    spread("fan", n["fan"], 56, 40, 40, lambda x, y, i: gim(m, x, y, "fan", size=(56, 40), param="170"))
    spread("spin", n["spin"], 96, 96, 30, lambda x, y, i: gim(m, x, y, "spin", size=(44, 44), tint=i))

    def bumpers(x, y, i):
        for (dx, dy) in [(-50, -30), (0, -40), (50, -30), (-25, 20), (25, 20)]:
            gim(m, x + dx, y + dy, "bumper")
    spread("bumper", n["bumper"], 170, 120, 26, bumpers)
    spread("bell", n["bell"], 160, 160, 10, lambda x, y, i: gim(m, x, y, "bell", label="HAU DEN LUKAS"))
    # 5) Kleinkram, auch im Altbereich
    allr = regions + ([altr] if altr else [])

    def small(kind, count, w, h, margin, build, old_ok=True):
        for i in range(count):
            reg = allr[(i * 3 + rnd.randint(0, 5)) % len(allr)] if old_ok else regions[i % len(regions)]
            pos = _find(m, rnd, reg, w, h, margin, alt=(alt if reg is altr else None), tries=600)
            if pos:
                _claim(m, pos[0], pos[1], w, h, kind)
                build(pos[0] + w / 2, pos[1] + h / 2, i)
                put(kind)

    small("fuse", n["fuse"], 26, 26, 30, lambda x, y, i: gim(m, x, y, "fuse", param=FUSES[i % 4], label="ZÜNDER"))
    small("smash", n["smash"], 30, 24, 24, lambda x, y, i: gim(m, x, y, "smash", param=cfg["smash"][i % 2]))
    small("birds", n["birds"], 70, 40, 20, lambda x, y, i: gim(m, x, y, "birds"))
    return placed


def roofs(m, lid, roofs_list, seed=7):
    """Für das Dach-Level: Gimmicks auf einzelnen Dächern (Dach = (x, y, w, h, H)); Rohrpost zwischen weit entfernten Dächern."""
    rnd = random.Random(seed)
    cfg = CFG[lid]
    big = [r for r in roofs_list if r[2] >= 300 and r[3] >= 280]
    rnd.shuffle(big)
    placed = {}
    used = []

    def take(w, h, r, margin=30):
        x0, y0, rw, rh, H = r
        for _ in range(80):
            x = rnd.randint(x0 + margin, x0 + rw - w - margin)
            y = rnd.randint(y0 + margin, y0 + rh - h - margin - 30)
            if _free(m, x, y, w, h, 16):
                _claim(m, x, y, w, h, "Gimmick")
                return x + w / 2, y + h / 2
        return None
    kinds = ["tramp", "tramp", "tramp", "fan", "fan", "smash", "smash", "smash", "birds", "birds", "fuse", "fuse", "fuse", "fuse", "smash", "spin", "bumper"]
    i = 0
    for r in big:
        if i >= len(kinds):
            break
        k = kinds[i]
        sz = {"tramp": (70, 46), "fan": (56, 40), "smash": (30, 24), "birds": (70, 40), "fuse": (26, 26), "spin": (96, 96), "bumper": (170, 120)}[k]
        c = take(sz[0], sz[1], r)
        if not c:
            continue
        x, y = c
        if k == "tramp": gim(m, x, y, "tramp", size=(70, 46), tint=i % 4)
        elif k == "fan": gim(m, x, y, "fan", size=(56, 40), param="200")
        elif k == "smash": gim(m, x, y, "smash", param=cfg["smash"][i % 2])
        elif k == "birds": gim(m, x, y, "birds")
        elif k == "fuse": gim(m, x, y, "fuse", param=FUSES[i % 4], label="ZÜNDER")
        elif k == "spin": gim(m, x, y, "spin", size=(44, 44))
        elif k == "bumper":
            for (dx, dy) in [(-50, -30), (0, -40), (50, -30), (-25, 20), (25, 20)]:
                gim(m, x + dx, y + dy, "bumper")
        placed[k] = placed.get(k, 0) + 1
        i += 1
    # Rohrpost-Paare zwischen weit entfernten großen Dächern
    big2 = sorted(big, key=lambda r: r[0] + r[1])
    for (ra, rb) in [(big2[0], big2[-1]), (big2[len(big2) // 4], big2[3 * len(big2) // 4])]:
        a = take(40, 40, ra); b = take(40, 40, rb)
        if a and b:
            gim(m, a[0], a[1], "tube", target=b, label="ROHRPOST")
            gim(m, b[0], b[1], "tube", target=a, label="ROHRPOST")
            placed["tube"] = placed.get("tube", 0) + 1
    return placed
